import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import 'video_background_stub.dart'
    if (dart.library.html) 'video_background_web.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..forward();
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1700), () {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: AppColors.heroGradient),
          child: Stack(children: [
            PositionedDirectional(
              top: -120,
              end: -80,
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    AppColors.primary.withValues(alpha: .28),
                    Colors.transparent,
                  ]),
                ),
              ),
            ),
            Center(
              child: FadeTransition(
                opacity: CurvedAnimation(parent: _anim, curve: Curves.easeOut),
                child: ScaleTransition(
                  scale: Tween(begin: .92, end: 1.0).animate(CurvedAnimation(
                      parent: _anim, curve: Curves.easeOutCubic)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const BrandLogo(size: 112, onDark: true),
                      const SizedBox(height: 26),
                      const Text('عين الشمس',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              height: 1.2)),
                      const SizedBox(height: 6),
                      const Text('SUN TRACKING SYSTEM',
                          style: TextStyle(
                              color: Color(0xFFFBBF24),
                              fontSize: 13,
                              letterSpacing: 4,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      const Text('حركة ذكية.. وطاقة مستمرة',
                          style:
                              TextStyle(color: Colors.white70, fontSize: 16)),
                      const SizedBox(height: 38),
                      SizedBox(
                        width: 180,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: const LinearProgressIndicator(
                            minHeight: 5,
                            backgroundColor: Colors.white24,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                          'ATTILA – Engineering Industries & Smart Technologies',
                          textAlign: TextAlign.center,
                          style:
                              TextStyle(color: Colors.white54, fontSize: 11)),
                    ]),
                  ),
                ),
              ),
            ),
          ]),
        ),
      );
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;
  static const _pages = [
    (
      Icons.wb_sunny_outlined,
      'تتبع شمسي ذكي',
      'منظومتك تتبع الشمس تلقائياً من الشروق للغروب، لتعظيم إنتاج الطاقة طوال اليوم.'
    ),
    (
      Icons.monitor_heart_outlined,
      'مراقبة لحظية',
      'القدرة والبطارية والرياح وزوايا الألواح، كلها في لوحة واحدة واضحة.'
    ),
    (
      Icons.shield_outlined,
      'حماية وتحكم آمن',
      'أوضاع حماية الرياح والتنظيف والليل، مع سجل أوامر وتنبيهات فورية.'
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish() => context.read<AppState>().completeOnboarding();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= 900;
    final last = _page == _pages.length - 1;
    return Scaffold(
      backgroundColor: AppColors.navyDeep,
      body: Stack(fit: StackFit.expand, children: [
        const VideoBackground(),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x730B1A2C),
                Color(0x1A0B1A2C),
                Color(0xD90B1A2C),
                Color(0xF50B1A2C),
              ],
              stops: [0, .32, .7, 1],
            ),
          ),
        ),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: wide ? 56 : 24, vertical: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      const BrandWordmark(onDark: true),
                      const Spacer(),
                      TextButton(
                        onPressed: _finish,
                        style:
                            TextButton.styleFrom(foregroundColor: Colors.white),
                        child: const Text('تخطي'),
                      ),
                    ]),
                    const Spacer(),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: wide ? 640 : 560),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                gradient: AppColors.orangeGradient,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text('حركة ذكية.. وطاقة مستمرة',
                                  style: TextStyle(
                                      color: AppColors.navy,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13)),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              height: wide ? 235 : 228,
                              child: PageView.builder(
                                controller: _controller,
                                itemCount: _pages.length,
                                onPageChanged: (i) => setState(() => _page = i),
                                itemBuilder: (_, i) => Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color:
                                            Colors.white.withValues(alpha: .14),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: .25)),
                                      ),
                                      child: Icon(_pages[i].$1,
                                          color: const Color(0xFFFBBF24),
                                          size: 28),
                                    ),
                                    const SizedBox(height: 16),
                                    Text(_pages[i].$2,
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontSize: wide ? 52 : 38,
                                            height: 1.15,
                                            fontWeight: FontWeight.w800)),
                                    const SizedBox(height: 12),
                                    Text(_pages[i].$3,
                                        style: const TextStyle(
                                            color: Color(0xE6FFFFFF),
                                            fontSize: 16.5,
                                            height: 1.7)),
                                  ],
                                ),
                              ),
                            ),
                            Row(children: [
                              for (var i = 0; i < _pages.length; i++)
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  margin:
                                      const EdgeInsetsDirectional.only(end: 8),
                                  width: _page == i ? 36 : 10,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: _page == i
                                        ? AppColors.primary
                                        : Colors.white38,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                            ]),
                            const SizedBox(height: 26),
                            SizedBox(
                              width: wide ? 340 : double.infinity,
                              height: 58,
                              child: FilledButton.icon(
                                onPressed: last
                                    ? _finish
                                    : () => _controller.nextPage(
                                        duration:
                                            const Duration(milliseconds: 420),
                                        curve: Curves.easeOutCubic),
                                icon: Icon(last
                                    ? Icons.rocket_launch_outlined
                                    : Icons.arrow_forward),
                                label: Text(last ? 'ابدأ الآن' : 'التالي',
                                    style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800)),
                                style: FilledButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16)),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                                'ATTILA – Engineering Industries & Smart Technologies',
                                style: TextStyle(
                                    color: Colors.white60, fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Split auth layout: brand panel on wide screens, card form everywhere.
class _AuthShell extends StatelessWidget {
  const _AuthShell({
    required this.title,
    required this.subtitle,
    required this.child,
    this.onBack,
  });
  final String title, subtitle;
  final Widget child;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1024;
    final form = SingleChildScrollView(
      padding: EdgeInsets.symmetric(
          horizontal: wide ? 56 : 20, vertical: wide ? 40 : 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!wide) ...[
                const Center(child: BrandLogo(size: 76)),
                const SizedBox(height: 16),
                const Text('عين الشمس',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
                const SizedBox(height: 24),
              ],
              if (onBack != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back, size: 18),
                    label: const Text('رجوع لتسجيل الدخول'),
                  ),
                ),
              Text(title, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 6),
              Text(subtitle,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: context.mutedColor)),
              if (!context.watch<AppState>().cloudReady) ...[
                const SizedBox(height: 18),
                const InfoBanner(
                  title: 'Firebase غير مربوط في هذه النسخة',
                  message:
                      'تأكيد البريد واستعادة كلمة المرور يعملان فور ربط Firebase. يمكنك استكشاف الوضع التجريبي (محاكاة موسومة) من شاشة الدخول.',
                  icon: Icons.cloud_off_outlined,
                  color: AppColors.info,
                ),
              ],
              const SizedBox(height: 24),
              child,
            ],
          ),
        ),
      ),
    );
    return Scaffold(
      body: SafeArea(
        child: wide
            ? Row(children: [
                Expanded(child: form),
                const Expanded(child: _BrandPanel()),
              ])
            : form,
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: AppColors.heroGradient,
          borderRadius: BorderRadius.circular(32),
        ),
        child: Stack(children: [
          PositionedDirectional(
            top: -90,
            end: -60,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [
                    AppColors.primary.withValues(alpha: .28),
                    Colors.transparent,
                  ])),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(44),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const BrandWordmark(onDark: true),
                const Spacer(),
                const Text('طاقة الشمس،\nتحت سيطرتك الكاملة',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                        height: 1.3)),
                const SizedBox(height: 16),
                const Text(
                    'تتبع ذكي، مراقبة لحظية، وحماية تلقائية لمنظومتك الشمسية من أي مكان.',
                    style: TextStyle(
                        color: Colors.white70, fontSize: 16, height: 1.7)),
                const SizedBox(height: 28),
                for (final (icon, text) in const [
                  (Icons.wb_sunny_outlined, 'تتبع تلقائي من الشروق للغروب'),
                  (Icons.monitor_heart_outlined, 'قراءات حية وتنبيهات فورية'),
                  (Icons.shield_outlined, 'حماية رياح وتنظيف ووضع ليلي'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(12)),
                        child: Icon(icon,
                            color: const Color(0xFFFBBF24), size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Text(text,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700))),
                    ]),
                  ),
                const Spacer(),
                const Text(
                    'ATTILA – Engineering Industries & Smart Technologies',
                    style: TextStyle(color: Colors.white54, fontSize: 11.5)),
              ],
            ),
          ),
        ]),
      );
}

