import 'package:flutter/material.dart';

import '../model/strings.dart';

export '../model/strings.dart';

/// dform 主题（[ThemeExtension]）。
///
/// 所有字段组件的默认样式、图标与文案统一由此提供；
/// 2.x 中散落在各组件里的硬编码默认值全部上收至此。
///
/// 注册方式：
/// ```dart
/// ThemeData(extensions: const [DFormThemeData(...)])
/// ```
/// 未注册时组件回退到 [DFormThemeData.fallback]。
@immutable
class DFormThemeData extends ThemeExtension<DFormThemeData> {
  const DFormThemeData({
    this.titleStyle = const TextStyle(
      fontSize: 15,
      color: Color(0xFF333333),
      fontWeight: FontWeight.w500,
    ),
    this.contentStyle = const TextStyle(fontSize: 15, color: Color(0xFF333333)),
    this.hintStyle = const TextStyle(fontSize: 15, color: Color(0xFFBBBBBB)),
    this.errorStyle = const TextStyle(fontSize: 12, color: Color(0xFFF53F3F)),
    this.warningStyle = const TextStyle(fontSize: 12, color: Color(0xFFFF8800)),
    this.requiredMarkStyle =
        const TextStyle(fontSize: 15, color: Color(0xFFF53F3F)),
    this.readOnlyContentColor = const Color(0xFF666666),
    this.dividerColor = const Color(0xFFEEEEEE),
    this.backgroundColor = Colors.white,
    this.fieldPadding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.titleContentGap = 12,
    this.titleMinWidth = 96,
    this.arrowIcon = Icons.arrow_forward_ios_rounded,
    this.clearIcon = Icons.cancel,
    this.iconSize = 16,
    this.iconColor = const Color(0xFFCCCCCC),
    this.showDividerLine = true,
    this.strings = const DFormStrings(),
  });

  ///标题样式
  final TextStyle titleStyle;

  ///内容样式
  final TextStyle contentStyle;

  ///占位提示样式
  final TextStyle hintStyle;

  ///错误提示样式
  final TextStyle errorStyle;

  ///警告提示样式（不阻断提交）
  final TextStyle warningStyle;

  ///必填 * 样式
  final TextStyle requiredMarkStyle;

  ///只读态内容颜色
  final Color readOnlyContentColor;

  ///分割线颜色
  final Color dividerColor;

  ///字段背景色
  final Color backgroundColor;

  ///字段内边距
  final EdgeInsets fieldPadding;

  ///标题与内容间距
  final double titleContentGap;

  ///标题最小宽度
  final double titleMinWidth;

  ///选择类字段尾部箭头
  final IconData arrowIcon;

  ///清空图标
  final IconData clearIcon;

  ///尾部图标尺寸
  final double iconSize;

  ///尾部图标颜色
  final Color iconColor;

  ///是否显示分割线
  final bool showDividerLine;

  ///文案表
  final DFormStrings strings;

  ///默认回退主题
  static const DFormThemeData fallback = DFormThemeData();

  ///从上下文取主题，未注册时回退默认值
  static DFormThemeData of(BuildContext context) {
    return Theme.of(context).extension<DFormThemeData>() ?? fallback;
  }

  @override
  DFormThemeData copyWith({
    TextStyle? titleStyle,
    TextStyle? contentStyle,
    TextStyle? hintStyle,
    TextStyle? errorStyle,
    TextStyle? requiredMarkStyle,
    Color? readOnlyContentColor,
    Color? dividerColor,
    Color? backgroundColor,
    EdgeInsets? fieldPadding,
    double? titleContentGap,
    double? titleMinWidth,
    IconData? arrowIcon,
    IconData? clearIcon,
    double? iconSize,
    Color? iconColor,
    bool? showDividerLine,
    DFormStrings? strings,
  }) {
    return DFormThemeData(
      titleStyle: titleStyle ?? this.titleStyle,
      contentStyle: contentStyle ?? this.contentStyle,
      hintStyle: hintStyle ?? this.hintStyle,
      errorStyle: errorStyle ?? this.errorStyle,
      requiredMarkStyle: requiredMarkStyle ?? this.requiredMarkStyle,
      readOnlyContentColor: readOnlyContentColor ?? this.readOnlyContentColor,
      dividerColor: dividerColor ?? this.dividerColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      fieldPadding: fieldPadding ?? this.fieldPadding,
      titleContentGap: titleContentGap ?? this.titleContentGap,
      titleMinWidth: titleMinWidth ?? this.titleMinWidth,
      arrowIcon: arrowIcon ?? this.arrowIcon,
      clearIcon: clearIcon ?? this.clearIcon,
      iconSize: iconSize ?? this.iconSize,
      iconColor: iconColor ?? this.iconColor,
      showDividerLine: showDividerLine ?? this.showDividerLine,
      strings: strings ?? this.strings,
    );
  }

  @override
  DFormThemeData lerp(ThemeExtension<DFormThemeData>? other, double t) {
    if (other is! DFormThemeData) {
      return this;
    }
    return DFormThemeData(
      titleStyle: TextStyle.lerp(titleStyle, other.titleStyle, t)!,
      contentStyle: TextStyle.lerp(contentStyle, other.contentStyle, t)!,
      hintStyle: TextStyle.lerp(hintStyle, other.hintStyle, t)!,
      errorStyle: TextStyle.lerp(errorStyle, other.errorStyle, t)!,
      requiredMarkStyle:
          TextStyle.lerp(requiredMarkStyle, other.requiredMarkStyle, t)!,
      readOnlyContentColor:
          Color.lerp(readOnlyContentColor, other.readOnlyContentColor, t)!,
      dividerColor: Color.lerp(dividerColor, other.dividerColor, t)!,
      backgroundColor: Color.lerp(backgroundColor, other.backgroundColor, t)!,
      fieldPadding: EdgeInsets.lerp(fieldPadding, other.fieldPadding, t)!,
      titleContentGap:
          lerpDouble(titleContentGap, other.titleContentGap, t),
      titleMinWidth: lerpDouble(titleMinWidth, other.titleMinWidth, t),
      arrowIcon: t < 0.5 ? arrowIcon : other.arrowIcon,
      clearIcon: t < 0.5 ? clearIcon : other.clearIcon,
      iconSize: lerpDouble(iconSize, other.iconSize, t),
      iconColor: Color.lerp(iconColor, other.iconColor, t)!,
      showDividerLine: t < 0.5 ? showDividerLine : other.showDividerLine,
      strings: t < 0.5 ? strings : other.strings,
    );
  }

  static double lerpDouble(double a, double b, double t) => a + (b - a) * t;
}
