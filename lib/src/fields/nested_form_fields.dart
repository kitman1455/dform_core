/// 嵌套子表单字段（对应 2.x `SingleChildFormField` /
/// `MultiChildFormItemField` / `MultiChildFormField` 三件套）。
///
/// 组合实现：字段值为 Map / List&lt;Map&gt;，内容区内嵌独立 [DForm]，
/// 内层字段注册到内层作用域，值变化即时写回外层绑定；
/// 校验通过 [DFormFieldConfig] 注入级联到内层控制器，不再覆写基类。
library;

import 'dart:math';

import 'package:flutter/material.dart';

import '../engine/dform.dart';
import '../engine/dform_controller.dart';
import '../engine/dform_scope.dart';
import '../engine/field_binding.dart';
import '../engine/field_controller.dart';
import '../engine/form_validator.dart';
import '../model/form_item.dart';
import '../theme/dform_interactions.dart';
import '../theme/dform_theme.dart';
import 'field_host.dart';

/// 嵌套列表整体布局生成器（对应 2.x `MultiChildFormBuilder`）。
typedef DFormNestedListBuilder = Widget Function(
    BuildContext context, List<Widget> children);

/// 嵌套列表单项内容生成器（对应 2.x `MultiChildItemBuilder`）。
typedef DFormNestedItemBuilder = Widget Function(
    BuildContext context, int index, Map<String, dynamic> node);

/// 嵌套列表控制器：在字段控制器基础上追加增删能力
/// （对应 2.x `MultiChildFormControllerExt` 扩展）。
class DFormNestedListController
    extends DFormFieldController<List<Map<String, dynamic>>> {
  _DFormNestedListFieldState? _listState;

  ///末尾新增一项
  void append() => _listState?.append();

  ///移除 [index] 位置项（弹确认框）
  void removeAt(int index) => _listState?.remove(index);

  ///2.x 命名别名，等价 [append]
  void add() => append();

  ///2.x 命名别名，等价 [removeAt]
  void removeValue(int index) => removeAt(index);

  ///在 [index] 位置插入一项
  void insert(int index, [Map<String, dynamic>? item]) =>
      _listState?.insert(index, item);

  ///移动项（对齐 Formily ArrayField.move）
  void move(int fromIndex, int toIndex) => _listState?.move(fromIndex, toIndex);

  ///交换两项位置
  void swap(int indexA, int indexB) => _listState?.swap(indexA, indexB);

  ///项上移一位
  void moveUp(int index) => _listState?.moveUp(index);

  ///项下移一位
  void moveDown(int index) => _listState?.moveDown(index);

  ///清空全部项
  void clear() => _listState?.clear();
}

/// 单个嵌套子表单字段（对应 2.x `SingleChildFormField`）。
///
/// 值为 `Map<String, dynamic>`，标题在上、子表单在下；
/// 子表单布局由 [builder] 提供（直接摆放字段组件）。
class DFormNestedFormField extends StatefulWidget {
  const DFormNestedFormField({
    super.key,
    required this.formItem,
    this.builder,
    this.items,
    this.initialValue,
    this.permissions,
    this.fieldValueListener,
    this.controller,
  });

  final FormItem formItem;

  ///子表单字段模板（Schema `type: object` 自动路由时传入；
  ///与 [builder] 二选一，同时传入时 builder 决定布局）
  final List<FormItem>? items;

  ///子表单布局生成器（对应 2.x `childBuilder`）；
  ///与 [items] 二选一，同时传入时 builder 决定布局
  final DFormChildBuilder? builder;

  ///初始值（外层作用域已有值时优先）
  final Map<String, dynamic>? initialValue;

  ///子表单字段权限
  final List<FormItemPermission>? permissions;

  ///子表单任意字段值变化监听
  final FieldValueListener? fieldValueListener;

  final DFormFieldController<Map<String, dynamic>>? controller;

  @override
  State<DFormNestedFormField> createState() => _DFormNestedFormFieldState();
}

class _DFormNestedFormFieldState extends State<DFormNestedFormField> {
  final DFormController _innerCtrl = DFormController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 注册内层控制器：供外层路径化读写（setValuesIn 等）透传
    final scope = DFormScope.maybeOf(context);
    final name = widget.formItem.name;
    if (scope != null && name != null) {
      scope.registerNestedController(name, _innerCtrl);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DFormFieldHost<Map<String, dynamic>>(
      formItem: widget.formItem,
      controller: widget.controller,
      config: DFormFieldConfig<Map<String, dynamic>>(
        parseTransform: castFormValueMap,
        validators: [_NestedFormValidator(_innerCtrl)],
        asyncValidator: (value, item) => cascadeValidateAsync(_innerCtrl),
      ),
      builder: (context, binding) {
        return _NestedFieldFrame(
          formItem: widget.formItem,
          errorText: binding.errorText,
          child: _buildInnerForm(binding),
        );
      },
    );
  }