String? _emailValidator(String? v) {
  final value = (v ?? '').trim();
  final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
  return ok ? null : 'أدخل بريداً إلكترونياً صحيحاً';
}

String? _passwordValidator(String? v) =>
    (v == null || v.length < 8) ? 'كلمة المرور 8 أحرف على الأقل' : null;

class _BusyButton extends StatelessWidget {
  const _BusyButton(
      {required this.label, required this.busy, required this.onPressed});
  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: busy ? null : onPressed,
        child: busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.6, color: AppColors.navy))
            : Text(label),
      );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.onRegister,
    required this.onForgot,
    required this.onVerify,
  });
  final VoidCallback onRegister, onForgot, onVerify;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(), _password = TextEditingController();
  bool _busy = false, _obscure = true;
  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final result = await context
        .read<AppState>()
        .signIn(_email.text.trim(), _password.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (result == AppState.verifySentinel) {
      widget.onVerify();
    } else if (result != null) {
      showAppSnack(context, result, error: true);
    }
  }

  @override
  Widget build(BuildContext context) => _AuthShell(
        title: 'مرحباً بعودتك',
        subtitle:
            'سجل الدخول لمراقبة منظومتك والتحكم بها. تأكيد البريد إلزامي قبل الدخول.',
        child: Form(
          key: _form,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextFormField(
                controller: _email,
                validator: _emailValidator,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                    labelText: 'البريد الإلكتروني',
                    hintText: 'name@example.com',
                    prefixIcon: Icon(Icons.email_outlined))),
            const SizedBox(height: 16),
            TextFormField(
                controller: _password,
                validator: _passwordValidator,
                obscureText: _obscure,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                    labelText: 'كلمة المرور',
                    prefixIcon: const Icon(Icons.lock_outlined),
                    suffixIcon: IconButton(
                        icon: Icon(_obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined),
                        onPressed: () =>
                            setState(() => _obscure = !_obscure)))),
            Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                    onPressed: widget.onForgot,
                    child: const Text('نسيت كلمة المرور؟'))),
            const SizedBox(height: 8),
            _BusyButton(label: 'تسجيل الدخول', busy: _busy, onPressed: _submit),
            const SizedBox(height: 20),
            Row(children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('أو', style: TextStyle(color: context.mutedColor)),
              ),
              const Expanded(child: Divider()),
            ]),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () => context.read<AppState>().enterDemo(),
              icon: const Icon(Icons.science_outlined),
              label: const Text('استكشاف الوضع التجريبي (محاكاة)'),
            ),
            const SizedBox(height: 8),
            TextButton(
                onPressed: widget.onRegister,
                child: const Text('ليس لديك حساب؟ أنشئ حساباً جديداً')),
          ]),
        ),
      );
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen(
      {super.key, required this.onLogin, required this.onVerify});
  final VoidCallback onLogin, onVerify;
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(),
      _email = TextEditingController(),
      _phone = TextEditingController(),
      _password = TextEditingController(),
      _confirm = TextEditingController();
  bool _busy = false, _obscure = true;
  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final result = await context.read<AppState>().register(_name.text.trim(),
        _email.text.trim(), _phone.text.trim(), _password.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (result == AppState.verifySentinel) {
      widget.onVerify();
    } else if (result != null) {
      showAppSnack(context, result, error: true);
    }
  }

  @override
  Widget build(BuildContext context) => _AuthShell(
        title: 'إنشاء حساب جديد',
        subtitle: 'سنرسل رابط تأكيد إلى بريدك، ولن تتمكن من الدخول قبل تأكيده.',
        onBack: widget.onLogin,
        child: Form(
          key: _form,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextFormField(
                controller: _name,
                validator: (v) => (v == null || v.trim().length < 3)
                    ? 'أدخل الاسم الكامل'
                    : null,
                autofillHints: const [AutofillHints.name],
                decoration: const InputDecoration(
                    labelText: 'الاسم الكامل',
                    prefixIcon: Icon(Icons.person_outlined))),
            const SizedBox(height: 16),
            TextFormField(
                controller: _email,
                validator: _emailValidator,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                    labelText: 'البريد الإلكتروني',
                    hintText: 'name@example.com',
                    prefixIcon: Icon(Icons.email_outlined))),
            const SizedBox(height: 16),
            TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                autofillHints: const [AutofillHints.telephoneNumber],
                decoration: const InputDecoration(
                    labelText: 'رقم الهاتف',
                    prefixIcon: Icon(Icons.phone_outlined))),
            const SizedBox(height: 16),
            TextFormField(
                controller: _password,
                validator: _passwordValidator,
                obscureText: _obscure,
                decoration: InputDecoration(
                    labelText: 'كلمة المرور',
                    helperText: '8 أحرف على الأقل',
                    prefixIcon: const Icon(Icons.lock_outlined),
                    suffixIcon: IconButton(
                        icon: Icon(_obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined),
                        onPressed: () =>
                            setState(() => _obscure = !_obscure)))),
            const SizedBox(height: 16),
            TextFormField(
                controller: _confirm,
                obscureText: _obscure,
                validator: (v) =>
                    v != _password.text ? 'كلمتا المرور غير متطابقتين' : null,
                decoration: const InputDecoration(
                    labelText: 'تأكيد كلمة المرور',
                    prefixIcon: Icon(Icons.lock_reset_outlined))),
            const SizedBox(height: 24),
            _BusyButton(
                label: 'إنشاء الحساب وإرسال رابط التأكيد',
                busy: _busy,
                onPressed: _submit),
            const SizedBox(height: 8),
            TextButton(
                onPressed: widget.onLogin,
                child: const Text('لديك حساب؟ سجل الدخول')),
          ]),
        ),
      );
}

