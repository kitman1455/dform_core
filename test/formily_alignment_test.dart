import 'package:dform_core/dform_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Formily 结构对齐测试：路径系统 / Reactions 完整语义 / Effects /
/// Form 模型 API / 字段类型分流（object/array/void）/ 数组操作。
///
/// 设计器、拖拉拽、Web 组件层不在移动端实现范围（见
/// docs/FORMILY_GAP_ANALYSIS.md「不建议照搬」）。

Widget _app(
  String schema,
  Map<String, dynamic> data,
  DFormController controller, {
  DFormEffects? effects,
}) {
  return MaterialApp(
    home: Scaffold(
      body: DForm(
        jsonSchema: schema,
        data: data,
        controller: controller,
        effects: effects,
        scrollable: false,
      ),
    ),
  );
}

void main() {
  group('FormPath 路径系统', () {
    test('segments 解析', () {
      expect(FormPath.segments('a.b.0.c'), ['a', 'b', '0', 'c']);
      expect(FormPath.segments(''), isEmpty);
    });

    test('getIn / setIn / deleteIn / existIn', () {
      final map = <String, dynamic>{
        'user': <String, dynamic>{'name': '张三'},
        'items': <dynamic>[
          <String, dynamic>{'title': 'A'},
          <String, dynamic>{'title': 'B'},
        ],
      };
      expect(FormPath.getIn(map, 'user.name'), '张三');
      expect(FormPath.getIn(map, 'items.1.title'), 'B');
      expect(FormPath.getIn(map, 'items.5.title'), isNull);

      expect(FormPath.setIn(map, 'user.age', 18), isTrue);
      expect(FormPath.getIn(map, 'user.age'), 18);
      expect(FormPath.setIn(map, 'items.0.title', 'A2'), isTrue);
      expect(FormPath.getIn(map, 'items.0.title'), 'A2');
      // 缺失层级自动补建
      expect(FormPath.setIn(map, 'extra.deep.key', 'v'), isTrue);
      expect(FormPath.getIn(map, 'extra.deep.key'), 'v');
      // 数组越界写入失败
      expect(FormPath.setIn(map, 'items.9.title', 'x'), isFalse);

      expect(FormPath.existIn(map, 'user.name'), isTrue);
      expect(FormPath.deleteIn(map, 'user.age'), isTrue);
      expect(FormPath.existIn(map, 'user.age'), isFalse);
      expect(FormPath.deleteIn(map, 'items.1'), isTrue);
      expect(FormPath.getIn(map, 'items'), hasLength(1));
    });

    test('matches 通配（* 与 **）', () {
      expect(FormPath.matches('a.b', 'a.b'), isTrue);
      expect(FormPath.matches('a.*', 'a.b'), isTrue);
      expect(FormPath.matches('a.*', 'a.b.c'), isFalse);
      expect(FormPath.matches('a.**', 'a.b.c'), isTrue);
      expect(FormPath.matches('**', 'a.b.c'), isTrue);
      expect(FormPath.matches('*.b', 'a.b'), isTrue);
      expect(FormPath.matches('a.*.c', 'a.x.c'), isTrue);
      expect(FormPath.matches('a.*.c', 'a.x.y.c'), isFalse);
    });
  });

  group('Reactions 完整语义', () {
    const schema = '''
{
  "schema": {
    "properties": {
      "type": {
        "type": "string",
        "title": "类型",
        "x-component": "Input",
        "x-index": 0
      },
      "extra": {
        "type": "string",
        "title": "附加项",
        "x-component": "Input",
        "x-index": 1,
        "x-reactions": {
          "dependencies": [{"name": "type"}],
          "when": "{{\$deps.type === 'A'}}",
          "fulfill": {"state": {"visible": true, "required": true}},
          "otherwise": {"state": {"visible": false, "required": false}}
        }
      },
      "total": {
        "type": "string",
        "title": "合计",
        "x-component": "Input",
        "x-index": 2,
        "x-reactions": {
          "dependencies": [{"name": "price"}, {"name": "count"}],
          "fulfill": {"state": {"value": "{{\$deps.price * \$deps.count}}"}}
        }
      },
      "price": {"type": "string", "title": "单价", "x-component": "Input", "x-index": 3},
      "count": {"type": "string", "title": "数量", "x-component": "Input", "x-index": 4},
      "remark": {
        "type": "string",
        "title": "备注",
        "x-component": "Input",
        "x-index": 5,
        "x-reactions": {
          "dependencies": [{"name": "type"}],
          "target": "echo",
          "when": "{{\$deps.type === 'B'}}",
          "fulfill": {"state": {"value": "类型为B"}}
        }
      },
      "echo": {"type": "string", "title": "回显", "x-component": "Input", "x-index": 6}
    }
  }
}
''';

    testWidgets('when/otherwise 控制显隐与必填', (tester) async {
      final controller = DFormController();
      await tester.pumpWidget(_app(schema, {}, controller));
      await tester.pumpAndSettle();

      // 初值非 A：otherwise 生效，extra 不渲染（未挂载）
      expect(controller.findBinding('extra'), isNull);

      controller.setValue('type', 'A');
      await tester.pumpAndSettle();
      // when 为 true：字段重新挂载且必填
      final extra = controller.findBinding('extra');
      expect(extra, isNotNull);
      expect(extra!.formItem.required, isTrue);
      expect(await controller.submit(scrollToError: false, showMessage: false),
          isFalse);
      expect(controller.errors.containsKey('extra'), isTrue);

      // 切回 B：otherwise 收回显隐与必填
      controller.setValue('type', 'B');
      await tester.pumpAndSettle();
      expect(controller.findBinding('extra'), isNull);
      expect(await controller.submit(scrollToError: false, showMessage: false),
          isTrue);
    });

    testWidgets('fulfill.state.value 表达式写入（数字入文本字段）', (tester) async {
      final controller = DFormController();
      await tester.pumpWidget(_app(schema, {}, controller));
      await tester.pumpAndSettle();

      controller
        ..setValue('price', '3')
        ..setValue('count', '4');
      expect(controller.getValue('total'), '12');
    });

    testWidgets('target 写入其它字段', (tester) async {
      final controller = DFormController();
      await tester.pumpWidget(_app(schema, {}, controller));
      await tester.pumpAndSettle();

      controller.setValue('type', 'B');
      expect(controller.getValue('echo'), '类型为B');
      // 自身 remark 不受影响
      expect(controller.getValue('remark'), isNull);
    });
  });

  group('Effects 生命周期', () {
    const schema = '''
{
  "schema": {
    "properties": {
      "name": {"type": "string", "title": "姓名", "x-component": "Input"}
    }
  }
}
''';

    testWidgets('onFormInit / onFieldInit / 输入与赋值事件区分', (tester) async {
      final controller = DFormController();
      final recorder = _EffectRecorder();
      await tester.pumpWidget(_app(
        schema,
        {},
        controller,
        effects: recorder,
      ));
      await tester.pumpAndSettle();

      expect(recorder.formInit, [1]);
      expect(recorder.fieldInit, contains('name'));

      // 程序赋值：只有 value 事件，没有 input 事件
      controller.setValue('name', '程序值');
      await tester.pumpAndSettle();
      expect(recorder.events, contains('value:name'));
      expect(recorder.events, contains('formValues:name'));
      expect(recorder.events.where((e) => e.startsWith('input:')), isEmpty);
      expect(recorder.events.where((e) => e.startsWith('formInput:')), isEmpty);

      // 用户输入：value + input 双事件
      controller.findBinding('name')!.didChange('用户输入');
      await tester.pumpAndSettle();
      expect(recorder.events, contains('input:name'));
      expect(recorder.events, contains('formInput:name'));

      // 校验/提交/重置钩子
      await controller.submit(scrollToError: false, showMessage: false);
      expect(recorder.events, contains('validateEnd:true'));
      expect(recorder.events, contains('submitEnd:true'));

      await controller.reset();
      expect(recorder.events, contains('reset'));
      expect(controller.getValue('name'), isNull);
    });
  });

  group('Form 模型 API', () {
    const schema = '''
{
  "schema": {
    "properties": {
      "profile": {
        "type": "object",
        "title": "档案",
        "properties": {
          "name": {"type": "string", "title": "姓名", "x-component": "Input"},
          "city": {"type": "string", "title": "城市", "x-component": "Input"}
        }
      },
      "age": {"type": "string", "title": "年龄", "x-component": "InputNumber"}
    }
  }
}
''';

    testWidgets('setValues 合并策略 / 路径读写 / reset', (tester) async {
      final controller = DFormController();
      await tester.pumpWidget(_app(schema, {
        'profile': {'name': '张三', 'city': '北京'},
        'age': '20',
      }, controller));
      await tester.pumpAndSettle();

      // 嵌套路径读取
      expect(controller.getValuesIn('profile.name'), '张三');
      expect(controller.getValuesIn('profile.city'), '北京');
      expect(controller.existValuesIn('profile.name'), isTrue);
      expect(controller.existValuesIn('profile.missing'), isFalse);

      // 路径写入（经嵌套控制器透传，UI 同步）
      controller.setValuesIn('profile.city', '上海');
      await tester.pump();
      expect(controller.getValuesIn('profile.city'), '上海');
      expect(find.text('上海'), findsOneWidget);

      // merge 策略：嵌套 Map 递归合并
      controller.setValues({
        'profile': {'city': '深圳'},
      });
      expect(controller.getValuesIn('profile.name'), '张三');
      expect(controller.getValuesIn('profile.city'), '深圳');
      expect(controller.getValue('age'), '20');

      // overwrite 策略：整表覆盖
      controller.setValues({'age': '30'}, strategy: MergeStrategy.overwrite);
      expect(controller.getValue('age'), '30');
      expect(controller.getValuesIn('profile.name'), isNull);

      // reset：恢复 initialValues
      await controller.reset();
      expect(controller.getValuesIn('profile.name'), '张三');
      expect(controller.getValue('age'), '20');

      // 路径删除
      controller.deleteValuesIn('profile.city');
      expect(controller.getValuesIn('profile.city'), isNull);
    });

    testWidgets('setFieldState / getFieldState / query', (tester) async {
      final controller = DFormController();
      await tester.pumpWidget(_app(schema, {}, controller));
      await tester.pumpAndSettle();

      controller.setFieldState('age', (field) {
        field.setVisible(false);
        field.setRequired(true);
      });
      final state = controller.getFieldState('age');
      expect(state, isNotNull);
      expect(state!.formItem.hidden, isTrue);
      expect(state.formItem.required, isTrue);

      // query 精确
      expect(controller.query('age'), hasLength(1));
      // query 通配
      expect(controller.query('*'), isNotEmpty);
    });

    testWidgets('errors / warnings / valid', (tester) async {
      const warnSchema = '''
{
  "schema": {
    "properties": {
      "name": {"type": "string", "title": "姓名", "x-component": "Input",
        "x-validator": [{"required": true}]},
      "note": {"type": "string", "title": "备注", "x-component": "Input",
        "x-validator": [{"minLength": 3, "type": "warning"}]}
    }
  }
}
''';
      final controller = DFormController();
      await tester.pumpWidget(_app(warnSchema, {'note': 'ab'}, controller));
      await tester.pumpAndSettle();

      controller.validate(scrollToError: false, showMessage: false);
      await tester.pump();
      expect(controller.valid, isFalse);
      expect(controller.errors.keys, contains('name'));
      // warning 不阻断提交、不计入 errors
      expect(controller.warnings.keys, contains('note'));
      expect(await controller.submit(scrollToError: false, showMessage: false),
          isFalse);
      expect(find.text('备注长度不符合要求'), findsOneWidget);

      controller.setValue('name', '张三');
      expect(await controller.submit(scrollToError: false, showMessage: false),
          isTrue);
      expect(controller.valid, isTrue);
    });
  });

  group('字段类型分流（object / array / void）', () {
    testWidgets('object 聚合为 Map，array 按 items 模板渲染为列表', (tester) async {
      const schema = '''
{
  "schema": {
    "properties": {
      "profile": {
        "type": "object",
        "title": "档案",
        "properties": {
          "name": {"type": "string", "title": "姓名", "x-component": "Input"},
          "city": {"type": "string", "title": "城市", "x-component": "Input"}
        }
      },
      "works": {
        "type": "array",
        "title": "工作经历",
        "items": {
          "type": "object",
          "properties": {
            "company": {"type": "string", "title": "公司", "x-component": "Input"}
          }
        }
      }
    }
  }
}
''';
      final controller = DFormController();
      await tester.pumpWidget(_app(schema, {
        'profile': {'name': '张三'},
        'works': [
          {'company': '阿里'},
          {'company': '腾讯'},
        ],
      }, controller));
      await tester.pumpAndSettle();

      // object：值聚合为 Map
      expect(controller.getValue('profile'), {'name': '张三'});
      expect(find.text('城市'), findsOneWidget);

      // array：按模板渲染两项
      expect(find.text('公司'), findsNWidgets(2));
      expect(find.text('阿里'), findsOneWidget);
      expect(find.text('腾讯'), findsOneWidget);
      // 数组整体写入重建各项
      controller.setValue('works', [
        {'company': '字节'},
      ]);
      await tester.pumpAndSettle();
      expect(find.text('字节'), findsOneWidget);
      expect(find.text('阿里'), findsNothing);
    });

    testWidgets('void 拍平渲染（无组件对象容器）', (tester) async {
      const schema = '''
{
  "schema": {
    "properties": {
      "group": {
        "type": "void",
        "properties": {
          "name": {"type": "string", "title": "姓名", "x-component": "Input"}
        }
      }
    }
  }
}
''';
      final controller = DFormController();
      await tester.pumpWidget(_app(schema, {'name': '李四'}, controller));
      await tester.pumpAndSettle();

      // void：拍平，值为顶层键
      expect(find.text('姓名'), findsOneWidget);
      expect(find.text('李四'), findsOneWidget);
      expect(controller.getValue('name'), '李四');
    });
  });

  group('数组操作 API', () {
    testWidgets('insert / move / moveUp / moveDown / clear', (tester) async {
      final listController = DFormNestedListController();
      final rootController = DFormController();
      final item = FormItem(name: 'works', title: '经历');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DForm(
              controller: rootController,
              scrollable: false,
              items: [
                FormItem(name: 'anchor', title: '锚点'),
              ],
              builder: (items, _) => DFormNestedListField(
                formItem: item,
                controller: listController,
                childItems: [
                  FormItem(
                      name: 'company', title: '公司', component: 'Input'),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // append 两项并填充
      listController.append();
      listController.append();
      rootController.setValuesIn('works.0.company', 'A');
      rootController.setValuesIn('works.1.company', 'B');
      await tester.pumpAndSettle();
      expect(rootController.getValuesIn('works.0.company'), 'A');
      expect(rootController.getValuesIn('works.1.company'), 'B');

      // move：1 -> 0，值随项移动
      listController.move(1, 0);
      await tester.pumpAndSettle();
      expect(rootController.getValuesIn('works.0.company'), 'B');
      expect(rootController.getValuesIn('works.1.company'), 'A');

      // moveUp / moveDown
      listController.moveDown(0);
      await tester.pumpAndSettle();
      expect(rootController.getValuesIn('works.0.company'), 'A');
      expect(rootController.getValuesIn('works.1.company'), 'B');
      listController.moveUp(1);
      await tester.pumpAndSettle();
      expect(rootController.getValuesIn('works.0.company'), 'B');

      // insert
      listController.insert(1, {'company': 'C'});
      await tester.pumpAndSettle();
      expect(rootController.getValuesIn('works.1.company'), 'C');
      expect(
        (rootController.getValue('works') as List).map((e) => e['company']),
        ['B', 'C', 'A'],
      );

      // clear（无最小项数约束时）
      listController.clear();
      await tester.pumpAndSettle();
      expect(rootController.getValue('works'), isEmpty);
    });
  });
}

/// Effects 记录器（Dart 无局部类，放文件级）
class _EffectRecorder extends DFormEffects {
  final events = <String>[];
  final formInit = <int>[];
  final fieldInit = <String>[];

  _EffectRecorder() {
    onFormInit = () => formInit.add(1);
    onFieldInit = (field) => fieldInit.add('${field.formItem.name}');
    onFieldValueChange =
        (field) => events.add('value:${field.formItem.name}');
    onFieldInputChange =
        (field) => events.add('input:${field.formItem.name}');
    onFormValuesChange = (name, value) => events.add('formValues:$name');
    onFormInputChange = (name, value) => events.add('formInput:$name');
    onFormSubmitEnd = (success) => events.add('submitEnd:$success');
    onFormValidateEnd = (valid) => events.add('validateEnd:$valid');
    onFormReset = () => events.add('reset');
  }
}
