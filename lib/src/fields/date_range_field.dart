import 'package:flutter/material.dart';

import '../engine/field_binding.dart';
import '../internal/date_formats.dart';
import '../model/constants.dart';
import '../model/form_item.dart';
import '../theme/dform_interactions.dart';
import '../theme/dform_theme.dart';
import 'field_host.dart';
import 'field_scaffold.dart';

/// 日期范围/日期时刻范围字段（`x-component-props.type` 为
/// [DatePickerType.dateRange] / [DatePickerType.dateTimeRange]）。
///
/// 保存值与 2.x 一致：`[开始, 结束]`，格式 yyyy-MM-dd HH:mm:ss。
class DFormDateRangeField extends StatelessWidget {
  const DFormDateRangeField({super.key, required this.formItem});

  final FormItem formItem;

  ///是否日期时刻范围（区间选定后追加选择开始/结束时刻）
  bool get _withTime =>
      formItem.componentProps?[ComponentProps.type] ==
      DatePickerType.dateTimeRange;

  static DateTimeRange? _parse(dynamic saved) {
    if (saved is! List || saved.length < 2) {
      return null;
    }
    final start = DateFormats.tryParse('${saved[0]}');
    final end = DateFormats.tryParse('${saved[1]}');
    if (start == null || end == null || end.isBefore(start)) {
      return null;
    }
    return DateTimeRange(start: start, end: end);
  }

  String _display(DateTimeRange? value, DFormStrings strings) {
    if (value == null) {
      return '';
    }
    // 展示格式优先取 2.x 习惯的 x-component-props.format
    final format = formItem.componentProps?[ComponentProps.format] as String? ??
        (_withTime ? 'yyyy-MM-dd HH:mm:ss' : 'yyyy-MM-dd');
    return '${DateFormats.format(value.start, format)}'
        '${strings.rangeSeparator}'
        '${DateFormats.format(value.end, format)}';
  }

  Future<void> _pick(
      BuildContext context, DFormFieldBinding<DateTimeRange> binding) async {
    final interactions = DFormInteractions.instance;
    final range =
        await interactions.pickDateRange(context, initial: binding.value);
    if (range == null) {
      return;
    }
    if (!_withTime) {
      binding.didChange(range);
      return;
    }
    if (!context.mounted) {
      return;
    }
    final startTime = await interactions.pickTime(context,
        initial: TimeOfDay.fromDateTime(binding.value?.start ?? range.start));
    if (startTime == null || !context.mounted) {
      return;
    }
    final endTime = await interactions.pickTime(context,
        initial: TimeOfDay.fromDateTime(binding.value?.end ?? range.end));
    if (endTime == null) {
      return;
    }
    binding.didChange(DateTimeRange(
      start: DateTime(range.start.year, range.start.month, range.start.day,
          startTime.hour, startTime.minute),
      end: DateTime(range.end.year, range.end.month, range.end.day,
          endTime.hour, endTime.minute),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return DFormFieldHost<DateTimeRange>(
      formItem: formItem,
      config: DFormFieldConfig<DateTimeRange>(
        saveTransform: (value) => value == null
            ? null
            : [
                DateFormats.dateTime(value.start),
                DateFormats.dateTime(value.end),
              ],
        parseTransform: _parse,
      ),
      builder: (context, binding) {
        final theme = DFormThemeData.of(context);
        final text = _display(binding.value, theme.strings);
        return DFormFieldScaffold(
          formItem: formItem,
          errorText: binding.errorText,
          warningText: binding.warningText,
          onTap: binding.editable ? () => _pick(context, binding) : null,
          content: Text(
            text.isEmpty
                ? (binding.editable
                    ? theme.strings.pleaseSelect(formItem.titleWithoutColon)
                    : theme.strings.emptyPlaceholder)
                : text,
            textAlign: TextAlign.end,
            style: text.isEmpty
                ? theme.hintStyle
                : (binding.editable
                    ? theme.contentStyle
                    : theme.contentStyle
                        .copyWith(color: theme.readOnlyContentColor)),
          ),
          trailing: binding.editable
              ? Icon(theme.arrowIcon,
                  size: theme.iconSize, color: theme.iconColor)
              : null,
        );
      },
    );
  }
}