/// Email-verification gate: resend, re-check, or use another account.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key, required this.onBack});
  final VoidCallback onBack;
  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _busy = false;
  int _cooldown = 0;
  Timer? _timer;
  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    setState(() => _cooldown = 60);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final email = state.pendingVerificationEmail ?? '';
    return _AuthShell(
      title: 'أكّد بريدك الإلكتروني',
      subtitle:
          'أرسلنا رابط تأكيد إلى بريدك. الدخول ممنوع قبل التأكيد حمايةً لحسابك ومنظومتك.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        AppCard(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: RadialGradient(colors: [
                  AppColors.primary.withValues(alpha: .28),
                  Colors.transparent,
                ]),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.mark_email_unread_outlined,
                  size: 42, color: AppColors.primaryDark),
            ),
            const SizedBox(height: 16),
            Text(email,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 8),
            Text(
                'افتح الرسالة واضغط رابط التأكيد، ثم ارجع هنا واضغط «تم التأكيد». تحقق من مجلد الرسائل غير المرغوبة إن لم تجدها.',
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: context.mutedColor)),
          ]),
        ),
        const SizedBox(height: 20),
        _BusyButton(
          label: 'تم التأكيد، أكمل الدخول',
          busy: _busy,
          onPressed: () async {
            setState(() => _busy = true);
            final error = await context.read<AppState>().checkVerification();
            if (!context.mounted) return;
            setState(() => _busy = false);
            if (error != null) showAppSnack(context, error, error: true);
          },
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _cooldown > 0
              ? null
              : () async {
                  final error =
                      await context.read<AppState>().resendVerification();
                  if (!context.mounted) return;
                  if (error == null) {
                    _startCooldown();
                    showAppSnack(context, 'تمت إعادة إرسال رابط التأكيد.');
                  } else {
                    showAppSnack(context, error, error: true);
                  }
                },
          icon: const Icon(Icons.send_outlined),
          label: Text(_cooldown > 0
              ? 'إعادة الإرسال بعد $_cooldown ثانية'
              : 'إعادة إرسال رابط التأكيد'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () async {
            await context.read<AppState>().cancelVerification();
            widget.onBack();
          },
          child: const Text('استخدام حساب آخر'),
        ),
      ]),
    );
  }
}

