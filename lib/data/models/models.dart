enum UserRole { customer, technician, admin }

extension UserRoleX on UserRole {
  String get label => switch (this) {
        UserRole.customer => 'عميل',
        UserRole.technician => 'فني',
        UserRole.admin => 'مدير',
      };
  bool get canControl => true;
  bool get canManageDevices => this != UserRole.customer;
  bool get isAdmin => this == UserRole.admin;
}

class AppUser {
  const AppUser(
      {required this.uid,
      required this.fullName,
      required this.email,
      this.phone = '',
      this.role = UserRole.customer,
      this.isActive = true});
  final String uid, fullName, email, phone;
  final UserRole role;
  final bool isActive;
  Map<String, dynamic> toJson() => {
        'uid': uid,
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'role': role.name,
        'isActive': isActive
      };
  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        uid: j['uid'] as String? ?? '',
        fullName: j['fullName'] as String? ?? '',
        email: j['email'] as String? ?? '',
        phone: j['phone'] as String? ?? '',
        role: UserRole.values.firstWhere((r) => r.name == j['role'],
            orElse: () => UserRole.customer),
        isActive: j['isActive'] as bool? ?? true,
      );
}

enum OperatingMode {
  automatic,
  manual,
  windProtection,
  cleaning,
  night,
  stopped
}

extension OperatingModeX on OperatingMode {
  String get label => switch (this) {
        OperatingMode.automatic => 'تتبع تلقائي',
        OperatingMode.manual => 'تحكم يدوي',
        OperatingMode.windProtection => 'حماية الرياح',
        OperatingMode.cleaning => 'وضع التنظيف',
        OperatingMode.night => 'الوضع الليلي',
        OperatingMode.stopped => 'متوقف',
      };
}

class SolarDevice {
  const SolarDevice({
    required this.deviceId,
    required this.serialNumber,
    required this.deviceName,
    required this.ownerId,
    this.city = '',
    this.latitude,
    this.longitude,
    this.panelCount = 0,
    this.panelCapacity = 0,
    this.connected = false,
    this.mode = OperatingMode.automatic,
    this.lastSeen,
  });
  final String deviceId, serialNumber, deviceName, ownerId, city;
  final double? latitude, longitude;
  final int panelCount;
  final double panelCapacity;
  final bool connected;
  final OperatingMode mode;
  final DateTime? lastSeen;
  double get totalCapacityKw => panelCount * panelCapacity / 1000;
  SolarDevice copyWith(
          {bool? connected,
          OperatingMode? mode,
          DateTime? lastSeen,
          String? deviceName,
          String? city,
          int? panelCount,
          double? panelCapacity}) =>
      SolarDevice(
          deviceId: deviceId,
          serialNumber: serialNumber,
          deviceName: deviceName ?? this.deviceName,
          ownerId: ownerId,
          city: city ?? this.city,
          latitude: latitude,
          longitude: longitude,
          panelCount: panelCount ?? this.panelCount,
          panelCapacity: panelCapacity ?? this.panelCapacity,
          connected: connected ?? this.connected,
          mode: mode ?? this.mode,
          lastSeen: lastSeen ?? this.lastSeen);
  Map<String, dynamic> toJson() => {
        'deviceId': deviceId,
        'serialNumber': serialNumber,
        'deviceName': deviceName,
        'ownerId': ownerId,
        'city': city,
        'latitude': latitude,
        'longitude': longitude,
        'panelCount': panelCount,
        'panelCapacity': panelCapacity,
        'connectionStatus': connected ? 'online' : 'offline',
        'operatingMode': mode.name,
        'lastSeen': lastSeen?.toIso8601String()
      };
  factory SolarDevice.fromJson(Map<String, dynamic> j) => SolarDevice(
        deviceId: j['deviceId'] as String? ?? '',
        serialNumber: j['serialNumber'] as String? ?? '',
        deviceName: j['deviceName'] as String? ?? '',
        ownerId: j['ownerId'] as String? ?? '',
        city: j['city'] as String? ?? '',
        latitude: (j['latitude'] as num?)?.toDouble(),
        longitude: (j['longitude'] as num?)?.toDouble(),
        panelCount: (j['panelCount'] as num?)?.toInt() ?? 0,
        panelCapacity: (j['panelCapacity'] as num?)?.toDouble() ?? 0,
        connected: j['connectionStatus'] == 'online' || j['connected'] == true,
        mode: OperatingMode.values.firstWhere(
            (m) => m.name == j['operatingMode'],
            orElse: () => OperatingMode.automatic),
        lastSeen: j['lastSeen'] is String
            ? DateTime.tryParse(j['lastSeen'] as String)
            : null,
      );
}

