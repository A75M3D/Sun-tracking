import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_theme.dart';

import '../l10n.dart';
import '../pwa_install_stub.dart'
    if (dart.library.html) '../pwa_install_web.dart';
import 'widgets.dart';

Future<void> _install(BuildContext context) async {
  final state = pwaInstallState.value;
  if (state.canInstall) {
    final accepted = await promptPwaInstall();
    if (accepted && context.mounted) {
      showAppSnack(context, 'تم تثبيت التطبيق على جهازك'.tr);
    }
    return;
  }
  // No beforeinstallprompt (iOS Safari / not yet eligible): guide manually.
  await showDialog<void>(
    context: context,
    builder: (c) => AlertDialog(
      icon: const Icon(Icons.install_mobile_outlined, size: 36),
      title: Text('تثبيت التطبيق'.tr, textAlign: TextAlign.center),
      content: Text(
        state.isIOS
            ? 'لتثبيت «ATTILA-Sun Tracking System» على الشاشة الرئيسية:\n\n1. اضغط زر المشاركة في متصفح سفاري.\n2. اختر «إضافة إلى الشاشة الرئيسية».\n3. اضغط «إضافة».'
                .tr
            : 'لتثبيت «ATTILA-Sun Tracking System» على جهازك:\n\n1. افتح قائمة المتصفح (⋮).\n2. اختر «تثبيت التطبيق» أو «إضافة إلى الشاشة الرئيسية».\n3. أكّد التثبيت.'
                .tr,
        textAlign: TextAlign.start,
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        FilledButton(
            onPressed: () => Navigator.pop(c), child: Text('حسناً'.tr)),
      ],
    ),
  );
}

/// Compact install button for the app header. Hidden when already installed
/// or running standalone; on iOS it opens the manual instructions.
class InstallAppHeaderButton extends StatelessWidget {
  const InstallAppHeaderButton({super.key});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<PwaInstallState>(
      valueListenable: pwaInstallState,
      builder: (context, state, _) {
        if (!state.showInstallUi) return const SizedBox.shrink();
        final phone = MediaQuery.sizeOf(context).width < 600;
        return Padding(
          padding: const EdgeInsetsDirectional.only(end: 2),
          child: phone
              ? IconButton(
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  tooltip: 'تثبيت التطبيق'.tr,
                  icon: const Icon(Icons.install_mobile_outlined),
                  onPressed: () => _install(context),
                )
              : FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.navy,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      minimumSize: const Size(0, 40),
                      elevation: 3,
                      shadowColor: AppColors.primary.withValues(alpha: .55)),
                  icon: const Icon(Icons.install_mobile_outlined, size: 18),
                  label: Text('تثبيت التطبيق'.tr,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  onPressed: () => _install(context),
                ),
        );
      },
    );
  }
}

/// Settings card explaining/installing the PWA. Hidden when standalone.
class InstallAppSettingsCard extends StatelessWidget {
  const InstallAppSettingsCard({super.key});
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<PwaInstallState>(
      valueListenable: pwaInstallState,
      builder: (context, state, _) {
        if (!state.showInstallUi) return const SizedBox.shrink();
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionTitle('تثبيت التطبيق'.tr,
                  subtitle:
                      'ثبّت «ATTILA-Sun Tracking System» على جهازك لفتحه كتطبيق مستقل بلا متصفح.'
                          .tr),
              AppCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(children: [
                        const IconBadge(icon: Icons.install_mobile_outlined),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('ATTILA-Sun Tracking System – عين الشمس'.tr,
                                    style:
                                        Theme.of(context).textTheme.titleSmall),
                                Text(
                                    state.isIOS
                                        ? 'على آيفون/آيباد: مشاركة ← إضافة إلى الشاشة الرئيسية'
                                            .tr
                                        : 'يعمل دون اتصال بعد أول فتح، ويُحدَّث تلقائياً'
                                            .tr,
                                    style:
                                        Theme.of(context).textTheme.bodySmall),
                              ]),
                        ),
                      ]),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        icon: const Icon(Icons.download_outlined),
                        label: Text('تثبيت التطبيق'.tr),
                        onPressed: () => _install(context),
                      ),
                    ]),
              ),
            ]);
      },
    );
  }
}


/// Prominent ATTILA-branded install popup/banner. Appears (animated) only
/// when installation is actually available (`beforeinstallprompt`) or on
/// iOS (manual Add to Home Screen). Dismissing it snoozes it for 7 days;
/// the header/settings install buttons remain available meanwhile.
class InstallAppPopup extends StatefulWidget {
  const InstallAppPopup({super.key, required this.child});
  final Widget child;
  @override
  State<InstallAppPopup> createState() => _InstallAppPopupState();
}

