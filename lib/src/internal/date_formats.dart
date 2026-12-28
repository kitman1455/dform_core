import 'package:flutter/material.dart';

/// 轻量日期时间格式化工具（避免引入 intl）。
///
/// 默认输出格式与 2.x 保持一致：
/// * 日期：`yyyy-MM-dd`
/// * 日期时间：`yyyy-MM-dd HH:mm:ss`
/// * 时间：`HH:mm`
class DateFormats {
  DateFormats._();

  static String two(int value) => value.toString().padLeft(2, '0');

  ///yyyy
  static String year(DateTime date) => '${date.year}';

  ///yyyy-MM
  static String month(DateTime date) => '${date.year}-${two(date.month)}';

  ///yyyy-MM-dd
  static String date(DateTime date) =>
      '${date.year}-${two(date.month)}-${two(date.day)}';

  ///yyyy-MM-dd HH:mm:ss
  static String dateTime(DateTime date) =>
      '${DateFormats.date(date)} ${two(date.hour)}:${two(date.minute)}:${two(date.second)}';

  ///HH:mm
  static String time(TimeOfDay time) => '${two(time.hour)}:${two(time.minute)}';

  static final RegExp _tokenPattern =
      RegExp(r'yyyy|yy|MM|M|dd|d|HH|H|mm|m|ss|s');

  ///按 2.x `x-component-props.format` 的习惯格式化日期。
  ///
  ///支持 token：yyyy / yy / MM / M / dd / d / HH / H / mm / m / ss / s，
  ///其余字符原样保留（如 `yyyy年MM月dd日`）。
  static String format(DateTime date, String pattern) {
    return pattern.replaceAllMapped(_tokenPattern, (match) {
      switch (match[0]) {
        case 'yyyy':
          return '${date.year}';
        case 'yy':
          return two(date.year % 100);
        case 'MM':
          return two(date.month);
        case 'M':
          return '${date.month}';
        case 'dd':
          return two(date.day);
        case 'd':
          return '${date.day}';
        case 'HH':
          return two(date.hour);
        case 'H':
          return '${date.hour}';
        case 'mm':
          return two(date.minute);
        case 'm':
          return '${date.minute}';
        case 'ss':
          return two(date.second);
        case 's':
          return '${date.second}';
        default:
          return match[0] ?? '';
      }
    });
  }

  ///尽力解析日期串，失败返回 null
  static DateTime? tryParse(String? text) {
    if (text == null || text.isEmpty) {
      return null;
    }
    return DateTime.tryParse(text);
  }

  ///尽力解析时间串（HH:mm 或 HH:mm:ss）
  static TimeOfDay? tryParseTime(String? text) {
    if (text == null || text.isEmpty) {
      return null;
    }
    final parts = text.split(':');
    if (parts.length < 2) {
      return null;
    }
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) {
      return null;
    }
    return TimeOfDay(hour: hour, minute: minute);
  }
}
