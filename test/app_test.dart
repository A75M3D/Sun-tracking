import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sun_tracking_mobile/core/app_state.dart';
import 'package:sun_tracking_mobile/core/widgets/widgets.dart';
import 'package:sun_tracking_mobile/data/models/models.dart';
import 'package:sun_tracking_mobile/main.dart';
import 'package:sun_tracking_mobile/services/services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('models', () {
    test('device capacity and json roundtrip', () {
      const d = SolarDevice(
          deviceId: '1',
          serialNumber: 'S1',
          deviceName: 'منظومة',
          ownerId: 'u1',
          panelCount: 12,
          panelCapacity: 550,
          connected: true);
      expect(d.totalCapacityKw, closeTo(6.6, 0.001));
      final back = SolarDevice.fromJson(d.toJson());
      expect(back.serialNumber, 'S1');
      expect(back.connected, isTrue);
    });
    test('roles permissions', () {
      expect(UserRole.customer.canManageDevices, isFalse);
      expect(UserRole.technician.canManageDevices, isTrue);
      expect(UserRole.admin.isAdmin, isTrue);
    });
  });

  group('simulation', () {
    test('telemetry is labelled simulated and within limits', () {
      final t = TelemetryService().simulate('demo', DateTime(2026, 12, 26, 12));
      expect(t.simulated, isTrue);
      expect(t.tiltAngle, inInclusiveRange(0, 60));
      expect(t.rotationAngle, inInclusiveRange(0, 360));
      expect(t.currentPowerW, greaterThan(0));
    });
    test('command service never sends real commands locally', () async {
      const d = SolarDevice(
          deviceId: '1', serialNumber: 'S', deviceName: 'x', ownerId: 'u');
      // Real commands go through Firestore pending documents instead.
      final status = await CommandService(DeviceConnectionService())
          .execute(d, CommandType.moveRight, simulation: false);
      expect(status, 'failed');
    });
  });

  group('cloud device loop (ESP32 via Firestore)', () {
    test('telemetry parses the exact ESP32 document shape', () {
      final t = Telemetry.fromJson({
        'deviceId': 'panel-prototype-001',
        'timestamp': '2026-12-27T08:00:00Z',
        'rotationAngle': 100,
        'tiltAngle': 75.5,
        'solarAngle': 0,
        'solarElevation': 0,
        'currentPower': 0,
        'dailyEnergy': 0,
        'monthlyEnergy': 0,
        'batteryVoltage': 5.42,
        'batteryPercentage': 0,
        'windSpeed': 0,
        'controllerTemperature': 0,
        'simulated': false,
      });
      expect(t.simulated, isFalse);
      expect(t.rotationAngle, 100);
      expect(t.tiltAngle, 75.5);
      expect(t.batteryVoltage, 5.42);
      expect(t.timestamp.isUtc, isTrue);
    });

    test('pending command json matches what the firmware polls', () {
      final cmd = DeviceCommand(
        commandId: 'cmd-1',
        deviceId: 'panel-prototype-001',
        userId: 'u1',
        type: CommandType.moveRight,
        status: 'pending',
        createdAt: DateTime.utc(2026, 12, 27, 8),
      );
      final j = cmd.toJson();
      expect(j['deviceId'], 'panel-prototype-001');
      expect(j['commandType'], 'moveRight');
      expect(j['status'], 'pending');
      expect(j['createdAt'], '2026-12-27T08:00:00.000Z');
      expect(j['simulated'], isFalse);
      final ack = DeviceCommand.fromJson({
        ...j,
        'status': 'executed',
        'executedAt': '2026-12-27T08:00:05Z',
        'resultAzimuth': 100,
        'resultTilt': 75,
        'ackNote': 'moved within safe limits',
      });
      expect(ack.status, 'executed');
      expect(ack.resultAzimuth, 100);
      expect(ack.resultTilt, 75);
    });

    test('real command writes pending without local/MQTT link, ack updates',
        () async {
      SharedPreferences.setMockInitialValues({});
      final fake = _FakeFirestore();
      final state = AppState(firestoreService: fake, cloudOverride: true);
      state.user = const AppUser(
          uid: 'u1',
          fullName: 'أحمد',
          email: 'a@test.com',
          emailVerified: true);
      state.devices = [
        const SolarDevice(
            deviceId: 'panel-prototype-001',
            serialNumber: 'ST-001',
            deviceName: 'نموذج',
            ownerId: 'u1',
            panelCount: 1,
            panelCapacity: 2)
      ];
      state.selectedDeviceId = 'panel-prototype-001';
      state.demoMode = false;
      state.selectDevice('panel-prototype-001');

      final status = await state.runCommand(CommandType.autoStart);
      expect(status, 'pending');
      expect(fake.savedCommands, hasLength(1));
      expect(fake.savedCommands.single.status, 'pending');
      expect(fake.savedCommands.single.simulated, isFalse);
      // Interlock: a second command while one is pending is refused.
      expect(await state.runCommand(CommandType.moveRight), 'duplicate');
      expect(fake.savedCommands, hasLength(1));

      // ESP32 acknowledgement arrives on the command stream.
      final cmd = fake.savedCommands.single;
      fake.commandController.add(cmd.copyWith(
          status: 'executed',
          executedAt: DateTime.now().toUtc(),
          resultAzimuth: 90,
          resultTilt: 75));
      await Future<void>.delayed(Duration.zero);
      expect(state.commandLog.single.status, 'executed');
      expect(state.commandLog.single.resultAzimuth, 90);
      expect(state.selected!.mode, OperatingMode.automatic);
      state.dispose();
    });

    test('demo command never writes to Firestore', () async {
      SharedPreferences.setMockInitialValues({});
      final fake = _FakeFirestore();
      final state = AppState(firestoreService: fake, cloudOverride: true);
      await state.enterDemo();
      final status = await state.runCommand(CommandType.moveRight);
      expect(status, 'simulated');
      expect(fake.savedCommands, isEmpty);
      expect(state.commandLog.single.simulated, isTrue);
      state.dispose();
    });

    test('live telemetry stream replaces simulation only outside demo',
        () async {
      SharedPreferences.setMockInitialValues({});
      final fake = _FakeFirestore();
      final state = AppState(firestoreService: fake, cloudOverride: true);
      state.user = const AppUser(
          uid: 'u1',
          fullName: 'أحمد',
          email: 'a@test.com',
          emailVerified: true);
      state.devices = [
        SolarDevice(
            deviceId: 'panel-prototype-001',
            serialNumber: 'ST-001',
            deviceName: 'نموذج',
            ownerId: 'u1',
            panelCount: 1,
            panelCapacity: 2,
            connected: true,
            lastSeen: DateTime.now())
      ];
      state.selectedDeviceId = 'panel-prototype-001';
      state.demoMode = false;
      state.selectDevice('panel-prototype-001');
      expect(state.telemetry, isNull);
      expect(state.selectedDeviceOnline, isTrue);

      fake.telemetryController.add(Telemetry(
        deviceId: 'panel-prototype-001',
        timestamp: DateTime.now().toUtc(),
        rotationAngle: 100,
        tiltAngle: 75,
        batteryVoltage: 5.4,
        simulated: false,
      ));
      await Future<void>.delayed(Duration.zero);
      expect(state.hasLiveTelemetry, isTrue);
      expect(state.telemetry!.rotationAngle, 100);
      expect(state.lastLiveUpdate, isNotNull);
      state.dispose();
    });
  });

  group('local auth & storage', () {
    test('email verification is mandatory before sign-in', () async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      // Registration never creates a session: verification comes first.
      expect(await state.register('أحمد', 'a@test.com', '0912', 'secret123'),
          AppState.verifySentinel);
      expect(state.user, isNull);
      expect(state.pendingVerificationEmail, 'a@test.com');
      // Wrong password is rejected; correct password is still blocked
      // until the email is verified (local mode cannot verify).
      expect(await state.signIn('a@test.com', 'wrong-pass'), isNotNull);
      expect(await state.signIn('a@test.com', 'secret123'),
          AppState.verifySentinel);
      expect(state.user, isNull);
      // Resend/reset explain the Firebase requirement instead of faking.
      expect(await state.resendVerification(), contains('Firebase'));
      expect(await state.resetPassword('a@test.com'), contains('Firebase'));
      state.dispose();
    });

    test('demo session never grants admin', () async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      await state.load();
      await state.enterDemo();
      expect(state.demoSession, isTrue);
      expect(state.isAdmin, isFalse);
      await state.loadAdmin();
      expect(state.adminUsers, isEmpty);
      expect(state.adminLoaded, isFalse);
      state.dispose();
    });

    test('non-admin cannot use admin actions', () async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      await state.load();
      state.user = const AppUser(
          uid: 'u2',
          fullName: 'عميل',
          email: 'c@test.com',
          emailVerified: true);
      expect(state.isAdmin, isFalse);
      expect(await state.adminUpdateUser(state.user!, isActive: false),
          'غير مصرح');
      state.dispose();
    });
  });

  testWidgets('arabic RTL splash renders', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: state, child: const SunTrackingApp()));
    expect(find.text('Sun-Tracking-ST'), findsOneWidget);
    expect(find.text('ATTILA'), findsNothing);
    expect(find.text('Sun Tracking System'), findsNothing);
    expect(Directionality.of(tester.element(find.text('Sun-Tracking-ST'))),
        TextDirection.rtl);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });

  testWidgets('solar panel visual renders', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: SolarPanelVisual(rotation: 145, tilt: 32, elevation: 50))));
    expect(find.byType(SolarPanelVisual), findsOneWidget);
  });
}

class _FakeFirestore extends FirestoreService {
  final List<DeviceCommand> savedCommands = [];
  final telemetryController = StreamController<Telemetry?>.broadcast();
  final deviceController = StreamController<SolarDevice?>.broadcast();
  final commandController = StreamController<DeviceCommand?>.broadcast();

  @override
  Future<void> saveCommand(DeviceCommand c) async => savedCommands.add(c);

  @override
  Stream<Telemetry?> latestLiveTelemetry(String deviceId) =>
      telemetryController.stream;

  @override
  Stream<SolarDevice?> deviceStream(String deviceId) => deviceController.stream;

  @override
  Stream<DeviceCommand?> commandStream(String commandId) =>
      commandController.stream;
}
