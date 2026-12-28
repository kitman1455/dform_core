import 'package:flutter/widgets.dart';

import '../model/constants.dart';
import '../model/form_item.dart';
import '../theme/dform_theme.dart';
import 'dform_effects.dart';
import 'dform_scope.dart';
import 'form_validator.dart';
import 'rule_validator.dart';

/// 保存转换：字段值 -> 提交值。
typedef SaveTransform<T> = dynamic Function(T? value);

/// 解析转换：提交值/初始值 -> 字段值。
typedef ParseTransform<T> = T? Function(dynamic saved);

/// 展示转换：字段值 -> 展示文本。
typedef DisplayTransform<T> = String Function(T? value);

/// 异步校验器，返回 null 表示通过。
typedef AsyncFieldValidator<T> = Future<String?> Function(
    T? value, FormItem item);

/// 字段行为配置：值转换 + 校验器注入。
///
/// 2.x 通过继承覆写 `onSaveTransform`/`valueTransform`/`onDisplayTransform`
/// 实现，3.0 改为配置对象注入（组合代替继承）。
class DFormFieldConfig<T> {
  const DFormFieldConfig({
    this.saveTransform,
    this.parseTransform,
    this.displayTransform,
    this.validators = const [],
    this.asyncValidator,
  });

  final SaveTransform<T>? saveTransform;
  final ParseTransform<T>? parseTransform;
  final DisplayTransform<T>? displayTransform;
  final List<FormValidator<T>> validators;
  final AsyncFieldValidator<T>? asyncValidator;
}

/// 字段绑定：值、校验、联动、状态写入的统一载体（非 Widget）。
///
/// 对齐 Formily Field 模型的移动端子集：
/// * 值写入即时保存（values 单一数据源）；
/// * 校验分级：error（阻断提交）/ warning（仅提示）；
/// * 状态写入：display / pattern / required / title / componentProps /
///   选项 / Schema 补丁（对应 Formily setFieldState）；
/// * 联动：`x-reactions` 完整语义（when / otherwise / target /
///   fulfill.state / fulfill.schema / fulfill.run / effects）。
///
/// 全部字段组件共用本类，通过 [DFormFieldConfig] 定制行为，
/// 字段 Widget 只负责渲染内容区（组合代替继承）。
class DFormFieldBinding<T> extends ChangeNotifier {
  DFormFieldBinding({
    required this.formItem,
    this.config = const DFormFieldConfig(),
    this.onValueChanged,
  });

  final FormItem formItem;
  final DFormFieldConfig<T> config;

  ///字段值变化回调（字段 Widget 同步自身控制器用）
  final ValueChanged<T?>? onValueChanged;

  ///定位用 key（滚动到错误字段）
  final GlobalKey fieldKey = GlobalKey();

  ///值同步版本号：[syncFromSaved] 外部同步时自增。
  ///
  ///嵌套列表据此判断「整体值被程序替换」，触发各项重建回放新初值；
  ///用户输入走 [didChange]，不改变版本号，避免逐键重建打断输入。
  int valueRevision = 0;

  DFormScopeState? _scope;
  T? _value;
  String? _errorText;
  String? _warningText;
  bool _disposed = false;

  T? get value => _value;

  String? get errorText => _errorText;

  ///warning 级反馈（不阻断提交，仅展示）
  String? get warningText => _warningText;

  bool get hasError => _errorText != null;

  bool get hasWarning => _warningText != null && !hasError;

  DFormScopeState? get scope => _scope;

  ///字段是否可编辑（表单可编辑 且 字段可编辑）
  bool get editable => (_scope?.editable ?? true) && formItem.editable;

  ///展示文本
  String get displayText {
    final transform = config.displayTransform;
    if (transform != null) {
      return transform(_value);
    }
    final v = _value;
    return v == null ? '' : '$v';
  }

  ///提交值（经过 saveTransform）
  dynamic get savedValue {
    final transform = config.saveTransform;
    return transform != null ? transform(_value) : _value;
  }

  // ---------------- 生命周期 ----------------

  ///挂载到表单作用域：注册、初始化取值、订阅联动
  void attach(DFormScopeState scopeState) {
    _scope = scopeState;
    scopeState.register(this);
    final hadSaved = _initValue();
    if (!hadSaved && (formItem.hasStaticValue ||
        !isEmptyFormValue(formItem.defaultValue))) {
      scopeState.dispatchFieldEvent(this, DFormFieldEvents.initialValueChange);
      scopeState.effects?.onFieldInitialValueChange?.call(this);
    }
  }

