import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/models/models.dart';
import '../services/services.dart';

class AppState extends ChangeNotifier {
  AppState() {
    _telemetryTimer =
        Timer.periodic(const Duration(seconds: 5), (_) => _tick());
  }
  final auth = AuthService();
  final firestore = FirestoreService();
  final connection = DeviceConnectionService();
  late final commands = CommandService(connection);
  final telemetryService = TelemetryService();

  ThemeMode themeMode = ThemeMode.system;
  bool demoMode = true;
  bool onboarded = false;
  AppUser? user;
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
    final prefs = await SharedPreferences.getInstance();
    onboarded = prefs.getBool('onboarded') ?? false;
    demoMode = prefs.getBool('demoMode') ?? true;
    themeMode = ThemeMode.values[prefs.getInt('themeMode') ?? 0];
    final rawUser = prefs.getString('sessionUser');
    if (rawUser != null)
      user = AppUser.fromJson(jsonDecode(rawUser) as Map<String, dynamic>);
    final rawDevices = prefs.getStringList('devices') ?? [];
    devices = rawDevices
        .map((e) => SolarDevice.fromJson(jsonDecode(e) as Map<String, dynamic>))
        .toList();
    if (devices.isEmpty && demoMode) {
      devices = [
        SolarDevice(
            deviceId: 'demo-1',
            serialNumber: 'ATTILA-DEMO-001',
            deviceName: 'منظومة تجريبية',
            ownerId: user?.uid ?? 'demo',
            city: 'الخرطوم',
            panelCount: 12,
            panelCapacity: 550,
            connected: true,
            lastSeen: DateTime.now())
      ];
    }
    selectedDeviceId = devices.firstOrNull?.deviceId;
    _seedAlerts();
    _tick();
    notifyListeners();
  }

  void _seedAlerts() {
    if (alerts.isNotEmpty) return;
    alerts.addAll([
      SolarAlert(
          alertId: 'a1',
          deviceId: 'demo-1',
          type: 'wind',
          severity: 'warning',
          description: 'تنبيه تجريبي: سرعة رياح مرتفعة — راجع وضع الحماية',
          createdAt: DateTime.now()),
      SolarAlert(
          alertId: 'a2',
          deviceId: 'demo-1',
          type: 'battery',
          severity: 'info',
          description: 'تنبيه تجريبي: البطارية ضمن النطاق الطبيعي',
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
    if (user != null)
      await prefs.setString('sessionUser', jsonEncode(user!.toJson()));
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

  Future<void> setDemo(bool value) async {
    demoMode = value;
    _tick();
    await _persist();
    notifyListeners();
  }

  String _hash(String v) => sha256.convert(utf8.encode(v)).toString();

  Future<String?> signIn(String email, String password) async {
    try {
      if (cloudReady) {
        user = await auth.signIn(email, password);
      } else {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString('localAccount:$email');
        if (raw == null)
          return 'لا يوجد حساب محلي بهذا البريد. أنشئ حساباً أولاً أو فعّل Firebase.';
        final data = jsonDecode(raw) as Map<String, dynamic>;
        if (data['passwordHash'] != _hash(password))
          return 'كلمة المرور غير صحيحة';
        user = AppUser.fromJson(data);
      }
      if (user != null && !user!.isActive) {
        user = null;
        return 'الحساب موقوف. تواصل مع الإدارة.';
      }
      await _persist();
      notifyListeners();
      return null;
    } catch (e) {
      return 'تعذر تسجيل الدخول: $e';
    }
  }

  Future<String?> register(
      String name, String email, String phone, String password) async {
    try {
      if (cloudReady) {
        user = await auth.register(name, email, phone, password);
      } else {
        user = AppUser(
            uid: 'local-${_hash(email).substring(0, 12)}',
            fullName: name,
            email: email,
            phone: phone);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('localAccount:$email',
            jsonEncode({...user!.toJson(), 'passwordHash': _hash(password)}));
      }
      await _persist();
      notifyListeners();
      return null;
    } catch (e) {
      return 'تعذر إنشاء الحساب: $e';
    }
  }

  Future<String?> resetPassword(String email) async {
    if (!cloudReady)
      return 'استعادة كلمة المرور تحتاج ربط Firebase (غير مفعّل بعد).';
    try {
      await auth.resetPassword(email);
      return null;
    } catch (e) {
      return 'تعذر الإرسال: $e';
    }
  }

  Future<void> signOut() async {
    await auth.signOut();
    user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('sessionUser');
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
    if (status != 'failed' && status != 'duplicate') {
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
          await updateDevice(d.copyWith(mode: OperatingMode.automatic));
        case CommandType.autoStop:
          await updateDevice(d.copyWith(mode: OperatingMode.stopped));
        case CommandType.windProtection:
          await updateDevice(d.copyWith(mode: OperatingMode.windProtection));
        case CommandType.cleaning:
          await updateDevice(d.copyWith(mode: OperatingMode.cleaning));
        case CommandType.night:
          await updateDevice(d.copyWith(mode: OperatingMode.night));
      }
      _tick();
    }
    notifyListeners();
    return status;
  }

  @override
  void dispose() {
    _telemetryTimer?.cancel();
    super.dispose();
  }
}
