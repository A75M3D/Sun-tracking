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
  AppState() {
    _telemetryTimer =
        Timer.periodic(const Duration(seconds: 5), (_) => _tick());
  }
  final auth = AuthService();
  final firestore = FirestoreService();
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

  bool get isAdmin =>
      user != null &&
      (demoSession ||
          (user!.emailVerified &&
              (user!.role.isAdmin || user!.email == adminEmail)));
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
  bool get cloudReady => FirebaseBootstrap.available;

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
          auth.currentEmailVerified &&
          restored.emailVerified) {
        user = restored.isActive ? restored : null;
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
            serialNumber: 'ATTILA-DEMO-001',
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
    if (demoMode) {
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
        return 'الحساب موقوف. تواصل مع إدارة ATTILA.'.tr;
      }
      demoSession = false;
      pendingVerificationEmail = null;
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
      return 'إرسال رابط التأكيد يحتاج ربط Firebase، وهو غير مفعّل في هذه النسخة بعد.'.tr;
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
      return 'تأكيد البريد يحتاج ربط Firebase، وهو غير مفعّل في هذه النسخة بعد.'.tr;
    }
    try {
      final verifiedUser = await auth.completeVerification(email);
      if (verifiedUser == null) {
        return 'لم يتم تأكيد البريد بعد. افتح الرابط في بريدك ثم حاول مجدداً.'.tr;
      }
      if (!verifiedUser.isActive) {
        await auth.signOut();
        return 'الحساب موقوف. تواصل مع إدارة ATTILA.'.tr;
      }
      user = verifiedUser;
      demoSession = false;
      pendingVerificationEmail = null;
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
        email: 'demo@attila.simulation',
        role: UserRole.admin);
    if (devices.isEmpty) {
      devices = [
        SolarDevice(
            deviceId: 'demo-1',
            serialNumber: 'ATTILA-DEMO-001',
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
      return 'إرسال رابط الاستعادة يحتاج ربط Firebase، وهو غير مفعّل في هذه النسخة بعد. تواصل مع إدارة ATTILA.'.tr;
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
    if (cloudReady) await firestore.saveDevice(device);
    await _persist();
    _tick();
    notifyListeners();
  }

  Future<void> updateDevice(SolarDevice device) async {
    devices =
        devices.map((d) => d.deviceId == device.deviceId ? device : d).toList();
    if (cloudReady) await firestore.saveDevice(device);
    await _persist();
    notifyListeners();
  }

  Future<void> deleteDevice(String id) async {
    devices = devices.where((d) => d.deviceId != id).toList();
    selectedDeviceId = devices.firstOrNull?.deviceId;
    if (cloudReady) await firestore.deleteDevice(id);
    await _persist();
    notifyListeners();
  }

  void selectDevice(String id) {
    selectedDeviceId = id;
    _tick();
    notifyListeners();
  }

  Future<String> runCommand(CommandType type) async {
    final d = selected;
    if (d == null || user == null) return 'failed';
    final status = await commands.execute(d, type, simulation: demoMode);
    final cmd = DeviceCommand(
        commandId: 'cmd-${DateTime.now().millisecondsSinceEpoch}',
        deviceId: d.deviceId,
        userId: user!.uid,
        type: type,
        status: status,
        createdAt: DateTime.now(),
        executedAt: status == 'failed' ? null : DateTime.now(),
        simulated: status == 'simulated');
    commandLog.insert(0, cmd);
    if (cloudReady && status != 'simulated') await firestore.saveCommand(cmd);
    if (status != 'failed' &&
        status != 'duplicate' &&
        (status == 'sent' || demoMode)) {
      switch (type) {
        case CommandType.moveRight:
          _rotation = (_rotation + 5) % 360;
        case CommandType.moveLeft:
          _rotation = (_rotation - 5 + 360) % 360;
        case CommandType.raise:
          _tilt = (_tilt + 3).clamp(0, 60);
        case CommandType.lower:
          _tilt = (_tilt - 3).clamp(0, 60);
        case CommandType.autoStart:
          await _applyMode(d, OperatingMode.automatic, status);
        case CommandType.autoStop:
          await _applyMode(d, OperatingMode.stopped, status);
        case CommandType.windProtection:
          await _applyMode(d, OperatingMode.windProtection, status);
        case CommandType.cleaning:
          await _applyMode(d, OperatingMode.cleaning, status);
        case CommandType.night:
          await _applyMode(d, OperatingMode.night, status);
      }
      _tick();
    }
    notifyListeners();
    return status;
  }

  Future<void> _applyMode(
      SolarDevice d, OperatingMode mode, String status) async {
    if (status == 'simulated') {
      // Simulation changes local demo state only — never Firestore.
      devices = devices
          .map((x) => x.deviceId == d.deviceId ? x.copyWith(mode: mode) : x)
          .toList();
      await _persist();
    } else {
      await updateDevice(d.copyWith(mode: mode));
    }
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

  /// True when admin data is simulation (demo session), never real.
  bool get adminSimulated => demoSession || !cloudReady;

  Future<void> loadAdmin({bool force = false}) async {
    if (!isAdmin || adminLoading || (adminLoaded && !force)) return;
    adminLoading = true;
    adminError = null;
    notifyListeners();
    try {
      if (adminSimulated) {
        _seedAdminSimulation();
      } else {
        adminUsers = await adminService.users();
        adminDevices = await adminService.devices();
        adminCommands = await adminService.commands();
        adminAlerts = await adminService.alerts();
        adminActivity = await adminService.activity();
        adminSettings = await adminService.systemSettings();
      }
      adminLoaded = true;
    } catch (e) {
      adminError = 'تعذر تحميل بيانات المنصة. تحقق من الاتصال وصلاحيات الأدمن.'.tr;
    }
    adminLoading = false;
    notifyListeners();
  }

  void _seedAdminSimulation() {
    final now = DateTime.now();
    adminUsers = [
      AppUser(
          uid: 'sim-admin',
          fullName: 'مدير تجريبي (محاكاة)'.tr,
          email: 'admin@simulation',
          role: UserRole.admin,
          emailVerified: true),
      AppUser(
          uid: 'sim-tech',
          fullName: 'فني تجريبي (محاكاة)'.tr,
          email: 'tech@simulation',
          phone: '0900000000',
          role: UserRole.technician,
          emailVerified: true),
      AppUser(
          uid: 'sim-customer',
          fullName: 'عميل تجريبي (محاكاة)'.tr,
          email: 'customer@simulation',
          emailVerified: true),
      AppUser(
          uid: 'sim-pending',
          fullName: 'حساب بانتظار التأكيد (محاكاة)'.tr,
          email: 'pending@simulation'),
    ];
    adminDevices = devices;
    adminCommands = commandLog;
    adminAlerts = alerts;
    adminActivity = [
      ActivityEntry(
          id: 'sim-a1',
          actorEmail: 'admin@simulation',
          action: 'دخول تجريبي'.tr,
          details: 'بيانات محاكاة لعرض لوحة الأدمن — ليست نشاطاً حقيقياً'.tr,
          createdAt: now,
          simulated: true),
    ];
    adminSettings = {'maintenanceMode': false, 'demoMode': true};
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
      if (!adminSimulated) {
        await adminService.updateUser(target.uid, {
          'role': updated.role.name,
          'isActive': updated.isActive,
        });
      }
      adminUsers =
          adminUsers.map((u) => u.uid == target.uid ? updated : u).toList();
      await _logAdmin(role != null ? 'تغيير دور مستخدم'.tr : 'تفعيل/تعطيل مستخدم'.tr,
          '${target.email}: دور=${updated.role.label}، نشط=${updated.isActive}'.tr);
      notifyListeners();
      return null;
    } catch (e) {
      return 'تعذر تحديث المستخدم. تحقق من الصلاحيات والاتصال.'.tr;
    }
  }

  Future<String?> adminSaveSettings(Map<String, dynamic> values) async {
    if (!isAdmin) return 'غير مصرح'.tr;
    try {
      if (!adminSimulated) await adminService.saveSystemSettings(values);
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
      simulated: adminSimulated,
    );
    adminActivity = [entry, ...adminActivity];
    if (!adminSimulated) {
      try {
        await adminService.logActivity(entry);
      } catch (_) {
        // Activity logging must not block the admin action itself.
      }
    }
  }

  @override
  void dispose() {
    _telemetryTimer?.cancel();
    super.dispose();
  }
}
