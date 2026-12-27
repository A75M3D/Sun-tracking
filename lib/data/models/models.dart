import '../../core/l10n.dart';

enum UserRole { customer, technician, admin }

extension UserRoleX on UserRole {
  String get label => switch (this) {
        UserRole.customer => 'عميل'.tr,
        UserRole.technician => 'فني'.tr,
        UserRole.admin => 'مدير'.tr,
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
      this.isActive = true,
      this.emailVerified = false});
  final String uid, fullName, email, phone;
  final UserRole role;
  final bool isActive;

  /// True only after Firebase Auth confirms the verification link.
  final bool emailVerified;
  AppUser copyWith(
          {String? fullName,
          String? phone,
          UserRole? role,
          bool? isActive,
          bool? emailVerified}) =>
      AppUser(
          uid: uid,
          fullName: fullName ?? this.fullName,
          email: email,
          phone: phone ?? this.phone,
          role: role ?? this.role,
          isActive: isActive ?? this.isActive,
          emailVerified: emailVerified ?? this.emailVerified);
  Map<String, dynamic> toJson() => {
        'uid': uid,
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'role': role.name,
        'isActive': isActive,
        'emailVerified': emailVerified
      };
  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        uid: j['uid'] as String? ?? '',
        fullName: j['fullName'] as String? ?? '',
        email: j['email'] as String? ?? '',
        phone: j['phone'] as String? ?? '',
        role: UserRole.values.firstWhere((r) => r.name == j['role'],
            orElse: () => UserRole.customer),
        isActive: j['isActive'] as bool? ?? true,
        emailVerified: j['emailVerified'] as bool? ?? false,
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
        OperatingMode.automatic => 'تتبع تلقائي'.tr,
        OperatingMode.manual => 'تحكم يدوي'.tr,
        OperatingMode.windProtection => 'حماية الرياح'.tr,
        OperatingMode.cleaning => 'وضع التنظيف'.tr,
        OperatingMode.night => 'الوضع الليلي'.tr,
        OperatingMode.stopped => 'متوقف'.tr,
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
        lastSeen: _parseDate(j['lastSeen']),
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
        'timestamp': timestamp.toUtc().toIso8601String(),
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
        'controllerTemperature': controllerTemperature,
        'simulated': simulated,
      };

  /// Parses the exact document written by the ESP32 firmware
  /// (`deviceTelemetry`): ISO-8601 UTC string timestamp, numeric fields
  /// (int or double), and `simulated: false` for real readings.
  factory Telemetry.fromJson(Map<String, dynamic> j) => Telemetry(
        deviceId: j['deviceId'] as String? ?? '',
        timestamp: _parseDate(j['timestamp']) ?? DateTime.now(),
        rotationAngle: (j['rotationAngle'] as num?)?.toDouble() ?? 0,
        tiltAngle: (j['tiltAngle'] as num?)?.toDouble() ?? 0,
        solarAzimuth: (j['solarAngle'] as num?)?.toDouble() ?? 0,
        solarElevation: (j['solarElevation'] as num?)?.toDouble() ?? 0,
        currentPowerW: (j['currentPower'] as num?)?.toDouble() ?? 0,
        dailyEnergyKwh: (j['dailyEnergy'] as num?)?.toDouble() ?? 0,
        monthlyEnergyKwh: (j['monthlyEnergy'] as num?)?.toDouble() ?? 0,
        batteryVoltage: (j['batteryVoltage'] as num?)?.toDouble() ?? 0,
        batteryPercentage: (j['batteryPercentage'] as num?)?.toDouble() ?? 0,
        windSpeed: (j['windSpeed'] as num?)?.toDouble() ?? 0,
        controllerTemperature:
            (j['controllerTemperature'] as num?)?.toDouble() ?? 0,
        simulated: j['simulated'] as bool? ?? false,
      );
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
        CommandType.autoStart => 'تشغيل التتبع التلقائي'.tr,
        CommandType.autoStop => 'إيقاف التتبع التلقائي'.tr,
        CommandType.moveRight => 'تحريك يميناً'.tr,
        CommandType.moveLeft => 'تحريك شمالاً'.tr,
        CommandType.raise => 'رفع الألواح'.tr,
        CommandType.lower => 'خفض الألواح'.tr,
        CommandType.windProtection => 'حماية الرياح'.tr,
        CommandType.cleaning => 'وضع التنظيف'.tr,
        CommandType.night => 'الوضع الليلي'.tr,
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
      this.simulated = false,
      this.resultAzimuth,
      this.resultTilt,
      this.ackNote});
  final String commandId, deviceId, userId, status;
  final CommandType type;
  final DateTime createdAt;
  final DateTime? executedAt;
  final bool simulated;

  /// Acknowledgement written back by the ESP32 firmware after execution.
  final int? resultAzimuth;
  final int? resultTilt;
  final String? ackNote;

  bool get isPending => status == 'pending';

  DeviceCommand copyWith(
          {String? status,
          DateTime? executedAt,
          int? resultAzimuth,
          int? resultTilt,
          String? ackNote}) =>
      DeviceCommand(
        commandId: commandId,
        deviceId: deviceId,
        userId: userId,
        type: type,
        status: status ?? this.status,
        createdAt: createdAt,
        executedAt: executedAt ?? this.executedAt,
        simulated: simulated,
        resultAzimuth: resultAzimuth ?? this.resultAzimuth,
        resultTilt: resultTilt ?? this.resultTilt,
        ackNote: ackNote ?? this.ackNote,
      );

  /// The pending-command document the ESP32 polls from `deviceCommands`:
  /// it matches on `deviceId`, executes `commandType`, requires
  /// `status == 'pending'`, and parses `createdAt` as ISO-8601 UTC
  /// (commands older than its safety window are marked `expired`).
  Map<String, dynamic> toJson() => {
        'commandId': commandId,
        'deviceId': deviceId,
        'userId': userId,
        'commandType': type.name,
        'status': status,
        'createdAt': createdAt.toUtc().toIso8601String(),
        if (executedAt != null)
          'executedAt': executedAt!.toUtc().toIso8601String(),
        'simulated': simulated,
        if (resultAzimuth != null) 'resultAzimuth': resultAzimuth,
        if (resultTilt != null) 'resultTilt': resultTilt,
        if (ackNote != null) 'ackNote': ackNote,
      };
  factory DeviceCommand.fromJson(Map<String, dynamic> j) => DeviceCommand(
        commandId: j['commandId'] as String? ?? '',
        deviceId: j['deviceId'] as String? ?? '',
        userId: j['userId'] as String? ?? '',
        type: CommandType.values.firstWhere((t) => t.name == j['commandType'],
            orElse: () => CommandType.autoStart),
        status: j['status'] as String? ?? 'pending',
        createdAt: _parseDate(j['createdAt']) ?? DateTime.now(),
        executedAt: _parseDate(j['executedAt']),
        simulated: j['simulated'] as bool? ?? false,
        resultAzimuth: (j['resultAzimuth'] as num?)?.toInt(),
        resultTilt: (j['resultTilt'] as num?)?.toInt(),
        ackNote: j['ackNote'] as String?,
      );
}

