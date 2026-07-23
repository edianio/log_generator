import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:log_generator/log_generator.dart';

class FakeCrashlyticsRepository extends CrashlyticsRepository {
  FakeCrashlyticsRepository() : super.base();

  final logs = <String>[];
  final recordedErrors = <RecordedError>[];

  @override
  Future<void> log(String message) async {
    logs.add(message);
  }

  @override
  Future<void> recordError(Object exception, StackTrace? stack, {bool fatal = false, String? reason}) async {
    recordedErrors.add(RecordedError(exception: exception, stack: stack, fatal: fatal, reason: reason));
  }
}

class RecordedError {
  final Object exception;
  final StackTrace? stack;
  final bool fatal;
  final String? reason;

  const RecordedError({required this.exception, required this.stack, required this.fatal, required this.reason});
}

class FakeAnalyticsRepository extends AnalyticsRepository {
  FakeAnalyticsRepository() : super.base();

  final events = <LoggedEvent>[];

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async {
    events.add(LoggedEvent(name: name, parameters: parameters));
  }
}

class LoggedEvent {
  final String name;
  final Map<String, Object>? parameters;

  const LoggedEvent({required this.name, required this.parameters});
}

void main() {
  final log = <String>[];
  const String tag = 'tag';
  const String message = 'message';
  const String eventName = 'login_success';
  final fixedNow = DateTime.utc(2026, 7, 23, 12, 0, 0);

  void Function() overridePrint(void Function() testFn) => () {
    final spec = ZoneSpecification(
      print: (_, __, ___, String msg) {
        log.add(msg);
      },
    );
    return Zone.current.fork(specification: spec).run<void>(testFn);
  };

  LogGenerator logger({
    bool enabled = true,
    LogLevel minLevel = LogLevel.verbose,
    Printer printer = const Printer(),
    CrashlyticsRepository? crashlytics,
    AnalyticsRepository? analytics,
  }) {
    return LogGenerator(
      enabled: enabled,
      minLevel: minLevel,
      printer: printer,
      crashlytics: crashlytics,
      analytics: analytics,
      clock: () => fixedNow,
    );
  }

  tearDown(() => log.clear());

  group('Print log as', () {
    test(
      'function withTag',
      overridePrint(() {
        logger().withTag(tag: tag, object: message);
        expect(log, ['\x1B[36m[$tag] $message\x1B[0m']);
      }),
    );

    test(
      'error',
      overridePrint(() {
        logger().error(message);
        expect(log, ['\x1B[31m[ERROR] $message\x1B[0m']);
      }),
    );

    test(
      'info',
      overridePrint(() {
        logger().info(message);
        expect(log, ['\x1B[32m[INFO] $message\x1B[0m']);
      }),
    );

    test(
      'warning',
      overridePrint(() {
        logger().warning(message);
        expect(log, ['\x1B[33m[WARNING] $message\x1B[0m']);
      }),
    );

    test(
      'analytics',
      overridePrint(() {
        logger().analytics(eventName);
        expect(log, ['\x1B[34m[ANALYTICS] $eventName\x1B[0m']);
      }),
    );

    test(
      'analytics with parameters',
      overridePrint(() {
        logger().analytics(eventName, parameters: {'method': 'email'});
        expect(log, ['\x1B[34m[ANALYTICS] $eventName {method: email}\x1B[0m']);
      }),
    );

    test(
      'verbose',
      overridePrint(() {
        logger().verbose(message);
        expect(log, ['\x1B[90m[VERBOSE] $message\x1B[0m']);
      }),
    );

    test(
      'debug',
      overridePrint(() {
        logger().debug(message);
        expect(log, ['\x1B[35m[DEBUG] $message\x1B[0m']);
      }),
    );
  });

  group('LogGenerator', () {
    test(
      'does not print when disabled',
      overridePrint(() {
        logger(enabled: false).info(message);
        expect(log, isEmpty);
      }),
    );

    test(
      'applies printer start and end',
      overridePrint(() {
        logger(
          printer: const Printer(start: '>>', end: '<<'),
        ).info(message);
        expect(log, ['\x1B[32m>>[INFO] $message<<\x1B[0m']);
      }),
    );

    test(
      'prints only once per call',
      overridePrint(() {
        logger().info(message);
        expect(log, hasLength(1));
      }),
    );

    test(
      'filters by minLevel',
      overridePrint(() {
        final logGen = logger(minLevel: LogLevel.warning);
        logGen.verbose(message);
        logGen.debug(message);
        logGen.info(message);
        logGen.analytics(eventName);
        logGen.withTag(tag: tag, object: message);
        logGen.warning(message);
        logGen.error(message);

        expect(log, ['\x1B[33m[WARNING] $message\x1B[0m', '\x1B[31m[ERROR] $message\x1B[0m']);
      }),
    );

    test(
      'includes timestamp when enabled',
      overridePrint(() {
        logger(printer: const Printer(showTimestamp: true)).info(message);
        expect(log, ['\x1B[32m[${fixedNow.toIso8601String()}] [INFO] $message\x1B[0m']);
      }),
    );

    test(
      'error includes error and stackTrace',
      overridePrint(() {
        final error = StateError('boom');
        final stack = StackTrace.fromString('stack line');
        logger().error(message, error: error, stackTrace: stack);

        expect(log, ['\x1B[31m[ERROR] $message\x1B[0m', '\x1B[31m$error\x1B[0m', '\x1B[31m$stack\x1B[0m']);
      }),
    );
  });

  group('Firebase integration', () {
    test('sends breadcrumbs to crashlytics for info', () async {
      final crashlytics = FakeCrashlyticsRepository();
      logger(crashlytics: crashlytics).info(message);
      await pumpEventQueue();

      expect(crashlytics.logs, ['[INFO] $message']);
      expect(crashlytics.recordedErrors, isEmpty);
    });

    test('does not send breadcrumbs without crashlytics repo', () async {
      final crashlytics = FakeCrashlyticsRepository();
      logger().info(message);
      await pumpEventQueue();

      expect(crashlytics.logs, isEmpty);
    });

    test('records error with fatal flag on crashlytics', () async {
      final crashlytics = FakeCrashlyticsRepository();
      final error = StateError('boom');
      final stack = StackTrace.fromString('stack line');

      logger(crashlytics: crashlytics).error(message, error: error, stackTrace: stack, fatal: true);
      await pumpEventQueue();

      expect(crashlytics.logs, isEmpty);
      expect(crashlytics.recordedErrors, hasLength(1));
      expect(crashlytics.recordedErrors.single.exception, error);
      expect(crashlytics.recordedErrors.single.stack, stack);
      expect(crashlytics.recordedErrors.single.fatal, isTrue);
      expect(crashlytics.recordedErrors.single.reason, message);
    });

    test('still reports crashlytics when console is disabled', () async {
      final crashlytics = FakeCrashlyticsRepository();
      logger(enabled: false, crashlytics: crashlytics).info(message);
      await pumpEventQueue();

      expect(log, isEmpty);
      expect(crashlytics.logs, ['[INFO] $message']);
    });

    test('sends analytics event with optional parameters', () async {
      final analytics = FakeAnalyticsRepository();
      logger(analytics: analytics).analytics(eventName, parameters: {'method': 'email'});
      await pumpEventQueue();

      expect(analytics.events, hasLength(1));
      expect(analytics.events.single.name, eventName);
      expect(analytics.events.single.parameters, {'method': 'email'});
    });

    test('sends analytics event without parameters', () async {
      final analytics = FakeAnalyticsRepository();
      logger(analytics: analytics).analytics(eventName);
      await pumpEventQueue();

      expect(analytics.events, hasLength(1));
      expect(analytics.events.single.name, eventName);
      expect(analytics.events.single.parameters, isNull);
    });
  });
}
