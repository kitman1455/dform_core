import 'package:flutter/material.dart';

import '../engine/field_binding.dart';
import '../model/form_item.dart';
import 'field_host.dart';
import 'field_scaffold.dart';

/// 开关字段（Switch）。
///
/// 保存值为 bool；历史数据中的 `'true'` / `1` 解析时归一化。
class DFormSwitchField extends StatelessWidget {
  const DFormSwitchField({super.key, required this.formItem});

  final FormItem formItem;

  static bool? _parseSaved(dynamic saved) {
    if (saved == null) {
      return null;
    }
    return saved == true || saved == 'true' || saved == 1;
  }

  @override
  Widget build(BuildContext context) {
    return DFormFieldHost<bool>(
      formItem: formItem,
      config: const DFormFieldConfig<bool>(parseTransform: _parseSaved),
      builder: (context, binding) {
        return DFormFieldScaffold(
          formItem: formItem,
          errorText: binding.errorText,
          warningText: binding.warningText,
          content: const SizedBox.shrink(),
          trailing: Switch(
            value: binding.value ?? false,
            onChanged: binding.editable ? binding.didChange : null,
          ),
        );
      },
    );
  }
}
