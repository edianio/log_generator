import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

class AnalyticsRepository {
  final FirebaseAnalytics? _analytics;

  AnalyticsRepository(FirebaseAnalytics analytics) : _analytics = analytics;

  /// Base for test doubles that override [logEvent].
  @visibleForTesting
  AnalyticsRepository.base() : _analytics = null;

  Future<void> logEvent(String name, {Map<String, Object>? parameters}) {
    return _analytics!.logEvent(name: name, parameters: parameters);
  }
}
