import '../model/form_item.dart';
import '../theme/dform_theme.dart';

/// 判断表单值是否为空（null / 空串 / 空集合）。
bool isEmptyFormValue(Object? value) {
  if (value == null) {
    return true;
  }
  if (value is String) {
    return value.trim().isEmpty;
  }
  if (value is Iterable) {
    return value.isEmpty;
  }
  if (value is Map) {
    return value.isEmpty;
  }
  return false;
}

/// 同步校验器基类。
///
/// 与 2.x 不同：校验消息统一从 [DFormStrings] 取（可国际化），
/// 且非必填字段填写了内容时校验器同样生效（修复 2.x 校验短路缺陷）。
abstract class FormValidator<T> {
  const FormValidator();

  ///校验通过返回 null，否则返回错误文案
  String? validate(T? value, FormItem item, DFormStrings strings);
}

/// 最大长度校验。
class LimitLengthValidator extends FormValidator<String> {
  const LimitLengthValidator(this.maxLength);

  final int maxLength;

  @override
  String? validate(String? value, FormItem item, DFormStrings strings) {
    if (value != null && value.length > maxLength) {
      return strings.exceedMaxLength(item.titleWithoutColon);
    }
    return null;
  }
}

/// 合法数字校验。
class NumberValidator extends FormValidator<String> {
  const NumberValidator();

  @override
  String? validate(String? value, FormItem item, DFormStrings strings) {
    if (value == null || value.isEmpty) {
      return null;
    }
    if (num.tryParse(value) == null) {
      return strings.invalidNumber(item.titleWithoutColon);
    }
    return null;
  }
}

/// 正则校验。
class PatternValidator extends FormValidator<String> {
  const PatternValidator(this.pattern, this.message);

  final String pattern;
  final String message;

  @override
  String? validate(String? value, FormItem item, DFormStrings strings) {
    if (value == null || value.isEmpty) {
      return null;
    }
    if (!RegExp(pattern).hasMatch(value)) {
      return message;
    }
    return null;
  }
}
