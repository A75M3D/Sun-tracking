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
    test('command without real link stays simulated', () async {
      const d = SolarDevice(
          deviceId: '1', serialNumber: 'S', deviceName: 'x', ownerId: 'u');
      final status = await CommandService(DeviceConnectionService())
          .execute(d, CommandType.moveRight, simulation: false);
      expect(status, 'simulated');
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

    test('demo session is labelled simulation with admin preview', () async {
      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      await state.load();
      await state.enterDemo();
      expect(state.demoSession, isTrue);
      expect(state.isAdmin, isTrue);
      expect(state.adminSimulated, isTrue);
      await state.loadAdmin();
      expect(state.adminUsers, isNotEmpty);
      expect(state.adminActivity.first.simulated, isTrue);
      // Admin edits work inside simulation and are logged.
      final target = state.adminUsers[2];
      expect(await state.adminUpdateUser(target, role: UserRole.technician),
          isNull);
      expect(state.adminUsers[2].role, UserRole.technician);
      expect(state.adminActivity.first.action, contains('دور'));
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
    expect(find.text('ATTILA-Sun Tracking System'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('ATTILA-Sun Tracking System'))),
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
