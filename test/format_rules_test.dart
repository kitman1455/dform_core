/// Formily 内置 format 校验规则全量行为锁定测试。
///
/// Formily `@formily/validator`（2.3.7）`ValidatorFormats` 默认内置 13 种：
/// url / email / ipv6 / ipv4 / number / integer / idcard / qq /
/// phone / money / zh / date / zip。
/// 本文件逐一锁定 dform_core `RuleValidator` 对全部 13 种规则的正反例行为，
/// 并含一个 Schema 端到端用例（x-validator format → 提交校验）。
library;

import 'package:dform_core/dform_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const strings = DFormStrings();
  final item = FormItem(title: '测试字段');

  String? run(dynamic value, String format) => RuleValidator.firstError(
        value,
        ValidatorRule.parse([
          {'format': format}
        ]),
        item,
        strings,
      );

  group('内置 format 全量规则（Formily ValidatorFormats 13 种）', () {
    test('URL 地址（url）', () {
      expect(run('https://example.com/path?q=1', 'url'), isNull);
      expect(run('http://a.b.c', 'url'), isNull);
      expect(run('example.com', 'url'), isNotNull);
      expect(run('ftp://example.com', 'url'), isNotNull);
    });

    test('邮箱格式（email）', () {
      expect(run('user.name+tag@example.co', 'email'), isNull);
      expect(run('not-an-email', 'email'), isNotNull);
      expect(run('a@b', 'email'), isNotNull);
    });

    test('数字格式（number）', () {
      expect(run('123.45', 'number'), isNull);
      expect(run('-12', 'number'), isNull);
      expect(run('12a', 'number'), isNotNull);
    });

    test('整数格式（integer）', () {
      expect(run('42', 'integer'), isNull);
      expect(run('4.5', 'integer'), isNotNull);
      expect(run('abc', 'integer'), isNotNull);
    });

    test('身份证格式（idcard）', () {
      expect(run('110101199001011234', 'idcard'), isNull);
      expect(run('11010119900101123X', 'idcard'), isNull);
      expect(run('1101011990010', 'idcard'), isNotNull);
      expect(run('12345678901234567', 'idcard'), isNotNull);
    });

    test('手机号格式（phone）', () {
      expect(run('13800138000', 'phone'), isNull);
      expect(run('19912345678', 'phone'), isNull);
      expect(run('12345678901', 'phone'), isNotNull);
      expect(run('1380013800', 'phone'), isNotNull);
    });

    test('货币格式（money）', () {
      expect(run('1234', 'money'), isNull);
      expect(run('1234.5', 'money'), isNull);
      expect(run('1234.56', 'money'), isNull);
      expect(run('1234.567', 'money'), isNotNull);
      expect(run('-5', 'money'), isNotNull);
    });

    test('中文格式（zh）', () {
      expect(run('中文测试', 'zh'), isNull);
      expect(run('abc', 'zh'), isNotNull);
      expect(run('中文abc', 'zh'), isNotNull);
    });

    test('日期格式（date）', () {
      expect(run('2026-12-28', 'date'), isNull);
      expect(run('2026-02-30', 'date'), isNotNull);
      expect(run('2026/12/28', 'date'), isNotNull);
    });

    test('邮编格式（zip）', () {
      expect(run('510000', 'zip'), isNull);
      expect(run('012345', 'zip'), isNotNull);
      expect(run('1234', 'zip'), isNotNull);
    });

    test('QQ 号（qq）', () {
      expect(run('12345', 'qq'), isNull);
      expect(run('01234', 'qq'), isNotNull);
    });

    test('IPv4 地址（ipv4）', () {
      expect(run('192.168.1.1', 'ipv4'), isNull);
      expect(run('999.1.1.1', 'ipv4'), isNotNull);
      expect(run('1.2.3', 'ipv4'), isNotNull);
    });

    test('IPv6 地址（ipv6）', () {
      expect(run('::1', 'ipv6'), isNull);
      expect(run('2001:0db8::ff00:42:8329', 'ipv6'), isNull);
      expect(run('abc', 'ipv6'), isNotNull);
    });

    test('错误文案带 format 中文名', () {
      expect(run('abc', 'zip'), '测试字段格式不正确（邮编）');
      expect(run('abc', 'money'), '测试字段格式不正确（金额）');
      expect(run('abc', 'zh'), '测试字段格式不正确（中文）');
    });

    test('未识别 format 直接通过（自定义 format 由宿主自行校验）', () {
      expect(run('anything', 'custom-format'), isNull);
    });
  });

  testWidgets('Schema 端到端：x-validator format 规则随提交生效', (tester) async {
    const schema = '''
{
  "schema": {
    "properties": {
      "site": {
        "type": "string",
        "title": "网址",
        "x-component": "Input",
        "x-validator": [{"format": "url"}]
      },
      "amount": {
        "type": "string",
        "title": "金额",
        "x-component": "Input",
        "x-validator": [{"format": "money"}]
      },
      "born": {
        "type": "string",
        "title": "出生日期",
        "x-component": "Input",
        "x-validator": [{"format": "date"}]
      }
    }
  }
}
''';
    final controller = DFormController();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: DForm(
          jsonSchema: schema,
          controller: controller,
          scrollable: false,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    // 填入非法值：url / money / date 规则均拦截
    controller
      ..setValue('site', 'not-a-url')
      ..setValue('amount', '12.345')
      ..setValue('born', '2026-02-30');
    expect(await controller.submit(scrollToError: false, showMessage: false),
        isFalse);
    expect(controller.errors, contains('site'));
    expect(controller.errors, contains('amount'));
    expect(controller.errors, contains('born'));

    // 改为合法值后提交通过
    controller
      ..setValue('site', 'https://example.com')
      ..setValue('amount', '1234.56')
      ..setValue('born', '2026-12-28');
    expect(await controller.submit(scrollToError: false, showMessage: false),
        isTrue);
    expect(controller.valid, isTrue);
  });
}
