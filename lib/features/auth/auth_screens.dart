import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/widgets/responsive.dart';
import '../../core/widgets/widgets.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1400), () {
      if (mounted) widget.onDone();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF10243A), Color(0xFF1B3A5C)])),
          child: Center(
              child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
            const BrandLogo(size: 104),
            const SizedBox(height: 22),
            const Text('عين الشمس',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.bold)),
            const Text('SUN TRACKING SYSTEM',
                style: TextStyle(color: Color(0xFFF59E0B), letterSpacing: 3)),
            const SizedBox(height: 10),
            const Text('حركة ذكية.. وطاقة مستمرة',
                style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 30),
            const CircularProgressIndicator(color: Color(0xFFF59E0B)),
            const SizedBox(height: 16),
            const Text('ATTILA – Engineering Industries & Smart Technologies',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54, fontSize: 11)),
          ]))),
        ),
      );
}

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final pages = [
      (
        Icons.solar_power,
        'تتبع شمسي ذكي',
        'منظومتك تتبع الشمس تلقائياً لتعظيم إنتاج الطاقة طوال اليوم.'
      ),
      (
        Icons.monitor_heart,
        'مراقبة لحظية',
        'القدرة والبطارية والرياح وزوايا الألواح في لوحة واحدة واضحة.'
      ),
      (
        Icons.shield,
        'حماية وتحكم آمن',
        'أوضاع حماية الرياح والتنظيف والليل، مع سجل أوامر وتنبيهات فورية.'
      ),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ResponsivePage(maxWidth: 640, child: PageView.builder(
              itemCount: pages.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      BrandLogo(size: i == 0 ? 96 : 72),
                      const SizedBox(height: 28),
                      Icon(pages[i].$1,
                          size: 54, color: const Color(0xFFF59E0B)),
                      const SizedBox(height: 18),
                      Text(pages[i].$2,
                          style: const TextStyle(
                              fontSize: 26, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      Text(pages[i].$3,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16, height: 1.6)),
                    ]),
              ),
            )),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: ResponsivePage(
                maxWidth: 480,
                child: FilledButton(
              onPressed: () => context.read<AppState>().completeOnboarding(),
              child: const Text('ابدأ الآن'),
            )),
          ),
        ]),
      ),
    );
  }
}

class _AuthShell extends StatelessWidget {
  const _AuthShell({required this.title, required this.child});
  final String title;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: Responsive.pagePadding(context),
            child: ResponsivePage(
                maxWidth: 480,
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 24),
                  const Center(child: BrandLogo()),
                  const SizedBox(height: 18),
                  const Text('عين الشمس',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
                  Text(title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant)),
                  if (!context.watch<AppState>().cloudReady) ...[
                    const SizedBox(height: 14),
                    const Card(
                        color: Color(0xFFFFF7E6),
                // explicit dark text: readable in dark mode too
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: Text(
                              'وضع محلي: Firebase غير مربوط بعد (لا يوجد google-services.json). الحسابات تُحفظ على الجهاز فقط حتى الربط.',
                              style: TextStyle(fontSize: 12)),
                        )),
                  ],
                  const SizedBox(height: 24),
                  child,
                ])),
          ),
        ),
      );
}

String? _emailValidator(String? v) =>
    (v == null || !v.contains('@')) ? 'أدخل بريداً إلكترونياً صحيحاً' : null;
String? _passwordValidator(String? v) =>
    (v == null || v.length < 6) ? 'كلمة المرور 6 أحرف على الأقل' : null;