DateTime? _parseDate(Object? v) {
  if (v is String) return DateTime.tryParse(v);
  // Firestore Timestamp without importing cloud_firestore into models.
  try {
    final d = (v as dynamic).toDate();
    if (d is DateTime) return d;
  } catch (_) {}
  return null;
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
  Map<String, dynamic> toJson() => {
        'alertId': alertId,
        'deviceId': deviceId,
        'alertType': type,
        'severity': severity,
        'description': description,
        'status': status,
        'createdAt': createdAt.toIso8601String(),
      };
  factory SolarAlert.fromJson(Map<String, dynamic> j) => SolarAlert(
        alertId: j['alertId'] as String? ?? '',
        deviceId: j['deviceId'] as String? ?? '',
        type: j['alertType'] as String? ?? j['type'] as String? ?? 'info',
        severity: j['severity'] as String? ?? 'info',
        description: j['description'] as String? ?? '',
        status: j['status'] as String? ?? 'active',
        createdAt: _parseDate(j['createdAt']) ?? DateTime.now(),
      );
}

/// One entry in the admin activity log (Firestore `activityLog`).
class ActivityEntry {
  const ActivityEntry({
    required this.id,
    required this.actorEmail,
    required this.action,
    required this.details,
    required this.createdAt,
    this.simulated = false,
  });
  final String id, actorEmail, action, details;
  final DateTime createdAt;
  final bool simulated;
  Map<String, dynamic> toJson() => {
        'actorEmail': actorEmail,
        'action': action,
        'details': details,
        'createdAt': createdAt.toIso8601String(),
        'simulated': simulated,
      };
  factory ActivityEntry.fromJson(String id, Map<String, dynamic> j) =>
      ActivityEntry(
        id: id,
        actorEmail: j['actorEmail'] as String? ?? '',
        action: j['action'] as String? ?? '',
        details: j['details'] as String? ?? '',
        createdAt: _parseDate(j['createdAt']) ?? DateTime.now(),
        simulated: j['simulated'] as bool? ?? false,
      );
}
