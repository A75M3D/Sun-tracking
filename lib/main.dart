import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import 'core/app_state.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/responsive.dart';
import 'core/widgets/widgets.dart';
import 'features/auth/auth_screens.dart';
import 'features/control/control_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/devices/devices_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/statistics/statistics_screen.dart';
import 'services/services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await FirebaseBootstrap.init();
  try {
    await NotificationService().init();
  } catch (_) {
    // Notifications are optional; never block startup.
  }
  final state = AppState();
  await state.load();
  runApp(ChangeNotifierProvider.value(
      value: state, child: const SunTrackingApp()));
}

class SunTrackingApp extends StatelessWidget {
  const SunTrackingApp({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return MaterialApp(
      title: 'عين الشمس – SUN TRACKING SYSTEM',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: state.themeMode,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        // Keep text readable without breaking layouts at extreme
        // system font scales on any device.
        final scaler = MediaQuery.textScalerOf(context)
            .clamp(minScaleFactor: 0.85, maxScaleFactor: 1.3);
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: scaler),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const RootScreen(),
    );
  }
}

class RootScreen extends StatefulWidget {
  const RootScreen({super.key});
  @override
  State<RootScreen> createState() => _RootScreenState();
}

class _RootScreenState extends State<RootScreen> {
  bool _splashDone = false;
  String _authPage = 'login';
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!_splashDone)
      return SplashScreen(onDone: () => setState(() => _splashDone = true));
    if (!state.onboarded) return const OnboardingScreen();
    if (state.user == null) {
      return switch (_authPage) {
        'register' =>
          RegisterScreen(onLogin: () => setState(() => _authPage = 'login')),
        'forgot' => ForgotPasswordScreen(
            onBack: () => setState(() => _authPage = 'login')),
        _ => LoginScreen(
            onRegister: () => setState(() => _authPage = 'register'),
            onForgot: () => setState(() => _authPage = 'forgot')),
      };
    }
    return const MainShell();
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  static const _titles = [
    'لوحة التحكم',
    'الأجهزة',
    'المراقبة الحية',
    'لوحة التحكم بالأوامر',
    'الإحصائيات'
  ];
  @override
  Widget build(BuildContext context) {
    final pages = [
      const DashboardScreen(),
      const DevicesScreen(),
      const LiveMonitoringScreen(),
      const ControlScreen(),
      const StatisticsScreen(),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_index]), actions: [
        IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('التنبيهات')),
                        body: const ResponsivePage(child: AlertsScreen()))))),
        IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('الإعدادات')),
                        body: const ResponsivePage(child: SettingsScreen()))))),
        IconButton(
            icon: const Icon(Icons.person),
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('الملف الشخصي')),
                        body: const ResponsivePage(child: ProfileScreen()))))),
      ]),
      body: Responsive.isPhone(context)
          ? ResponsivePage(
              child: IndexedStack(index: _index, children: pages))
          : Row(children: [
              NavigationRail(
                selectedIndex: _index,
                onDestinationSelected: (i) => setState(() => _index = i),
                extended: Responsive.isDesktop(context),
                labelType: Responsive.isDesktop(context)
                    ? NavigationRailLabelType.none
                    : NavigationRailLabelType.all,
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Responsive.isDesktop(context)
                      ? const Row(mainAxisSize: MainAxisSize.min, children: [
                          BrandLogo(size: 42),
                          SizedBox(width: 10),
                          Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('عين الشمس',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 17)),
                                Text('ATTILA',
                                    style: TextStyle(
                                        fontSize: 11,
                                        letterSpacing: 2,
                                        color: Color(0xFFD97706),
                                        fontWeight: FontWeight.bold)),
                              ]),
                        ])
                      : const BrandLogo(size: 42),
                ),
                destinations: const [
                  NavigationRailDestination(
                      icon: Icon(Icons.dashboard), label: Text('الرئيسية')),
                  NavigationRailDestination(
                      icon: Icon(Icons.solar_power), label: Text('الأجهزة')),
                  NavigationRailDestination(
                      icon: Icon(Icons.monitor_heart),
                      label: Text('المراقبة')),
                  NavigationRailDestination(
                      icon: Icon(Icons.precision_manufacturing),
                      label: Text('التحكم')),
                  NavigationRailDestination(
                      icon: Icon(Icons.bar_chart), label: Text('الإحصائيات')),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(
                  child: ResponsivePage(
                      child: IndexedStack(index: _index, children: pages))),
            ]),
      bottomNavigationBar: !Responsive.isPhone(context)
          ? null
          : NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'الرئيسية'),
          NavigationDestination(
              icon: Icon(Icons.solar_power), label: 'الأجهزة'),
          NavigationDestination(
              icon: Icon(Icons.monitor_heart), label: 'المراقبة'),
          NavigationDestination(
              icon: Icon(Icons.precision_manufacturing), label: 'التحكم'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart), label: 'الإحصائيات'),
        ],
      ),
    );
  }
}