class Telemetry {
  const Telemetry(
      {required this.deviceId,
      required this.timestamp,
      this.rotationAngle = 0,
      this.tiltAngle = 0,
      this.solarAzimuth = 0,
      this.solarElevation = 0,
      this.currentPowerW = 0,
      this.dailyEnergyKwh = 0,
      this.monthlyEnergyKwh = 0,
      this.batteryVoltage = 0,
      this.batteryPercentage = 0,
      this.windSpeed = 0,
      this.controllerTemperature = 0,
      this.simulated = false});
  final String deviceId;
  final DateTime timestamp;
  final double rotationAngle,
      tiltAngle,
      solarAzimuth,
      solarElevation,
      currentPowerW,
      dailyEnergyKwh,
      monthlyEnergyKwh,
      batteryVoltage,
      batteryPercentage,
      windSpeed,
      controllerTemperature;
  final bool simulated;
  Telemetry copyWith(
          {double? rotationAngle,
          double? tiltAngle,
          double? currentPowerW,
          DateTime? timestamp}) =>
      Telemetry(
          deviceId: deviceId,
          timestamp: timestamp ?? this.timestamp,
          rotationAngle: rotationAngle ?? this.rotationAngle,
          tiltAngle: tiltAngle ?? this.tiltAngle,
          solarAzimuth: solarAzimuth,
          solarElevation: solarElevation,
          currentPowerW: currentPowerW ?? this.currentPowerW,
          dailyEnergyKwh: dailyEnergyKwh,
          monthlyEnergyKwh: monthlyEnergyKwh,
          batteryVoltage: batteryVoltage,
          batteryPercentage: batteryPercentage,
          windSpeed: windSpeed,
          controllerTemperature: controllerTemperature,
          simulated: simulated);
  Map<String, dynamic> toJson() => {
        'deviceId': deviceId,
        'timestamp': timestamp.toIso8601String(),
        'rotationAngle': rotationAngle,
        'tiltAngle': tiltAngle,
        'solarAngle': solarAzimuth,
        'solarElevation': solarElevation,
        'currentPower': currentPowerW,
        'dailyEnergy': dailyEnergyKwh,
        'monthlyEnergy': monthlyEnergyKwh,
        'batteryVoltage': batteryVoltage,
        'batteryPercentage': batteryPercentage,
        'windSpeed': windSpeed,
        'controllerTemperature': controllerTemperature
      };
}

enum CommandType {
  autoStart,
  autoStop,
  moveRight,
  moveLeft,
  raise,
  lower,
  windProtection,
  cleaning,
  night
}

extension CommandTypeX on CommandType {
  String get label => switch (this) {
        CommandType.autoStart => 'تشغيل التتبع التلقائي',
        CommandType.autoStop => 'إيقاف التتبع التلقائي',
        CommandType.moveRight => 'تحريك يميناً',
        CommandType.moveLeft => 'تحريك شمالاً',
        CommandType.raise => 'رفع الألواح',
        CommandType.lower => 'خفض الألواح',
        CommandType.windProtection => 'حماية الرياح',
        CommandType.cleaning => 'وضع التنظيف',
        CommandType.night => 'الوضع الليلي',
      };
  bool get sensitive =>
      this == CommandType.windProtection ||
      this == CommandType.cleaning ||
      this == CommandType.autoStop;
}

class DeviceCommand {
  const DeviceCommand(
      {required this.commandId,
      required this.deviceId,
      required this.userId,
      required this.type,
      required this.status,
      required this.createdAt,
      this.executedAt,
      this.simulated = false});
  final String commandId, deviceId, userId, status;
  final CommandType type;
  final DateTime createdAt;
  final DateTime? executedAt;
  final bool simulated;
  Map<String, dynamic> toJson() => {
        'commandId': commandId,
        'deviceId': deviceId,
        'userId': userId,
        'commandType': type.name,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
        'executedAt': executedAt?.toIso8601String(),
        'simulated': simulated
      };
}

class SolarAlert {
  const SolarAlert(
      {required this.alertId,
      required this.deviceId,
      required this.type,
      required this.severity,
      required this.description,
      required this.createdAt,
      this.status = 'active'});
  final String alertId, deviceId, type, severity, description, status;
  final DateTime createdAt;
}
