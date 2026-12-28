/// `x-reactions` 联动协议实体（对齐 Formily `SchemaReaction` 完整语义）。
///
/// 协议示例：
/// ```json
/// {
///   "dependencies": [{"name": "type", "property": "value"}],
///   "when": "{{$deps.type === 'A'}}",
///   "target": "extra",
///   "effects": ["onFieldValueChange"],
///   "fulfill": {
///     "state": {"visible": true, "value": "{{$deps.type}}"},
///     "schema": {"x-component-props": {"placeholder": "请输入"}}
///   },
///   "otherwise": {"state": {"visible": false}}
/// }
/// ```
///
/// 移动端子集说明：
/// * 函数式 reactions（协议中以函数表达）JSON 无法表达，不解析；
/// * `run` 表达式按「求值并将结果写入目标字段值」近似实现；
/// * `dependencies` 的 `source/property` 仅 `value` 语义（移动端无字段
///   状态的响应式快照查询），非 value 时视为依赖字段本身。
class FormReaction {
  FormReaction({
    this.dependencies,
    this.when,
    this.target,
    this.effects,
    this.fulfill,
    this.otherwise,
  });

  FormReaction.fromJson(dynamic json)
      : this(
          dependencies: json['dependencies'] is List
              ? [
                  for (final v in (json['dependencies'] as List))
                    if (v is Map || v is String) ReactionDependency.fromJson(v),
                ]
              : null,
          when: json['when'],
          target: json['target'] as String?,
          effects: json['effects'] is List
              ? [for (final e in (json['effects'] as List)) '$e']
              : null,
          fulfill: json['fulfill'] is Map
              ? ReactionFulfill.fromJson(json['fulfill'] as Map)
              : null,
          otherwise: json['otherwise'] is Map
              ? ReactionFulfill.fromJson(json['otherwise'] as Map)
              : null,
        );

  ///依赖字段集合
  List<ReactionDependency>? dependencies;

  ///触发条件：bool 或 `{{...}}` 表达式；缺省视为 true
  dynamic when;

  ///目标字段名：缺省作用于自身
  String? target;

  ///触发事件集合（效果名），缺省 `["onFieldValueChange"]`
  List<String>? effects;

  ///条件满足动作
  ReactionFulfill? fulfill;

  ///条件不满足动作
  ReactionFulfill? otherwise;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (dependencies != null) {
      map['dependencies'] = dependencies?.map((v) => v.toJson()).toList();
    }
    if (when != null) {
      map['when'] = when;
    }
    if (target != null) {
      map['target'] = target;
    }
    if (effects != null) {
      map['effects'] = effects;
    }
    if (fulfill != null) {
      map['fulfill'] = fulfill?.toJson();
    }
    if (otherwise != null) {
      map['otherwise'] = otherwise?.toJson();
    }
    return map;
  }
}

/// 联动依赖字段描述。
class ReactionDependency {
  ReactionDependency({this.name, this.property, this.source, this.type});

  ReactionDependency.fromJson(dynamic json) {
    if (json is String) {
      // 字符串简写：依赖字段名
      name = json;
      return;
    }
    if (json is Map) {
      name = json['name'] as String?;
      property = json['property'] as String?;
      source = json['source'] as String?;
      type = json['type'] as String?;
    }
  }

  String? name;
  String? property;
  String? source;
  String? type;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'name': name,
      'property': property,
      'source': source,
      'type': type,
    };
  }
}

/// 联动动作（fulfill / otherwise 共用）。
class ReactionFulfill {
  ReactionFulfill({this.state, this.schema, this.run});

  ReactionFulfill.fromJson(dynamic json)
      : this(
          state: json['state'] is Map ? json['state'] as Map : null,
          schema: json['schema'] is Map ? json['schema'] as Map : null,
          run: json['run'] as String?,
        );

  ///状态补丁：visible / hidden / display / pattern / value /
  ///required / title / componentProps
  Map? state;

  ///字段 Schema 补丁：component / x-component-props 等
  Map? schema;

  ///副作用表达式（求值结果写入目标字段值）
  String? run;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (state != null) {
      map['state'] = state;
    }
    if (schema != null) {
      map['schema'] = schema;
    }
    if (run != null) {
      map['run'] = run;
    }
    return map;
  }
}
