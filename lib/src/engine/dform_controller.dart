import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../model/form_item.dart';
import '../theme/dform_interactions.dart';
import 'dform_feedback.dart';
import 'dform_scope.dart';
import 'field_binding.dart';
import 'form_path.dart';

/// `setValues` 合并策略（对齐 Formily IFormMergeStrategy 的移动端子集）。
enum MergeStrategy {
  ///整表覆盖：清空后写入新值
  overwrite,

  ///浅合并：同名键覆盖，嵌套 Map 递归合并，其余保留
  merge,
}

/// 表单控制器：取值、赋值、校验、提交、状态操作。
///
/// 对齐 Formily Form 模型（移动端子集）：
/// * `values`（即 [value]）与 `initialValues` 双模型，[reset] 回滚；
/// * 路径化读写：`getValuesIn/setValuesIn/deleteValuesIn`（点路径/下标）；
/// * 字段状态：[setFieldState]/[getFieldState]/[query]；
/// * 校验汇总：[errors]/[warnings]/[valid]；
/// * 嵌套子表单：路径写值自动透传到内层控制器。
///
/// 校验/提交全链路 `await`（修复 2.x `save() async` 覆写 void 的竞态）。
class DFormController {
  DFormScopeState? _scope;
  BuildContext? _hostContext;

  ///DForm 挂载时调用
  void attach(DFormScopeState scope, BuildContext hostContext) {
    _scope = scope;
    _hostContext = hostContext;
  }

  ///DForm 卸载时调用
  void detach() {
    _scope = null;
    _hostContext = null;
  }

  bool get isAttached => _scope != null;

  DFormScopeState? get scope => _scope;

  ///表单结果（拷贝），即 Formily values
  Map<String, dynamic> get value =>
      Map<String, dynamic>.of(_scope?.savedResult ?? const {});

  ///表单结果（剔除空值）
  Map<String, dynamic> get nonNullValue {
    final result = value;
    result.removeWhere((key, v) =>
        v == null || (v is String && v.isEmpty) || (v is Iterable && v.isEmpty));
    return result;
  }

  ///表单结果 Json 串
  String get formValue => jsonEncode(value);

  ///初始值快照（dataSchema + data 注入后的拷贝），供 [reset] 回滚
  Map<String, dynamic> get initialValues =>
      Map<String, dynamic>.of(_scope?.initialValues ?? const {});

  ///按字段名取值
  dynamic getValue(String name) => _scope?.savedResult[name];

  ///按路径取值（`a.b` / `items.0.title`）
  dynamic getValuesIn(String path) => FormPath.getIn(_scope?.savedResult, path);

  ///路径是否存在
  bool existValuesIn(String path) =>
      FormPath.existIn(_scope?.savedResult, path);

  ///按字段名赋值并同步 UI。
  ///
  ///目标是嵌套子表单（值为 Map 且已注册内层控制器）时自动透传，
  ///由内层绑定驱动界面后再回写外层。
  void setValue(String name, dynamic newValue) {
    final scope = _scope;
    if (scope == null) {
      return;
    }
    final nested = scope.nestedControllers[name];
    if (nested != null && newValue is Map) {
      nested.setValues(newValue.cast<String, dynamic>());
      return;
    }
    scope.updateSavedValue(name, newValue);
    scope.findBinding(name)?.syncFromSaved();
  }

  ///按路径赋值（`a.b` / `items.0.title`）。
  ///
  ///根字段为嵌套子表单时透传内层控制器；否则写入结果树
  ///并同步受影响的已挂载绑定。
  void setValuesIn(String path, dynamic value) {
    final scope = _scope;
    if (scope == null || path.isEmpty) {
      return;
    }
    final root = path.split('.').first;
    final nested = scope.nestedControllers[root];
    if (nested != null && root != path) {
      final rest = path.substring(root.length + 1);
      // 双写：内层控制器驱动已挂载字段 UI，
      // 外层值树兜底目标项未挂载时的取值与重建
      nested.setValuesIn(rest, value);
      FormPath.setIn(scope.savedResult, path, value);
      _syncAffected(scope, root);
      return;
    }
    FormPath.setIn(scope.savedResult, path, value);
    _syncAffected(scope, path);
  }

