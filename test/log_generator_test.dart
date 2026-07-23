import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:log_generator/log_generator.dart';

void main() {
  final log = <String>[];
  const String tag = 'tag';
  const String message = 'message';
  final fixedNow = DateTime.utc(2026, 7, 23, 12, 0, 0);

  void Function() overridePrint(void Function() testFn) => () {
    final spec = ZoneSpecification(
      print: (_, __, ___, String msg) {
        log.add(msg);
      },
    );
    return Zone.current.fork(specification: spec).run<void>(testFn);
  };

  LogGenerator logger({bool enabled = true, LogLevel minLevel = LogLevel.verbose, Printer printer = const Printer()}) {
    return LogGenerator(enabled: enabled, minLevel: minLevel, printer: printer, clock: () => fixedNow);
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
        logger().analytics(message);
        expect(log, ['\x1B[34m[ANALYTICS] $message\x1B[0m']);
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
        logGen.analytics(message);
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
}
