import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sun_tracking_mobile/core/app_state.dart';
import 'package:sun_tracking_mobile/data/models/models.dart';
import 'package:sun_tracking_mobile/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppState> seededState() async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.load();
    state.onboarded = true;
    state.user = const AppUser(
        uid: 'u1', fullName: 'باشمهندس أحمد', email: 'a@test.com');
    return state;
  }

  for (final (name, size) in [
    ('phone', const Size(360, 800)),
    ('small phone', const Size(320, 640)),
    ('tablet', const Size(768, 1024)),
    ('desktop', const Size(1440, 900)),
    ('wide desktop', const Size(1920, 1080)),
  ]) {
    testWidgets('main shell responsive on $name $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final state = await seededState();
      await tester.pumpWidget(ChangeNotifierProvider.value(
          value: state, child: const MaterialApp(home: MainShell())));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull,
          reason: 'layout overflow/exception on $name');
      if (size.width < 600) {
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.byType(NavigationRail), findsNothing);
      } else {
        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
      }
      // Scroll dashboard to bottom to surface grid overflows.
      await tester.drag(find.byType(ListView).first, const Offset(0, -1200));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull,
          reason: 'dashboard scroll overflow on $name');
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    });
  }
}
