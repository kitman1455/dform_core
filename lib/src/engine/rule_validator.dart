import '../model/form_item.dart';
import '../model/validator_rule.dart';
import '../theme/dform_theme.dart';
import 'form_validator.dart';

/// 规则执行反馈（error / warning 双级别，success 仅作展示提示）。
class RuleValidatorFeedback {
  const RuleValidatorFeedback({this.error, this.warning, this.success});

  final String? error;
  final String? warning;
  final String? success;

  bool get hasError => error != null;
}

/// `x-validator` 规则执行器。
///
/// 规则顺序执行，按 Formily 默认「首错即停」返回 error；
/// `type: warning / success` 的规则不阻断提交，命中时归入对应级别。
/// 空值只受 `required` / `whitespace` 约束，其余规则跳过，
/// 避免非必填字段因空值触发格式错误。
class RuleValidator {
  RuleValidator._();

  /// 执行规则集，返回首条错误（兼容旧签名）
  static String? firstError(
    dynamic value,
    List<ValidatorRule>? rules,
    FormItem item,
    DFormStrings strings,
  ) {
    return firstFeedback(value, rules, item, strings).error;
  }

  /// 执行规则集，返回分级反馈
  static RuleValidatorFeedback firstFeedback(
    dynamic value,
    List<ValidatorRule>? rules,
    FormItem item,
    DFormStrings strings,
  ) {
    if (rules == null || rules.isEmpty) {
      return const RuleValidatorFeedback();
    }
    String? warning;
    String? success;
    final empty = isEmptyFormValue(value);
    for (final rule in rules) {
      final message = _validateOne(value, empty, rule, item, strings);
      if (message == null) {
        continue;
      }
      switch (rule.type) {
        case 'warning':
          warning ??= message;
        case 'success':
          success ??= message;
        default:
          // error 级别：首错即停
          return RuleValidatorFeedback(error: message, warning: warning);
      }
    }
    return RuleValidatorFeedback(warning: warning, success: success);
  }

  /// 必填规则的自定义文案（无则返回 null）
  static String? requiredMessage(
    List<ValidatorRule>? rules,
    FormItem item,
    DFormStrings strings,
  ) {
    for (final rule in rules ?? const <ValidatorRule>[]) {
      if (rule.required == true) {
        return rule.message ?? strings.cannotBeEmpty(item.titleWithoutColon);
      }
    }
    return null;
  }

  static String? _validateOne(
    dynamic value,
    bool empty,
    ValidatorRule rule,
    FormItem item,
    DFormStrings strings,
  ) {
    final title = item.titleWithoutColon;
    String? fail(String fallback) => rule.message ?? fallback;

    if (rule.required == true && empty) {
      return fail(strings.cannotBeEmpty(title));
    }
    if (rule.whitespace == true &&
        value is String &&
        value.isNotEmpty &&
        value.trim().isEmpty) {
      return fail(strings.cannotBeWhitespace(title));
    }
    if (empty) {
      return null;
    }

    if (rule.format != null) {
      final format = rule.format!;
      if (!_matchFormat(value, format)) {
        return fail(strings.invalidFormat(title, formatLabel(format)));
      }
    }

    if (rule.pattern != null) {
      bool matched;
      try {
        matched = RegExp(rule.pattern!).hasMatch('$value');
      } catch (_) {
        // 非法正则不阻断表单
        matched = true;
      }
      if (!matched) {
        return fail(strings.notMatchPattern(title));
      }
    }

    if (rule.len != null || rule.minLength != null || rule.maxLength != null) {
      final length = _lengthOf(value);
      if (length != null) {
        if (rule.len != null && length != rule.len) {
          return fail(strings.lengthInvalid(title));
        }
        if (rule.minLength != null && length < rule.minLength!) {
          return fail(strings.lengthInvalid(title));
        }
        if (rule.maxLength != null && length > rule.maxLength!) {
          return fail(strings.lengthInvalid(title));
        }
      }
    }

    if (rule.minItems != null || rule.maxItems != null) {
      final length = value is Iterable ? value.length : null;
      if (length != null) {
        if (rule.minItems != null && length < rule.minItems!) {
          return fail(strings.arrayLength(title));
        }
        if (rule.maxItems != null && length > rule.maxItems!) {
          return fail(strings.arrayLength(title));
        }
      }
    }

    if (rule.min != null || rule.max != null) {
      final number = _asNum(value);
      if (number != null) {
        if (rule.min != null && number < rule.min!) {
          return fail(strings.valueRange(title));
        }
        if (rule.max != null && number > rule.max!) {
          return fail(strings.valueRange(title));
        }
      }
    }

    if (rule.multipleOf != null) {
      final number = _asNum(value);
      final factor = rule.multipleOf!;
      if (number != null && factor != 0 && number % factor != 0) {
        return fail(strings.valueRange(title));
      }
    }

    if (rule.enumValues != null) {
      final hit = rule.enumValues!
          .any((it) => it == value || '$it' == '$value');
      if (!hit) {
        return fail(strings.notInOptions(title));
      }
    }

    if (rule.constValue != null) {
      if (rule.constValue != value && '${rule.constValue}' != '$value') {
        return fail(strings.valueRange(title));
      }
    }

    if (rule.uniqueItems == true && value is Iterable) {
      final seen = <String>{};
      for (final it in value) {
        final key = '$it';
        if (!seen.add(key)) {
          return fail(strings.uniqueItems(title));
        }
      }
    }

    return null;
  }