  ///按路径删除
  void deleteValuesIn(String path) {
    final scope = _scope;
    if (scope == null || path.isEmpty) {
      return;
    }
    final root = path.split('.').first;
    final nested = scope.nestedControllers[root];
    if (nested != null && root != path) {
      final rest = path.substring(root.length + 1);
      nested.deleteValuesIn(rest);
      FormPath.deleteIn(scope.savedResult, path);
      _syncAffected(scope, root);
      return;
    }
    FormPath.deleteIn(scope.savedResult, path);
    _syncAffected(scope, path);
  }

  ///批量赋值。
  ///
  ///[strategy] 为 [MergeStrategy.overwrite] 时清空后整表写入；
  ///为 [MergeStrategy.merge] 时同名键覆盖、嵌套 Map 递归合并。
  void setValues(Map<String, dynamic> values,
      {MergeStrategy strategy = MergeStrategy.merge}) {
    final scope = _scope;
    if (scope == null) {
      return;
    }
    if (strategy == MergeStrategy.overwrite) {
      scope.savedResult.clear();
    }
    values.forEach((name, value) {
      if (strategy == MergeStrategy.merge &&
          value is Map &&
          scope.savedResult[name] is Map &&
          scope.nestedControllers[name] == null) {
        final merged = _deepMerge(
          Map<String, dynamic>.from(scope.savedResult[name] as Map),
          value.cast<String, dynamic>(),
        );
        scope.savedResult[name] = merged;
        scope.findBinding(name)?.syncFromSaved();
        return;
      }
      setValue(name, value);
    });
  }

  Map<String, dynamic> _deepMerge(
      Map<String, dynamic> base, Map<String, dynamic> patch) {
    final result = Map<String, dynamic>.of(base);
    patch.forEach((key, value) {
      final existing = result[key];
      if (existing is Map && value is Map) {
        result[key] = _deepMerge(
          Map<String, dynamic>.from(existing),
          value.cast<String, dynamic>(),
        );
      } else {
        result[key] = value;
      }
    });
    return result;
  }

  ///路径写入后同步受影响绑定（根字段名匹配即整字段重解析）
  void _syncAffected(DFormScopeState scope, String path) {
    final root = path.split('.').first;
    final binding = scope.findBinding(root);
    if (binding != null) {
      binding.syncFromSaved();
    }
  }

  ///重置表单：恢复 [initialValues]（[forceClear] 为 true 时清空）。
  ///
  ///恢复后同步全部绑定并清除反馈；嵌套子表单逐层透传。
  Future<void> reset({bool forceClear = false}) async {
    final scope = _scope;
    if (scope == null) {
      return;
    }
    final restored = forceClear
        ? <String, dynamic>{}
        : Map<String, dynamic>.of(scope.initialValues);
    setValues(restored, strategy: MergeStrategy.overwrite);
    for (final binding in List.of(scope.bindings)) {
      binding.clearError();
    }
    scope.effects?.onFormReset?.call();
  }

  ///写字段状态（对应 Formily setFieldState）。
  ///
  ///```dart
  ///form.setFieldState('extra', (field) {
  ///  field.setVisible(false);
  ///  field.setRequired(true);
  ///});
  ///```
  void setFieldState(
      String name, void Function(DFormFieldBinding<dynamic> field) mutator) {
    final field = _scope?.findBinding(name);
    if (field == null) {
      return;
    }
    mutator(field);
  }

  ///读字段状态（对应 Formily getFieldState）
  DFormFieldBinding<dynamic>? getFieldState(String name) =>
      _scope?.findBinding(name);

  ///按字段名查找绑定（上层扩展组件用）
  DFormFieldBinding<dynamic>? findBinding(String name) =>
      _scope?.findBinding(name);

  ///路径模式查询字段（`*` 单段通配 / `**` 多段通配）。
  ///
  ///返回匹配的已挂载绑定集合，对应 Formily query。
  List<DFormFieldBinding<dynamic>> query(String pattern) {
    final scope = _scope;
    if (scope == null) {
      return const [];
    }
    if (!pattern.contains('*')) {
      final binding = scope.findBinding(pattern);
      return binding == null ? const [] : [binding];
    }
    return [
      for (final entry in scope.bindingEntries)
        if (FormPath.matches(pattern, entry.$1)) entry.$2,
    ];
  }

