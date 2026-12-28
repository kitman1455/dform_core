import 'package:flutter/material.dart';

import '../model/form_item.dart';
import '../theme/dform_theme.dart';
import 'field_scaffold.dart';

/// 纯展示内容字段（对齐 Formily `x-content`）。
///
/// 无输入控件、无值参与，仅渲染 `x-content` 文本；
/// 通常与 `type: "void"` 或 `x-component: "Content"` 搭配使用。
class DFormContentField extends StatelessWidget {
  const DFormContentField({super.key, required this.formItem});

  final FormItem formItem;

  @override
  Widget build(BuildContext context) {
    final theme = DFormThemeData.of(context);
    final content = formItem.content;
    final text = content == null ? '' : '$content';
    final hasTitle = (formItem.title ?? '').isNotEmpty;
    return DFormFieldScaffold(
      formItem: formItem,
      content: Text(text, style: theme.contentStyle),
      showDivider: hasTitle ? null : false,
    );
  }
}
