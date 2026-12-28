/// `x-validator` 校验规则模型（对齐 Formily `IValidatorRules`）。
///
/// 支持协议：
/// ```json
/// "x-validator": [
///   {"required": true, "message": "姓名不能为空"},
///   {"minLength": 2},
///   {"format": "phone"},
///   {"pattern": "^[a-z]+$"}
/// ]
/// ```
/// 也接受字符串简写：`"required"` 或内置 format（如 `"phone"`）。
///
/// 说明：JSON 无法表达函数，`validator` 键（函数/表达式）不在此处执行，
/// 保留原文供宿主扩展；需要自定义逻辑时使用字段的 `FormValidator` 注入。
class ValidatorRule {
  ValidatorRule({
    this.required,
    this.format,
    this.pattern,
    this.min,
    this.max,
    this.len,
    this.minLength,
    this.maxLength,
    this.minItems,
    this.maxItems,
    this.multipleOf,
    this.uniqueItems,
    this.whitespace,
    this.enumValues,
    this.constValue,
    this.message,
    this.triggerType,
    this.type,
    this.raw,
  });

  /// 必填
  bool? required;

  /// 内置格式（phone/email/idcard/...）
  String? format;

  /// 正则
  String? pattern;

  /// 数值下限
  num? min;

  /// 数值上限
  num? max;

  /// 长度精确值（字符串/数组）
  int? len;

  /// 字符串/数组最小长度
  int? minLength;

  /// 字符串/数组最大长度
  int? maxLength;

  /// 数组最小项数
  int? minItems;

  /// 数组最大项数
  int? maxItems;

  /// 数值整除因子
  num? multipleOf;

  /// 数组项是否唯一
  bool? uniqueItems;

  /// 字符串是否禁止全空白
  bool? whitespace;

  /// 枚举白名单
  List<dynamic>? enumValues;

  /// 常量值约束
  dynamic constValue;

  /// 自定义错误文案
  String? message;

  /// 触发时机（onInput/onBlur/onSubmit），当前由表单级策略消费
  String? triggerType;

  ///反馈级别：error（默认，阻断提交）/ warning / success
  String? type;

  /// 协议原文（含 validator 等未消费键）
  Map? raw;

  bool get isEmpty =>
      required == null &&
      format == null &&
      pattern == null &&
      min == null &&
      max == null &&
      len == null &&
      minLength == null &&
      maxLength == null &&
      minItems == null &&
      maxItems == null &&
      multipleOf == null &&
      uniqueItems == null &&
      whitespace == null &&
      enumValues == null &&
      constValue == null;

  /// 解析 `x-validator` 原文。
  ///
  /// 支持：null / bool / string / Map / List。
  static List<ValidatorRule>? parse(dynamic raw) {
    if (raw == null) {
      return null;
    }
    final result = <ValidatorRule>[];
    void add(dynamic item) {
      final rule = _parseOne(item);
      if (rule != null && !rule.isEmpty) {
        result.add(rule);
      }
    }

    if (raw is List) {
      for (final item in raw) {
        add(item);
      }
    } else {
      add(raw);
    }
    return result.isEmpty ? null : result;
  }

  static ValidatorRule? _parseOne(dynamic item) {
    if (item == null) {
      return null;
    }
    if (item is bool) {
      return ValidatorRule(required: item);
    }
    if (item is String) {
      final text = item.trim();
      if (text.isEmpty) {
        return null;
      }
      if (text == 'required') {
        return ValidatorRule(required: true);
      }
      return ValidatorRule(format: text);
    }
    if (item is Map) {
      return ValidatorRule(
        required: _asBool(item['required']),
        format: item['format'] as String?,
        pattern: item['pattern'] is RegExp
            ? (item['pattern'] as RegExp).pattern
            : item['pattern'] as String?,
        min: _asNum(item['min'] ?? item['minimum']),
        max: _asNum(item['max'] ?? item['maximum']),
        len: _asInt(item['len']),
        minLength: _asInt(item['minLength']),
        maxLength: _asInt(item['maxLength']),
        minItems: _asInt(item['minItems']),
        maxItems: _asInt(item['maxItems']),
        multipleOf: _asNum(item['multipleOf']),
        uniqueItems: _asBool(item['uniqueItems']),
        whitespace: _asBool(item['whitespace']),
        enumValues: item['enum'] is List ? item['enum'] as List : null,
        constValue: item.containsKey('const') ? item['const'] : null,
        message: item['message'] as String?,
        triggerType: item['triggerType'] as String?,
        type: item['type'] as String?,
        raw: item,
      );
    }
    return null;
  }

  static bool? _asBool(dynamic v) {
    if (v == null) {
      return null;
    }
    return v == true || v == 1 || v == 'true';
  }

  static num? _asNum(dynamic v) {
    if (v is num) {
      return v;
    }
    if (v is String) {
      return num.tryParse(v);
    }
    return null;
  }

  static int? _asInt(dynamic v) => _asNum(v)?.toInt();

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (required != null) map['required'] = required;
    if (format != null) map['format'] = format;
    if (pattern != null) map['pattern'] = pattern;
    if (min != null) map['min'] = min;
    if (max != null) map['max'] = max;
    if (len != null) map['len'] = len;
    if (minLength != null) map['minLength'] = minLength;
    if (maxLength != null) map['maxLength'] = maxLength;
    if (minItems != null) map['minItems'] = minItems;
    if (maxItems != null) map['maxItems'] = maxItems;
    if (multipleOf != null) map['multipleOf'] = multipleOf;
    if (uniqueItems != null) map['uniqueItems'] = uniqueItems;
    if (whitespace != null) map['whitespace'] = whitespace;
    if (enumValues != null) map['enum'] = enumValues;
    if (constValue != null) map['const'] = constValue;
    if (message != null) map['message'] = message;
    if (triggerType != null) map['triggerType'] = triggerType;
    if (type != null) map['type'] = type;
    return map;
  }
}
