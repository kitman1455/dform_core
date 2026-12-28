import 'package:dform_core/dform_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _protocolSchema = '''
{
  "schema": {
    "type": "object",
    "properties": {
      "contact": {
        "type": "string",
        "title": "联系电话",
        "x-component": "Input",
        "x-validator": [{"required": true}, {"format": "phone"}],
        "x-index": 0
      },
      "name": {
        "type": "string",
        "title": "姓名",
        "x-component": "Input",
        "x-value": "张三",
        "x-index": 1
      },
      "secret": {
        "type": "string",
        "title": "隐藏值",
        "x-component": "Input",
        "x-display": "none",
        "x-index": 2
      },
      "readonlyField": {
        "type": "string",
        "title": "只读项",
        "x-component": "Input",
        "x-read-only": true,
        "x-index": 3
      },
      "disabledField": {
        "type": "string",
        "title": "禁用项",
        "x-component": "Input",
        "x-disabled": true,
        "x-index": 4
      },
      "prettyField": {
        "type": "string",
        "title": "详情项",
        "x-component": "Input",
        "x-read-pretty": true,
        "x-index": 5
      },
      "hint": {
        "type": "void",
        "x-content": "这是一段说明",
        "x-index": 6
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
  group('FormItem 协议解析', () {
    test('x-validator 数组解析并归一化 required', () {
      final item = FormItem.fromJson({
        'name': 'contact',
        'title': '联系电话',
        'x-validator': [
          {'required': true, 'message': '请填写联系电话'},
          {'format': 'phone'},
          {'minLength': 11},
        ],
      });
      expect(item.validatorRules, hasLength(3));
      expect(item.required, isTrue);
      expect(item.validatorRules![0].message, '请填写联系电话');
      expect(item.validatorRules![1].format, 'phone');
      expect(item.validatorRules![2].minLength, 11);
    });

    test('x-validator 字符串简写', () {
      expect(FormItem.fromJson({'x-validator': 'phone'}).validatorRules!.single.format,
          'phone');
      expect(FormItem.fromJson({'x-validator': 'required'}).required, isTrue);
    });

    test('布尔属性归一化为 display / pattern', () {
      expect(
        FormItem.fromJson({'x-visible': false}).hidden,
        isTrue,
      );
      expect(
        FormItem.fromJson({'x-hidden': true}).hidden,
        isTrue,
      );
      expect(
        FormItem.fromJson({'x-disabled': true}).pattern,
        FormPattern.disabled,
      );
      expect(
        FormItem.fromJson({'x-read-only': true}).pattern,
        FormPattern.readOnly,
      );
      expect(
        FormItem.fromJson({'x-editable': false}).pattern,
        FormPattern.readOnly,
      );
      expect(
        FormItem.fromJson({'x-read-pretty': true}).pattern,
        FormPattern.readPretty,
      );
      // 显式 x-pattern 优先
      expect(
        FormItem.fromJson({'x-pattern': 'editable', 'x-disabled': true}).pattern,
        FormPattern.editable,
      );
    });

    test('display: none 与 x-content / x-value', () {
      final none = FormItem.fromJson({'x-display': 'none'});
      expect(none.hidden, isTrue);
      expect(none.displayNone, isTrue);

      final content = FormItem.fromJson({'type': 'void', 'x-content': '说明'});
      expect(content.content, '说明');

      final value = FormItem.fromJson({'x-value': 'static'});
      expect(value.hasStaticValue, isTrue);
      expect(value.staticValue, 'static');
    });

    test('toJson 回写协议键', () {
      final item = FormItem.fromJson({
        'name': 'f',
        'x-validator': [
          {'required': true}
        ],
        'x-content': '说明',
        'x-value': 'v',
      });
      final json = item.toJson();
      expect(json['x-validator'], isNotNull);
      expect(json['x-content'], '说明');
      expect(json['x-value'], 'v');
    });
  });

  group('RuleValidator 规则执行', () {
    const strings = DFormStrings();
    final item = FormItem(title: '联系电话');

    String? run(dynamic value, List<Map<String, dynamic>> rules) =>
        RuleValidator.firstError(
          value,
          ValidatorRule.parse(rules),
          item,
          strings,
        );

    test('required 与自定义文案', () {
      expect(run('', [
        {'required': true}
      ]), '联系电话不能为空');
      expect(run('', [
        {'required': true, 'message': '请填写'}
      ]), '请填写');
    });

    test('format：phone / email / idcard / 未知 format', () {
      expect(run('123', [
        {'format': 'phone'}
      ]), '联系电话格式不正确（手机号）');
      expect(run('13800138000', [
        {'format': 'phone'}
      ]), isNull);
      expect(run('a@b.com', [
        {'format': 'email'}
      ]), isNull);
      expect(run('110101199001011234', [
        {'format': 'idcard'}
      ]), isNull);
      expect(run('anything', [
        {'format': 'custom-unknown'}
      ]), isNull);
    });

    test('长度：len / minLength / maxLength', () {
      expect(run('abc', [
        {'len': 2}
      ]), isNotNull);
      expect(run('ab', [
        {'len': 2}
      ]), isNull);
      expect(run('a', [
        {'minLength': 2}
      ]), isNotNull);
      expect(run('abcd', [
        {'maxLength': 3}
      ]), isNotNull);
    });

    test('pattern / 枚举 / 空白 / 数值范围', () {
      expect(run('abc', [
        {'pattern': r'^\d+$'}
      ]), '联系电话格式不符合要求');
      expect(run('x', [
        {'enum': ['a', 'b']}
      ]), '联系电话不在可选范围内');
      expect(run('   ', [
        {'whitespace': true}
      ]), '联系电话不能为空白字符');
      expect(run('5', [
        {'min': 10}
      ]), '联系电话数值超出范围');
      expect(run('15', [
        {'min': 10, 'max': 20}
      ]), isNull);
      expect(run('5', [
        {'min': 10}
      ]), isNotNull);
    });

    test('空值只受 required / whitespace 约束', () {
      expect(run('', [
        {'minLength': 2}
      ]), isNull);
      expect(run('', [
        {'pattern': r'^\d+$'}
      ]), isNull);
      expect(run('', [
        {'format': 'phone'}
      ]), isNull);
    });

    test('首错即停', () {
      expect(run('x', [
        {'minLength': 5, 'message': '长度错误'},
        {'pattern': r'^\d+$', 'message': '格式错误'},
      ]), '长度错误');
    });
  });

  group('协议层集成', () {
    testWidgets('x-validator 生效：空值/格式/通过三态', (tester) async {
      final controller = DFormController();
      await tester.pumpWidget(_app(_protocolSchema, {}, controller));
      await tester.pumpAndSettle();

      expect(await controller.submit(scrollToError: false, showMessage: false),
          isFalse);
      await tester.pump();
      expect(find.text('联系电话不能为空'), findsOneWidget);

      controller.setValue('contact', '123');
      expect(await controller.submit(scrollToError: false, showMessage: false),
          isFalse);
      await tester.pump();
      expect(find.text('联系电话格式不正确（手机号）'), findsOneWidget);

      controller.setValue('contact', '13800138000');
      expect(await controller.submit(scrollToError: false, showMessage: false),
          isTrue);
    });

    testWidgets('x-value 回填、x-display none 保值不渲染、实例内容可见',
        (tester) async {
      final controller = DFormController();
      await tester.pumpWidget(_app(
        _protocolSchema,
        {'secret': 's1'},
        controller,
      ));
      await tester.pumpAndSettle();

      // x-value 作为初值展示，并写入结果集
      expect(find.text('张三'), findsWidgets);
      expect(controller.getValue('name'), '张三');

      // none 不渲染，但值保留
      expect(find.text('隐藏值'), findsNothing);
      expect(controller.getValue('secret'), 's1');

      // x-content 纯展示
      expect(find.text('这是一段说明'), findsOneWidget);
    });

    testWidgets('readOnly / disabled / readPretty 均不可编辑且展示值',
        (tester) async {
      final controller = DFormController();
      await tester.pumpWidget(_app(
        _protocolSchema,
        {
          'readonlyField': '只读值',
          'disabledField': '禁用值',
          'prettyField': '详情值',
        },
        controller,
      ));
      await tester.pumpAndSettle();

      expect(find.text('只读值'), findsOneWidget);
      expect(find.text('禁用值'), findsOneWidget);
      expect(find.text('详情值'), findsOneWidget);

      // 三个字段都不是输入框：只剩 contact 与 name 两个可编辑输入框
      expect(find.byType(TextField), findsNWidgets(2));

      // 只读/禁用/详情态不参与校验
      controller.setValue('contact', '13800138000');
      expect(await controller.submit(scrollToError: false, showMessage: false),
          isTrue);
    });
  });
}
