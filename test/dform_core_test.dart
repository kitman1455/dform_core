import 'dart:convert';

import 'package:dform_core/dform_core.dart';
import 'package:flutter_test/flutter_test.dart';

const _jsonSchema = '''
{
  "form": {},
  "schema": {
    "type": "object",
    "properties": {
      "layout": {
        "type": "void",
        "x-component": "FormGrid",
        "x-index": 0,
        "properties": {
          "userName": {
            "type": "string",
            "title": "姓名：",
            "required": true,
            "x-component": "Input",
            "x-index": 1
          },
          "age": {
            "type": "string",
            "title": "年龄",
            "x-component": "InputNumber",
            "x-index": 0
          }
        }
      },
      "gender": {
        "type": "string",
        "title": "性别",
        "x-component": "Radio.Group",
        "x-index": 2,
        "enum": [
          {"label": "男", "value": "1"},
          {"label": "女", "value": "2"}
        ]
      },
      "hiddenField": {
        "type": "string",
        "title": "隐藏字段",
        "x-component": "Input",
        "x-display": "hidden",
        "x-index": 3
      }
    }
  }
}
''';

void main() {
  group('DefaultParse', () {
    test('解析 schema 并按 x-index 排序', () async {
      final items = await const DefaultParse().parse(_jsonSchema, null);
      expect(items, hasLength(3));
      expect(items[0].component, ComponentType.formGrid);
      // 布局容器内子字段按 x-index 排序
      expect(items[0].children![0].name, 'age');
      expect(items[0].children![1].name, 'userName');
      expect(items[1].name, 'gender');
    });

    test('required 归一化为 bool', () async {
      final items = await const DefaultParse().parse(_jsonSchema, null);
      final flat = flattenFormItems(items);
      final userName = flat.firstWhere((it) => it.name == 'userName');
      final age = flat.firstWhere((it) => it.name == 'age');
      expect(userName.require, isTrue);
      expect(age.require, isFalse);
    });

    test('flattenFormItems 拍平布局容器', () async {
      final items = await const DefaultParse().parse(_jsonSchema, null);
      final flat = flattenFormItems(items);
      expect(flat.map((it) => it.name),
          containsAll(['userName', 'age', 'gender', 'hiddenField']));
      expect(flat.any((it) => it.component == ComponentType.formGrid), isFalse);
    });

    test('非法 json 返回空集合', () async {
      expect(await const DefaultParse().parse(null, null), isEmpty);
      expect(await const DefaultParse().parse('', null), isEmpty);
      expect(await const DefaultParse().parse('[]', null), isEmpty);
    });
  });

  group('FormItem', () {
    test('enum 选项懒解析并缓存', () async {
      final items = await const DefaultParse().parse(_jsonSchema, null);
      final gender = flattenFormItems(items).firstWhere((it) => it.name == 'gender');
      final options = gender.options;
      expect(options, hasLength(2));
      expect(options![0].label, '男');
      // 二次访问命中缓存（同一实例）
      expect(identical(gender.options, options), isTrue);
    });

    test('权限重写：Schema 未显式指定 pattern 时生效', () {
      final item = FormItem(name: 'f1');
      item.resolveWithPermission([
        FormItemPermission(value: 'f1', permissionsType: FormPermission.hidden),
      ]);
      expect(item.hidden, isTrue);
      expect(item.readOnly, isTrue);

      // Schema 显式 pattern 优先于权限
      final item2 = FormItem(name: 'f2', pattern: FormPattern.editable);
      item2.resolveWithPermission([
        FormItemPermission(value: 'f2', permissionsType: FormPermission.readOnly),
      ]);
      expect(item2.editable, isTrue);
    });

    test('titleWithoutColon 去除中英文冒号', () {
      expect(FormItem(title: '姓名：').titleWithoutColon, '姓名');
      expect(FormItem(title: 'Name:').titleWithoutColon, 'Name');
      expect(FormItem(title: '备注').titleWithoutColon, '备注');
    });
  });

  group('ReactionEngine（模型层联动）', () {
    test('依赖字段变化驱动表达式求值，异常不抛出', () {
      final scope = DFormScopeState();
      final total = FormItem(
        name: 'total',
        reaction: FormReaction.fromJson(jsonDecode('''
        {
          "dependencies": [
            {"name": "price", "property": "value"},
            {"name": "count", "property": "value"}
          ],
          "fulfill": {"state": {"value": "{{\$deps.price * \$deps.count}}"}}
        }
        ''')),
      );
      final engine = ReactionEngine(scope)..setup([total]);
      // 依赖为空时表达式失败/为空，不抛异常
      expect(scope.savedResult['total'], isNull);
      scope.updateSavedValue('price', 3);
      scope.updateSavedValue('count', 4);
      expect(scope.savedResult['total'], 12);
      // 数字字符串按数值参与求值（协议保存格式）
      scope.updateSavedValue('price', '5');
      scope.updateSavedValue('count', '6');
      expect(scope.savedResult['total'], 30);
      engine.dispose();
    });
  });

  group('DFormScopeState + DFormFieldBinding', () {
    test('即时保存：didChange 立即写入 savedResult', () {
      final scope = DFormScopeState();
      final binding = DFormFieldBinding<String>(
        formItem: FormItem(name: 'userName', title: '姓名'),
      );
      binding.attach(scope);
      binding.didChange('张三');
      expect(scope.savedResult['userName'], '张三');
      binding.dispose();
    });

    test('默认值仅在无已保存值时回填', () {
      final scope = DFormScopeState()..savedResult['f'] = 'saved';
      final binding = DFormFieldBinding<String>(
        formItem: FormItem(name: 'f', defaultValue: 'default'),
      );
      binding.attach(scope);
      expect(binding.value, 'saved');
      binding.dispose();

      final scope2 = DFormScopeState();
      final binding2 = DFormFieldBinding<String>(
        formItem: FormItem(name: 'f', defaultValue: 'default'),
      );
      binding2.attach(scope2);
      expect(binding2.value, 'default');
      expect(scope2.savedResult['f'], 'default');
      binding2.dispose();
    });

    test('必填校验与非必填格式校验均生效', () {
      final scope = DFormScopeState();
      final requiredBinding = DFormFieldBinding<String>(
        formItem: FormItem(name: 'r', title: '姓名', required: true),
      );
      requiredBinding.attach(scope);
      expect(requiredBinding.validate(), isFalse);
      expect(requiredBinding.errorText, '姓名不能为空');

      // 非必填字段填了内容时格式校验器同样执行（修复 2.x 短路）
      final optionalBinding = DFormFieldBinding<String>(
        formItem: FormItem(name: 'o', title: '年龄'),
        config: const DFormFieldConfig<String>(
          validators: [NumberValidator()],
        ),
      );
      optionalBinding.attach(scope);
      expect(optionalBinding.validate(), isTrue);
      optionalBinding.didChange('abc');
      expect(optionalBinding.validate(), isFalse);
      optionalBinding.didChange('18');
      expect(optionalBinding.validate(), isTrue);
      requiredBinding.dispose();
      optionalBinding.dispose();
    });

    test('空值时注入校验器仍执行（嵌套级联校验依赖此行为）', () {
      final scope = DFormScopeState();
      final binding = DFormFieldBinding<String>(
        formItem: FormItem(name: 'e', title: '备注'),
        config: const DFormFieldConfig<String>(
          validators: [_FailOnEmptyValidator()],
        ),
      );
      binding.attach(scope);
      // 值为空、字段非必填，注入校验器也不被短路
      expect(binding.validate(), isFalse);
      expect(binding.errorText, 'empty');
      binding.didChange('x');
      expect(binding.validate(), isTrue);
      binding.dispose();
    });

 });
}

///空值即失败的校验器：验证校验器不再被空值短路
class _FailOnEmptyValidator extends FormValidator<String> {
  const _FailOnEmptyValidator();

  @override
  String? validate(String? value, FormItem item, DFormStrings strings) =>
      isEmptyFormValue(value) ? 'empty' : null;
}
