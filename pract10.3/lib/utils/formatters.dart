import 'dart:convert';

abstract final class Formatters {
  static String formatDateTime(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    final second = date.second.toString().padLeft(2, '0');
    return '$day.$month.$year $hour:$minute:$second';
  }

  static String formatJsonPretty(Object? value) {
    if (value == null) return 'null';
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(value);
  }
}
