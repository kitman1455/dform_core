import 'dart:convert';

import 'package:flutter/material.dart';

import '../model/form_item.dart';
import 'dform_controller.dart';
import 'dform_effects.dart';
import 'dform_scope.dart';
import 'form_mapper.dart';
import 'form_parse.dart';
import 'reaction_engine.dart';
import '../fields/nested_form_fields.dart';

/// 自定义表单布局生成器（对应 2.x FormChildBuilder）。
///
/// 返回 null 时回退到默认字段列表；
/// [customComponent] 为预留扩展位（自定义表单类型），当前恒为 null。
typedef DFormChildBuilder = Widget? Function(
    List<FormItem> formItems, String? customComponent);

/// 动态表单容器。
///
/// 数据来源二选一：
/// * [items]：外部已解析好的 [FormItem] 集合；
/// * [jsonSchema] + [dataSchema]：原始 Schema 串，经 [parse] 解析。
///
/// 也可不传任何 Schema，仅通过 [builder] 自定义布局并直接摆放
/// 字段组件（单独使用组件，对应 2.x `DynamicForm(builder:)` 用法），
/// 字段仍可通过 [controller] 统一取值/赋值/校验。
///
/// 加载管线：解析 -> 权限重写 -> preprocess 钩子 -> 初值注入 -> 渲染。
class DForm extends StatefulWidget {
  const DForm({
    super.key,
    this.items,
    this.jsonSchema,
    this.dataSchema,
    this.data,
    this.controller,
    this.mapperFactory,
    this.parse = const DefaultParse(),
    this.permissions,
    this.editable = true,
    this.scrollable = true,
    this.padding,
    this.physics,
    this.preprocess,
    this.builder,
    this.fieldValueUpdateListener,
    this.effects,
    this.loadingBuilder,
    this.emptyBuilder,
  });

  ///外部已解析的字段集合（优先于 [jsonSchema]）
  final List<FormItem>? items;

  ///样式 Json（Formily 风格协议）
  final String? jsonSchema;

  ///数据 Json（name -> value 扁平键值对）
  final String? dataSchema;

  ///附加初始数据（覆盖 [dataSchema] 中的同名值）
  final Map<String, dynamic>? data;

  ///表单控制器
  final DFormController? controller;

  ///自定义组件映射工厂，未识别的类型级联到 [DefaultMapperFactory]
  final MapperFactory? mapperFactory;

  ///Schema 解析器
  final FormParse parse;

  ///字段权限集合
  final List<FormItemPermission>? permissions;

  ///表单整体是否可编辑
  final bool editable;

  ///是否内置滚动容器
  final bool scrollable;

  ///内边距
  final EdgeInsets? padding;

  ///滚动物理效果
  final ScrollPhysics? physics;

  ///渲染前的字段集合加工钩子（过滤、追加、重排）
  final List<FormItem> Function(List<FormItem> items)? preprocess;

  ///自定义表单布局（直接摆放字段组件），返回 null 回退默认字段列表
  final DFormChildBuilder? builder;

  ///任意字段值变化回调
  final FieldValueListener? fieldValueUpdateListener;

  ///生命周期钩子（onFormInit / onFieldInit / onFormValuesChange 等）
  final DFormEffects? effects;

  ///加载中占位
  final WidgetBuilder? loadingBuilder;

  ///空表单占位
  final WidgetBuilder? emptyBuilder;

  @override
  State<DForm> createState() => DFormState();
}

class DFormState extends State<DForm> {
  final DFormScopeState _scope = DFormScopeState();

  static const MapperFactory _defaultFactory = DefaultMapperFactory();

  List<FormItem> _items = [];
  bool _loading = true;
  int _generation = 0;

  ///联动引擎（模型层，独立于字段 Widget 生命周期）
  ReactionEngine? _reactionEngine;

  ///加载令牌：旧的异步解析结果不覆盖新一轮（修复 2.x 竞态）
  int _loadToken = 0;

  DFormScopeState get scope => _scope;

  @override
  void initState() {
    super.initState();
    _scope.editable = widget.editable;
    _scope.onAnyValueChanged = widget.fieldValueUpdateListener;
    _scope.effects = widget.effects;
    _scope.onFieldsStructureChanged = _onFieldsStructureChanged;
    widget.controller?.attach(_scope, context);
    _load();
  }

  ///字段结构重建请求（fulfill.schema / setComponentProps 触发）
  void _onFieldsStructureChanged() {
    if (!mounted) {
      return;
    }
    setState(() {});
  }

