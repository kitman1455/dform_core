import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../model/form_item.dart';
import '../theme/dform_interactions.dart';
import 'dform_scope.dart';
import 'field_binding.dart';

/// 表单控制器：取值、赋值、校验、提交。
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

  ///表单结果（拷贝）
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

  ///按字段名取值
  dynamic getValue(String name) => _scope?.savedResult[name];

  ///按字段名赋值并同步 UI
  void setValue(String name, dynamic newValue) {
    final scope = _scope;
    if (scope == null) {
      return;
    }
    scope.updateSavedValue(name, newValue);
    scope.findBinding(name)?.syncFromSaved();
  }

  ///按字段名查找绑定（上层扩展组件用）
  DFormFieldBinding<dynamic>? findBinding(String name) =>
      _scope?.findBinding(name);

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
    if (!validate(scrollToError: scrollToError, showMessage: showMessage)) {
      return false;
    }
    return validateAsync(scrollToError: scrollToError, showMessage: showMessage);
  }

  ///清除全部错误态
  void clearErrors() {
    for (final binding in _scope?.bindings ?? const <DFormFieldBinding>[]) {
      binding.clearError();
    }
  }

  void _onValidateFailed(
    DFormFieldBinding<dynamic> firstError,
    bool scrollToError,
    bool showMessage,
  ) {
    final context = _hostContext;
    if (showMessage && context != null && context.mounted) {
      final strings = _scope?.strings;
      if (strings != null) {
        DFormInteractions.instance.showMessage(context, strings.checkPrompt);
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

  ///当前处于错误态的字段
  List<FormItem> get errorFields => [
        for (final binding in _scope?.bindings ?? const <DFormFieldBinding>[])
          if (binding.hasError) binding.formItem,
      ];
}
