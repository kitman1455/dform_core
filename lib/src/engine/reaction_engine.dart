import 'package:expressions/expressions.dart';
import 'package:flutter/widgets.dart';

import '../model/constants.dart';
import '../model/form_item.dart';
import '../model/form_reaction.dart';
import 'dform_effects.dart';
import 'dform_scope.dart';
import 'form_validator.dart';
import 'field_binding.dart';
import 'form_parse.dart';

/// 联动引擎：`x-reactions` 完整语义（when / otherwise / target /
/// fulfill.state / fulfill.schema / fulfill.run / effects）。
///
/// 与 Formily 一致，联动属于**模型层**：注册在表单作用域而非字段
/// Widget 生命周期上，字段隐藏/未挂载时联动依旧求值与生效
/// ——状态键直接写入 [FormItem]，值键写入结果集，
/// 字段重新挂载时自然取到最新状态与值。
///
/// 移动端子集：
/// * 表达式语法归一：`===`/`!==` 按 JS 语义转 `==`/`!=`；
/// * 依赖值为数字字符串时按数值参与算术/比较；
/// * `run` 表达式按「求值结果写入目标字段值」近似实现。
class ReactionEngine {
  ReactionEngine(this._scope);

  final DFormScopeState _scope;

  final List<_ReactionTask> _tasks = [];

  ///name -> FormItem（未挂载目标的定位表）
  final Map<String, FormItem> _itemsByName = {};

  static final Map<String, Expression> _expressionCache = {};
  static const ExpressionEvaluator _evaluator = ExpressionEvaluator();

  ///按当前字段树装载联动任务并执行初始求值
  void setup(List<FormItem> items) {
    dispose();
    final flat = flattenFormItems(items);
    for (final item in flat) {
      final name = item.name;
      if (name != null) {
        _itemsByName[name] = item;
      }
      final reaction = item.reaction;
      if (reaction == null) {
        continue;
      }
      final task = _ReactionTask(item, reaction);
      _tasks.add(task);
      final events = (reaction.effects == null || reaction.effects!.isEmpty)
          ? const [DFormFieldEvents.valueChange]
          : reaction.effects!;
      final listener =
          task.listener = (_, __) => _applyTask(task);
      for (final dep in reaction.dependencies ?? const <ReactionDependency>[]) {
        final depName = dep.name;
        if (depName != null) {
          _scope.addFieldEventListener(depName, events, listener);
        }
      }
      _applyTask(task);
    }
  }

  ///卸载全部任务（DForm 重载/销毁时调用）
  void dispose() {
    for (final task in _tasks) {
      final listener = task.listener;
      if (listener != null) {
        _scope.removeFieldEventListener(listener);
      }
    }
    _tasks.clear();
    _itemsByName.clear();
  }

  void _applyTask(_ReactionTask task) {
    final reaction = task.reaction;
    // when：bool 直取；字符串按表达式求值（异常视为 false）
    final whenRaw = reaction.when;
    bool condition = true;
    if (whenRaw is bool) {
      condition = whenRaw;
    } else if (whenRaw is String && whenRaw.isNotEmpty) {
      condition = _evalExpression(whenRaw, reaction) == true;
    }
    final fulfill = condition ? reaction.fulfill : reaction.otherwise;
    if (fulfill == null) {
      return;
    }

    // 目标：缺省自身；按名解析（可能未挂载）
    final targetName = reaction.target ?? task.item.name;
    if (targetName == null) {
      return;
    }
    final binding = _scope.findBinding(targetName);
    final item = _itemsByName[targetName];
    if (binding == null && item == null) {
      // 目标既未挂载也不在当前字段树：跳过本次
      return;
    }

    final state = fulfill.state;
    if (state is Map) {
      state.forEach((key, raw) {
        _applyStateEntry('$key', raw, reaction,
            binding: binding, item: item);
      });
    }
    final schema = fulfill.schema;
    if (schema is Map) {
      _applySchemaPatch(schema.cast<String, dynamic>(),
          binding: binding, item: item);
    }
    final run = fulfill.run;
    if (run != null) {
      final result = _evalExpression(run, reaction);
      if (result != null) {
        _writeValue(result, binding: binding, item: item);
      }
    }
  }