  static int? _lengthOf(dynamic value) {
    if (value is String) {
      return value.length;
    }
    if (value is Iterable) {
      return value.length;
    }
    return null;
  }

  static num? _asNum(dynamic value) {
    if (value is num) {
      return value;
    }
    if (value is String) {
      return num.tryParse(value);
    }
    return null;
  }

  /// 内置 format 校验（未识别的 format 直接通过）
  static bool _matchFormat(dynamic value, String format) {
    final text = '$value';
    switch (format) {
      case 'phone':
        return RegExp(r'^1[3-9]\d{9}$').hasMatch(text);
      case 'email':
        return RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$').hasMatch(text);
      case 'url':
        return RegExp(r'^https?://\S+$').hasMatch(text);
      case 'ipv4':
        return RegExp(r'^(\d{1,3}\.){3}\d{1,3}$').hasMatch(text) &&
            text.split('.').every((p) => int.parse(p) <= 255);
      case 'ipv6':
        return RegExp(r'^[0-9a-fA-F:]+$').hasMatch(text) && text.contains(':');
      case 'number':
        return num.tryParse(text) != null;
      case 'integer':
        return int.tryParse(text) != null;
      case 'idcard':
        return RegExp(r'^(\d{15}|\d{17}[\dXx])$').hasMatch(text);
      case 'qq':
        return RegExp(r'^[1-9]\d{4,10}$').hasMatch(text);
      case 'money':
        return RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text);
      case 'zh':
        return RegExp(r'^[\u4e00-\u9fa5]+$').hasMatch(text);
      case 'date':
        // Dart DateTime.tryParse 对越界日期宽松归一（2026-02-30 → 3 月 2 日），
        // 此处做严格回读比对（对齐 Formily/dayjs 的严格日期语义）
        final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
        if (match == null) {
          return false;
        }
        final parsed = DateTime.tryParse(text);
        return parsed != null &&
            parsed.year == int.parse(match.group(1)!) &&
            parsed.month == int.parse(match.group(2)!) &&
            parsed.day == int.parse(match.group(3)!);
      case 'zip':
        return RegExp(r'^[1-9]\d{5}$').hasMatch(text);
      default:
        return true;
    }
  }

  /// format 的中文名（用于错误文案）
  static String formatLabel(String format) {
    const labels = {
      'phone': '手机号',
      'email': '邮箱',
      'url': '网址',
      'ipv4': 'IPv4 地址',
      'ipv6': 'IPv6 地址',
      'number': '数字',
      'integer': '整数',
      'idcard': '身份证',
      'qq': 'QQ 号',
      'money': '金额',
      'zh': '中文',
      'date': '日期',
      'zip': '邮编',
    };
    return labels[format] ?? format;
  }
}
