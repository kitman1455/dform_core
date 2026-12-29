import 'package:flutter/widgets.dart';

import '../theme/dform_theme.dart';
import 'dform_controller.dart';
import 'dform_localizations.dart';
import 'dform_effects.dart';
import 'field_binding.dart';

/// 字段值变化监听器。
typedef FieldValueListener = void Function(String name, dynamic value);

/// 字段事件监听器（事件名见 [DFormFieldEvents]）。
///
/// binding 可能为 null：依赖字段未挂载（隐藏字段等）时
/// 仍按字段名派发事件，联动可以继续求值。
typedef FieldEventListener = void Function(
    DFormFieldBinding<dynamic>? binding, String event);

/// 表单状态容器（组合持有，不依赖 Widget 生命周期）。
///
/// 对齐 Formily Form 模型的事件与注册面：
/// * 单一数据源 [savedResult]（即 values）；[initialValues] 为重置快照；
/// * 字段绑定注册表 + 字段事件总线（value/input/init/mount/unmount）；
/// * 嵌套子表单控制器注册表（供路径化读写透传）；
/// * 表单级 [effects] 回调与字段级重建请求。
class DFormScopeState {
  ///全部字段绑定（name -> binding）
  final Map<String, DFormFieldBinding<dynamic>> _bindings = {};

  ///表单结果单一数据源（name -> 保存值），即 Formily 的 values
  final Map<String, dynamic> savedResult = {};

  ///初始值快照（dataSchema + data 注入后的拷贝），供 reset 回滚
  final Map<String, dynamic> initialValues = {};

  ///按字段名订阅的值变化监听（联动依赖用）
  final Map<String, List<FieldValueListener>> _valueListeners = {};

  ///按字段名订阅的字段事件监听（联动触发事件过滤用）
  final Map<String, List<FieldEventListener>> _fieldListeners = {};

  ///嵌套子表单内层控制器注册表（顶层字段名 -> 内层控制器）。
  ///
  ///路径化写值（setValuesIn 之类）先路由到内层控制器，
  ///由内层绑定驱动 UI，再经监听链路自然回写外层。
  final Map<String, DFormController> nestedControllers = {};

  ///任意字段值变化回调（透传给 DForm.fieldValueUpdateListener）
  FieldValueListener? onAnyValueChanged;

  ///生命周期钩子（由 DForm 注入）
  DFormEffects? effects;

  ///字段结构变更回调（fulfill.schema / setComponent 等），
  ///DForm 订阅后重建字段列表
  VoidCallback? onFieldsStructureChanged;

  ///表单整体是否可编辑
  bool editable = true;

  ///宿主上下文（弹窗、取主题用），由 DForm 维护
  BuildContext? hostContext;

  ///当前文案表
  ///
  ///优先级：DFormLocalizations（纯文案注入）> DFormThemeData（旧版，迁移期保留）
  ///> 默认文案。
  DFormStrings get strings {
    final context = hostContext;
    if (context != null && context.mounted) {
      final localized = DFormLocalizations.maybeStringsOf(context);
      if (localized != null) {
        return localized;
      }
      return DFormThemeData.of(context).strings;
    }
    return const DFormStrings();
  }

  ///注册字段绑定，派发 onFieldInit
  void register(DFormFieldBinding<dynamic> binding) {
    final name = binding.formItem.name;
    if (name != null) {
      _bindings[name] = binding;
    }
    _dispatchFieldEvent(name, binding, DFormFieldEvents.init);
    effects?.onFieldInit?.call(binding);
  }

  ///注销字段绑定（仅当仍指向自身时移除，避免重建期误删）
  void unregister(DFormFieldBinding<dynamic> binding) {
    final name = binding.formItem.name;
    _dispatchFieldEvent(name, binding, DFormFieldEvents.unmount);
    effects?.onFieldUnmount?.call(binding);
    if (name != null && _bindings[name] == binding) {
      _bindings.remove(name);
      nestedControllers.remove(name);
    }
  }

  ///全部已注册绑定
  Iterable<DFormFieldBinding<dynamic>> get bindings => _bindings.values;

  ///绑定注册表的键值快照（汇总/查询用）
  Iterable<(String, DFormFieldBinding<dynamic>)> get bindingEntries {
    return _bindings.entries.map((entry) => (entry.key, entry.value));
  }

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

  ///订阅指定字段的指定事件集合（联动触发时机过滤用）
  void addFieldEventListener(
    String name,
    List<String> events,
    FieldEventListener listener,
  ) {
    void wrapped(DFormFieldBinding<dynamic>? binding, String event) {
      if (events.contains(event)) {
        listener(binding, event);
      }
    }
    _fieldEventWrappers[listener] = wrapped;
    _fieldListeners.putIfAbsent(name, () => []).add(wrapped);
  }

  ///移除字段事件监听
  void removeFieldEventListener(FieldEventListener listener) {
    final wrapped = _fieldEventWrappers.remove(listener);
    if (wrapped == null) {
      return;
    }
    for (final listeners in _fieldListeners.values) {
      listeners.remove(wrapped);
    }
  }

  final Map<FieldEventListener, FieldEventListener> _fieldEventWrappers = {};

  ///派发字段事件（值变化 / 输入 / 校验结束等）
  void dispatchFieldEvent(DFormFieldBinding<dynamic> binding, String event) {
    _dispatchFieldEvent(binding.formItem.name, binding, event);
  }

  ///按字段名派发事件（依赖字段未挂载也可派发）
  void _dispatchFieldEvent(
    String? name,
    DFormFieldBinding<dynamic>? binding,
    String event,
  ) {
    if (name == null) {
      return;
    }
    final snapshot = List<FieldEventListener>.of(
      _fieldListeners[name] ?? const [],
    );
    for (final listener in snapshot) {
      listener(binding, event);
    }
  }

  ///注册/注销嵌套子表单内层控制器（由嵌套字段调用）
  void registerNestedController(String name, DFormController? controller) {
    if (controller == null) {
      nestedControllers.remove(name);
    } else {
      nestedControllers[name] = controller;
    }
  }

  ///写入保存值并广播变化（含字段 value 事件与表单级钩子）
  void updateSavedValue(String name, dynamic value,
      {bool fromUserInput = false}) {
    savedResult[name] = value;
    final snapshot = List<FieldValueListener>.of(
      _valueListeners[name] ?? const [],
    );
    final binding = _bindings[name];
    // 值事件按字段名派发：依赖字段未挂载（隐藏字段）时联动仍可求值
    _dispatchFieldEvent(name, binding, DFormFieldEvents.valueChange);
    if (binding != null) {
      effects?.onFieldValueChange?.call(binding);
    }
    for (final listener in snapshot) {
      listener(name, value);
    }
    onAnyValueChanged?.call(name, value);
    effects?.onFormValuesChange?.call(name, value);
    if (binding != null && fromUserInput) {
      _dispatchFieldEvent(name, binding, DFormFieldEvents.inputValueChange);
      effects?.onFieldInputChange?.call(binding);
      effects?.onFormInputChange?.call(name, value);
    }
  }

  ///请求字段结构重建（组件类型/组件属性被运行时改写时调用）
  void requestFieldsRebuild() {
    onFieldsStructureChanged?.call();
  }

  ///清空全部状态（表单重载时调用）
  void reset() {
    savedResult.clear();
    _valueListeners.clear();
    _fieldListeners.clear();
    _fieldEventWrappers.clear();
    nestedControllers.clear();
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
