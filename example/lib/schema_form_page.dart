/// Schema 全组件表单演示页。
///
/// 覆盖 dform_core 全部内置组件与协议层语义：
/// Input / InputNumber / TextArea / Radio.Group / Checkbox.Group /
/// Select（单选/多选）/ DatePicker（date/daterange）/ TimePicker / Switch /
/// Content 纯文本，以及 x-display hidden、x-pattern disabled/readPretty。
library;

import 'dart:convert';

import 'package:dform_core/dform_core.dart';
import 'package:flutter/material.dart';

const String fullSchema = '''
{
  "form": {},
  "schema": {
    "type": "object",
    "properties": {
      "notice": {
        "type": "void",
        "title": "说明",
        "x-component": "Content",
        "x-content": "本表单覆盖核心引擎全部内置组件；提交时校验必填项并汇总结果。",
        "x-index": 0
      },
      "grid": {
        "type": "void",
        "x-component": "FormGrid",
        "x-index": 1,
        "properties": {
          "username": {
            "type": "string",
            "title": "姓名",
            "required": true,
            "x-component": "Input",
            "x-component-props": {"placeholder": "必填"},
            "x-index": 0
          },
          "age": {
            "type": "string",
            "title": "年龄",
            "x-component": "InputNumber",
            "x-index": 1
          }
        }
      },
      "gender": {
        "type": "string",
        "title": "性别",
        "required": true,
        "x-component": "Radio.Group",
        "x-index": 2,
        "enum": [
          {"label": "男", "value": "1"},
          {"label": "女", "value": "2"}
        ]
      },
      "hobbies": {
        "type": "array",
        "title": "爱好",
        "x-component": "Checkbox.Group",
        "x-index": 3,
        "enum": [
          {"label": "阅读", "value": "read"},
          {"label": "运动", "value": "sport"},
          {"label": "音乐", "value": "music"}
        ]
      },
      "department": {
        "type": "string",
        "title": "部门",
        "required": true,
        "x-component": "Select",
        "x-index": 4,
        "enum": [
          {"label": "研发部", "value": "rd"},
          {"label": "产品部", "value": "pd"},
          {"label": "运营部", "value": "op"}
        ]
      },
      "skills": {
        "type": "string",
        "title": "技能（多选）",
        "x-component": "Select",
        "x-component-props": {"multiple": true},
        "x-index": 5,
        "enum": [
          {"label": "Flutter", "value": "flutter"},
          {"label": "Dart", "value": "dart"},
          {"label": "Java", "value": "java"}
        ]
      },
      "entryDate": {
        "type": "string",
        "title": "入职日期",
        "x-component": "DatePicker",
        "x-component-props": {"type": "date", "format": "yyyy年MM月dd日"},
        "x-index": 6
      },
      "leavePeriod": {
        "type": "array",
        "title": "请假区间",
        "x-component": "DatePicker",
        "x-component-props": {"type": "daterange"},
        "x-index": 7
      },
      "meetingTime": {
        "type": "string",
        "title": "会议时间",
        "x-component": "TimePicker",
        "x-index": 8
      },
      "onDuty": {
        "type": "boolean",
        "title": "是否在职",
        "x-component": "Switch",
        "x-index": 9
      },
      "remark": {
        "type": "string",
        "title": "备注",
        "x-component": "Input.TextArea",
        "x-index": 10
      },
      "secretToken": {
        "type": "string",
        "title": "隐藏字段",
        "x-component": "Input",
        "x-display": "hidden",
        "x-value": "hidden-token-001",
        "x-index": 11
      },
      "frozen": {
        "type": "string",
        "title": "冻结单号（禁用）",
        "x-component": "Input",
        "x-pattern": "disabled",
        "x-value": "SYS-2026-001",
        "x-index": 12
      },
      "preview": {
        "type": "string",
        "title": "详情态展示",
        "x-component": "Input",
        "x-pattern": "readPretty",
        "x-value": "只读展示值，随表单一并提交",
        "x-index": 13
      }
    }
  }
}
''';

const Map<String, dynamic> initialData = {
  'username': '张三',
  'age': '28',
  'hobbies': ['read', 'music'],
  'onDuty': true,
  // 隐藏字段不挂载，x-value 不会随 binding 注入；
  // 协议值须经 data 注入才能随表单提交（Formily hidden 语义）
  'secretToken': 'hidden-token-001',
};

class SchemaFormPage extends StatefulWidget {
  const SchemaFormPage({super.key});

  @override
  State<SchemaFormPage> createState() => _SchemaFormPageState();
}

class _SchemaFormPageState extends State<SchemaFormPage> {
  final DFormController _controller = DFormController();

  Future<void> _submit() async {
    final passed = await _controller.submit(scrollToError: false);
    if (!passed || !mounted) {
      return;
    }
    const encoder = JsonEncoder.withIndent('  ');
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('提交结果'),
        content: SingleChildScrollView(
          child: Text(encoder.convert(_controller.nonNullValue)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Schema 全组件表单')),
      body: DForm(
        jsonSchema: fullSchema,
        data: initialData,
        controller: _controller,
        padding: const EdgeInsets.symmetric(horizontal: 16),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: _submit,
            child: const Text('提交（校验并汇总）'),
          ),
        ),
      ),
    );
  }
}