  void _applyStateEntry(
    String key,
    dynamic raw,
    FormReaction reaction, {
    DFormFieldBinding<dynamic>? binding,
    FormItem? item,
  }) {
    switch (key) {
      case 'value':
        _writeValue(_resolveStateValue(raw, reaction),
            binding: binding, item: item);
      case 'visible':
        _setDisplay(raw == true, binding: binding, item: item);
      case 'hidden':
        if (raw == true) {
          _setDisplay(false, binding: binding, item: item);
        }
      case 'display':
        _setRawDisplay('$raw', binding: binding, item: item);
      case 'pattern':
        if (binding != null) {
          binding.setPattern('$raw');
        } else {
          item?.pattern = '$raw';
          _scope.requestFieldsRebuild();
        }
      case 'disabled':
        if (raw == true) {
          if (binding != null) {
            binding.setPattern(FormPattern.disabled);
          } else {
            item?.pattern = FormPattern.disabled;
            _scope.requestFieldsRebuild();
          }
        }
      case 'readOnly':
        if (raw == true) {
          if (binding != null) {
            binding.setPattern(FormPattern.readOnly);
          } else {
            item?.pattern = FormPattern.readOnly;
            _scope.requestFieldsRebuild();
          }
        }
      case 'readPretty':
        if (raw == true) {
          if (binding != null) {
            binding.setPattern(FormPattern.readPretty);
          } else {
            item?.pattern = FormPattern.readPretty;
            _scope.requestFieldsRebuild();
          }
        }
      case 'required':
        if (binding != null) {
          binding.setRequired(raw == true);
        } else {
          item?.required = raw == true;
          _scope.requestFieldsRebuild();
        }
      case 'title':
        if (binding != null) {
          binding.setTitle('$raw');
        } else {
          item?.title = '$raw';
          _scope.requestFieldsRebuild();
        }
      case 'componentProps':
        if (raw is Map) {
          _mergeComponentProps(raw.cast<String, dynamic>(),
              binding: binding, item: item);
        }
      case 'dataSource':
        if (raw is List) {
          final options = <RadioItem>[];
          for (final entry in raw) {
            try {
              options.add(RadioItem.fromJson(entry));
            } catch (_) {
              // 单条脏数据不阻断
            }
          }
          if (binding != null) {
            binding.setOptions(options);
          } else {
            item?.options = options;
          }
        }
      case 'initialValue':
        // 初始值语义：无值时写入
        final name = item?.name ?? binding?.formItem.name;
        if (name != null && isEmptyFormValue(_scope.savedResult[name])) {
          _writeValue(_resolveStateValue(raw, reaction),
              binding: binding, item: item);
        }
      default:
        // 未知键忽略，不阻断
        break;
    }
  }

  void _writeValue(
    dynamic value, {
    DFormFieldBinding<dynamic>? binding,
    FormItem? item,
  }) {
    if (binding != null) {
      binding.setRawValue(value);
      return;
    }
    final name = item?.name;
    if (name != null) {
      // 目标未挂载：直接写入结果集，字段挂载时自然回填
      _scope.updateSavedValue(name, value);
    }
  }

  void _setDisplay(
    bool visible, {
    DFormFieldBinding<dynamic>? binding,
    FormItem? item,
  }) {
    _setRawDisplay(visible ? FormDisplay.visible : FormDisplay.hidden,
        binding: binding, item: item);
  }

  void _setRawDisplay(
    String display, {
    DFormFieldBinding<dynamic>? binding,
    FormItem? item,
  }) {
    if (binding != null) {
      binding.setDisplay(display);
      return;
    }
    final target = item;
    if (target == null || target.display == display) {
      return;
    }
    target.display = display;
    _scope.requestFieldsRebuild();
  }