class LoginScreen extends StatefulWidget {
  const LoginScreen(
      {super.key, required this.onRegister, required this.onForgot});
  final VoidCallback onRegister, onForgot;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(), _password = TextEditingController();
  bool _busy = false, _obscure = true;
  @override
  Widget build(BuildContext context) => _AuthShell(
        title: 'حركة ذكية.. وطاقة مستمرة',
        child: Form(
            key: _form,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                      controller: _email,
                      validator: _emailValidator,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                          labelText: 'البريد الإلكتروني',
                          prefixIcon: Icon(Icons.email))),
                  const SizedBox(height: 14),
                  TextFormField(
                      controller: _password,
                      validator: _passwordValidator,
                      obscureText: _obscure,
                      decoration: InputDecoration(
                          labelText: 'كلمة المرور',
                          prefixIcon: const Icon(Icons.lock),
                          suffixIcon: IconButton(
                              icon: Icon(_obscure
                                  ? Icons.visibility
                                  : Icons.visibility_off),
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure)))),
                  Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                          onPressed: widget.onForgot,
                          child: const Text('نسيت كلمة المرور؟'))),
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : () async {
                            if (!_form.currentState!.validate()) return;
                            setState(() => _busy = true);
                            final error = await context
                                .read<AppState>()
                                .signIn(_email.text.trim(), _password.text);
                            if (!context.mounted) return;
                            setState(() => _busy = false);
                            if (error != null) {
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(SnackBar(content: Text(error)));
                            }
                          },
                    child: Text(_busy ? 'جارٍ الدخول…' : 'تسجيل الدخول'),
                  ),
                  TextButton(
                      onPressed: widget.onRegister,
                      child: const Text('ليس لديك حساب؟ أنشئ حساباً')),
                ])),
      );
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.onLogin});
  final VoidCallback onLogin;
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(),
      _email = TextEditingController(),
      _phone = TextEditingController(),
      _password = TextEditingController();
  bool _busy = false;
  @override
  Widget build(BuildContext context) => _AuthShell(
        title: 'إنشاء حساب جديد',
        child: Form(
            key: _form,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                      controller: _name,
                      validator: (v) => (v == null || v.trim().length < 3)
                          ? 'أدخل الاسم الكامل'
                          : null,
                      decoration: const InputDecoration(
                          labelText: 'الاسم الكامل',
                          prefixIcon: Icon(Icons.person))),
                  const SizedBox(height: 14),
                  TextFormField(
                      controller: _email,
                      validator: _emailValidator,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                          labelText: 'البريد الإلكتروني',
                          prefixIcon: Icon(Icons.email))),
                  const SizedBox(height: 14),
                  TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                          labelText: 'رقم الهاتف',
                          prefixIcon: Icon(Icons.phone))),
                  const SizedBox(height: 14),
                  TextFormField(
                      controller: _password,
                      validator: _passwordValidator,
                      obscureText: true,
                      decoration: const InputDecoration(
                          labelText: 'كلمة المرور',
                          prefixIcon: Icon(Icons.lock))),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : () async {
                            if (!_form.currentState!.validate()) return;
                            setState(() => _busy = true);
                            final error = await context
                                .read<AppState>()
                                .register(_name.text.trim(), _email.text.trim(),
                                    _phone.text.trim(), _password.text);
                            if (!context.mounted) return;
                            setState(() => _busy = false);
                            if (error != null)
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(SnackBar(content: Text(error)));
                          },
                    child: Text(_busy ? 'جارٍ الإنشاء…' : 'إنشاء الحساب'),
                  ),
                  TextButton(
                      onPressed: widget.onLogin,
                      child: const Text('لديك حساب؟ سجل الدخول')),
                ])),
      );
}

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, required this.onBack});
  final VoidCallback onBack;
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _email = TextEditingController();
  @override
  Widget build(BuildContext context) => _AuthShell(
        title: 'استعادة كلمة المرور',
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextFormField(
              controller: _email,
              validator: _emailValidator,
              decoration: const InputDecoration(
                  labelText: 'البريد الإلكتروني',
                  prefixIcon: Icon(Icons.email))),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () async {
              final error = await context
                  .read<AppState>()
                  .resetPassword(_email.text.trim());
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(error ?? 'تم إرسال رابط الاستعادة إلى بريدك')));
            },
            child: const Text('إرسال رابط الاستعادة'),
          ),
          TextButton(
              onPressed: widget.onBack,
              child: const Text('عودة لتسجيل الدخول')),
        ]),
      );
}