  ///从作用域卸载
  void detach() {
    _scope?.unregister(this);
    _scope = null;
  }

  @override
  void dispose() {
    detach();
    _disposed = true;
    super.dispose();
  }

  bool _initValue() {
    final name = formItem.name;
    final saved = name != null ? _scope?.savedResult[name] : null;
    final hadSaved = !isEmptyFormValue(saved);
    if (hadSaved) {
      _value = _parse(saved);
    } else if (formItem.hasStaticValue) {
      // `x-value` 静态值：无已保存值时作为初值写入
      _value = _parse(formItem.staticValue);
      _writeSaved();
    } else if (!isEmptyFormValue(formItem.defaultValue)) {
      // 修复 2.x fillFirstValue 条件写反：仅在无已保存值时回填默认值
      _value = _parse(formItem.defaultValue);
      _writeSaved();
    }
    return hadSaved;
  }

  T? _parse(dynamic saved) {
    final transform = config.parseTransform;
    if (transform != null) {
      return transform(saved);
    }
    return saved is T ? saved : null;
  }

  // ---------------- 值写入 ----------------

  ///用户输入引发的值变化：更新值、即时保存、广播、增量校验
  void didChange(T? newValue) {
    if (_disposed) {
      return;
    }
    _value = newValue;
    _writeSaved(fromUserInput: true);
    // 已处于错误态时即时复检，给用户即时反馈
    if (_errorText != null) {
      validate();
    }
    onValueChanged?.call(newValue);
    notifyListeners();
  }

  ///程序赋值（不触发 onValueChanged，用于控制器 setValue / 联动回写）
  void setValue(T? newValue) {
    if (_disposed) {
      return;
    }
    _value = newValue;
    _writeSaved();
    notifyListeners();
  }

  ///按协议值写入（先经 parseTransform 归一化，用于联动/控制器跨类型写入）。
  ///
  ///联动表达式的求值结果类型与字段值类型可能不一致（如数字写入文本字段），
  ///此处按 2.x 行为做数字/字符串兼容，避免类型异常中断联动。
  void setRawValue(dynamic raw) {
    final parsed = _parse(raw);
    T? coerced;
    if (parsed == null) {
      setValue(null);
      return;
    }
    try {
      coerced = parsed as T?;
    } on TypeError {
      coerced = null;
    }
    if (coerced != null) {
      setValue(coerced);
      return;
    }
    if (T == String) {
      setValue('$parsed' as T);
      return;
    }
    if (T == int || T == double || T == num) {
      final number = num.tryParse('$parsed');
      if (number != null) {
        try {
          setValue(number as T);
        } on TypeError {
          // 类型不匹配时静默丢弃（不中断后续 state 键）
        }
      }
    }
  }

  ///从 savedResult 重新解析值（控制器直接改结果后同步 UI 用）。
  ///
  ///解析后按本字段的保存格式回写作用域，从而向监听链
  ///（嵌套子表单外层、联动依赖）广播变化，保证逐层回写外层结果。
  void syncFromSaved() {
    final name = formItem.name;
    if (name == null) {
      return;
    }
    _value = _parse(_scope?.savedResult[name]);
    notifyListeners();
    _writeSaved();
    valueRevision++;
  }

  void _writeSaved({bool fromUserInput = false}) {
    final name = formItem.name;
    if (name == null) {
      return;
    }
    _scope?.updateSavedValue(name, savedValue, fromUserInput: fromUserInput);
  }

  // ---------------- 校验 ----------------

  ///同步校验：必填 → `x-validator` 规则 → 注入的校验器。
  ///
  ///与 2.x 不同：非必填字段的注入校验器同样执行（空值是否放行
  ///由校验器自行判断），保证嵌套子表单等级联校验器在空项时也能级联。
  ///只读/禁用/详情态字段不参与校验（与 2.x readOnly 行为一致）。
  bool validate() {
    final scope = _scope;
    final strings = scope?.strings ?? const DFormStrings();
    String? error;
    String? warning;
    if (formItem.hidden || !formItem.editable) {
      error = null;
    } else if (formItem.require && isEmptyFormValue(savedValue)) {
      error = RuleValidator.requiredMessage(
            formItem.validatorRules,
            formItem,
            strings,
          ) ??
          strings.cannotBeEmpty(formItem.titleWithoutColon);
    } else {
      // 先执行 x-validator 规则（对齐 Formily 协议），再执行注入校验器
      final feedback = RuleValidator.firstFeedback(
        _value,
        formItem.validatorRules,
        formItem,
        strings,
      );
      error = feedback.error;
      warning = feedback.warning;
      if (error == null) {
        for (final validator in config.validators) {
          error = validator.validate(_value, formItem, strings);
          if (error != null) {
            break;
          }
        }
      }
    }
    final changed = _setError(error) | _setWarning(warning);
    if (changed) {
      notifyListeners();
    }
    _dispatchValidateEnd(error == null);
    return error == null;
  }