  void _mergeComponentProps(
    Map<String, dynamic> props, {
    DFormFieldBinding<dynamic>? binding,
    FormItem? item,
  }) {
    if (binding != null) {
      binding.setComponentProps(props);
      return;
    }
    final target = item;
    if (target == null) {
      return;
    }
    final merged = <String, dynamic>{};
    final existing = target.componentProps;
    if (existing is Map) {
      merged.addAll(existing.cast<String, dynamic>());
    }
    merged.addAll(props);
    target.componentProps = merged;
    _scope.requestFieldsRebuild();
  }

  void _applySchemaPatch(
    Map<String, dynamic> schema, {
    DFormFieldBinding<dynamic>? binding,
    FormItem? item,
  }) {
    if (binding != null) {
      // 已挂载：走绑定公开补丁入口（内部完成 notify 与重建请求）
      binding.applySchemaPatch(schema);
      return;
    }
    final target = item;
    if (target == null) {
      return;
    }
    final component = schema['x-component'] ?? schema['component'];
    if (component is String && component != target.component) {
      target.component = component;
    }
    final props = schema['x-component-props'] ?? schema['componentProps'];
    if (props is Map) {
      final merged = <String, dynamic>{};
      final existing = target.componentProps;
      if (existing is Map) {
        merged.addAll(existing.cast<String, dynamic>());
      }
      merged.addAll(props.cast<String, dynamic>());
      target.componentProps = merged;
    }
    final decorator = schema['x-decorator'];
    if (decorator is String) {
      target.decorator = decorator;
    }
    final title = schema['title'];
    if (title is String) {
      target.title = title;
    }
    final display = schema['x-display'];
    if (display is String) {
      target.display = display;
    }
    final pattern = schema['x-pattern'];
    if (pattern is String) {
      target.pattern = pattern;
    }
    final required = schema['required'];
    if (required is bool) {
      target.required = required;
    }
    _scope.requestFieldsRebuild();
  }

  dynamic _resolveStateValue(dynamic raw, FormReaction reaction) {
    if (raw is String && raw.contains('{{')) {
      return _evalExpression(raw, reaction);
    }
    return raw;
  }

  ///求值表达式：清洗 `{{ }}` 与 `$deps.` 前缀，归一 JS 相等运算符。
  ///
  ///异常容错：解析/求值失败按 null 处理，不中断渲染。
  dynamic _evalExpression(String raw, FormReaction reaction) {
    final cleaned = raw
        .replaceAll(RegExp(r'\{\{|\}\}'), '')
        .replaceAll(RegExp(r'\$deps\.'), '')
        // Formily 表达式为 JS 语法，归一化相等/不等运算符
        .replaceAll('===', '==')
        .replaceAll('!==', '!=');
    Expression? expression = _expressionCache[cleaned];
    if (expression == null) {
      try {
        expression = Expression.parse(cleaned);
      } catch (_) {
        expression = null;
      }
      if (expression != null) {
        _expressionCache[cleaned] = expression;
      }
    }
    if (expression == null) {
      _log('parse failed: $cleaned');
      return null;
    }
    final context = <String, dynamic>{};
    for (final dep in reaction.dependencies ?? const <ReactionDependency>[]) {
      final name = dep.name;
      if (name == null) {
        continue;
      }
      dynamic depValue = _scope.savedResult[name];
      if (depValue is String) {
        if (depValue.isEmpty) {
          depValue = null;
        } else {
          // 协议中数字多以字符串保存，算术/比较表达式按数值求值
          final number = num.tryParse(depValue);
          if (number != null) {
            depValue = number;
          }
        }
      }
      context[name] = depValue;
    }
    try {
      return _evaluator.eval(expression, context);
    } catch (error) {
      _log('$error');
      return null;
    }
  }

  void _log(String message) {
    assert(() {
      debugPrint('dform_core reaction eval failed: $message');
      return true;
    }());
  }
}

class _ReactionTask {
  _ReactionTask(this.item, this.reaction);

  final FormItem item;
  final FormReaction reaction;
  FieldEventListener? listener;
}