/// Full password-reset flow: validate, send, confirm, back to login.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, required this.onBack});
  final VoidCallback onBack;
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _busy = false, _sent = false;
  int _cooldown = 0;
  Timer? _timer;
  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    super.dispose();
  }

  void _startCooldown() {
    setState(() => _cooldown = 60);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final error =
        await context.read<AppState>().resetPassword(_email.text.trim());
    if (!mounted) return;
    setState(() => _busy = false);
    if (error == null) {
      setState(() => _sent = true);
      _startCooldown();
    } else {
      showAppSnack(context, error, error: true);
    }
  }

  @override
  Widget build(BuildContext context) => _AuthShell(
        title: 'استعادة كلمة المرور',
        subtitle:
            'أدخل بريدك المسجل وسنرسل لك رابطاً آمناً لتعيين كلمة مرور جديدة.',
        onBack: widget.onBack,
        child: _sent
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: const BoxDecoration(
                            color: AppColors.successSoft,
                            shape: BoxShape.circle),
                        child: const Icon(Icons.check_circle_outline,
                            size: 42, color: AppColors.success),
                      ),
                      const SizedBox(height: 16),
                      const Text('تم إرسال رابط الاستعادة',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 17)),
                      const SizedBox(height: 8),
                      Text(
                          'إذا كان ${_email.text.trim()} مسجلاً لدينا، ستصلك رسالة فيها رابط تعيين كلمة مرور جديدة. تحقق من مجلد الرسائل غير المرغوبة أيضاً.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: context.mutedColor)),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                      onPressed: widget.onBack,
                      child: const Text('رجوع لتسجيل الدخول')),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _cooldown > 0 ? null : _submit,
                    icon: const Icon(Icons.send_outlined),
                    label: Text(_cooldown > 0
                        ? 'إعادة الإرسال بعد $_cooldown ثانية'
                        : 'لم يصلني الرابط، أعد الإرسال'),
                  ),
                ],
              )
            : Form(
                key: _form,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                          controller: _email,
                          validator: _emailValidator,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          textDirection: TextDirection.ltr,
                          decoration: const InputDecoration(
                              labelText: 'البريد الإلكتروني',
                              hintText: 'name@example.com',
                              prefixIcon: Icon(Icons.email_outlined))),
                      const SizedBox(height: 24),
                      _BusyButton(
                          label: 'إرسال رابط الاستعادة',
                          busy: _busy,
                          onPressed: _submit),
                      const SizedBox(height: 8),
                      TextButton(
                          onPressed: widget.onBack,
                          child: const Text('تذكرت كلمة المرور؟ سجل الدخول')),
                    ]),
              ),
      );
}
