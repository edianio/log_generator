part of 'log_generator.dart';

class Printer {
  final String start;
  final String end;
  final bool showTimestamp;

  const Printer({this.start = '', this.end = '', this.showTimestamp = false});

  String format(String message, {DateTime? now}) {
    final prefix = showTimestamp && now != null ? '[${now.toIso8601String()}] ' : '';
    return '$prefix$start$message$end';
  }
}