  Widget _buildInnerForm(DFormFieldBinding<Map<String, dynamic>> binding) {
    return DForm(
      controller: _innerCtrl,
      permissions: widget.permissions,
      editable: binding.editable,
      scrollable: false,
      items: widget.items,
      data: binding.value ?? widget.initialValue,
      builder: widget.builder,
      loadingBuilder: (_) => const SizedBox.shrink(),
      fieldValueUpdateListener: (name, value) {
        binding.didChange(_innerCtrl.value);
        widget.fieldValueListener
            ?.call(widget.formItem.name ?? name, binding.value);
      },
    );
  }
}

/// 嵌套列表单项字段（对应 2.x `MultiChildFormItemField`）。
///
/// 无标题骨架，仅渲染内嵌子表单；由 [DFormNestedListField] 内部
/// 逐项创建，也可单独使用。
class DFormNestedItemField extends StatefulWidget {
  const DFormNestedItemField({
    super.key,
    required this.formItem,
    this.builder,
    this.items,
    this.initialValue,
    this.permissions,
    this.fieldValueListener,
    this.controller,
  });

  final FormItem formItem;

  ///子表单布局生成器（对应 2.x `childBuilder`）；
  ///与 [items] 二选一，同时传入时 builder 决定布局
  final DFormChildBuilder? builder;

  ///子表单字段模板（Schema `type: array` 自动路由时传入）
  final List<FormItem>? items;

  final Map<String, dynamic>? initialValue;

  final List<FormItemPermission>? permissions;

  final FieldValueListener? fieldValueListener;

  final DFormFieldController<Map<String, dynamic>>? controller;

  @override
  State<DFormNestedItemField> createState() => _DFormNestedItemFieldState();
}

class _DFormNestedItemFieldState extends State<DFormNestedItemField> {
  final DFormController _innerCtrl = DFormController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 注册内层控制器（name 为项索引）：数组项路径化读写透传
    final scope = DFormScope.maybeOf(context);
    final name = widget.formItem.name;
    if (scope != null && name != null) {
      scope.registerNestedController(name, _innerCtrl);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DFormFieldHost<Map<String, dynamic>>(
      formItem: widget.formItem,
      controller: widget.controller,
      config: DFormFieldConfig<Map<String, dynamic>>(
        parseTransform: castFormValueMap,
        validators: [_NestedFormValidator(_innerCtrl)],
        asyncValidator: (value, item) => cascadeValidateAsync(_innerCtrl),
      ),
      builder: (context, binding) {
        return DForm(
          controller: _innerCtrl,
          permissions: widget.permissions,
          editable: binding.editable,
          scrollable: false,
          items: widget.items,
          data: binding.value ?? widget.initialValue,
          builder: widget.builder,
          loadingBuilder: (_) => const SizedBox.shrink(),
          fieldValueUpdateListener: (name, value) {
            binding.didChange(_innerCtrl.value);
            widget.fieldValueListener
                ?.call(widget.formItem.name ?? name, binding.value);
          },
        );
      },
    );
  }
}

/// 可增删的嵌套子表单列表字段（对应 2.x `MultiChildFormField`）。
///
/// 值为 `List<Map<String, dynamic>>`，每项渲染为一个
/// [DFormNestedItemField]；支持数量上下限、自动补足最小项数、
/// 新增按钮与移除确认（交互经 [DFormInteractions] 注入点）。
class DFormNestedListField extends StatefulWidget {
  const DFormNestedListField({
    super.key,
    required this.formItem,
    this.childItemBuilder,
    this.childItems,
    this.childFormBuilder,
    this.minLimitNum,
    this.maxLimitNum,
    this.permissions,
    this.fieldValueListener,
    this.controller,
    this.onAppend,
    this.onRemove,
    this.showAppendBtn = true,
    this.appendBtnText,
    this.fillInitialValue = true,
  })  : assert(maxLimitNum == null || maxLimitNum > 0, 'maxLimitNum必须大于0'),
        // 修复 2.x 断言消息与条件不符（OPTIMIZATION 3.7）
        assert(minLimitNum == null || minLimitNum >= 0, 'minLimitNum必须>=0'),
        assert(
          minLimitNum == null || maxLimitNum == null || minLimitNum <= maxLimitNum,
          'minLimitNum必须小于等于maxLimitNum',
        );

  final FormItem formItem;

