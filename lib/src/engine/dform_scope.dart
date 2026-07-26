import 'package:flutter/widgets.dart';

import '../theme/dform_theme.dart';
import 'field_binding.dart';

/// 字段值变化监听器。
typedef FieldValueListener = void Function(String name, dynamic value);

/// 表单状态容器（组合持有，不依赖 Widget 生命周期）。
///
/// 对应 2.x 的 `DynamicSharedForm` + `DynamicFormState` 内部散落的
/// `_states`/`_savedResult`/`_listeners` 三份状态，收敛为单一对象，
/// 单一数据源为 [savedResult]。
class DFormScopeState {
  ///全部字段绑定（name -> binding）
  final Map<String, DFormFieldBinding<dynamic>> _bindings = {};

  ///表单结果单一数据源（name -> 保存值）
  final Map<String, dynamic> savedResult = {};

  ///按字段名订阅的值变化监听（联动依赖用）
  final Map<String, List<FieldValueListener>> _valueListeners = {};

  ///任意字段值变化回调（透传给 DForm.fieldValueUpdateListener）
  FieldValueListener? onAnyValueChanged;

  ///表单整体是否可编辑
  bool editable = true;

  ///宿主上下文（弹窗、取主题用），由 DForm 维护
  BuildContext? hostContext;

  ///当前文案表
  DFormStrings get strings {
    final context = hostContext;
    if (context != null && context.mounted) {
      return DFormThemeData.of(context).strings;
    }
    return const DFormStrings();
  }

  ///注册字段绑定
  void register(DFormFieldBinding<dynamic> binding) {
    final name = binding.formItem.name;
    if (name != null) {
      _bindings[name] = binding;
    }
  }

  ///注销字段绑定（仅当仍指向自身时移除，避免重建期误删）
  void unregister(DFormFieldBinding<dynamic> binding) {
    final name = binding.formItem.name;
    if (name != null && _bindings[name] == binding) {
      _bindings.remove(name);
    }
  }

  ///全部已注册绑定
  Iterable<DFormFieldBinding<dynamic>> get bindings => _bindings.values;

  ///按字段名查找绑定
  DFormFieldBinding<dynamic>? findBinding(String name) => _bindings[name];

  ///订阅指定字段的值变化
  void addValueChangedListener(String name, FieldValueListener listener) {
    _valueListeners.putIfAbsent(name, () => []).add(listener);
  }

  ///移除监听（所有字段名下均移除）
  void removeValueChangedListener(FieldValueListener listener) {
    for (final listeners in _valueListeners.values) {
      listeners.remove(listener);
    }
  }

  ///写入保存值并广播变化
  void updateSavedValue(String name, dynamic value) {
    savedResult[name] = value;
    final snapshot = List<FieldValueListener>.of(
      _valueListeners[name] ?? const [],
    );
    for (final listener in snapshot) {
      listener(name, value);
    }
    onAnyValueChanged?.call(name, value);
  }

  ///清空全部状态（表单重载时调用）
  void reset() {
    savedResult.clear();
    _valueListeners.clear();
  }
}

/// 供字段子树访问 [DFormScopeState] 的 InheritedWidget。
///
/// 使用自增 [generation] 判断刷新（2.x 中 `mapEquals` 比较同一引用
/// 恒为 true 的问题在此修复）。
class DFormScope extends InheritedWidget {
  const DFormScope({
    super.key,
    required this.scope,
    required this.generation,
    required super.child,
  });

  final DFormScopeState scope;

  ///表单重载代次，重载后自增触发子树刷新
  final int generation;

  static DFormScopeState? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<DFormScope>()
        ?.scope;
  }

  static DFormScopeState of(BuildContext context) {
    final scope = maybeOf(context);
    assert(scope != null, 'DFormScope not found: 字段组件必须置于 DForm 内部');
    return scope!;
  }

  @override
  bool updateShouldNotify(DFormScope oldWidget) {
    return generation != oldWidget.generation || scope != oldWidget.scope;
  }
}
