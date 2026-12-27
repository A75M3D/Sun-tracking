import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

import '../data/models/models.dart';
import '../firebase_options.dart';
import '../core/l10n.dart';

/// True only when real Firebase config (google-services.json / plist) exists.
class FirebaseBootstrap {
  static bool available = false;
  static Future<bool> init() async {
    try {
      await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform);
      available = true;
    } catch (_) {
      available = false; // Local/Demo fallback — never fake cloud data.
    }
    return available;
  }
}

/// Thrown when a correct password is used before the email is verified.
class EmailNotVerifiedException implements Exception {
  EmailNotVerifiedException(this.email);
  final String email;
}

/// Arabic, user-safe messages for Firebase Auth errors.
String arabicAuthError(Object e) {
  if (e is EmailNotVerifiedException) {
    return 'بريدك الإلكتروني غير مؤكد بعد. افتح رابط التأكيد المرسل إلى ${e.email} ثم سجل الدخول.'
        .tr;
  }
  if (e is FirebaseAuthException) {
    return switch (e.code) {
      'invalid-email' => 'صيغة البريد الإلكتروني غير صحيحة.'.tr,
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' =>
        'بيانات الدخول غير صحيحة. تحقق من البريد وكلمة المرور.'.tr,
      'email-already-in-use' =>
        'هذا البريد مسجل بالفعل. سجل الدخول أو استعد كلمة المرور.'.tr,
      'weak-password' =>
        'كلمة المرور ضعيفة. استخدم 8 أحرف على الأقل مع أرقام.'.tr,
      'too-many-requests' => 'محاولات كثيرة. انتظر قليلاً ثم حاول مرة أخرى.'.tr,
      'network-request-failed' =>
        'تعذر الاتصال بالشبكة. تحقق من الإنترنت وحاول مجدداً.'.tr,
      'user-disabled' => 'هذا الحساب معطل. تواصل مع إدارة Sun-Tracking-ST.'.tr,
      'requires-recent-login' =>
        'لأسباب أمنية سجل الدخول من جديد ثم أعد المحاولة.'.tr,
      _ => 'حدث خطأ غير متوقع (${e.code}). حاول مرة أخرى.'.tr,
    };
  }
  return 'حدث خطأ غير متوقع. حاول مرة أخرى.'.tr;
}

class AuthService {
  bool get cloud => FirebaseBootstrap.available;
  String? get currentUid =>
      cloud ? FirebaseAuth.instance.currentUser?.uid : null;
  bool get currentEmailVerified =>
      cloud && (FirebaseAuth.instance.currentUser?.emailVerified ?? false);

  static const adminEmail = 'ahmedmohammed1ab@gmail.com';

  Future<AppUser> _profileFor(User fbUser, String email) async {
    final ref = FirebaseFirestore.instance.collection('users').doc(fbUser.uid);
    final doc = await ref.get();
    // The owner admin identity (mirrored in firestore.rules) always
    // carries role=admin in its Firestore profile.
    final owner = email.toLowerCase() == adminEmail;
    if (!doc.exists) {
      final created = AppUser(
          uid: fbUser.uid,
          fullName: fbUser.displayName ?? '',
          email: email,
          role: owner ? UserRole.admin : UserRole.customer,
          emailVerified: true);
      await ref.set(
          {...created.toJson(), 'createdAt': FieldValue.serverTimestamp()});
      return created;
    }
    var user = AppUser.fromJson(doc.data()!);
    final fixes = <String, dynamic>{};
    if (!user.emailVerified) fixes['emailVerified'] = true;
    if (owner && !user.role.isAdmin) fixes['role'] = 'admin';
    if (fixes.isNotEmpty) {
      await ref.update(fixes);
      user = user.copyWith(
          emailVerified: true, role: owner ? UserRole.admin : user.role);
    }
    return user;
  }

  /// Fresh Firestore profile for the current Firebase session, or null.
  Future<AppUser?> refreshProfile() async {
    final u = cloud ? FirebaseAuth.instance.currentUser : null;
    if (u == null) return null;
    await u.reload();
    final fbUser = FirebaseAuth.instance.currentUser;
    if (fbUser == null || !fbUser.emailVerified) return null;
    return _profileFor(fbUser, fbUser.email ?? '');
  }

