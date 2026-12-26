import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase options for project `sun-tracking-system-96737`.
///
/// The owner supplied the Firebase *web* config. Web config values are not
/// secrets, but they are kept out of source here and injected at build time:
///   flutter run --dart-define=FIREBASE_API_KEY=... \
///     --dart-define=FIREBASE_APP_ID=... \
///     --dart-define=FIREBASE_MESSAGING_SENDER_ID=...
/// For Android production, add `android/app/google-services.json`
/// (package com.attila.sun_tracking) via `flutterfire configure`;
/// native config then takes precedence and no dart-defines are needed.
class DefaultFirebaseOptions {
  static const projectId = 'sun-tracking-system-96737';
  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _senderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const _measurementId =
      String.fromEnvironment('FIREBASE_MEASUREMENT_ID');

  static bool get hasWebConfig => _apiKey.isNotEmpty && _appId.isNotEmpty;

  static FirebaseOptions? get currentPlatform {
    if (!hasWebConfig) return null;
    return FirebaseOptions(
      apiKey: _apiKey,
      appId: _appId,
      messagingSenderId: _senderId,
      projectId: projectId,
      authDomain: '$projectId.firebaseapp.com',
      storageBucket: '$projectId.firebasestorage.app',
      measurementId:
          kIsWeb && _measurementId.isNotEmpty ? _measurementId : null,
    );
  }
}
