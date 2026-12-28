import 'package:flutter/material.dart';

/// dform 文案表。
///
/// 所有用户可见文案统一在此定义，上层可整体替换实现国际化。
/// 带 `{title}` 占位符的模板通过对应方法完成替换。
@immutable
class DFormStrings {
  const DFormStrings({
    this.pleaseInputTemplate = '请输入{title}',
    this.pleaseSelectTemplate = '请选择{title}',
    this.cannotBeEmptyTemplate = '{title}不能为空',
    this.exceedMaxLengthTemplate = '{title}超出最大长度限制',
    this.invalidNumberTemplate = '{title}请输入合法数字',
    this.exceedSelectLimitTemplate = '最多可选择{count}项',
    this.checkPrompt = '请检查表单填写内容',
    this.confirm = '确定',
    this.cancel = '取消',
    this.emptyPlaceholder = '',
    this.rangeSeparator = '至',
    this.appendItem = '新增',
    this.tipsTitle = '提示',
    this.removeConfirm = '确定移除？',
    this.maxItemsTemplate = '最多只能添加{count}个',
    this.minItemsTemplate = '{title}最少要有{count}个',
    this.invalidFormatTemplate = '{title}格式不正确（{format}）',
    this.notMatchPatternTemplate = '{title}格式不符合要求',
    this.lengthInvalidTemplate = '{title}长度不符合要求',
    this.valueRangeTemplate = '{title}数值超出范围',
    this.notInOptionsTemplate = '{title}不在可选范围内',
    this.cannotBeWhitespaceTemplate = '{title}不能为空白字符',
    this.arrayLengthTemplate = '{title}数量不符合要求',
    this.uniqueItemsTemplate = '{title}存在重复项',
  });

  final String pleaseInputTemplate;
  final String pleaseSelectTemplate;
  final String cannotBeEmptyTemplate;
  final String exceedMaxLengthTemplate;
  final String invalidNumberTemplate;
  final String exceedSelectLimitTemplate;

  ///整体校验失败提示
  final String checkPrompt;
  final String confirm;
  final String cancel;

  ///只读空值占位
  final String emptyPlaceholder;

  ///范围值展示分隔符（开始至结束）
  final String rangeSeparator;

  ///嵌套列表新增按钮文案
  final String appendItem;

  ///确认框默认标题
  final String tipsTitle;

  ///嵌套列表移除确认文案
  final String removeConfirm;

  ///嵌套列表数量上限提示模板
  final String maxItemsTemplate;

  ///嵌套列表数量下限提示模板
  final String minItemsTemplate;

  ///格式校验失败（format）
  final String invalidFormatTemplate;

  ///正则校验失败
  final String notMatchPatternTemplate;

  ///长度校验失败
  final String lengthInvalidTemplate;

  ///数值范围校验失败
  final String valueRangeTemplate;

  ///枚举范围校验失败
  final String notInOptionsTemplate;

  ///全空白校验失败
  final String cannotBeWhitespaceTemplate;

  ///数组数量校验失败
  final String arrayLengthTemplate;

  ///数组重复项校验失败
  final String uniqueItemsTemplate;

  String pleaseInput(String title) =>
      pleaseInputTemplate.replaceAll('{title}', title);

  String pleaseSelect(String title) =>
      pleaseSelectTemplate.replaceAll('{title}', title);

  String cannotBeEmpty(String title) =>
      cannotBeEmptyTemplate.replaceAll('{title}', title);

  String exceedMaxLength(String title) =>
      exceedMaxLengthTemplate.replaceAll('{title}', title);

  String invalidNumber(String title) =>
      invalidNumberTemplate.replaceAll('{title}', title);

  String exceedSelectLimit(int count) =>
      exceedSelectLimitTemplate.replaceAll('{count}', '$count');

  String maxItems(int count) =>
      maxItemsTemplate.replaceAll('{count}', '$count');

  String minItems(String title, int count) => minItemsTemplate
      .replaceAll('{title}', title)
      .replaceAll('{count}', '$count');

  String invalidFormat(String title, String format) => invalidFormatTemplate
      .replaceAll('{title}', title)
      .replaceAll('{format}', format);

  String notMatchPattern(String title) =>
      notMatchPatternTemplate.replaceAll('{title}', title);

  String lengthInvalid(String title) =>
      lengthInvalidTemplate.replaceAll('{title}', title);

  String valueRange(String title) =>
      valueRangeTemplate.replaceAll('{title}', title);

  String notInOptions(String title) =>
      notInOptionsTemplate.replaceAll('{title}', title);

  String cannotBeWhitespace(String title) =>
      cannotBeWhitespaceTemplate.replaceAll('{title}', title);

  String arrayLength(String title) =>
      arrayLengthTemplate.replaceAll('{title}', title);

  String uniqueItems(String title) =>
      uniqueItemsTemplate.replaceAll('{title}', title);
}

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
