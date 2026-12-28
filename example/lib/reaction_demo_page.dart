/// 联动与字段状态演示页。
///
/// - when/otherwise：type=A 时「附加项」显示且必填，否则收回；
/// - fulfill.state.value：单价×数量 表达式自动合计；
/// - target：联动写入其它字段；
/// - x-pattern：disabled（禁用样式）/ readPretty（详情态展示）。
library;

import 'package:dform_core/dform_core.dart';
import 'package:flutter/material.dart';

const String reactionSchema = '''
{
  "schema": {
    "type": "object",
    "properties": {
      "type": {
        "type": "string",
        "title": "业务类型",
        "x-component": "Input",
        "x-component-props": {"placeholder": "输入 A 或 B"},
        "x-index": 0
      },
      "extra": {
        "type": "string",
        "title": "附加项（A 时必填）",
        "x-component": "Input",
        "x-index": 1,
        "x-reactions": {
          "dependencies": [{"name": "type"}],
          "when": "{{\$deps.type === 'A'}}",
          "fulfill": {"state": {"visible": true, "required": true}},
          "otherwise": {"state": {"visible": false, "required": false}}
        }
      },
      "price": {
        "type": "string",
        "title": "单价",
        "x-component": "Input",
        "x-index": 2
      },
      "count": {
        "type": "string",
        "title": "数量",
        "x-component": "Input",
        "x-index": 3
      },
      "total": {
        "type": "string",
        "title": "合计（自动计算）",
        "x-component": "Input",
        "x-index": 4,
        "x-reactions": {
          "dependencies": [{"name": "price"}, {"name": "count"}],
          "fulfill": {"state": {"value": "{{\$deps.price * \$deps.count}}"}}
        }
      },
      "remark": {
        "type": "string",
        "title": "备注",
        "x-component": "Input",
        "x-index": 5,
        "x-reactions": {
          "dependencies": [{"name": "type"}],
          "target": "echo",
          "when": "{{\$deps.type === 'B'}}",
          "fulfill": {"state": {"value": "类型为B，已写入回显字段"}}
        }
      },
      "echo": {
        "type": "string",
        "title": "回显（target 写入）",
        "x-component": "Input",
        "x-index": 6
      },
      "frozen": {
        "type": "string",
        "title": "单号（禁用）",
        "x-component": "Input",
        "x-pattern": "disabled",
        "x-value": "SYS-2026-100",
        "x-index": 7
      },
      "pretty": {
        "type": "string",
        "title": "详情态",
        "x-component": "Input",
        "x-pattern": "readPretty",
        "x-value": "只读详情展示",
        "x-index": 8
      }
    }
  }
}
''';

class ReactionDemoPage extends StatefulWidget {
  const ReactionDemoPage({super.key});

  @override
  State<ReactionDemoPage> createState() => _ReactionDemoPageState();
}

class _ReactionDemoPageState extends State<ReactionDemoPage> {
  final DFormController _controller = DFormController();

  void _setType(String value) {
    _controller.setValue('type', value);
    _controller.setValue('price', '3');
    _controller.setValue('count', '4');
  }

  Future<void> _submit() async {
    final passed = await _controller.submit(scrollToError: false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(passed ? '校验通过' : '校验未通过')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('联动与字段状态')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Wrap(
              spacing: 8,
              children: [
                FilledButton(
                  onPressed: () => _setType('A'),
                  child: const Text('设为 A'),
                ),
                FilledButton.tonal(
                  onPressed: () => _setType('B'),
                  child: const Text('设为 B'),
                ),
              ],
            ),
          ),
          Expanded(
            child: DForm(
              jsonSchema: reactionSchema,
              controller: _controller,
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: _submit,
            child: const Text('提交校验'),
          ),
        ),
      ),
    );
  }
}
