import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase options for project `sun-tracking-system-96737`.
///
/// The owner supplied the Firebase *web* config on 2026-12-26; it is
/// embedded as the web default so GitHub Pages works out of the box.
/// Web config values are public client identifiers, not secrets, and
/// access is enforced by Firebase Auth + Firestore rules. Any value can
/// still be overridden at build time with --dart-define.
/// For Android production, add `android/app/google-services.json`
/// (package com.attila.sun_tracking) via `flutterfire configure`;
/// native config then takes precedence and no dart-defines are needed.
class DefaultFirebaseOptions {
  static const projectId = 'sun-tracking-system-96737';
  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY',
      defaultValue: 'AIzaSyB2Ard3KjhqJ9HtYDZXFT4NLTg7cD3OtME');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID',
      defaultValue: '1:122699834888:web:5cc3310440f2902d88d3bd');
  static const _senderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID',
          defaultValue: '122699834888');
  static const _measurementId =
      String.fromEnvironment('FIREBASE_MEASUREMENT_ID',
          defaultValue: 'G-K8BSRTRF4E');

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
