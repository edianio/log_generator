import 'dart:async';

import 'package:flutter/foundation.dart';

import 'firebase/analytics/analytics_repository.dart';
import 'firebase/crashlytics/crashlytics_repository.dart';

export 'firebase/analytics/analytics_repository.dart';
export 'firebase/crashlytics/crashlytics_repository.dart';

part 'printer.dart';

/// Severity used to filter which messages are emitted.
enum LogLevel {
  verbose,
  debug,
  info,
  warning,
  error;

  bool allows(LogLevel other) => other.index >= index;
}

enum _LogColor {
  reset('\x1b[0m'),
  red('\x1b[31m'),
  yellow('\x1b[33m'),
  green('\x1b[32m'),
  blue('\x1b[34m'),
  cyan('\x1b[36m'),
  gray('\x1b[90m'),
  magenta('\x1b[35m');

  final String ansiCode;

  const _LogColor(this.ansiCode);
}

class LogGenerator {
  final Printer printer;
  final bool enabled;
  final LogLevel minLevel;
  final CrashlyticsRepository? crashlytics;
  final AnalyticsRepository? _analytics;
  final DateTime Function() _clock;

  LogGenerator({
    this.printer = const Printer(),
    this.enabled = kDebugMode,
    this.minLevel = LogLevel.verbose,
    this.crashlytics,
    AnalyticsRepository? analytics,
    DateTime Function()? clock,
  }) // Public API keeps `analytics:`; field is private to avoid clashing with analytics().
    // ignore: prefer_initializing_formals
    : _analytics = analytics,
       _clock = clock ?? DateTime.now;

  void _reportAsync(Future<void> future) {
    unawaited(
      future.catchError((Object error, StackTrace stackTrace) {
        debugPrint('log_generator Firebase error: $error\n$stackTrace');
      }),
    );
  }

  void _log(LogLevel level, _LogColor color, Object object) {
    if (!minLevel.allows(level)) return;

    final formatted = printer.format(object.toString(), now: _clock());

    if (enabled) {
      for (final line in formatted.split('\n')) {
        debugPrint('${color.ansiCode}$line${_LogColor.reset.ansiCode}');
      }
    }

    final repo = crashlytics;
    if (repo != null && level != LogLevel.error) {
      _reportAsync(repo.log(formatted));
    }
  }

  void verbose(Object object) {
    _log(LogLevel.verbose, _LogColor.gray, '[VERBOSE] $object');
  }

  void debug(Object object) {
    _log(LogLevel.debug, _LogColor.magenta, '[DEBUG] $object');
  }

  void withTag({required Object tag, required Object object}) {
    _log(LogLevel.debug, _LogColor.cyan, '[$tag] $object');
  }

  void info(Object object) {
    _log(LogLevel.info, _LogColor.green, '[INFO] $object');
  }

  void warning(Object object) {
    _log(LogLevel.warning, _LogColor.yellow, '[WARNING] $object');
  }

  void error(Object object, {Object? error, StackTrace? stackTrace, bool fatal = false}) {
    final buffer = StringBuffer('[ERROR] $object');
    if (error != null) {
      buffer.write('\n$error');
    }
    if (stackTrace != null) {
      buffer.write('\n$stackTrace');
    }
    _log(LogLevel.error, _LogColor.red, buffer.toString());

    final repo = crashlytics;
    if (repo != null && minLevel.allows(LogLevel.error)) {
      _reportAsync(repo.recordError(error ?? object, stackTrace, fatal: fatal, reason: object.toString()));
    }
  }

  void analytics(String name, {Map<String, Object>? parameters}) {
    final paramsSuffix = parameters == null || parameters.isEmpty ? '' : ' $parameters';
    _log(LogLevel.info, _LogColor.blue, '[ANALYTICS] $name$paramsSuffix');

    final repo = _analytics;
    if (repo != null) {
      _reportAsync(repo.logEvent(name, parameters: parameters));
    }
  }
}
