import 'package:flutter/material.dart';

import '../model/form_item.dart';
import '../theme/dform_theme.dart';

/// 字段布局骨架：标题 / 必填标记 / 内容槽 / 尾部槽 / 错误 / 分割线。
///
/// 组合三件套之一：所有内置字段共用本骨架，样式全部取自 [DFormThemeData]，
/// 上层扩展字段亦可直接复用以保持视觉一致。
class DFormFieldScaffold extends StatelessWidget {
  const DFormFieldScaffold({
    super.key,
    required this.formItem,
    required this.content,
    this.trailing,
    this.errorText,
    this.warningText,
    this.onTap,
    this.vertical = false,
    this.showDivider,
  });

  final FormItem formItem;

  ///内容槽（输入框/选中值文本等）
  final Widget content;

  ///尾部槽（箭头/清空/开关等）
  final Widget? trailing;

  ///错误文案，null 表示无错误
  final String? errorText;

  ///警告文案（不阻断提交），null 表示无警告
  final String? warningText;

  ///整行点击（选择类字段用）
  final VoidCallback? onTap;

  ///true 时标题在上内容在下（多行文本用）
  final bool vertical;

  ///是否显示分割线，null 时跟随主题
  final bool? showDivider;

  @override
  Widget build(BuildContext context) {
    final theme = DFormThemeData.of(context);
    final title = _buildTitle(theme);

    Widget body;
    if (vertical) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          title,
          SizedBox(height: theme.titleContentGap),
          content,
        ],
      );
    } else {
      body = Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(minWidth: theme.titleMinWidth),
            child: title,
          ),
          SizedBox(width: theme.titleContentGap),
          Expanded(child: content),
          if (trailing != null) trailing!,
        ],
      );
    }

    final error = errorText;
    final warning = error == null || error.isEmpty ? warningText : null;
    Widget result = Container(
      // 纵向布局时 Column 会收缩包裹内容，显式撑满行宽保持背景/分割线对齐
      width: double.infinity,
      color: theme.backgroundColor,
      padding: theme.fieldPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          body,
          if (error != null && error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(error, style: theme.errorStyle),
            ),
          if (warning != null && warning.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(warning, style: theme.warningStyle),
            ),
        ],
      ),
    );

    if (onTap != null) {
      result = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: result,
      );
    }

    final divider = showDivider ?? theme.showDividerLine;
    if (!divider) {
      return result;
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        result,
        Divider(height: 1, thickness: 0.5, color: theme.dividerColor),
      ],
    );
  }

  Widget _buildTitle(DFormThemeData theme) {
    return Text.rich(
      TextSpan(
        children: [
          if (formItem.require)
            TextSpan(text: '* ', style: theme.requiredMarkStyle),
          TextSpan(text: formItem.titleWithoutColon, style: theme.titleStyle),
        ],
      ),
    );
  }
}
