import 'package:expressions/expressions.dart';
import 'package:flutter/widgets.dart';

import '../model/form_item.dart';
import '../model/form_reaction.dart';
import '../theme/dform_theme.dart';
import 'dform_scope.dart';
import 'form_validator.dart';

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

/// 字段绑定：值、校验、保存、联动的统一载体（非 Widget）。
///
/// 全部字段组件共用本类，通过 [DFormFieldConfig] 定制行为，
/// 字段 Widget 只负责渲染内容区（组合代替继承）。
///
/// 值写入策略为**即时保存**：[didChange] 时立即写入
/// [DFormScopeState.savedResult]，从根本上消除 2.x
/// `save() async` 覆写 void 带来的提交竞态。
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

  DFormScopeState? _scope;
  T? _value;
  String? _errorText;
  bool _disposed = false;

  ///联动表达式（懒解析）
  Expression? _reactionExpression;
  FieldValueListener? _reactionListener;
  static const ExpressionEvaluator _evaluator = ExpressionEvaluator();

  T? get value => _value;

  String? get errorText => _errorText;

  bool get hasError => _errorText != null;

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

  ///挂载到表单作用域：注册、初始化取值、订阅联动
  void attach(DFormScopeState scopeState) {
    _scope = scopeState;
    scopeState.register(this);
    _initValue();
    _setupReaction();
  }

  ///从作用域卸载
  void detach() {
    final listener = _reactionListener;
    if (listener != null) {
      _scope?.removeValueChangedListener(listener);
      _reactionListener = null;
    }
    _scope?.unregister(this);
    _scope = null;
  }

  @override
  void dispose() {
    detach();
    _disposed = true;
    super.dispose();
  }

  void _initValue() {
    final name = formItem.name;
    final saved = name != null ? _scope?.savedResult[name] : null;
    if (!isEmptyFormValue(saved)) {
      _value = _parse(saved);
    } else if (!isEmptyFormValue(formItem.defaultValue)) {
      // 修复 2.x fillFirstValue 条件写反：仅在无已保存值时回填默认值
      _value = _parse(formItem.defaultValue);
      _writeSaved();
    }
  }

  T? _parse(dynamic saved) {
    final transform = config.parseTransform;
    if (transform != null) {
      return transform(saved);
    }
    return saved is T ? saved : null;
  }

  ///用户输入引发的值变化：更新值、即时保存、广播、增量校验
  void didChange(T? newValue) {
    if (_disposed) {
      return;
    }
    _value = newValue;
    _writeSaved();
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

  ///从 savedResult 重新解析值（控制器直接改结果后同步 UI 用）
  void syncFromSaved() {
    final name = formItem.name;
    if (name == null) {
      return;
    }
    _value = _parse(_scope?.savedResult[name]);
    notifyListeners();
  }

  void _writeSaved() {
    final name = formItem.name;
    if (name != null) {
      _scope?.updateSavedValue(name, savedValue);
    }
  }

  ///同步校验：必填 + 注入的校验器。
  ///
  ///与 2.x 不同：非必填字段的注入校验器同样执行（空值是否放行
  ///由校验器自行判断），保证嵌套子表单等级联校验器在空项时也能级联。
  bool validate() {
    final strings = _scope?.strings ?? const DFormStrings();
    String? error;
    if (formItem.hidden || !formItem.editable) {
      error = null;
    } else if (formItem.require && isEmptyFormValue(savedValue)) {
      error = strings.cannotBeEmpty(formItem.titleWithoutColon);
    } else {
      for (final validator in config.validators) {
        error = validator.validate(_value, formItem, strings);
        if (error != null) {
          break;
        }
      }
    }
    _setError(error);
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
    _setError(error);
    return error == null;
  }

  ///清除错误态
  void clearError() => _setError(null);

  void _setError(String? error) {
    if (_errorText == error) {
      return;
    }
    _errorText = error;
    if (!_disposed) {
      notifyListeners();
    }
  }

  // ---------------- 联动 ----------------

  void _setupReaction() {
    final expValue = formItem.reaction?.fulfill?.state?.value;
    if (expValue == null) {
      return;
    }
    // 清洗 {{ }} 与 $deps. 前缀后交给 expressions 解析
    final cleaned = expValue
        .replaceAll(RegExp(r'\{\{|\}\}'), '')
        .replaceAll(RegExp(r'\$deps\.'), '');
    _reactionExpression = Expression.tryParse(cleaned);
    if (_reactionExpression == null) {
      return;
    }
    final deps = formItem.reaction?.dependencies
            ?.where((element) => element.name != null) ??
        const Iterable<ReactionDependency>.empty();
    final listener = _reactionListener = (name, value) => _applyReaction();
    for (final dep in deps) {
      _scope?.addValueChangedListener(dep.name!, listener);
    }
    _applyReaction();
  }

  void _applyReaction() {
    final expression = _reactionExpression;
    if (expression == null || _disposed) {
      return;
    }
    final context = <String, dynamic>{};
    final deps = formItem.reaction?.dependencies ?? const [];
    for (final dep in deps) {
      final name = dep.name;
      if (name == null) {
        continue;
      }
      dynamic depValue = _scope?.savedResult[name];
      if (depValue is String && depValue.isEmpty) {
        depValue = null;
      }
      context[name] = depValue;
    }
    dynamic result;
    try {
      result = _evaluator.eval(expression, context);
    } catch (error) {
      // 修复 2.x eval 未捕获异常导致渲染中断：表达式失败按空值处理
      assert(() {
        debugPrint('dform_core reaction eval failed: $error');
        return true;
      }());
      result = null;
    }
    final parsed = _parse(result);
    if (parsed != _value) {
      setValue(parsed);
    }
  }
}
