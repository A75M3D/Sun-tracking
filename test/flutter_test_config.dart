import 'dart:async';

/// Tests load Cairo locally (goldens); no network font fetching.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await testMain();
}
