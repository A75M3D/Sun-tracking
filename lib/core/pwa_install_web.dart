import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

/// PWA install state, bridged from `window.sunTrackingStPwa` in web/index.html
/// (captures `beforeinstallprompt` before Flutter boots).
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
    ValueNotifier(const PwaInstallState());

JSObject? get _api {
  final v = web.window.getProperty('sunTrackingStPwa'.toJS);
  return (v == null || v.isUndefinedOrNull) ? null : v as JSObject;
}

bool _flag(JSObject api, String name) =>
    api.getProperty<JSBoolean?>(name.toJS)?.toDart ?? false;

void _sync() {
  final api = _api;
  if (api == null) return;
  pwaInstallState.value = PwaInstallState(
    canInstall: _flag(api, 'canInstall'),
    standalone: _flag(api, 'standalone'),
    isIOS: _flag(api, 'isIOS'),
    installed: _flag(api, 'installed'),
  );
}

bool _listening = false;

void initPwaInstall() {
  _sync();
  if (_listening) return;
  _listening = true;
  web.window.addEventListener(
      'sun-tracking-st-pwa', ((web.Event _) => _sync()).toJS);
}

/// Shows the browser install prompt. False when unavailable/dismissed.
Future<bool> promptPwaInstall() async {
  final api = _api;
  if (api == null || !_flag(api, 'canInstall')) return false;
  try {
    final result =
        api.callMethod<JSPromise<JSBoolean>>('promptInstall'.toJS);
    final accepted = (await result.toDart).toDart;
    _sync();
    return accepted;
  } catch (_) {
    _sync();
    return false;
  }
}
