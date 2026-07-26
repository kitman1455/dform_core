import 'package:flutter/widgets.dart';

import '../engine/dform_scope.dart';
import '../engine/field_binding.dart';
import '../model/form_item.dart';

/// 字段宿主：管理 [DFormFieldBinding] 生命周期并驱动重建。
///
/// 组合三件套之一：具体字段组件通过本组件接入表单作用域，
/// 自身只需在 [builder] 中渲染内容区，无需继承任何基类。
class DFormFieldHost<T> extends StatefulWidget {
  const DFormFieldHost({
    super.key,
    required this.formItem,
    this.config = const DFormFieldConfig(),
    this.onValueChanged,
    required this.builder,
  });

  final FormItem formItem;

  ///值转换与校验配置
  final DFormFieldConfig<T> config;

  ///值变化回调（字段同步自身输入控制器用）
  final ValueChanged<T?>? onValueChanged;

  ///内容构建器，[DFormFieldBinding] 变化时自动重建
  final Widget Function(BuildContext context, DFormFieldBinding<T> binding)
      builder;

  @override
  State<DFormFieldHost<T>> createState() => _DFormFieldHostState<T>();
}

class _DFormFieldHostState<T> extends State<DFormFieldHost<T>> {
  late DFormFieldBinding<T> _binding;
  DFormScopeState? _attachedScope;

  @override
  void initState() {
    super.initState();
    _binding = DFormFieldBinding<T>(
      formItem: widget.formItem,
      config: widget.config,
      onValueChanged: widget.onValueChanged,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = DFormScope.maybeOf(context);
    if (scope != _attachedScope) {
      _binding.detach();
      if (scope != null) {
        _binding.attach(scope);
      }
      _attachedScope = scope;
    }
  }

  @override
  void dispose() {
    _binding.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: _binding.fieldKey,
      child: ListenableBuilder(
        listenable: _binding,
        builder: (ctx, _) => widget.builder(ctx, _binding),
      ),
    );
  }
}
