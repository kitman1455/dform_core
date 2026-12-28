import 'package:flutter/material.dart';

import '../engine/field_binding.dart';
import '../internal/date_formats.dart';
import '../model/constants.dart';
import '../model/form_item.dart';
import '../theme/dform_interactions.dart';
import '../theme/dform_theme.dart';
import 'field_host.dart';
import 'field_scaffold.dart';

/// 日期/时间/日期时间字段（DatePicker / TimePicker / YiTimeDate 共用）。
///
/// 具体模式由组件类型与 `x-component-props.type` 决定，
/// 保存值为格式化字符串（yyyy-MM-dd / HH:mm / yyyy-MM-dd HH:mm:ss）。
class DFormDateTimeField extends StatelessWidget {
  const DFormDateTimeField({super.key, required this.formItem});

  final FormItem formItem;

  ///展示格式（2.x `x-component-props.format`），为空时按保存格式展示
  String? get _format => formItem.componentProps?[ComponentProps.format] as String?;

  ///解析选择模式
  String get _mode {
    if (formItem.component == ComponentType.timePicker) {
      return 'time';
    }
    if (formItem.component == ComponentType.yiTimeDate) {
      return DatePickerType.datetime;
    }
    final type = formItem.componentProps?[ComponentProps.type];
    if (type is String && type.isNotEmpty) {
      return type;
    }
    return DatePickerType.date;
  }

  Future<void> _pick(
      BuildContext context, DFormFieldBinding<String> binding) async {
    final interactions = DFormInteractions.instance;
    final mode = _mode;

    if (mode == 'time') {
      final picked = await interactions.pickTime(
        context,
        initial: DateFormats.tryParseTime(binding.value),
      );
      if (picked != null) {
        binding.didChange(DateFormats.time(picked));
      }
      return;
    }

    final initial = DateFormats.tryParse(binding.value);
    final date = await interactions.pickDate(context, initial: initial);
    if (date == null) {
      return;
    }
    switch (mode) {
      case DatePickerType.year:
        binding.didChange(DateFormats.year(date));
      case DatePickerType.month:
        binding.didChange(DateFormats.month(date));
      case DatePickerType.datetime:
        if (!context.mounted) {
          return;
        }
        final time = await interactions.pickTime(
          context,
          initial: initial != null
              ? TimeOfDay.fromDateTime(initial)
              : TimeOfDay.now(),
        );
        if (time == null) {
          return;
        }
        final combined = DateTime(
            date.year, date.month, date.day, time.hour, time.minute);
        binding.didChange(DateFormats.dateTime(combined));
      default:
        binding.didChange(DateFormats.date(date));
    }
  }

  ///展示文本：有 format 时按 format 重新格式化，否则保持保存值原样。
  String _display(String? saved) {
    if (saved == null || saved.isEmpty) {
      return '';
    }
    final pattern = _format;
    if (pattern == null || pattern.isEmpty) {
      return saved;
    }
    if (_mode == 'time') {
      final time = DateFormats.tryParseTime(saved);
      if (time == null) {
        return saved;
      }
      return DateFormats.format(
        DateTime(2000, 1, 1, time.hour, time.minute),
        pattern,
      );
    }
    final date = DateFormats.tryParse(saved);
    if (date == null) {
      return saved;
    }
    return DateFormats.format(date, pattern);
  }

  @override
  Widget build(BuildContext context) {
    return DFormFieldHost<String>(
      formItem: formItem,
      config: DFormFieldConfig<String>(
        parseTransform: (saved) => saved == null ? null : '$saved',
        displayTransform: _display,
      ),
      builder: (context, binding) {
        final theme = DFormThemeData.of(context);
        final text = binding.displayText;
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
