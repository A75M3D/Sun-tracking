import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import 'core/app_state.dart';
import 'core/theme/app_theme.dart';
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
  await NotificationService().init();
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
                        body: const AlertsScreen())))),
        IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('الإعدادات')),
                        body: const SettingsScreen())))),
        IconButton(
            icon: const Icon(Icons.person),
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => Scaffold(
                        appBar: AppBar(title: const Text('الملف الشخصي')),
                        body: const ProfileScreen())))),
      ]),
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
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