  /// Sign-in is blocked until the email verification link is confirmed.
  Future<AppUser?> signIn(String email, String password) async {
    final cred = await FirebaseAuth.instance
        .signInWithEmailAndPassword(email: email, password: password);
    await cred.user!.reload();
    final fbUser = FirebaseAuth.instance.currentUser!;
    if (!fbUser.emailVerified) {
      // Keep the Firebase session only so the verification email can be
      // resent; no app session is created.
      throw EmailNotVerifiedException(email);
    }
    return _profileFor(fbUser, email);
  }

  /// Registers, sends the verification email, and deliberately does NOT
  /// create an app session: the user must verify first, then sign in.
  Future<void> register(
      String name, String email, String phone, String password) async {
    final cred = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(email: email, password: password);
    await cred.user!.updateDisplayName(name);
    // Verification email first: it must go out even if the profile
    // write is rejected. The initial profile is always customer —
    // firestore.rules only allow role=admin for the verified owner
    // email, and _profileFor promotes the owner after verification.
    await cred.user!.sendEmailVerification();
    final user = AppUser(
        uid: cred.user!.uid,
        fullName: name,
        email: email,
        phone: phone,
        role: UserRole.customer);
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        ...user.toJson(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException {
      // Profile is (re)created by _profileFor on first verified sign-in.
    }
  }

  Future<void> resendVerification() async {
    final u = cloud ? FirebaseAuth.instance.currentUser : null;
    if (u == null) {
      throw StateError('no-pending-verification');
    }
    await u.reload();
    if (FirebaseAuth.instance.currentUser!.emailVerified) return;
    await FirebaseAuth.instance.currentUser!.sendEmailVerification();
  }

  /// After the user taps the link: reload and, if verified, finish sign-in.
  Future<AppUser?> completeVerification(String email) async {
    final u = cloud ? FirebaseAuth.instance.currentUser : null;
    if (u == null) return null;
    await u.reload();
    final fbUser = FirebaseAuth.instance.currentUser!;
    if (!fbUser.emailVerified) return null;
    return _profileFor(fbUser, email);
  }

  Future<void> resetPassword(String email) =>
      FirebaseAuth.instance.sendPasswordResetEmail(email: email);
  Future<void> signOut() async {
    if (cloud) await FirebaseAuth.instance.signOut();
  }
}

/// Admin-only platform data (Firestore). Callers must already have
/// verified the admin role; Firestore rules enforce it server-side too.
class AdminService {
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  Future<List<AppUser>> users() async {
    final s = await _db.collection('users').limit(500).get();
    return s.docs.map((d) => AppUser.fromJson(d.data())).toList();
  }

  Future<List<SolarDevice>> devices() async {
    final s = await _db.collection('devices').limit(500).get();
    return s.docs.map((d) => SolarDevice.fromJson(d.data())).toList();
  }

