import 'field_binding.dart';

/// 表单生命周期钩子（对齐 Formily effects 的移动端子集）。
///
/// 通过 `DForm(effects:)` 注入；reactions 的 `effects` 键可引用
/// 事件名决定触发时机，同名见 [DFormFieldEvents]。
///
/// 用法：
/// ```dart
/// DForm(
///   effects: MyEffects(),
///   jsonSchema: schema,
/// )
///
/// class MyEffects extends DFormEffects {
///   MyEffects() {
///     onFieldInit = (field) {
///       if (field.formItem.name == 'city') {
///         field.formItem.optionsLoader = () => fetchCities();
///       }
///     };
///   }
/// }
/// ```
abstract class DFormEffects {
  ///字段事件名（reactions `effects` 键合法取值）
  static const List<String> fieldEvents = [
    DFormFieldEvents.init,
    DFormFieldEvents.mount,
    DFormFieldEvents.unmount,
    DFormFieldEvents.valueChange,
    DFormFieldEvents.inputValueChange,
    DFormFieldEvents.initialValueChange,
    DFormFieldEvents.validateEnd,
  ];

  ///用户输入引发的值变化（不含程序赋值/联动写入）
  void Function(DFormFieldBinding<dynamic> field)? onFieldInputChange;

  ///任意字段值变化（含程序赋值/联动写入）
  void Function(DFormFieldBinding<dynamic> field)? onFieldValueChange;

  ///字段初始化（绑定挂载到作用域）
  void Function(DFormFieldBinding<dynamic> field)? onFieldInit;

  ///字段挂载
  void Function(DFormFieldBinding<dynamic> field)? onFieldMount;

  ///字段卸载
  void Function(DFormFieldBinding<dynamic> field)? onFieldUnmount;

  ///字段初始值变化（x-value / defaultValue 回写等）
  void Function(DFormFieldBinding<dynamic> field)? onFieldInitialValueChange;

  ///字段校验结束
  void Function(DFormFieldBinding<dynamic> field, bool passed)?
      onFieldValidateEnd;

  ///表单初始化完成（Schema 解析、初值注入后）
  void Function()? onFormInit;

  ///表单挂载
  void Function()? onFormMount;

  ///表单卸载
  void Function()? onFormUnmount;

  ///任意值变化（表单级；参数为顶层字段名与保存值）
  void Function(String name, dynamic value)? onFormValuesChange;

  ///用户输入（表单级）
  void Function(String name, dynamic value)? onFormInputChange;

  ///表单校验结束
  void Function(bool valid)? onFormValidateEnd;

  ///表单重置
  void Function()? onFormReset;

  ///提交校验通过（提交管线内）
  void Function()? onFormSubmitValidateSuccess;

  ///提交校验失败
  void Function()? onFormSubmitValidateFailed;

  ///提交开始
  void Function()? onFormSubmitStart;

  ///提交结束（无论成败）
  void Function(bool success)? onFormSubmitEnd;
}

/// 字段事件名常量（reactions `effects` 键 & 事件总线共用）。
class DFormFieldEvents {
  DFormFieldEvents._();

  static const String init = 'onFieldInit';
  static const String mount = 'onFieldMount';
  static const String unmount = 'onFieldUnmount';
  static const String valueChange = 'onFieldValueChange';
  static const String inputValueChange = 'onFieldInputChange';
  static const String initialValueChange = 'onFieldInitialValueChange';
  static const String validateEnd = 'onFieldValidateEnd';
}
