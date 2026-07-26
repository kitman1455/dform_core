import 'field_binding.dart';

/// 字段控制器（对应 2.x 的 `DynamicFieldController`）：
/// 宿主侧读写单个字段值，无需持有字段 Widget 引用。
///
/// ```dart
/// final ctrl = DFormFieldController<List<Member>>();
/// MultiEditPickerField(controller: ctrl, ...);
/// ctrl.updateValue(members); // 赋值并触发 valueChanged
/// ```
class DFormFieldController<T> {
  DFormFieldBinding<T>? _binding;

  ///字段未挂载期间的暂存值，挂载后回放
  bool _hasPendingValue = false;
  T? _pendingValue;

  ///字段挂载时由 DFormFieldHost 调用
  void attach(DFormFieldBinding<T> binding) {
    _binding = binding;
    if (_hasPendingValue) {
      binding.setValue(_pendingValue);
      _hasPendingValue = false;
      _pendingValue = null;
    }
  }

  ///字段卸载时由 DFormFieldHost 调用
  void detach(DFormFieldBinding<T> binding) {
    if (identical(_binding, binding)) {
      _binding = null;
    }
  }

  ///当前字段值
  T? get value => _binding != null ? _binding!.value : _pendingValue;

  ///静默赋值（不触发 valueChanged 回调）
  void setValue(T? newValue) {
    final binding = _binding;
    if (binding != null) {
      binding.setValue(newValue);
    } else {
      _pendingValue = newValue;
      _hasPendingValue = true;
    }
  }

  ///赋值并触发 valueChanged 回调（2.x `updateValue` 语义）
  void updateValue(T? newValue) {
    final binding = _binding;
    if (binding != null) {
      binding.didChange(newValue);
    } else {
      _pendingValue = newValue;
      _hasPendingValue = true;
    }
  }
}
