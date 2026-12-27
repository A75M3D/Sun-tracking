import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models/models.dart';
import 'l10n.dart';
import '../services/services.dart';

class AppState extends ChangeNotifier {
  AppState({FirestoreService? firestoreService, bool? cloudOverride})
      : firestore = firestoreService ?? FirestoreService(),
        _cloudOverride = cloudOverride {
    _telemetryTimer =
        Timer.periodic(const Duration(seconds: 5), (_) => _tick());
  }
  final auth = AuthService();
  final FirestoreService firestore;
  final bool? _cloudOverride;
  final adminService = AdminService();

  /// Owner admin identity mirrored from firestore.rules.
  static const adminEmail = 'ahmedmohammed1ab@gmail.com';
  static const verifySentinel = '__verify_email__';
  final connection = DeviceConnectionService();
  late final commands = CommandService(connection);
  final telemetryService = TelemetryService();

  ThemeMode themeMode = ThemeMode.system;
  String localeCode = 'ar';
  bool get isEnglish => localeCode == 'en';
  bool demoMode = true;
  bool onboarded = false;
  AppUser? user;

  /// Explicit simulation session (no account, no real data access).
  bool demoSession = false;

  /// Email awaiting verification, when sign-in/register was blocked.
  String? pendingVerificationEmail;

  /// Email remembered for the sign-in form ("تذكّرني"). The password is
  /// never stored by the app; it is left to the browser/OS autofill.
  String? rememberedEmail;