  @override
  void didUpdateWidget(DForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.detach();
      widget.controller?.attach(_scope, context);
    }
    _scope.editable = widget.editable;
    _scope.onAnyValueChanged = widget.fieldValueUpdateListener;
    _scope.effects = widget.effects;
    if (oldWidget.jsonSchema != widget.jsonSchema ||
        oldWidget.dataSchema != widget.dataSchema ||
        !identical(oldWidget.items, widget.items)) {
      _load();
    }
  }

  @override
  void dispose() {
    _reactionEngine?.dispose();
    _scope.effects?.onFormUnmount?.call();
    _scope.onFieldsStructureChanged = null;
    widget.controller?.detach();
    _scope.hostContext = null;
    super.dispose();
  }

  Future<void> _load() async {
    final token = ++_loadToken;
    setState(() => _loading = true);

    List<FormItem> items;
    if (widget.items != null) {
      items = widget.items!;
    } else {
      items = await widget.parse.parse(widget.jsonSchema, widget.dataSchema);
    }
    if (!mounted || token != _loadToken) {
      return;
    }

    // 初值：dataSchema 打底，data 覆盖
    final result = <String, dynamic>{};
    final dataSchema = widget.dataSchema;
    if (dataSchema != null && dataSchema.isNotEmpty) {
      try {
        final decoded = jsonDecode(dataSchema);
        if (decoded is Map) {
          result.addAll(decoded.cast<String, dynamic>());
        }
      } catch (_) {
        // 脏数据不阻断渲染
      }
    }
    final data = widget.data;
    if (data != null) {
      result.addAll(data);
    }

    // initialValues 快照（Formily 双值模型：reset 回滚基准）
    _scope.initialValues
      ..clear()
      ..addAll(Map<String, dynamic>.of(result));

    // 权限重写（单通道：仅此处生效，Schema 显式 pattern 优先）
    for (final item in flattenFormItems(items)) {
      item.resolveWithPermission(widget.permissions);
    }

    final processed = widget.preprocess?.call(items) ?? items;

    setState(() {
      _scope.reset();
      _scope.savedResult.addAll(result);
      _scope.effects = widget.effects;
      _scope.onFieldsStructureChanged = _onFieldsStructureChanged;
      _items = processed;
      _generation++;
      _loading = false;
    });

    // 联动引擎装载：在 reset（清空监听）与初值注入之后，
    // 初始求值才能读到已注入的数据
    _reactionEngine?.dispose();
    _reactionEngine = ReactionEngine(_scope)..setup(processed);
    // 表单级生命周期：初始化完成 + 挂载（每轮加载各派发一次）
    if (mounted) {
      widget.effects?.onFormInit?.call();
      widget.effects?.onFormMount?.call();
    }
  }

  ///重新加载表单
  Future<void> reload() => _load();

  @override
  Widget build(BuildContext context) {
    _scope.hostContext = context;
    if (_loading) {
      return widget.loadingBuilder?.call(context) ??
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(),
            ),
          );
    }
    Widget? body = widget.builder?.call(_items, null);
    if (body == null) {
      final children = _buildChildren(_items);
      if (children.isEmpty) {
        return widget.emptyBuilder?.call(context) ?? const SizedBox.shrink();
      }
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      );
    }
    if (widget.scrollable) {
      body = SingleChildScrollView(
        padding: widget.padding,
        physics: widget.physics,
        child: body,
      );
    } else if (widget.padding != null) {
      body = Padding(padding: widget.padding!, child: body);
    }
    return DFormScope(scope: _scope, generation: _generation, child: body);
  }

  List<Widget> _buildChildren(List<FormItem> items) {
    final widgets = <Widget>[];
    for (final item in items) {
      if (item.hidden) {
        continue;
      }
      final children = item.children;
      if (children != null && children.isNotEmpty) {
        // type 语义分流（对齐 Formily 字段类型体系）：
        // * layout / void：拍平渲染；
        // * object（无组件）：对象容器，值聚合为 Map；
        // * array（无组件）：数组容器，值聚合为 List<Map>，可增删。
        // 带 x-component 的节点保持拍平，兼容 2.x 协议。
        final isObjectContainer = item.type == 'object' &&
            item.component == null;
        final isArrayContainer = item.type == 'array' &&
            item.component == null;
        if (item.isLayout || !isObjectContainer && !isArrayContainer) {
          widgets.addAll(_buildChildren(children));
          continue;
        }
        // 实现层可接管容器渲染（dform_mobile 的数组卡片 / 子表单）：
        // mapperFactory 返回非 null 时优先使用，否则回退默认嵌套字段
        final custom = widget.mapperFactory?.mapperWidget(item);
        if (custom != null) {
          widgets.add(_keyed(item, custom));
          continue;
        }
        if (isObjectContainer) {
          widgets.add(_keyed(item, DFormNestedFormField(
            formItem: item,
            items: children,
            permissions: widget.permissions,
          )));
          continue;
        }
        widgets.add(_keyed(item, DFormNestedListField(
          formItem: item,
          childItems: children,
          permissions: widget.permissions,
        )));
        continue;
      }
      final child = widget.mapperFactory?.mapperWidget(item) ??
          _defaultFactory.mapperWidget(item);
      if (child != null) {
        widgets.add(_keyed(item, child));
      }
    }
    return widgets;
  }

  Widget _keyed(FormItem item, Widget child) => KeyedSubtree(
        key: ValueKey('${_generation}_${item.name}'),
        child: child,
      );
}
