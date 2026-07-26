///嵌套子表单三件套（DFormNestedFormField / DFormNestedItemField /
///DFormNestedListField）行为锁定测试。
library;

import 'package:dform_core/dform_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

///记录式交互实现：不弹真实弹窗/SnackBar，避免测试中残留计时器
class _RecordingInteractions extends DefaultDFormInteractions {
  final List<String> messages = [];

  @override
  void showMessage(BuildContext context, String message) {
    messages.add(message);
  }

  @override
  Future<bool> confirm(
    BuildContext context, {
    String? title,
    required String message,
  }) async {
    messages.add('confirm:$message');
    return true;
  }
}

Widget _wrap(Widget child) {
  return MaterialApp(
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  late _RecordingInteractions interactions;

  setUp(() {
    interactions = _RecordingInteractions();
    DFormInteractions.instance = interactions;
  });

  tearDown(() {
    DFormInteractions.instance = const DefaultDFormInteractions();
  });

  group('castFormValueMap / castFormValueMapList', () {
    test('宽松 Map 转换：接受 Map<dynamic, dynamic>，非法值返回 null', () {
      expect(castFormValueMap({'a': 1}), {'a': 1});
      expect(castFormValueMap(<dynamic, dynamic>{'a': 1}), {'a': 1});
      expect(castFormValueMap('not a map'), isNull);
      expect(castFormValueMap(null), isNull);
    });

    test('宽松 List 转换：非法元素按空项处理', () {
      expect(
        castFormValueMapList([
          {'a': 1},
          'bad',
          <dynamic, dynamic>{'b': 2},
        ]),
        [
          {'a': 1},
          <String, dynamic>{},
          {'b': 2},
        ],
      );
      expect(castFormValueMapList('not a list'), isNull);
    });
  });

  group('DFormNestedFormField', () {
    testWidgets('内层字段值即时回写外层结果', (tester) async {
      final outerCtrl = DFormController();
      await tester.pumpWidget(_wrap(
        DForm(
          controller: outerCtrl,
          scrollable: false,
          builder: (_, __) => DFormNestedFormField(
            formItem: FormItem(name: 'info', title: '基本信息'),
            builder: (_, __) => DFormTextField(
              formItem: FormItem(name: 'name', title: '姓名'),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      // 标题框展示
      expect(find.text('基本信息'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '张三');
      await tester.pump();
      expect(outerCtrl.getValue('info'), {'name': '张三'});
    });

    testWidgets('级联校验：内层必填为空时外层校验失败（空项也级联）',
        (tester) async {
      final outerCtrl = DFormController();
      await tester.pumpWidget(_wrap(
        DForm(
          controller: outerCtrl,
          scrollable: false,
          builder: (_, __) => DFormNestedFormField(
            formItem: FormItem(name: 'info', title: '基本信息'),
            builder: (_, __) => DFormTextField(
              formItem: FormItem(name: 'name', title: '姓名', required: true),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      // 外层非必填、值为空，但内层必填校验仍需级联失败
      expect(
        outerCtrl.validate(scrollToError: false, showMessage: false),
        isFalse,
      );

      await tester.enterText(find.byType(TextField), '张三');
      await tester.pump();
      expect(
        outerCtrl.validate(scrollToError: false, showMessage: false),
        isTrue,
      );
    });

    testWidgets('初始值注入内层表单', (tester) async {
      final outerCtrl = DFormController();
      await tester.pumpWidget(_wrap(
        DForm(
          controller: outerCtrl,
          scrollable: false,
          data: const {
            'info': {'name': '李四'},
          },
          builder: (_, __) => DFormNestedFormField(
            formItem: FormItem(name: 'info', title: '基本信息'),
            builder: (_, __) => DFormTextField(
              formItem: FormItem(name: 'name', title: '姓名'),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('李四'), findsOneWidget);
    });
  });

  group('DFormNestedListField', () {
    Widget buildList({
      required DFormController outerCtrl,
      DFormFieldController<List<Map<String, dynamic>>>? controller,
      bool required = false,
      int? minLimitNum,
      int? maxLimitNum,
      Map<String, dynamic>? data,
    }) {
      return _wrap(
        DForm(
          controller: outerCtrl,
          scrollable: false,
          data: data,
          builder: (_, __) => DFormNestedListField(
            formItem: FormItem(name: 'members', title: '成员', required: required),
            controller: controller,
            minLimitNum: minLimitNum,
            maxLimitNum: maxLimitNum,
            childItemBuilder: (_, index, node) => DFormTextField(
              formItem: FormItem(name: 'memberName', title: '姓名'),
            ),
          ),
        ),
      );
    }

    testWidgets('必填时自动补足最小项数', (tester) async {
      final outerCtrl = DFormController();
      await tester.pumpWidget(buildList(outerCtrl: outerCtrl, required: true));
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsOneWidget);
      expect(outerCtrl.getValue('members'), [<String, dynamic>{}]);

      // 项内输入回写外层列表
      await tester.enterText(find.byType(TextField), '张三');
      await tester.pump();
      expect(outerCtrl.getValue('members'), [
        {'memberName': '张三'},
      ]);
    });

    testWidgets('新增按钮追加项，达到上限时提示并拒绝', (tester) async {
      final outerCtrl = DFormController();
      await tester.pumpWidget(buildList(outerCtrl: outerCtrl, maxLimitNum: 2));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);

      // OutlinedButton.icon 运行时为私有子类，按文案定位
      final appendBtn = find.text('新增');
      await tester.tap(appendBtn);
      await tester.pumpAndSettle();
      await tester.tap(appendBtn);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNWidgets(2));

      // 超上限：拒绝并提示
      await tester.tap(appendBtn);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNWidgets(2));
      expect(interactions.messages, contains('最多只能添加2个'));
    });

    testWidgets('移除项经确认框，且不低于最小项数', (tester) async {
      final outerCtrl = DFormController();
      final listCtrl = DFormNestedListController();
      await tester.pumpWidget(buildList(
        outerCtrl: outerCtrl,
        controller: listCtrl,
        required: true,
        data: {
          'members': [
            {'memberName': '张三'},
            {'memberName': '李四'},
          ],
        },
      ));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNWidgets(2));

      listCtrl.removeAt(0);
      await tester.pumpAndSettle();
      expect(interactions.messages, contains('confirm:确定移除？'));
      expect(find.byType(TextField), findsOneWidget);
      // 索引前移后剩余项为原第 1 项
      expect(outerCtrl.getValue('members'), [
        {'memberName': '李四'},
      ]);

      // 已到最小项数：仅提示，不再弹确认框
      interactions.messages.clear();
      listCtrl.removeAt(0);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      expect(interactions.messages, contains('成员最少要有1个'));
    });

    testWidgets('级联校验：项内必填为空时外层校验失败', (tester) async {
      final outerCtrl = DFormController();
      await tester.pumpWidget(_wrap(
        DForm(
          controller: outerCtrl,
          scrollable: false,
          builder: (_, __) => DFormNestedListField(
            formItem: FormItem(name: 'members', title: '成员', required: true),
            childItemBuilder: (_, index, node) => DFormTextField(
              formItem: FormItem(name: 'memberName', title: '姓名', required: true),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(
        outerCtrl.validate(scrollToError: false, showMessage: false),
        isFalse,
      );

      await tester.enterText(find.byType(TextField), '张三');
      await tester.pump();
      expect(
        outerCtrl.validate(scrollToError: false, showMessage: false),
        isTrue,
      );
    });
  });
}
