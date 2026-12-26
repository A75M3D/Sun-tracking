import 'package:flutter/material.dart';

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
            ? 'لتثبيت «Sun-Tracker» على الشاشة الرئيسية:\n\n1. اضغط زر المشاركة في متصفح سفاري.\n2. اختر «إضافة إلى الشاشة الرئيسية».\n3. اضغط «إضافة».'
                .tr
            : 'لتثبيت «Sun-Tracker» على جهازك:\n\n1. افتح قائمة المتصفح (⋮).\n2. اختر «تثبيت التطبيق» أو «إضافة إلى الشاشة الرئيسية».\n3. أكّد التثبيت.'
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
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      minimumSize: const Size(0, 38)),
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
                      'ثبّت «Sun-Tracker» على جهازك لفتحه كتطبيق مستقل بلا متصفح.'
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
                                Text('Sun-Tracker – عين الشمس',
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