  Future<List<DeviceCommand>> commands() async {
    final s = await _db.collection('deviceCommands').limit(200).get();
    final list = s.docs.map((d) => DeviceCommand.fromJson(d.data())).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<List<SolarAlert>> alerts() async {
    final s = await _db.collection('alerts').limit(200).get();
    final list = s.docs.map((d) => SolarAlert.fromJson(d.data())).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<List<ActivityEntry>> activity() async {
    final s = await _db.collection('activityLog').limit(200).get();
    final list = s.docs
        .map((d) => ActivityEntry.fromJson(d.id, d.data()))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> updateUser(String uid, Map<String, dynamic> fields) =>
      _db.collection('users').doc(uid).update(fields);

  Future<void> logActivity(ActivityEntry e) =>
      _db.collection('activityLog').add(e.toJson());

  Future<Map<String, dynamic>> systemSettings() async {
    final d = await _db.collection('systemSettings').doc('platform').get();
    return d.data() ?? {};
  }

  Future<void> saveSystemSettings(Map<String, dynamic> v) => _db
      .collection('systemSettings')
      .doc('platform')
      .set(v, SetOptions(merge: true));
}

class FirestoreService {
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  Future<void> saveDevice(SolarDevice d) => _db
      .collection('devices')
      .doc(d.deviceId)
      .set(d.toJson(), SetOptions(merge: true));
  Future<void> deleteDevice(String id) =>
      _db.collection('devices').doc(id).delete();
  Stream<List<SolarDevice>> devicesOf(String ownerId) => _db
      .collection('devices')
      .where('ownerId', isEqualTo: ownerId)
      .snapshots()
      .map((s) => s.docs.map((d) => SolarDevice.fromJson(d.data())).toList());

  /// Rate-limited telemetry write (caller enforces >= 60s interval) to stay on Spark plan.
  Future<void> saveTelemetry(Telemetry t) => _db
      .collection('deviceTelemetry')
      .add({...t.toJson(), 'timestamp': FieldValue.serverTimestamp()});
  Future<void> saveCommand(DeviceCommand c) =>
      _db.collection('deviceCommands').doc(c.commandId).set(c.toJson());

  /// Latest real (non-simulated) telemetry written by the ESP32 for
  /// [deviceId], live. Simulated documents are never surfaced as live
  /// data. Uses the composite index deviceId + timestamp (desc).
  Stream<Telemetry?> latestLiveTelemetry(String deviceId) => _db
          .collection('deviceTelemetry')
          .where('deviceId', isEqualTo: deviceId)
          .orderBy('timestamp', descending: true)
          .limit(5)
          .snapshots()
          .map((s) {
        for (final doc in s.docs) {
          final t = Telemetry.fromJson(doc.data());
          if (!t.simulated && t.deviceId == deviceId) return t;
        }
        return null;
      });

  /// Live device document: the ESP32 heartbeat updates
  /// connectionStatus / lastSeen / operatingMode here every minute.
  Stream<SolarDevice?> deviceStream(String deviceId) =>
      _db.collection('devices').doc(deviceId).snapshots().map((doc) {
        final data = doc.data();
        if (data == null) return null;
        return SolarDevice.fromJson({...data, 'deviceId': deviceId});
      });

  /// Live command document so the UI follows pending -> executed /
  /// failed / expired as the ESP32 acknowledges it.
  Stream<DeviceCommand?> commandStream(String commandId) =>
      _db.collection('deviceCommands').doc(commandId).snapshots().map((doc) {
        final data = doc.data();
        if (data == null) return null;
        return DeviceCommand.fromJson({...data, 'commandId': commandId});
      });
  Future<void> saveAlert(SolarAlert a) =>
      _db.collection('alerts').doc(a.alertId).set({
        'alertId': a.alertId,
        'deviceId': a.deviceId,
        'alertType': a.type,
        'severity': a.severity,
        'description': a.description,
        'status': a.status,
        'createdAt': FieldValue.serverTimestamp(),
      });
}

class NotificationService {
  Future<String?> init() async {
    if (!FirebaseBootstrap.available) return null;
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission();
    return messaging.getToken();
  }
}

enum LocationFailure {
  serviceDisabled,
  permissionDenied,
  permissionBlocked,
  timeout,
  unavailable
}

class LocationResult {
  const LocationResult.success(this.position) : failure = null;
  const LocationResult.failure(this.failure) : position = null;
  final Position? position;
  final LocationFailure? failure;
  bool get ok => position != null;
  String get message => switch (failure) {
        LocationFailure.serviceDisabled =>
          'خدمة الموقع مغلقة في الجهاز. فعّل GPS ثم حاول مجدداً، أو أدخل المدينة والإحداثيات يدوياً.'
              .tr,
        LocationFailure.permissionDenied =>
          'تم رفض إذن الموقع. اضغط الزر مجدداً واختر «السماح»، أو أدخل الموقع يدوياً.'
              .tr,
        LocationFailure.permissionBlocked =>
          'إذن الموقع محظور لهذا الموقع في المتصفح. افتح إعدادات الموقع بجانب شريط العنوان وفعّل «الموقع»، ثم حدّث الصفحة، أو أدخل الموقع يدوياً.'
              .tr,
        LocationFailure.timeout =>
          'انتهت مهلة تحديد الموقع. قرّب من نافذة أو فعّل GPS وحاول مجدداً، أو أدخل الموقع يدوياً.'
              .tr,
        _ =>
          'تعذر تحديد الموقع الآن. تحقق من إذن الموقع والاتصال، أو أدخل المدينة والإحداثيات يدوياً.'
              .tr,
      };
}

class LocationService {
  Future<LocationResult> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult.failure(LocationFailure.serviceDisabled);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult.failure(LocationFailure.permissionBlocked);
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        return const LocationResult.failure(LocationFailure.permissionDenied);
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      return LocationResult.success(position);
    } on LocationServiceDisabledException {
      return const LocationResult.failure(LocationFailure.serviceDisabled);
    } on PermissionDeniedException {
      return const LocationResult.failure(LocationFailure.permissionBlocked);
    } on TimeoutException {
      return const LocationResult.failure(LocationFailure.timeout);
    } catch (_) {
      return const LocationResult.failure(LocationFailure.unavailable);
    }
  }
}

/// Local Wi-Fi connection to the Sun-Tracking-ST control box.
/// Protocol is intentionally isolated here: adjust paths/payload once the
/// real firmware API is documented. No command is sent without explicit IP.
class LocalDeviceService {
  LocalDeviceService({this.baseUrl});
  String? baseUrl;
  bool get configured => baseUrl != null && baseUrl!.isNotEmpty;