  ///单项内容生成器；为空且提供了 [childItems] 时按模板渲染
  final DFormNestedItemBuilder? childItemBuilder;

  ///数组项字段模板（Schema `type: array` 自动路由时传入）
  final List<FormItem>? childItems;

  ///列表整体布局生成器，缺省纵向排列
  final DFormNestedListBuilder? childFormBuilder;

  ///最少项数（与必填状态取较大者）
  final int? minLimitNum;

  ///最多项数，null 不限制
  final int? maxLimitNum;

  ///子表单字段权限
  final List<FormItemPermission>? permissions;

  ///子表单任意字段值变化监听
  final FieldValueListener? fieldValueListener;

  ///字段控制器；传入 [DFormNestedListController] 可获得增删能力
  final DFormFieldController<List<Map<String, dynamic>>>? controller;

  ///新增后回调
  final VoidCallback? onAppend;

  ///移除后回调，参数为被移除项索引
  final void Function(int index)? onRemove;

  ///是否显示新增按钮
  final bool showAppendBtn;

  ///新增按钮文案，缺省取主题文案表
  final String? appendBtnText;

  ///可编辑且无值时是否自动补足最小项数
  final bool fillInitialValue;

  @override
  State<DFormNestedListField> createState() => _DFormNestedListFieldState();
}

