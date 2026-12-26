import 'package:flutter/foundation.dart';

/// PWA install state (non-web: never installable, UI stays hidden).
class PwaInstallState {
  const PwaInstallState(
      {this.canInstall = false,
      this.standalone = false,
      this.isIOS = false,
      this.installed = false});
  final bool canInstall, standalone, isIOS, installed;

  /// Show install UI only in a browser tab that is not already installed.
  bool get showInstallUi => !standalone && !installed;
}

final ValueNotifier<PwaInstallState> pwaInstallState =
    ValueNotifier(const PwaInstallState(standalone: true));

void initPwaInstall() {}

Future<bool> promptPwaInstall() async => false;
