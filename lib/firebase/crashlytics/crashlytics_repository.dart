import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

class CrashlyticsRepository {
  final FirebaseCrashlytics? _crashlytics;

  CrashlyticsRepository(FirebaseCrashlytics crashlytics) : _crashlytics = crashlytics;

  /// Base for test doubles that override [log] and [recordError].
  @visibleForTesting
  CrashlyticsRepository.base() : _crashlytics = null;

  Future<void> log(String message) {
    return _crashlytics!.log(message);
  }

  Future<void> recordError(Object exception, StackTrace? stack, {bool fatal = false, String? reason}) {
    return _crashlytics!.recordError(exception, stack, fatal: fatal, reason: reason);
  }
}