class _DFormNestedListFieldState extends State<DFormNestedListField> {
  ///承载各项字段的内层控制器（name 为项索引）
  final DFormController _itemsCtrl = DFormController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 注册内层控制器：数组项路径化读写（setValuesIn('field.0.x') 等）透传
    final scope = DFormScope.maybeOf(context);
    final name = widget.formItem.name;
    if (scope != null && name != null) {
      scope.registerNestedController(name, _itemsCtrl);
    }
  }

  DFormFieldBinding<List<Map<String, dynamic>>>? _binding;

  ///项重排代次：移除后自增，强制各项以新初值重建
  int _reloadTick = 0;

  ///已构建的值版本：外部整体替换（syncFromSaved）时下一帧重建各项
  int _builtRevision = -1;

  bool _autoFillScheduled = false;

  ///最少项数：显式下限、协议 minItems 与必填状态取较大者
  int get _minLimitNum => max(
        widget.minLimitNum ?? _propsLimit('minItems') ?? 0,
        widget.formItem.require ? 1 : 0,
      );

  ///最多项数：显式上限与协议 maxItems 取较小者
  int? get _maxLimitNum => _minOf(widget.maxLimitNum, _propsLimit('maxItems'));

  int? _propsLimit(String key) {
    final props = widget.formItem.componentProps;
    final value = props?[key];
    if (value is int && value > 0) {
      return value;
    }
    return null;
  }

  static int? _minOf(int? a, int? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a < b ? a : b;
  }

  DFormNestedListController? get _listController {
    final controller = widget.controller;
    return controller is DFormNestedListController ? controller : null;
  }

  @override
  void initState() {
    super.initState();
    _listController?._listState = this;
  }

  @override
  void didUpdateWidget(DFormNestedListField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      final old = oldWidget.controller;
      if (old is DFormNestedListController && identical(old._listState, this)) {
        old._listState = null;
      }
      _listController?._listState = this;
    }
  }

  @override
  void dispose() {
    final controller = _listController;
    if (controller != null && identical(controller._listState, this)) {
      controller._listState = null;
    }
    super.dispose();
  }

  List<Map<String, dynamic>> get _items =>
      List<Map<String, dynamic>>.of(_binding?.value ?? const []);

  ///末尾新增一项
  void append() {
    final binding = _binding;
    if (binding == null || !binding.editable) {
      return;
    }
    final limit = _maxLimitNum;
    final items = _items;
    if (limit != null && items.length >= limit) {
      final context = this.context;
      if (context.mounted) {
        DFormInteractions.instance
            .showMessage(context, DFormThemeData.of(context).strings.maxItems(limit));
      }
      return;
    }
    items.add(<String, dynamic>{});
    binding.didChange(items);
    widget.onAppend?.call();
  }

  ///在 [index] 位置插入一项（不弹确认）
  void insert(int index, [Map<String, dynamic>? item]) {
    final binding = _binding;
    if (binding == null || !binding.editable) {
      return;
    }
    final limit = _maxLimitNum;
    final items = _items;
    if (limit != null && items.length >= limit) {
      final context = this.context;
      if (context.mounted) {
        DFormInteractions.instance
            .showMessage(context, DFormThemeData.of(context).strings.maxItems(limit));
      }
      return;
    }
    items.insert(index.clamp(0, items.length), item ?? <String, dynamic>{});
    setState(() => _reloadTick++);
    binding.didChange(items);
    widget.onAppend?.call();
  }

  ///移动项（[fromIndex] -> [toIndex]，对齐 Formily ArrayField.move）
  void move(int fromIndex, int toIndex) {
    final binding = _binding;
    final items = _items;
    if (binding == null ||
        !binding.editable ||
        fromIndex < 0 ||
        fromIndex >= items.length ||
        toIndex < 0 ||
        toIndex >= items.length ||
        fromIndex == toIndex) {
      return;
    }
    final item = items.removeAt(fromIndex);
    items.insert(toIndex, item);
    setState(() => _reloadTick++);
    binding.didChange(items);
  }

  ///交换两项位置
  void swap(int indexA, int indexB) => move(indexA, indexB);

  ///项上移一位
  void moveUp(int index) => move(index, index - 1);

  ///项下移一位
  void moveDown(int index) => move(index, index + 1);

  ///清空全部项（受最小项数约束）
  void clear() {
    final binding = _binding;
    if (binding == null || !binding.editable || _minLimitNum > 0) {
      return;
    }
    setState(() => _reloadTick++);
    binding.didChange(<Map<String, dynamic>>[]);
  }

  ///移除 [index] 位置项（弹确认框）
  Future<void> remove(int index) async {
    final binding = _binding;
    final items = _items;
    if (binding == null || index < 0 || index >= items.length) {
      return;
    }
    final strings = DFormThemeData.of(context).strings;
    if (_minLimitNum > 0 && items.length <= _minLimitNum) {
      DFormInteractions.instance.showMessage(
        context,
        strings.minItems(widget.formItem.titleWithoutColon, _minLimitNum),
      );
      return;
    }
    final confirmed = await DFormInteractions.instance
        .confirm(context, message: strings.removeConfirm);
    if (!confirmed || !mounted) {
      return;
    }
    items.removeAt(index);
    // 索引前移后逐项重写内层结果，再整体重建，避免新项读到移除前的旧值
    for (var i = 0; i < items.length; i++) {
      _itemsCtrl.setValue('$i', Map<String, dynamic>.of(items[i]));
    }
    _itemsCtrl.setValue('${items.length}', null);
    setState(() => _reloadTick++);
    binding.didChange(items);
    widget.onRemove?.call(index);
  }

  ///可编辑且无值时补足最小项数（对应 2.x `_addIfPossible`）
  void _scheduleAutoFill() {
    if (_autoFillScheduled || !widget.fillInitialValue || _minLimitNum <= 0) {
      return;
    }
    _autoFillScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final binding = _binding;
      if (binding == null ||
          !binding.editable ||
          (binding.value?.isNotEmpty ?? false)) {
        return;
      }
      binding.didChange(
        List.generate(_minLimitNum, (_) => <String, dynamic>{}),
      );
      widget.onAppend?.call();
    });
  }

  ///内层任意项变化后重组列表值写回外层
  void _syncItemsToBinding(int length) {
    final binding = _binding;
    if (binding == null) {
      return;
    }
    final items = _items;
    for (var i = 0; i < min(length, items.length); i++) {
      final itemValue = castFormValueMap(_itemsCtrl.getValue('$i'));
      if (itemValue != null) {
        items[i] = itemValue;
      }
    }
    binding.didChange(items);
    widget.fieldValueListener
        ?.call(widget.formItem.name ?? '$this', binding.value);
  }

  @override
  Widget build(BuildContext context) {
    return DFormFieldHost<List<Map<String, dynamic>>>(
      formItem: widget.formItem,
      controller: widget.controller,
      config: DFormFieldConfig<List<Map<String, dynamic>>>(
        parseTransform: castFormValueMapList,
        validators: [_NestedFormValidator(_itemsCtrl)],
        asyncValidator: (value, item) => cascadeValidateAsync(_itemsCtrl),
      ),
      builder: (context, binding) {
        _binding = binding;
        _scheduleRemountIfReplaced(binding);
        _scheduleAutoFill();
        return _NestedFieldFrame(
          formItem: widget.formItem,
          errorText: binding.errorText,
          child: _buildList(context, binding),
        );
      },
    );
  }

  ///值被外部整体替换时（controller.setValue / setValuesIn 同步），
  ///下一帧重建各项以回放新初值（用户输入路径不变，不触发）
  void _scheduleRemountIfReplaced(
      DFormFieldBinding<List<Map<String, dynamic>>> binding) {
    if (binding.valueRevision == _builtRevision) {
      return;
    }
    final firstBuild = _builtRevision < 0;
    _builtRevision = binding.valueRevision;
    if (firstBuild) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _reloadTick++);
      }
    });
  }

  Widget _buildList(BuildContext context,
      DFormFieldBinding<List<Map<String, dynamic>>> binding) {
    final theme = DFormThemeData.of(context);
    final items = binding.value ?? const [];
    return DForm(
      controller: _itemsCtrl,
      editable: binding.editable,
      scrollable: false,
      loadingBuilder: (_) => const SizedBox.shrink(),
      fieldValueUpdateListener: (name, value) => _syncItemsToBinding(items.length),
      builder: (_, __) {
        final forms = <Widget>[
          for (var index = 0; index < items.length; index++)
            KeyedSubtree(
              key: ValueKey('${_reloadTick}_$index'),
              child: DFormNestedItemField(
                formItem: FormItem(
                  name: '$index',
                  title: '${widget.formItem.titleWithoutColon}-[$index]',
                ),
                initialValue: Map<String, dynamic>.of(items[index]),
                permissions: widget.permissions,
                items: widget.childItemBuilder == null
                    ? widget.childItems
                    : null,
                builder: widget.childItemBuilder == null
                    ? null
                    : (_, __) => RepaintBoundary(
                        child: widget.childItemBuilder!(
                          context,
                          index,
                          items[index],
                        ),
                      ),
              ),
            ),
        ];
        final list = widget.childFormBuilder?.call(context, forms) ??
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: forms,
            );
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            list,
            if (binding.editable && widget.showAppendBtn)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: append,
                    icon: Icon(Icons.add, size: theme.iconSize),
                    label: Text(widget.appendBtnText ?? theme.strings.appendItem),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// 嵌套字段外框：标题（可空）+ 内容 + 错误，纵向排列。
class _NestedFieldFrame extends StatelessWidget {
  const _NestedFieldFrame({
    required this.formItem,
    required this.child,
    this.errorText,
  });

  final FormItem formItem;
  final Widget child;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final theme = DFormThemeData.of(context);
    final title = formItem.titleWithoutColon;
    final error = errorText;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title.trim().isNotEmpty)
          Padding(
            padding: EdgeInsets.only(
              left: theme.fieldPadding.left,
              right: theme.fieldPadding.right,
              top: theme.fieldPadding.top,
              bottom: theme.titleContentGap,
            ),
            child: Text.rich(
              TextSpan(
                children: [
                  if (formItem.require)
                    TextSpan(text: '* ', style: theme.requiredMarkStyle),
                  TextSpan(text: title, style: theme.titleStyle),
                ],
              ),
            ),
          ),
        child,
        if (error != null && error.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(
              left: theme.fieldPadding.left,
              right: theme.fieldPadding.right,
              top: 6,
            ),
            child: Text(error, style: theme.errorStyle),
          ),
      ],
    );
  }
}