class _InstallAppPopupState extends State<InstallAppPopup> {
  static const _snoozeKey = 'install_popup_snoozed_until';
  bool _ready = false;
  bool _dismissed = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    pwaInstallState.addListener(_schedule);
    _schedule();
  }

  @override
  void dispose() {
    pwaInstallState.removeListener(_schedule);
    _timer?.cancel();
    super.dispose();
  }

  bool get _eligible {
    final s = pwaInstallState.value;
    return s.showInstallUi && (s.canInstall || s.isIOS);
  }

  void _schedule() {
    if (!_eligible || _ready || _dismissed || _timer != null) return;
    // Let the sunrise splash finish first, then pop in.
    _timer = Timer(const Duration(milliseconds: 4200), () async {
      _timer = null;
      final prefs = await SharedPreferences.getInstance();
      final until = prefs.getInt(_snoozeKey) ?? 0;
      if (!mounted || !_eligible) return;
      if (DateTime.now().millisecondsSinceEpoch < until) return;
      setState(() => _ready = true);
    });
  }

  Future<void> _dismiss() async {
    setState(() {
      _dismissed = true;
      _ready = false;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
        _snoozeKey,
        DateTime.now()
            .add(const Duration(days: 7))
            .millisecondsSinceEpoch);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<PwaInstallState>(
      valueListenable: pwaInstallState,
      builder: (context, state, _) {
        final show = _ready && _eligible && !_dismissed;
        final width = MediaQuery.sizeOf(context).width;
        final phone = width < 600;
        return Stack(children: [
          widget.child,
          PositionedDirectional(
            start: phone ? 12 : null,
            end: phone ? 12 : 24,
            bottom: phone ? 86 : 24,
            child: AnimatedSlide(
              offset: show ? Offset.zero : const Offset(0, 1.6),
              duration: const Duration(milliseconds: 520),
              curve: Curves.easeOutBack,
              child: AnimatedOpacity(
                opacity: show ? 1 : 0,
                duration: const Duration(milliseconds: 320),
                child: IgnorePointer(
                  ignoring: !show,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                        maxWidth: phone ? width - 24 : 460),
                    child: Material(
                      elevation: 18,
                      shadowColor:
                          AppColors.navy.withValues(alpha: .55),
                      borderRadius: BorderRadius.circular(24),
                      clipBehavior: Clip.antiAlias,
                      child: Container(
                        decoration: const BoxDecoration(
                            gradient: AppColors.heroGradient),
                        padding: const EdgeInsets.fromLTRB(18, 16, 10, 16),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const BrandLogo(size: 54, onDark: true),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                          'ثبّت ATTILA-Sun Tracking System على جهازك'.tr,
                                          style: const TextStyle(
                                              fontFamily: 'Cairo',
                                              color: Colors.white,
                                              fontSize: 17,
                                              fontWeight: FontWeight.w800,
                                              height: 1.3)),
                                      const SizedBox(height: 4),
                                      Text(
                                          'نظام أتيلا الذكي لتتبع الشمس: يحرّك الألواح مع الشمس لطاقة مستمرة، مع مراقبة وتحكم لحظي.'
                                              .tr,
                                          style: const TextStyle(
                                              fontFamily: 'Cairo',
                                              color: Color(0xFFC7D6E8),
                                              fontSize: 13,
                                              height: 1.5)),
                                      const SizedBox(height: 12),
                                      Wrap(spacing: 8, runSpacing: 8, children: [
                                        FilledButton.icon(
                                          style: FilledButton.styleFrom(
                                              backgroundColor:
                                                  AppColors.primary,
                                              foregroundColor: AppColors.navy,
                                              minimumSize: const Size(0, 46),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 18),
                                              elevation: 4,
                                              shadowColor: AppColors.primary
                                                  .withValues(alpha: .6)),
                                          icon: const Icon(
                                              Icons.install_mobile_outlined,
                                              size: 20),
                                          label: Text('تثبيت التطبيق'.tr),
                                          onPressed: () async {
                                            await _dismiss();
                                            if (context.mounted) {
                                              await _install(context);
                                            }
                                          },
                                        ),
                                        TextButton(
                                          style: TextButton.styleFrom(
                                              foregroundColor:
                                                  const Color(0xFFFBBF24)),
                                          onPressed: _dismiss,
                                          child: Text('لاحقاً'.tr),
                                        ),
                                      ]),
                                    ]),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.close,
                                    color: Color(0xFFC7D6E8), size: 20),
                                onPressed: _dismiss,
                              ),
                            ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]);
      },
    );
  }
}
