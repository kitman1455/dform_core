import 'package:flutter/foundation.dart';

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