/// 内层表单级联校验器：内层任一字段同步校验失败则外层字段失败。
///
/// 返回空串：外层计为失败但不额外展示文案（错误由内层字段自身呈现）。
class _NestedFormValidator<T> extends FormValidator<T> {
  const _NestedFormValidator(this.controller);

  final DFormController controller;

  @override
  String? validate(T? value, FormItem item, DFormStrings strings) {
    if (!controller.isAttached) {
      return null;
    }
    return controller.validate(scrollToError: false, showMessage: false)
        ? null
        : '';
  }
}

/// 级联异步校验：内层同步 + 异步全部通过才算通过。
///
/// 同步部分在此重跑一次，覆盖外层值为空时
/// 同步校验器被跳过的场景（提交链路兜底）。
Future<String?> cascadeValidateAsync(DFormController controller) async {
  if (!controller.isAttached) {
    return null;
  }
  if (!controller.validate(scrollToError: false, showMessage: false)) {
    return '';
  }
  final passed =
      await controller.validateAsync(scrollToError: false, showMessage: false);
  return passed ? null : '';
}

/// 宽松转换为 `Map<String, dynamic>`（修复 2.x 隐式 dynamic 转换，
/// jsonDecode 产物 `Map<dynamic, dynamic>` 亦可接受）。
Map<String, dynamic>? castFormValueMap(dynamic raw) {
  if (raw is Map<String, dynamic>) {
    return raw;
  }
  if (raw is Map) {
    return Map<String, dynamic>.from(raw);
  }
  return null;
}

/// 宽松转换为 `List<Map<String, dynamic>>`，非法元素按空项处理。
List<Map<String, dynamic>>? castFormValueMapList(dynamic raw) {
  if (raw is! Iterable) {
    return null;
  }
  return [
    for (final element in raw) castFormValueMap(element) ?? <String, dynamic>{},
  ];
}