  Future<void> setRememberedEmail(String email, bool remember) async {
    rememberedEmail = remember && email.isNotEmpty ? email : null;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (rememberedEmail != null) {
        await prefs.setString('rememberedEmail', rememberedEmail!);
      } else {
        await prefs.remove('rememberedEmail');
      }
    } catch (_) {}
  }

  /// Real admin only: Firebase session, verified email, and role=admin
  /// read from the Firestore profile. Demo/local sessions never qualify.
  bool get isAdmin =>
      cloudReady &&
      !demoSession &&
      user != null &&
      user!.emailVerified &&
      user!.isActive &&
      user!.role.isAdmin;
  List<SolarDevice> devices = [];
  String? selectedDeviceId;
  Telemetry? telemetry;
  final List<DeviceCommand> commandLog = [];
  final List<SolarAlert> alerts = [];
  Timer? _telemetryTimer;
  double _rotation = 145, _tilt = 32;

  SolarDevice? get selected =>
      devices.where((d) => d.deviceId == selectedDeviceId).firstOrNull ??
      devices.firstOrNull;
  bool get cloudReady => _cloudOverride ?? FirebaseBootstrap.available;

  /// Simulation is active in Demo Mode or a demo session. Real Firestore
  /// commands/telemetry are only used when this is false.
  bool get isSimulation => demoMode || demoSession;

  /// True only when [telemetry] is a real ESP32 reading from Firestore.
  bool get hasLiveTelemetry =>
      !isSimulation && telemetry != null && !telemetry!.simulated;

  DateTime? get lastLiveUpdate =>
      hasLiveTelemetry ? telemetry!.timestamp : null;

  /// Last live-data stream error (permissions/connection), if any.
  String? liveDataError;

  /// Connection state for display. Outside simulation this requires a
  /// fresh ESP32 heartbeat (it writes lastSeen every minute), so a stale
  /// `online` flag in Firestore never shows as connected forever.
  bool get selectedDeviceOnline {
    final d = selected;
    if (d == null) return false;
    if (isSimulation) return d.connected;
    if (!d.connected || d.lastSeen == null) return false;
    final age = DateTime.now().difference(d.lastSeen!);
    return age > const Duration(minutes: -2) &&
        age < const Duration(minutes: 3);
  }

  StreamSubscription<Telemetry?>? _telemetrySub;
  StreamSubscription<SolarDevice?>? _deviceSub;
  final Map<String, StreamSubscription<DeviceCommand?>> _commandSubs = {};
  String? _liveDeviceId;

  /// Starts/stops the live Firestore streams for the selected device.
  /// Live data flows only for a signed-in real session with Demo off.
  void _syncLiveSubscriptions() {
    final target = (!isSimulation && cloudReady && user != null)
        ? selected?.deviceId
        : null;
    if (target == _liveDeviceId && (_telemetrySub != null || target == null)) {
      return;
    }
    _telemetrySub?.cancel();
    _deviceSub?.cancel();
    _telemetrySub = null;
    _deviceSub = null;
    _liveDeviceId = target;
    liveDataError = null;
    if (target == null) {
      if (!isSimulation) telemetry = null;
      return;
    }
    // Never show stale/simulated values while waiting for the device.
    telemetry = null;
    _telemetrySub = firestore.latestLiveTelemetry(target).listen(
      (t) {
        if (_liveDeviceId != target || isSimulation) return;
        telemetry = (t != null && !t.simulated) ? t : null;
        liveDataError = null;
        notifyListeners();
      },
      onError: (_) {
        if (_liveDeviceId != target) return;
        liveDataError =
            'تعذر قراءة بيانات الجهاز الحية. تحقق من الاتصال وصلاحيات Firestore.'
                .tr;
        notifyListeners();
      },
    );
    _deviceSub = firestore.deviceStream(target).listen(
      (remote) {
        if (_liveDeviceId != target || isSimulation || remote == null) {
          return;
        }
        devices = devices
            .map((d) => d.deviceId == target
                ? d.copyWith(
                    connected: remote.connected,
                    mode: remote.mode,
                    lastSeen: remote.lastSeen)
                : d)
            .toList();
        notifyListeners();
      },
      onError: (_) {
        if (_liveDeviceId != target) return;
        liveDataError =
            'تعذر قراءة حالة اتصال الجهاز. تحقق من الاتصال وصلاحيات Firestore.'
                .tr;
        notifyListeners();
      },
    );
  }

  Future<void> load() async {
    try {
      await _load();
    } catch (_) {
      // Corrupt local state must never block app startup.
      user = null;
      devices = [];
      telemetry = null;
    }
    notifyListeners();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    onboarded = prefs.getBool('onboarded') ?? false;
    demoMode = prefs.getBool('demoMode') ?? true;
    themeMode = ThemeMode.values[prefs.getInt('themeMode') ?? 0];
    localeCode = prefs.getString('localeCode') ?? 'ar';
    rememberedEmail = prefs.getString('rememberedEmail');
    appIsEnglish = isEnglish;
    final rawUser = prefs.getString('sessionUser');
    if (rawUser != null) {
      final restored =
          AppUser.fromJson(jsonDecode(rawUser) as Map<String, dynamic>);
      // A stored session is only trusted when Firebase confirms the same
      // signed-in user; local mode restores the local account session.
      demoSession = prefs.getBool('demoSession') ?? false;
      if (demoSession && restored.uid == 'demo-session') {
        user = restored;
      } else if (cloudReady &&
          auth.currentUid == restored.uid &&
          auth.currentEmailVerified) {
        // Never trust the locally stored role: re-read the Firestore
        // profile (role/isActive/emailVerified) on every restore.
        final fresh = await auth.refreshProfile();
        user = (fresh != null && fresh.isActive && fresh.emailVerified)
            ? fresh
            : null;
      } else {
        // Unverified / local-only sessions never restore into the app.
        user = null;
        demoSession = false;
      }
    }
    final rawDevices = prefs.getStringList('devices') ?? [];
    devices = rawDevices
        .map((e) => SolarDevice.fromJson(jsonDecode(e) as Map<String, dynamic>))
        .toList();
    if (devices.isEmpty && demoMode) {
      devices = [
        SolarDevice(
            deviceId: 'demo-1',
            serialNumber: 'ST-DEMO-001',
            deviceName: 'منظومة تجريبية'.tr,
            ownerId: user?.uid ?? 'demo',
            city: 'الخرطوم'.tr,
            panelCount: 12,
            panelCapacity: 550,
            connected: true,
            lastSeen: DateTime.now())
      ];
    }
    selectedDeviceId = devices.firstOrNull?.deviceId;
    if (demoMode) _seedAlerts();
    _syncLiveSubscriptions();
    _tick();
  }

  void _seedAlerts() {
    if (alerts.isNotEmpty) return;
    alerts.addAll([
      SolarAlert(
          alertId: 'a1',
          deviceId: 'demo-1',
          type: 'wind',
          severity: 'warning',
          description: 'تنبيه تجريبي: سرعة رياح مرتفعة — راجع وضع الحماية'.tr,
          createdAt: DateTime.now()),
      SolarAlert(
          alertId: 'a2',
          deviceId: 'demo-1',
          type: 'battery',
          severity: 'info',
          description: 'تنبيه تجريبي: البطارية ضمن النطاق الطبيعي'.tr,
          createdAt: DateTime.now()),
    ]);
  }

  void _tick() {
    final d = selected;
    if (d == null) return;
    if (isSimulation) {
      telemetry = telemetryService.simulate(d.deviceId, DateTime.now(),
          rotation: _rotation, tilt: _tilt);
      notifyListeners();
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarded', onboarded);
    await prefs.setBool('demoMode', demoMode);
    await prefs.setInt('themeMode', themeMode.index);
    await prefs.setString('localeCode', localeCode);
    await prefs.setBool('demoSession', demoSession);
    if (user != null) {
      await prefs.setString('sessionUser', jsonEncode(user!.toJson()));
    } else {
      await prefs.remove('sessionUser');
    }
    await prefs.setStringList(
        'devices', devices.map((d) => jsonEncode(d.toJson())).toList());
  }

  Future<void> completeOnboarding() async {
    onboarded = true;
    await _persist();
    notifyListeners();
  }

  Future<void> setTheme(ThemeMode mode) async {
    themeMode = mode;
    await _persist();
    notifyListeners();
  }

  Future<void> toggleDark(bool currentlyDark) =>
      setTheme(currentlyDark ? ThemeMode.light : ThemeMode.dark);

  Future<void> setLocale(String code) async {
    localeCode = code == 'en' ? 'en' : 'ar';
    appIsEnglish = isEnglish;
    await _persist();
    notifyListeners();
  }

  Future<void> toggleLocale() => setLocale(isEnglish ? 'ar' : 'en');

  Future<void> setDemo(bool value) async {
    demoMode = value;
    if (!value) {
      telemetry = null;
      alerts.removeWhere((a) => a.alertId.startsWith('a'));
    } else {
      _seedAlerts();
    }
    _syncLiveSubscriptions();
    _tick();
    await _persist();
    notifyListeners();
  }

  String _hash(String v) => sha256.convert(utf8.encode(v)).toString();
  String _saltedHash(String salt, String password) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  /// Returns null on success, [verifySentinel] when the email must be
  /// verified first, or an Arabic error message.
  Future<String?> signIn(String email, String password) async {
    try {
      if (!cloudReady) {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString('localAccount:$email');
        if (raw == null) return 'بيانات الدخول غير صحيحة'.tr;
        final data = jsonDecode(raw) as Map<String, dynamic>;
        final salt = data['passwordSalt'] as String?;
        final ok = salt != null
            ? data['passwordHash'] == _saltedHash(salt, password)
            : data['passwordHash'] == _hash(password);
        if (!ok) return 'بيانات الدخول غير صحيحة'.tr;
        // Local-only accounts can never prove email ownership: verification
        // requires the Firebase connection, so entry stays blocked.
        pendingVerificationEmail = email;
        return verifySentinel;
      }
      user = await auth.signIn(email, password);
      if (user != null && !user!.isActive) {
        user = null;
        await auth.signOut();
        return 'الحساب موقوف. تواصل مع إدارة Sun-Tracking-ST.'.tr;
      }
      demoSession = false;
      pendingVerificationEmail = null;
      _syncLiveSubscriptions();
      await _persist();
      notifyListeners();
      return null;
    } on EmailNotVerifiedException catch (e) {
      pendingVerificationEmail = e.email;
      return verifySentinel;
    } catch (e) {
      return arabicAuthError(e);
    }
  }

  Future<String?> resendVerification() async {
    if (!cloudReady) {
      return 'إرسال رابط التأكيد يحتاج ربط Firebase، وهو غير مفعّل في هذه النسخة بعد.'
          .tr;
    }
    try {
      await auth.resendVerification();
      return null;
    } catch (e) {
      return arabicAuthError(e);
    }
  }

  /// "I verified my email" button: reloads Firebase state and completes
  /// sign-in only when the link was actually confirmed.
  Future<String?> checkVerification() async {
    final email = pendingVerificationEmail;
    if (!cloudReady || email == null) {
      return 'تأكيد البريد يحتاج ربط Firebase، وهو غير مفعّل في هذه النسخة بعد.'
          .tr;
    }
    try {
      final verifiedUser = await auth.completeVerification(email);
      if (verifiedUser == null) {
        return 'لم يتم تأكيد البريد بعد. افتح الرابط في بريدك ثم حاول مجدداً.'
            .tr;
      }
      if (!verifiedUser.isActive) {
        await auth.signOut();
        return 'الحساب موقوف. تواصل مع إدارة Sun-Tracking-ST.'.tr;
      }
      user = verifiedUser;
      demoSession = false;
      pendingVerificationEmail = null;
      _syncLiveSubscriptions();
      await _persist();
      notifyListeners();
      return null;
    } catch (e) {
      return arabicAuthError(e);
    }
  }

  Future<void> cancelVerification() async {
    pendingVerificationEmail = null;
    await auth.signOut();
    notifyListeners();
  }

  /// Explicit simulation entry: labelled everywhere, no real data.
  Future<void> enterDemo() async {
    demoSession = true;
    demoMode = true;
    user = AppUser(
        uid: 'demo-session',
        fullName: 'مستخدم تجريبي'.tr,
        email: 'demo@sun-tracking-st.simulation');
    if (devices.isEmpty) {
      devices = [
        SolarDevice(
            deviceId: 'demo-1',
            serialNumber: 'ST-DEMO-001',
            deviceName: 'منظومة تجريبية'.tr,
            ownerId: 'demo',
            city: 'الخرطوم'.tr,
            panelCount: 12,
            panelCapacity: 550,
            connected: true,
            lastSeen: DateTime.now())
      ];
      selectedDeviceId = 'demo-1';
    }
    _seedAlerts();
    _syncLiveSubscriptions();
    _tick();
    await _persist();
    notifyListeners();
  }

  /// Registers and sends the verification email. Returns [verifySentinel]
  /// on success (entry blocked until verified) or an Arabic error.
  Future<String?> register(
      String name, String email, String phone, String password) async {
    try {
      if (cloudReady) {
        await auth.register(name, email, phone, password);
      } else {
        final local = AppUser(
            uid: 'local-${_hash(email).substring(0, 12)}',
            fullName: name,
            email: email,
            phone: phone);
        final prefs = await SharedPreferences.getInstance();
        final salt = base64UrlEncode(
            List<int>.generate(16, (_) => Random.secure().nextInt(256)));
        await prefs.setString(
            'localAccount:$email',
            jsonEncode({
              ...local.toJson(),
              'passwordSalt': salt,
              'passwordHash': _saltedHash(salt, password)
            }));
      }
      pendingVerificationEmail = email;
      notifyListeners();
      return verifySentinel;
    } catch (e) {
      return arabicAuthError(e);
    }
  }

  Future<String?> resetPassword(String email) async {
    if (!cloudReady) {
      return 'إرسال رابط الاستعادة يحتاج ربط Firebase، وهو غير مفعّل في هذه النسخة بعد. تواصل مع إدارة Sun-Tracking-ST.'
          .tr;
    }
    try {
      await auth.resetPassword(email);
      return null;
    } catch (e) {
      return arabicAuthError(e);
    }
  }

  /// Full sign-out: Firebase session, in-memory account data, and the
  /// persisted local session. Local state is cleared and listeners are
  /// notified even if the Firebase call fails or hangs, so the UI always
  /// returns to the sign-in screen immediately.
  Future<void> signOut() async {
    _telemetrySub?.cancel();
    _deviceSub?.cancel();
    _telemetrySub = null;
    _deviceSub = null;
    _liveDeviceId = null;
    for (final sub in _commandSubs.values) {
      sub.cancel();
    }
    _commandSubs.clear();
    liveDataError = null;
    user = null;
    demoSession = false;
    pendingVerificationEmail = null;
    adminLoaded = false;
    devices = [];
    selectedDeviceId = null;
    telemetry = null;
    commandLog.clear();
    alerts.clear();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('sessionUser');
      await prefs.remove('devices');
      await prefs.remove('demoSession');
    } catch (_) {
      // Local cleanup is best-effort; in-memory session is already gone.
    }
    try {
      await auth.signOut().timeout(const Duration(seconds: 10));
    } catch (_) {
      // Offline / Firebase error must never trap the user in the app.
    }
    notifyListeners();
  }

  Future<void> addDevice(SolarDevice device) async {
    devices = [...devices, device];
    selectedDeviceId = device.deviceId;
    if (cloudReady && !isSimulation) await firestore.saveDevice(device);
    await _persist();
    _syncLiveSubscriptions();
    _tick();
    notifyListeners();
  }

  Future<void> updateDevice(SolarDevice device) async {
    devices =
        devices.map((d) => d.deviceId == device.deviceId ? device : d).toList();
    if (cloudReady && !isSimulation) await firestore.saveDevice(device);
    await _persist();
    _syncLiveSubscriptions();
    notifyListeners();
  }

  Future<void> deleteDevice(String id) async {
    devices = devices.where((d) => d.deviceId != id).toList();
    selectedDeviceId = devices.firstOrNull?.deviceId;
    if (cloudReady && !isSimulation) await firestore.deleteDevice(id);
    await _persist();
    _syncLiveSubscriptions();
    notifyListeners();
  }

  void selectDevice(String id) {
    selectedDeviceId = id;
    _syncLiveSubscriptions();
    _tick();
    notifyListeners();
  }

  /// Runs a control command.
  ///
  /// Simulation (Demo): local only, labelled simulated, never Firestore.
  /// Real mode: always writes a `pending` command to Firestore
  /// `deviceCommands` — the ESP32 polls it over Wi-Fi and acknowledges
  /// executed/failed/expired — regardless of any local IP / MQTT link,
  /// so control works from anywhere. Returns simulated / pending /
  /// duplicate / failed.
  Future<String> runCommand(CommandType type) async {
    final d = selected;
    if (d == null || user == null) return 'failed';

    if (isSimulation) {
      final status = await commands.execute(d, type, simulation: true);
      if (status == 'duplicate') return status;
      final cmd = DeviceCommand(
          commandId: 'cmd-${DateTime.now().millisecondsSinceEpoch}',
          deviceId: d.deviceId,
          userId: user!.uid,
          type: type,
          status: status,
          createdAt: DateTime.now(),
          executedAt: DateTime.now(),
          simulated: true);
      commandLog.insert(0, cmd);
      switch (type) {
        case CommandType.moveRight:
          _rotation = (_rotation + 10) % 360;
        case CommandType.moveLeft:
          _rotation = (_rotation - 10 + 360) % 360;
        case CommandType.raise:
          _tilt = (_tilt + 10).clamp(0, 120);
        case CommandType.lower:
          _tilt = (_tilt - 10).clamp(0, 120);
        case CommandType.autoStart:
          await _applyModeLocal(d, OperatingMode.automatic);
        case CommandType.autoStop:
          await _applyModeLocal(d, OperatingMode.stopped);
        case CommandType.windProtection:
          await _applyModeLocal(d, OperatingMode.windProtection);
        case CommandType.cleaning:
          await _applyModeLocal(d, OperatingMode.cleaning);
        case CommandType.night:
          await _applyModeLocal(d, OperatingMode.night);
      }
      _tick();
      notifyListeners();
      return status;
    }

    if (!cloudReady) return 'failed';
    // Interlock: one pending motion command per device at a time.
    if (commandLog.any((c) => c.deviceId == d.deviceId && c.isPending)) {
      return 'duplicate';
    }
    final now = DateTime.now().toUtc();
    final cmd = DeviceCommand(
        commandId: 'cmd-${now.millisecondsSinceEpoch}',
        deviceId: d.deviceId,
        userId: user!.uid,
        type: type,
        status: 'pending',
        createdAt: now,
        simulated: false);
    commandLog.insert(0, cmd);
    notifyListeners();
    try {
      await firestore.saveCommand(cmd);
    } catch (_) {
      _replaceCommand(cmd.copyWith(status: 'failed'));
      notifyListeners();
      return 'failed';
    }
    _watchCommand(cmd);
    notifyListeners();
    return 'pending';
  }

  void _replaceCommand(DeviceCommand updated) {
    final i = commandLog.indexWhere((c) => c.commandId == updated.commandId);
    if (i >= 0) commandLog[i] = updated;
  }

  /// Follows the ESP32 acknowledgement for [cmd] and reflects it in the
  /// command log; operating mode changes only after `executed`.
  void _watchCommand(DeviceCommand cmd) {
    _commandSubs[cmd.commandId]?.cancel();
    _commandSubs[cmd.commandId] = firestore.commandStream(cmd.commandId).listen(
      (remote) {
        if (remote == null) return;
        _replaceCommand(remote);
        if (remote.status == 'executed') {
          final mode = switch (remote.type) {
            CommandType.autoStart => OperatingMode.automatic,
            CommandType.autoStop => OperatingMode.stopped,
            CommandType.windProtection => OperatingMode.windProtection,
            CommandType.cleaning => OperatingMode.cleaning,
            CommandType.night => OperatingMode.night,
            _ => null,
          };
          final d = selected;
          if (mode != null && d != null && d.deviceId == remote.deviceId) {
            _applyModeLocal(d, mode);
          }
        }
        if (!remote.isPending) {
          _commandSubs.remove(cmd.commandId)?.cancel();
        }
        notifyListeners();
      },
      onError: (_) {
        // The pending document is already written; a stream error only
        // delays the acknowledgement display, never the command itself.
      },
    );
  }

  /// Local display state only — never writes the device document, so it
  /// cannot overwrite the ESP32 heartbeat (connectionStatus/lastSeen).
  Future<void> _applyModeLocal(SolarDevice d, OperatingMode mode) async {
    devices = devices
        .map((x) => x.deviceId == d.deviceId ? x.copyWith(mode: mode) : x)
        .toList();
    await _persist();
  }

  // ---- Admin panel -------------------------------------------------------
  bool adminLoaded = false;
  bool adminLoading = false;
  String? adminError;
  List<AppUser> adminUsers = [];
  List<SolarDevice> adminDevices = [];
  List<DeviceCommand> adminCommands = [];
  List<SolarAlert> adminAlerts = [];
  List<ActivityEntry> adminActivity = [];
  Map<String, dynamic> adminSettings = {};

  Future<void> loadAdmin({bool force = false}) async {
    if (!isAdmin || adminLoading || (adminLoaded && !force)) return;
    adminLoading = true;
    adminError = null;
    notifyListeners();
    try {
      // Real Firestore data only; empty collections stay empty.
      adminUsers = await adminService.users();
      adminDevices = await adminService.devices();
      adminCommands = await adminService.commands();
      adminAlerts = await adminService.alerts();
      adminActivity = await adminService.activity();
      adminSettings = await adminService.systemSettings();
      adminLoaded = true;
    } catch (e) {
      adminError =
          'تعذر تحميل بيانات المنصة. تحقق من الاتصال وصلاحيات الأدمن.'.tr;
    }
    adminLoading = false;
    notifyListeners();
  }

  Future<String?> adminUpdateUser(AppUser target,
      {UserRole? role, bool? isActive}) async {
    if (!isAdmin) return 'غير مصرح'.tr;
    if (target.uid == user?.uid && isActive == false) {
      return 'لا يمكنك تعطيل حسابك الحالي.'.tr;
    }
    final updated = target.copyWith(
        role: role ?? target.role, isActive: isActive ?? target.isActive);
    try {
      await adminService.updateUser(target.uid, {
        'role': updated.role.name,
        'isActive': updated.isActive,
      });
      adminUsers =
          adminUsers.map((u) => u.uid == target.uid ? updated : u).toList();
      await _logAdmin(
          role != null ? 'تغيير دور مستخدم'.tr : 'تفعيل/تعطيل مستخدم'.tr,
          '${target.email}: دور=${updated.role.label}، نشط=${updated.isActive}'
              .tr);
      notifyListeners();
      return null;
    } catch (e) {
      return 'تعذر تحديث المستخدم. تحقق من الصلاحيات والاتصال.'.tr;
    }
  }

  Future<String?> adminSaveSettings(Map<String, dynamic> values) async {
    if (!isAdmin) return 'غير مصرح'.tr;
    try {
      await adminService.saveSystemSettings(values);
      adminSettings = {...adminSettings, ...values};
      await _logAdmin('تحديث إعدادات المنصة'.tr, values.keys.join('، '.tr));
      notifyListeners();
      return null;
    } catch (e) {
      return 'تعذر حفظ الإعدادات.'.tr;
    }
  }

  Future<void> _logAdmin(String action, String details) async {
    final entry = ActivityEntry(
      id: 'act-${DateTime.now().millisecondsSinceEpoch}',
      actorEmail: user?.email ?? '',
      action: action,
      details: details,
      createdAt: DateTime.now(),
      simulated: false,
    );
    adminActivity = [entry, ...adminActivity];
    try {
      await adminService.logActivity(entry);
    } catch (_) {
      // Activity logging must not block the admin action itself.
    }
  }

  @override
  void dispose() {
    _telemetryTimer?.cancel();
    _telemetrySub?.cancel();
    _deviceSub?.cancel();
    for (final sub in _commandSubs.values) {
      sub.cancel();
    }
    _commandSubs.clear();
    super.dispose();
  }
}
