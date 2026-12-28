import 'constants.dart';
import 'form_reaction.dart';
import 'validator_rule.dart';

/// 选项数据异步加载器（对应 2.x 的 `SinglePickRepo`）。
typedef OptionsLoader = Future<List<RadioItem>?> Function();

/// 表单字段模型，由 Schema 解析而来。
///
/// 3.0 属性治理：
/// * 剔除 2.x 中无用的 `designableId`、`decoratorProps`；
/// * [required] 归一化为 `bool`（2.x 为 dynamic，取值有 true/1 等多种形态）；
/// * 运行时对象（选项缓存、加载器）存放于 [runtimeExtras]，
///   [originalJsonMap] 只承载协议原文，二者不再混写。
class FormItem {
  ///组件类型（组件匹配用）,参考[ComponentType]
  String? component;

  ///组件外观装饰类型（布局 or item）
  String? decorator;

  ///组件是否可见，参考[FormDisplay]
  String? display;

  ///默认为该组件的ID
  String? name;

  ///组件是否可编辑，参考[FormPattern]
  String? pattern;

  ///组件自定义属性，参考[ComponentProps]
  Map? componentProps;

  ///输入数据类型
  String? type;

  /// 标题
  String? title;

  ///组件位置，排序用
  int? index;

  ///保存当前FormItem对应的协议原文（只读语义，运行时对象勿写入）
  Map<dynamic, dynamic>? originalJsonMap;

  ///子组件，针对类型为layout的使用
  List<FormItem>? children;

  ///是否必填（已归一化）
  bool required;

  FormReaction? reaction;

  dynamic defaultValue;

  /// `x-validator` 校验规则集（对齐 Formily 协议）
  List<ValidatorRule>? validatorRules;

  /// `x-content` 纯展示内容（无输入控件）
  dynamic content;

  /// `x-value` 静态值（无已保存值时作为初值）
  dynamic staticValue;

  ///运行时挂载的扩展对象（选项缓存、选项加载器等），与协议原文隔离
  final Map<String, Object?> runtimeExtras = {};

  FormItem({
    this.originalJsonMap,
    this.component,
    this.decorator,
    this.display,
    this.name,
    this.pattern,
    this.componentProps,
    this.type,
    this.title,
    this.index,
    this.required = false,
    this.reaction,
    this.defaultValue,
    this.validatorRules,
    this.content,
    this.staticValue,
    this.children,
  });

  FormItem.fromJson(dynamic json) : required = false {
    final Map map = json is Map ? json : const {};
    originalJsonMap = json is Map ? json : null;
    component = map['x-component'] as String?;
    decorator = map['x-decorator'] as String?;
    display = (map['x-display'] as String?) ?? _normalizeDisplay(map);
    name = map['name'] as String?;
    pattern = (map['x-pattern'] as String?) ?? _normalizePattern(map);
    componentProps = map['x-component-props'] as Map?;
    type = map['type'] as String?;
    title = map['title'] as String?;
    index = map['x-index'] as int?;
    defaultValue = map['default'];
    content = map['x-content'];
    staticValue = map['x-value'];
    validatorRules = ValidatorRule.parse(map['x-validator']);
    required = _normalizeRequired(map['required'], componentProps) ||
        (validatorRules?.any((rule) => rule.required == true) ?? false);
    reaction = map['x-reactions'] != null
        ? FormReaction.fromJson(map['x-reactions'])
        : null;
  }

  /// `x-hidden` / `x-visible` 归一化为 display（显式 `x-display` 优先）
  static String? _normalizeDisplay(Map map) {
    if (map['x-hidden'] == true) {
      return FormDisplay.hidden;
    }
    if (map['x-visible'] == false) {
      return FormDisplay.hidden;
    }
    return null;
  }

  /// `x-disabled` / `x-read-only` / `x-editable` / `x-read-pretty` 归一化为 pattern
  /// （显式 `x-pattern` 优先）
  static String? _normalizePattern(Map map) {
    if (map['x-read-pretty'] == true) {
      return FormPattern.readPretty;
    }
    if (map['x-disabled'] == true) {
      return FormPattern.disabled;
    }
    if (map['x-read-only'] == true || map['x-editable'] == false) {
      return FormPattern.readOnly;
    }
    return null;
  }