  ///错误汇总：字段名 -> 错误文案
  Map<String, String> get errors => {
        for (final entry in _scope?.bindingEntries ?? const <(String, DFormFieldBinding<dynamic>)>[])
          if (entry.$2.errorText != null) entry.$1: entry.$2.errorText!,
      };

  ///警告汇总：字段名 -> 警告文案
  Map<String, String> get warnings => {
        for (final entry in _scope?.bindingEntries ?? const <(String, DFormFieldBinding<dynamic>)>[])
          if (entry.$2.warningText != null) entry.$1: entry.$2.warningText!,
      };

  ///当前是否全部通过（warning 不阻断）
  bool get valid => errors.isEmpty;

  ///同步校验全部字段。
  ///
  ///[scrollToError] 校验失败时滚动到第一个错误字段；
  ///[showMessage] 校验失败时弹出整体提示。
  bool validate({bool scrollToError = true, bool showMessage = true}) {
    final scope = _scope;
    if (scope == null) {
      return false;
    }
    DFormFieldBinding<dynamic>? firstError;
    for (final binding in scope.bindings) {
      final passed = binding.validate();
      if (!passed) {
        firstError ??= binding;
      }
    }
    scope.effects?.onFormValidateEnd?.call(firstError == null);
    if (firstError != null) {
      _onValidateFailed(firstError, scrollToError, showMessage);
      return false;
    }
    return true;
  }

  ///异步校验全部字段（逐个 await，全部通过返回 true）
  Future<bool> validateAsync(
      {bool scrollToError = true, bool showMessage = true}) async {
    final scope = _scope;
    if (scope == null) {
      return false;
    }
    DFormFieldBinding<dynamic>? firstError;
    for (final binding in List.of(scope.bindings)) {
      final passed = await binding.validateAsync();
      if (!passed) {
        firstError ??= binding;
      }
    }
    if (firstError != null) {
      _onValidateFailed(firstError, scrollToError, showMessage);
      return false;
    }
    return true;
  }

  ///提交：同步校验 + 异步校验，全部通过返回 true。
  ///
  ///值采用即时保存策略，无需额外 save 步骤。
  Future<bool> submit({bool scrollToError = true, bool showMessage = true}) async {
    final scope = _scope;
    if (scope == null) {
      return false;
    }
    scope.effects?.onFormSubmitStart?.call();
    final passed = await _submitPipeline(scrollToError, showMessage);
    scope.effects?.onFormSubmitEnd?.call(passed);
    return passed;
  }

  Future<bool> _submitPipeline(bool scrollToError, bool showMessage) async {
    final scope = _scope!;
    final syncPassed = validate(scrollToError: scrollToError, showMessage: showMessage);
    if (!syncPassed) {
      scope.effects?.onFormSubmitValidateFailed?.call();
      return false;
    }
    scope.effects?.onFormSubmitValidateSuccess?.call();
    if (!await validateAsync(scrollToError: scrollToError, showMessage: showMessage)) {
      scope.effects?.onFormSubmitValidateFailed?.call();
      return false;
    }
    return true;
  }

  ///清除全部反馈（错误与警告）
  void clearErrors() {
    for (final binding in _scope?.bindings ?? const <DFormFieldBinding>[]) {
      binding.clearError();
    }
  }

  ///当前处于错误态的字段
  List<FormItem> get errorFields => [
        for (final binding in _scope?.bindings ?? const <DFormFieldBinding>[])
          if (binding.hasError) binding.formItem,
      ];

  void _onValidateFailed(
    DFormFieldBinding<dynamic> firstError,
    bool scrollToError,
    bool showMessage,
  ) {
    final context = _hostContext;
    if (showMessage && context != null && context.mounted) {
      final strings = _scope?.strings;
      if (strings != null) {
        final message = strings.checkPrompt;
        final feedback = DFormFeedback.instance;
        if (feedback != null) {
          feedback.showMessage(context, message);
        } else {
          // 过渡期回退：实现层尚未安装 DFormFeedback 时保持旧行为
          DFormInteractions.instance.showMessage(context, message);
        }
      }
    }
    if (scrollToError) {
      final errorContext = firstError.fieldKey.currentContext;
      if (errorContext != null) {
        // 基于字段自身 context 定位，替代 2.x 手工计算 offset
        Scrollable.ensureVisible(
          errorContext,
          duration: const Duration(milliseconds: 240),
          alignment: 0.1,
        );
      }
    }
  }
}