  Future<Map<String, dynamic>?> fetchStatus() async {
    if (!configured) return null;
    HttpClient? client;
    try {
      client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
      final req = await client.getUrl(Uri.parse('$baseUrl/status'));
      final res = await req.close().timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) return null;
      return jsonDecode(await res.transform(utf8.decoder).join())
          as Map<String, dynamic>;
    } catch (_) {
      return null;
    } finally {
      client?.close();
    }
  }

  Future<bool> sendCommand(CommandType type) async {
    if (!configured) return false;
    HttpClient? client;
    try {
      client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
      final req = await client.postUrl(Uri.parse('$baseUrl/command'));
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({'command': type.name}));
      final res = await req.close().timeout(const Duration(seconds: 5));
      await res.drain<void>();
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    } finally {
      client?.close();
    }
  }
}

/// Optional MQTT-over-TLS cloud link. Credentials are NEVER embedded;
/// broker host/port come from user/settings or a provisioning flow.
class MqttService {
  MqttServerClient? _client;
  bool get connected =>
      _client?.connectionStatus?.state == MqttConnectionState.connected;

  Future<bool> connect(
      {required String host,
      int port = 8883,
      required String clientId,
      bool secure = true}) async {
    try {
      final client = MqttServerClient.withPort(host, clientId, port)
        ..secure = secure
        ..keepAlivePeriod = 30
        ..logging(on: false);
      await client.connect().timeout(const Duration(seconds: 10));
      _client = client;
    } catch (_) {
      return false;
    }
    return connected;
  }

  void publishCommand(String deviceId, CommandType type) {
    if (!connected) return;
    final builder = MqttClientPayloadBuilder()
      ..addString(jsonEncode({'command': type.name}));
    _client!.publishMessage(
        'attila/$deviceId/command', MqttQos.atLeastOnce, builder.payload!);
  }

  void disconnect() => _client?.disconnect();
}

class DeviceConnectionService {
  DeviceConnectionService({LocalDeviceService? local, MqttService? mqtt})
      : local = local ?? LocalDeviceService(),
        mqtt = mqtt ?? MqttService();
  final LocalDeviceService local;
  final MqttService mqtt;
  bool get hasRealLink => local.configured || mqtt.connected;
}

/// Generates clearly-labelled simulated telemetry for Demo Mode only.
class TelemetryService {
  final _random = Random(42);
  Telemetry simulate(String deviceId, DateTime now,
      {double rotation = 145, double tilt = 32}) {
    final hour = now.hour + now.minute / 60;
    final daylight = max(0.0, sin((hour - 6) / 12 * pi));
    return Telemetry(
      deviceId: deviceId,
      timestamp: now,
      simulated: true,
      rotationAngle: rotation,
      tiltAngle: tilt,
      solarAzimuth: (hour / 24 * 360) % 360,
      solarElevation: daylight * 65,
      currentPowerW: daylight * 4200 + _random.nextDouble() * 120,
      dailyEnergyKwh: daylight * 18.5,
      monthlyEnergyKwh: 412.6,
      batteryVoltage: 51.8,
      batteryPercentage: 78 + daylight * 15,
      windSpeed: 3.2 + _random.nextDouble() * 2,
      controllerTemperature: 36 + daylight * 8,
    );
  }
}

class CommandService {
  CommandService(this.connection);
  final DeviceConnectionService connection;
  final Set<String> _inFlight = {};

  /// Simulation path only. Real commands are written by AppState as
  /// `pending` documents in Firestore `deviceCommands` (the ESP32 polls
  /// them over Wi-Fi), so no local IP / MQTT link is required and the
  /// device is never commanded twice through two routes.
  Future<String> execute(SolarDevice device, CommandType type,
      {required bool simulation}) async {
    if (!simulation) return 'failed';
    final key = device.deviceId; // one motion command at a time (interlock)
    if (_inFlight.contains(key)) return 'duplicate';
    _inFlight.add(key);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      return 'simulated';
    } finally {
      _inFlight.remove(key);
    }
  }
}