  static bool _normalizeRequired(dynamic raw, Map? componentProps) {
    return raw == true ||
        raw == 1 ||
        componentProps?[ComponentProps.required] == true;
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'x-component': component,
      'x-decorator': decorator,
      'x-display': display,
      'name': name,
      'x-pattern': pattern,
      'x-component-props': componentProps,
      'type': type,
      'title': title,
      'x-index': index,
      'required': required,
      'default': defaultValue,
      'x-reactions': reaction?.toJson(),
      'x-validator': validatorRules?.map((rule) => rule.toJson()).toList(),
      'x-content': content,
      'x-value': staticValue,
    };
  }

  ///是否只读（显式 readOnly）
  bool get readOnly => pattern == FormPattern.readOnly;

  ///是否禁用态（展示值、不可编辑）
  bool get disabled => pattern == FormPattern.disabled;

  ///是否详情态（只读展示组件语义）
  bool get readPretty => pattern == FormPattern.readPretty;

  ///是否可编辑（pattern 缺省视为可编辑）
  bool get editable => pattern == FormPattern.editable || pattern == null;

  ///是否隐藏（hidden 与 none 均不渲染）
  bool get hidden =>
      display == FormDisplay.hidden || display == FormDisplay.none;

  ///是否显式 none（不渲染组件实例）
  bool get displayNone => display == FormDisplay.none;

  ///是否存在静态值（x-value）
  bool get hasStaticValue => staticValue != null;

  ///是否必填（与 [required] 等价，保留 2.x 命名习惯）
  bool get require => required;

  ///是否布局容器
  bool get isLayout => ComponentType.layoutTypes.contains(component);

  ///标题（去除末尾冒号）
  String get titleWithoutColon {
    final t = title ?? "";
    return t.replaceFirst(RegExp(r'[:：]\s*$'), '');
  }

  static const String _optionsKey = '_options';
  static const String _optionsLoaderKey = '_optionsLoader';

  ///选项数据（enum），懒解析并缓存于 [runtimeExtras]
  List<RadioItem>? get options {
    final cached = runtimeExtras[_optionsKey];
    if (cached is List<RadioItem>) {
      return cached;
    }
    final raw = originalJsonMap?[ComponentProps.enumKey];
    if (raw is List) {
      final parsed = <RadioItem>[];
      for (final item in raw) {
        try {
          parsed.add(RadioItem.fromJson(item));
        } catch (_) {
          // 单条脏数据不阻断其余选项
        }
      }
      runtimeExtras[_optionsKey] = parsed;
      return parsed;
    }
    return null;
  }

  set options(List<RadioItem>? data) => runtimeExtras[_optionsKey] = data;

  ///选项异步加载器，未注入时回退为读取 [options]
  OptionsLoader get optionsLoader {
    final loader = runtimeExtras[_optionsLoaderKey];
    if (loader is OptionsLoader) {
      return loader;
    }
    return () async => options;
  }

  set optionsLoader(OptionsLoader? loader) =>
      runtimeExtras[_optionsLoaderKey] = loader;

  ///根据权限重写 pattern/display。
  ///
  ///仅在 Schema 未显式指定 `x-pattern` 时生效，Schema 优先级高于权限。
  void resolveWithPermission(List<FormItemPermission>? permissions) {
    FormItemPermission? permission;
    for (final it in permissions ?? const <FormItemPermission>[]) {
      if (it.value == name) {
        permission = it;
        break;
      }
    }
    if (permission == null || pattern != null) {
      return;
    }
    switch (permission.permissionsType) {
      case FormPermission.readOnly:
        pattern = FormPattern.readOnly;
        display = FormDisplay.visible;
      case FormPermission.editable:
        pattern = FormPattern.editable;
        display = FormDisplay.visible;
      case FormPermission.hidden:
        pattern = FormPattern.readOnly;
        display = FormDisplay.hidden;
      default:
        break;
    }
  }

  @override
  String toString() => 'FormItem{name: $name, title: $title}';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FormItem &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          title == other.title;

  @override
  int get hashCode => name.hashCode ^ title.hashCode;
}

/// 选项项（单选/多选/下拉共用）。
class RadioItem {
  RadioItem({this.children, this.label, this.value});

  RadioItem.fromJson(dynamic json) {
    if (json['children'] != null) {
      children = [];
      json['children'].forEach((dynamic v) {
        children?.add(RadioItem.fromJson(v));
      });
    }
    label = json['label'] as String?;
    value = json['value'];
  }

  List<RadioItem>? children;
  String? label;
  dynamic value;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (children != null) {
      map['children'] = children?.map((v) => v.toJson()).toList();
    }
    map['label'] = label;
    map['value'] = value;
    return map;
  }

  @override
  String toString() => 'RadioItem{label: $label, value: $value}';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RadioItem &&
          runtimeType == other.runtimeType &&
          value == other.value;

  @override
  int get hashCode => value.hashCode;
}

/// 字段权限描述（服务端下发）。
class FormItemPermission {
  FormItemPermission({
    this.id,
    this.label,
    this.value,
    this.permission,
    this.permissionsType,
    this.permissionsFieldInfo,
  });

  FormItemPermission.fromJson(dynamic json) {
    id = json['id'] as num?;
    label = json['label'] as String?;
    value = json['value'] as String?;
    permission = json['permission'] as String?;
    permissionsType = json['permissionsType'] as int?;
    permissionsFieldInfo = json['permissionsFieldInfo'] as String?;
  }

  num? id;
  String? label;
  String? value;
  String? permission;
  int? permissionsType;
  String? permissionsFieldInfo;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'label': label,
      'value': value,
      'permission': permission,
      'permissionsType': permissionsType,
      'permissionsFieldInfo': permissionsFieldInfo,
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FormItemPermission &&
          runtimeType == other.runtimeType &&
          value == other.value &&
          permissionsType == other.permissionsType;

  @override
  int get hashCode => value.hashCode ^ permissionsType.hashCode;
}
