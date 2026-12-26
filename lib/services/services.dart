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

/// True only when real Firebase config (google-services.json / plist) exists.
class FirebaseBootstrap {
  static bool available = false;
  static Future<bool> init() async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      available = true;
    } catch (_) {
      available = false; // Local/Demo fallback — never fake cloud data.
    }
    return available;
  }
}

class AuthService {
  bool get cloud => FirebaseBootstrap.available;
  String? get currentUid =>
      cloud ? FirebaseAuth.instance.currentUser?.uid : null;
  Future<AppUser?> signIn(String email, String password) async {
    final cred = await FirebaseAuth.instance
        .signInWithEmailAndPassword(email: email, password: password);
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(cred.user!.uid)
        .get();
    final data = doc.data() ??
        {
          'uid': cred.user!.uid,
          'email': email,
          'fullName': cred.user!.displayName ?? ''
        };
    return AppUser.fromJson(data);
  }

  Future<AppUser> register(
      String name, String email, String phone, String password) async {
    final cred = await FirebaseAuth.instance
        .createUserWithEmailAndPassword(email: email, password: password);
    final user = AppUser(
        uid: cred.user!.uid, fullName: name, email: email, phone: phone);
    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      ...user.toJson(),
      'createdAt': FieldValue.serverTimestamp(),
    });
    return user;
  }

  Future<void> resetPassword(String email) =>
      FirebaseAuth.instance.sendPasswordResetEmail(email: email);
  Future<void> signOut() async {
    if (cloud) await FirebaseAuth.instance.signOut();
  }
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

class LocationService {
  Future<Position?> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied)
      permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) return null;
    return Geolocator.getCurrentPosition();
  }
}

/// Local Wi-Fi connection to the ATTILA control box.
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

  /// Returns status: simulated / sent / failed / duplicate.
  /// Without a real documented link, commands stay in Simulation Mode.
  Future<String> execute(SolarDevice device, CommandType type,
      {required bool simulation}) async {
    final key = device.deviceId; // one motion command at a time (interlock)
    if (_inFlight.contains(key)) return 'duplicate';
    _inFlight.add(key);
    try {
      if (simulation || !connection.hasRealLink) {
        await Future<void>.delayed(const Duration(milliseconds: 600));
        return 'simulated';
      }
      if (connection.mqtt.connected) {
        connection.mqtt.publishCommand(device.deviceId, type);
        return 'sent';
      }
      return await connection.local.sendCommand(type) ? 'sent' : 'failed';
    } finally {
      _inFlight.remove(key);
    }
  }
}
