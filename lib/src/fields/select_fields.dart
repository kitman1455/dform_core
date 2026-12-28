import 'dart:convert';

import 'package:flutter/material.dart';

import '../engine/field_binding.dart';
import '../model/constants.dart';
import '../model/form_item.dart';
import '../theme/dform_interactions.dart';
import '../theme/dform_theme.dart';
import 'field_host.dart';
import 'field_scaffold.dart';

/// 单选字段（Radio.Group / Select 共用）。
///
/// 保存值为选项的 value，展示值为选项的 label；
/// 选项来源：Schema `enum` 或注入的 [FormItem.optionsLoader]。
class DFormSingleSelectField extends StatelessWidget {
  const DFormSingleSelectField({super.key, required this.formItem});

  final FormItem formItem;

  RadioItem? _parseSaved(dynamic saved) {
    if (saved == null || (saved is String && saved.isEmpty)) {
      return null;
    }
    final options = formItem.options;
    for (final option in options ?? const <RadioItem>[]) {
      // 宽松匹配：兼容后端把数字 value 序列化为字符串的情况
      if (option.value == saved || '${option.value}' == '$saved') {
        return option;
      }
    }
    // 选项集中无匹配时保留原值，避免数据丢失
    return RadioItem(label: '$saved', value: saved);
  }

  Future<void> _pick(
      BuildContext context, DFormFieldBinding<RadioItem> binding) async {
    final options = await formItem.optionsLoader();
    if (options == null || options.isEmpty || !context.mounted) {
      return;
    }
    final picked = await DFormInteractions.instance.pickSingle(
      context,
      items: options,
      selected: binding.value,
      title: formItem.titleWithoutColon,
    );
    if (picked != null) {
      binding.didChange(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DFormFieldHost<RadioItem>(
      formItem: formItem,
      config: DFormFieldConfig<RadioItem>(
        saveTransform: (item) => item?.value,
        parseTransform: _parseSaved,
        displayTransform: (item) => item?.label ?? '',
      ),
      builder: (context, binding) {
        final theme = DFormThemeData.of(context);
        return DFormFieldScaffold(
          formItem: formItem,
          errorText: binding.errorText,
          warningText: binding.warningText,
          onTap: binding.editable ? () => _pick(context, binding) : null,
          content: _SelectedText(
            text: binding.displayText,
            editable: binding.editable,
            hint: theme.strings.pleaseSelect(formItem.titleWithoutColon),
          ),
          trailing: binding.editable
              ? Icon(theme.arrowIcon, size: theme.iconSize, color: theme.iconColor)
              : null,
        );
      },
    );
  }
}

/// 多选字段（Checkbox.Group / Select multiple）。
///
/// 保存值默认是选项 value 列表（Checkbox.Group 协议）；
/// [joinSavedValue] 为 true 时保存为逗号拼接字符串，与 2.x Select 多选协议一致。
/// 展示值为 label 顿号拼接；数量上限读取 `x-component-props` 的 `multiple-limit` / `limitCount`。
class DFormMultiSelectField extends StatelessWidget {
  const DFormMultiSelectField({
    super.key,
    required this.formItem,
    this.joinSavedValue = false,
  });

  final FormItem formItem;

  ///是否以逗号拼接字符串保存（2.x Select 多选协议）
  final bool joinSavedValue;

  int? get _limit {
    final props = formItem.componentProps;
    final limit =
        props?[ComponentProps.multipleLimit] ?? props?[ComponentProps.limitCount];
    return limit is int && limit > 0 ? limit : null;
  }

  List<dynamic>? _splitSaved(dynamic saved) {
    if (saved == null) {
      return null;
    }
    if (saved is List) {
      return saved;
    }
    if (saved is String) {
      if (saved.isEmpty) {
        return null;
      }
      // 兼容 JSON 数组串与逗号串两种历史写法
      try {
        final decoded = jsonDecode(saved);
        if (decoded is List) {
          return decoded;
        }
      } catch (_) {
        // 非 JSON，按逗号拆分
      }
      return saved.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    }
    return null;
  }

  List<RadioItem>? _parseSaved(dynamic saved) {
    final values = _splitSaved(saved);
    if (values == null || values.isEmpty) {
      return null;
    }
    final options = formItem.options ?? const <RadioItem>[];
    final result = <RadioItem>[];
    for (final value in values) {
      RadioItem? match;
      for (final option in options) {
        // 宽松匹配：兼容数字 value 与字符串互转
        if (option.value == value || '${option.value}' == '$value') {
          match = option;
          break;
        }
      }
      result.add(match ?? RadioItem(label: '$value', value: value));
    }
    return result;
  }

  Future<void> _pick(
      BuildContext context, DFormFieldBinding<List<RadioItem>> binding) async {
    final options = await formItem.optionsLoader();
    if (options == null || options.isEmpty || !context.mounted) {
      return;
    }
    final picked = await DFormInteractions.instance.pickMulti(
      context,
      items: options,
      selected: binding.value,
      limit: _limit,
      title: formItem.titleWithoutColon,
    );
    if (picked != null) {
      binding.didChange(picked.isEmpty ? null : picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DFormFieldHost<List<RadioItem>>(
      formItem: formItem,
      config: DFormFieldConfig<List<RadioItem>>(
        saveTransform: (items) {
          final values = items?.map((it) => it.value).toList();
          if (values == null) {
            return null;
          }
          return joinSavedValue ? values.join(',') : values;
        },
        parseTransform: _parseSaved,
        displayTransform: (items) =>
            items?.map((it) => it.label ?? '').join('、') ?? '',
      ),
      builder: (context, binding) {
        final theme = DFormThemeData.of(context);
        return DFormFieldScaffold(
          formItem: formItem,
          errorText: binding.errorText,
          warningText: binding.warningText,
          onTap: binding.editable ? () => _pick(context, binding) : null,
          content: _SelectedText(
            text: binding.displayText,
            editable: binding.editable,
            hint: theme.strings.pleaseSelect(formItem.titleWithoutColon),
          ),
          trailing: binding.editable
              ? Icon(theme.arrowIcon, size: theme.iconSize, color: theme.iconColor)
              : null,
        );
      },
    );
  }
}

/// 选择类字段的选中值文本（共用内容件）。
class _SelectedText extends StatelessWidget {
  const _SelectedText({
    required this.text,
    required this.editable,
    required this.hint,
  });

  final String text;
  final bool editable;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = DFormThemeData.of(context);
    if (text.isEmpty) {
      return Text(
        editable ? hint : theme.strings.emptyPlaceholder,
        textAlign: TextAlign.end,
        style: theme.hintStyle,
      );
    }
    return Text(
      text,
      textAlign: TextAlign.end,
      style: editable
          ? theme.contentStyle
          : theme.contentStyle.copyWith(color: theme.readOnlyContentColor),
    );
  }
}
