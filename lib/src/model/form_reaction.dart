/// `x-reactions` 联动协议实体。
///
/// 协议示例：
/// ```json
/// {
///   "dependencies": [{"name": "price", "property": "value", "type": "any"}],
///   "fulfill": {"state": {"value": "{{$deps.price * $deps.count}}"}}
/// }
/// ```
class FormReaction {
  FormReaction({this.fulfill, this.dependencies});

  FormReaction.fromJson(dynamic json) {
    fulfill = json['fulfill'] != null
        ? ReactionFulfill.fromJson(json['fulfill'])
        : null;
    if (json['dependencies'] != null) {
      dependencies = [];
      json['dependencies'].forEach((dynamic v) {
        dependencies?.add(ReactionDependency.fromJson(v));
      });
    }
  }

  ReactionFulfill? fulfill;
  List<ReactionDependency>? dependencies;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (fulfill != null) {
      map['fulfill'] = fulfill?.toJson();
    }
    if (dependencies != null) {
      map['dependencies'] = dependencies?.map((v) => v.toJson()).toList();
    }
    return map;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FormReaction &&
          runtimeType == other.runtimeType &&
          fulfill == other.fulfill &&
          dependencies == other.dependencies;

  @override
  int get hashCode => fulfill.hashCode ^ dependencies.hashCode;
}

/// 联动依赖字段描述。
class ReactionDependency {
  ReactionDependency({this.name, this.property, this.source, this.type});

  ReactionDependency.fromJson(dynamic json) {
    name = json['name'] as String?;
    property = json['property'] as String?;
    source = json['source'] as String?;
    type = json['type'] as String?;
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

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReactionDependency &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          property == other.property &&
          source == other.source &&
          type == other.type;

  @override
  int get hashCode =>
      name.hashCode ^ property.hashCode ^ source.hashCode ^ type.hashCode;
}

/// 联动满足动作。
class ReactionFulfill {
  ReactionFulfill({this.state});

  ReactionFulfill.fromJson(dynamic json) {
    state = json['state'] != null ? ReactionState.fromJson(json['state']) : null;
  }

  ReactionState? state;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (state != null) {
      map['state'] = state?.toJson();
    }
    return map;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReactionFulfill &&
          runtimeType == other.runtimeType &&
          state == other.state;

  @override
  int get hashCode => state.hashCode;
}

/// 联动目标状态（2.x 中类名为 `State`，为避免与 Flutter [State] 冲突已更名）。
class ReactionState {
  ReactionState({this.value});

  ReactionState.fromJson(dynamic json) {
    value = json['value'] as String?;
  }

  /// `{{...}}` 表达式字符串
  String? value;

  Map<String, dynamic> toJson() => <String, dynamic>{'value': value};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReactionState &&
          runtimeType == other.runtimeType &&
          value == other.value;

  @override
  int get hashCode => value.hashCode;
}