  ///异步校验（同步校验通过后执行）
  Future<bool> validateAsync() async {
    final asyncValidator = config.asyncValidator;
    if (asyncValidator == null || formItem.hidden || !formItem.editable) {
      return true;
    }
    final error = await asyncValidator(_value, formItem);
    if (_disposed) {
      return error == null;
    }
    if (_setError(error)) {
      notifyListeners();
    }
    _dispatchValidateEnd(error == null);
    return error == null;
  }

  ///清除反馈（错误与警告）
  void clearError() {
    if (_setError(null) | _setWarning(null)) {
      notifyListeners();
    }
  }

  void _dispatchValidateEnd(bool passed) {
    _scope?.dispatchFieldEvent(this, DFormFieldEvents.validateEnd);
    _scope?.effects?.onFieldValidateEnd?.call(this, passed);
  }

  bool _setError(String? error) {
    if (_errorText == error) {
      return false;
    }
    _errorText = error;
    return true;
  }

  bool _setWarning(String? warning) {
    if (_warningText == warning) {
      return false;
    }
    _warningText = warning;
    return true;
  }

  // ---------------- 状态写入（对齐 Formily setFieldState） ----------------

  ///设置显隐语义（见 [FormDisplay]）。
  ///
  ///进入/离开 hidden、none 状态时请求表单重建字段列表，
  ///保证已渲染字段从树上摘除或重新挂载（对齐 Formily visible 语义）。
  void setDisplay(String display) {
    final wasHidden = formItem.hidden;
    formItem.display = display;
    notifyListeners();
    if (wasHidden != formItem.hidden) {
      _scope?.requestFieldsRebuild();
    }
  }

  ///显隐开关（false 等价 `x-display: hidden`）
  void setVisible(bool visible) {
    setDisplay(visible ? FormDisplay.visible : FormDisplay.hidden);
  }

  ///设置编辑模式（见 [FormPattern]）
  void setPattern(String pattern) {
    formItem.pattern = pattern;
    notifyListeners();
  }

  ///设置必填（同步必填星号与必填校验）
  void setRequired(bool required) {
    formItem.required = required;
    notifyListeners();
  }

  ///设置标题
  void setTitle(String title) {
    formItem.title = title;
    notifyListeners();
  }

  ///合并组件属性（`x-component-props` 层级合并后触发字段重建）
  void setComponentProps(Map props) {
    final merged = <String, dynamic>{};
    final existing = formItem.componentProps;
    if (existing is Map) {
      merged.addAll(existing.cast<String, dynamic>());
    }
    merged.addAll(props.cast<String, dynamic>());
    formItem.componentProps = merged;
    notifyListeners();
    _scope?.requestFieldsRebuild();
  }

  ///运行时注入选项（对应 Formily dataSource）
  void setOptions(List<RadioItem>? items) {
    formItem.options = items;
    notifyListeners();
  }

  ///应用 Schema 补丁（fulfill.schema / 自定义组件类型切换）。
  ///
  ///支持的键：`x-component` / `x-component-props` / `x-decorator` /
  /// `title` / `x-display` / `x-pattern` / `required`。
  void applySchemaPatch(Map schema) {
    final component = schema['x-component'] ?? schema['component'];
    if (component is String && component != formItem.component) {
      formItem.component = component;
    }
    final props = schema['x-component-props'] ?? schema['componentProps'];
    if (props is Map) {
      final merged = <String, dynamic>{};
      final existing = formItem.componentProps;
      if (existing is Map) {
        merged.addAll(existing.cast<String, dynamic>());
      }
      merged.addAll(props.cast<String, dynamic>());
      formItem.componentProps = merged;
    }
    final decorator = schema['x-decorator'];
    if (decorator is String) {
      formItem.decorator = decorator;
    }
    final title = schema['title'];
    if (title is String) {
      formItem.title = title;
    }
    final display = schema['x-display'];
    if (display is String) {
      formItem.display = display;
    }
    final pattern = schema['x-pattern'];
    if (pattern is String) {
      formItem.pattern = pattern;
    }
    final required = schema['required'];
    if (required is bool) {
      formItem.required = required;
    }
    notifyListeners();
    _scope?.requestFieldsRebuild();
  }

}
