import 'package:flutter/foundation.dart';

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
  final DateTime Function() _clock;

  LogGenerator({
    this.printer = const Printer(),
    this.enabled = kDebugMode,
    this.minLevel = LogLevel.verbose,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  void _log(LogLevel level, _LogColor color, Object object) {
    if (!enabled || !minLevel.allows(level)) return;

    final formatted = printer.format(object.toString(), now: _clock());
    for (final line in formatted.split('\n')) {
      debugPrint('${color.ansiCode}$line${_LogColor.reset.ansiCode}');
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

  void error(Object object, {Object? error, StackTrace? stackTrace}) {
    final buffer = StringBuffer('[ERROR] $object');
    if (error != null) {
      buffer.write('\n$error');
    }
    if (stackTrace != null) {
      buffer.write('\n$stackTrace');
    }
    _log(LogLevel.error, _LogColor.red, buffer.toString());
  }

  void analytics(Object object) {
    _log(LogLevel.info, _LogColor.blue, '[ANALYTICS] $object');
  }
}
