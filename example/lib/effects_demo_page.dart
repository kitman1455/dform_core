/// 生命周期 Effects 演示页。
///
/// 通过 [DFormEffects] 实时订阅表单/字段事件：
/// - 表单级：init / mount / unmount / values 变化 / 输入 / 校验 / 重置 / 提交；
/// - 字段级：init / mount / unmount / 值变化（含程序赋值）/ 用户输入（不含程序赋值）。
library;

import 'package:dform_core/dform_core.dart';
import 'package:flutter/material.dart';

const String effectsSchema = '''
{
  "schema": {
    "properties": {
      "name": {"type": "string", "title": "姓名", "x-component": "Input"},
      "city": {"type": "string", "title": "城市", "x-component": "Input"}
    }
  }
}
''';

/// 把事件流回灌到页面的事件订阅者。
class _FeedEffects extends DFormEffects {
  _FeedEffects(void Function(String line) append) {
    onFormInit = () => append('form:init');
    onFormMount = () => append('form:mount');
    onFormUnmount = () => append('form:unmount');
    onFormValuesChange = (name, value) => append('form:values $name=$value');
    onFormInputChange = (name, value) => append('form:input $name=$value');
    onFormValidateEnd = (valid) => append('form:validateEnd valid=$valid');
    onFormReset = () => append('form:reset');
    onFieldInit = (field) => append('field:init ${field.formItem.name}');
    onFieldMount = (field) => append('field:mount ${field.formItem.name}');
    onFieldUnmount = (field) => append('field:unmount ${field.formItem.name}');
    onFieldValueChange =
        (field) => append('field:value ${field.formItem.name}=${field.value}');
    onFieldInputChange = (field) =>
        append('field:input ${field.formItem.name}=${field.value}');
  }
}

class EffectsDemoPage extends StatefulWidget {
  const EffectsDemoPage({super.key});

  @override
  State<EffectsDemoPage> createState() => _EffectsDemoPageState();
}

class _EffectsDemoPageState extends State<EffectsDemoPage> {
  final DFormController _controller = DFormController();
  final List<String> _events = ['事件流（新→旧）：'];

  late final _FeedEffects _effects = _FeedEffects(
    (line) => WidgetsBinding.instance.addPostFrameCallback(
      (_) {
        if (mounted) setState(() => _events.insert(1, line));
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('生命周期 Effects')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Wrap(
              spacing: 8,
              children: [
                FilledButton.tonal(
                  onPressed: () => _controller.setValue('name', '程序赋值'),
                  child: const Text('程序赋值 name'),
                ),
                FilledButton.tonal(
                  onPressed: () async {
                    await _controller.submit(scrollToError: false);
                  },
                  child: const Text('提交（触发校验事件）'),
                ),
              ],
            ),
          ),
          Expanded(
            child: DForm(
              jsonSchema: effectsSchema,
              controller: _controller,
              effects: _effects,
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              itemCount: _events.length,
              itemBuilder: (context, index) => Text(
                _events[index],
                style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
