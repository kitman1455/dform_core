import 'package:dform_core/dform_core.dart';
import 'package:dform_core/src/internal/date_formats.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _selectSchema = '''
{
  "schema": {
    "type": "object",
    "properties": {
      "tags": {
        "type": "string",
        "title": "标签",
        "x-component": "Select",
        "x-component-props": {"multiple": true},
        "enum": [
          {"label": "甲", "value": "a"},
          {"label": "乙", "value": "b"},
          {"label": "丙", "value": "c"}
        ],
        "x-index": 0
      },
      "single": {
        "type": "string",
        "title": "单选",
        "x-component": "Select",
        "enum": [
          {"label": "甲", "value": "a"},
          {"label": "乙", "value": "b"}
        ],
        "x-index": 1
      },
      "checks": {
        "type": "array",
        "title": "复选",
        "x-component": "Checkbox.Group",
        "enum": [
          {"label": "甲", "value": "a"},
          {"label": "乙", "value": "b"}
        ],
        "x-index": 2
      }
    }
  }
}
''';

const _dateSchema = '''
{
  "schema": {
    "type": "object",
    "properties": {
      "day": {
        "type": "string",
        "title": "日期",
        "x-component": "DatePicker",
        "x-component-props": {"format": "yyyy年MM月dd日"},
        "x-index": 0
      },
      "plain": {
        "type": "string",
        "title": "无格式日期",
        "x-component": "DatePicker",
        "x-index": 1
      },
      "range": {
        "type": "array",
        "title": "区间",
        "x-component": "DatePicker",
        "x-component-props": {
          "type": "daterange",
          "format": "yyyy/MM/dd"
        },
        "x-index": 2
      }
    }
  }
}
''';

Widget _app(String schema, Map<String, dynamic> data, DFormController controller) {
  return MaterialApp(
    home: Scaffold(
      body: DForm(
        jsonSchema: schema,
        data: data,
        controller: controller,
        scrollable: false,
      ),
    ),
  );
}

void main() {
  group('Select 多选', () {
    testWidgets('multiple 字段按逗号串解析与保存', (tester) async {
      final controller = DFormController();
      await tester.pumpWidget(_app(
        _selectSchema,
        {'tags': 'a,b', 'single': 'a', 'checks': ['a']},
        controller,
      ));
      await tester.pumpAndSettle();

      // 多选展示：label 顿号拼接；逗号串初值被正确拆分
      expect(find.text('甲、乙'), findsOneWidget);
      expect(find.text('甲'), findsWidgets);

      final binding = controller.findBinding('tags');
      expect(binding, isNotNull);
      // 保存格式保持 2.x Select 多选的逗号串
      expect(controller.getValue('tags'), 'a,b');

      binding!.didChange([
        RadioItem(label: '甲', value: 'a'),
        RadioItem(label: '丙', value: 'c'),
      ]);
      expect(controller.getValue('tags'), 'a,c');
    });

    testWidgets('Checkbox.Group 保存数组不变', (tester) async {
      final controller = DFormController();
      await tester.pumpWidget(_app(
        _selectSchema,
        {'checks': ['a', 'b']},
        controller,
      ));
      await tester.pumpAndSettle();
      expect(controller.getValue('checks'), ['a', 'b']);
    });

    testWidgets('单选 Select 保持单值协议', (tester) async {
      final controller = DFormController();
      await tester.pumpWidget(_app(_selectSchema, {'single': 'b'}, controller));
      await tester.pumpAndSettle();
      expect(controller.getValue('single'), 'b');
      expect(find.text('乙'), findsOneWidget);
    });
  });

  group('日期 format 展示', () {
    testWidgets('DatePicker 按 x-component-props.format 展示', (tester) async {
      final controller = DFormController();
      await tester.pumpWidget(_app(
        _dateSchema,
        {
          'day': '2024-05-01',
          'plain': '2024-05-01',
          'range': ['2024-05-01 00:00:00', '2024-05-03 00:00:00'],
        },
        controller,
      ));
      await tester.pumpAndSettle();

      expect(find.text('2024年05月01日'), findsOneWidget);
      // 未配置 format 时保持保存值原样
      expect(find.text('2024-05-01'), findsOneWidget);
      // 日期范围按 format 展示，保存值仍是数组
      expect(find.text('2024/05/01至2024/05/03'), findsOneWidget);
      expect(controller.getValue('range'),
          ['2024-05-01 00:00:00', '2024-05-03 00:00:00']);
    });

    test('DateFormats.format 支持常用 token', () {
      final date = DateTime(2024, 5, 6, 7, 8, 9);
      expect(DateFormats.format(date, 'yyyy-MM-dd'), '2024-05-06');
      expect(DateFormats.format(date, 'yyyy年M月d日'), '2024年5月6日');
      expect(DateFormats.format(date, 'HH:mm:ss'), '07:08:09');
      expect(DateFormats.format(date, 'yy/M/d H:m:s'), '24/5/6 7:8:9');
      expect(DateFormats.format(date, 'yyyy-MM-dd HH:mm:ss'), '2024-05-06 07:08:09');
    });
  });
}
