/// dform_core example 行为验证测试。
///
/// 通过可记录的交互实现替换默认 SnackBar/确认框，避免测试残留计时器；
/// 逐页验证：导航入口、全组件渲染与提交校验、联动语义、控制器 API、
/// 生命周期 Effects 事件流。
library;

import 'package:dform_core/dform_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:example/controller_api_page.dart';
import 'package:example/effects_demo_page.dart';
import 'package:example/main.dart';
import 'package:example/reaction_demo_page.dart';
import 'package:example/schema_form_page.dart';

/// 记录式交互：不弹真实 SnackBar/确认框，其余行为与默认一致
class _RecordingInteractions extends DefaultDFormInteractions {
  final List<String> messages = [];

  @override
  void showMessage(BuildContext context, String message) =>
      messages.add(message);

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

Widget _wrap(Widget child) => MaterialApp(home: child);

/// 操作按钮可能落在视口外：先滚动可见再点击
Future<void> _tapOp(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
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

  testWidgets('首页列出四组演示并可进入', (tester) async {
    await tester.pumpWidget(const DFormCoreExampleApp());
    await tester.pumpAndSettle();

    expect(find.text('Schema 全组件表单'), findsOneWidget);
    expect(find.text('联动与字段状态'), findsOneWidget);
    expect(find.text('控制器 API'), findsOneWidget);
    expect(find.text('生命周期 Effects'), findsOneWidget);

    await tester.tap(find.text('Schema 全组件表单'));
    await tester.pumpAndSettle();
    expect(find.text('提交（校验并汇总）'), findsOneWidget);
  });

  testWidgets('Schema 表单：全组件渲染 + 显隐禁用只读态 + 提交校验与结果',
      (tester) async {
    await tester.pumpWidget(_wrap(const SchemaFormPage()));
    await tester.pumpAndSettle();

    // 初值渲染
    expect(find.text('张三'), findsOneWidget);
    expect(find.text('28'), findsOneWidget);
    // Content 纯文本
    expect(find.textContaining('本表单覆盖核心引擎全部内置组件'),
        findsOneWidget);
    // 隐藏字段不渲染（标题与值均不出现在界面上）
    expect(find.text('隐藏字段'), findsNothing);
    // 禁用/详情态展示初始值
    expect(find.text('SYS-2026-001'), findsOneWidget);
    expect(find.text('只读展示值，随表单一并提交'), findsOneWidget);

    // 必填未填（性别/部门）：提交被拦截并显示错误
    await tester.tap(find.text('提交（校验并汇总）'));
    await tester.pumpAndSettle();
    expect(find.text('性别不能为空'), findsOneWidget);

    // 选择性别与部门后提交通过，结果含隐藏字段值
    // （单选/下拉均为原生 BottomSheet 选择；标题含必填星号为富文本，
    //  改用字段组件类型定位）
    final genderField = find.byType(DFormSingleSelectField).first;
    await tester.ensureVisible(genderField);
    await tester.pumpAndSettle();
    await tester.tap(genderField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('男'));
    await tester.pumpAndSettle();

    final deptField = find.byType(DFormSingleSelectField).last;
    await tester.ensureVisible(deptField);
    await tester.pumpAndSettle();
    await tester.tap(deptField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('研发部'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('提交（校验并汇总）'));
    await tester.pumpAndSettle();
    expect(find.text('提交结果'), findsOneWidget);
    expect(find.textContaining('hidden-token-001'), findsOneWidget);
    expect(find.textContaining('gender'), findsOneWidget);
  });

  testWidgets('联动页：when/otherwise 显隐必填、表达式合计、target 写入',
      (tester) async {
    await tester.pumpWidget(_wrap(const ReactionDemoPage()));
    await tester.pumpAndSettle();

    // 初值非 A：otherwise 收回附加项
    expect(find.textContaining('附加项'), findsNothing);

    // 设为 A：附加项挂载并必填；单价×数量=12 自动合计
    await tester.tap(find.text('设为 A'));
    await tester.pumpAndSettle();
    expect(find.textContaining('附加项'), findsWidgets);
    expect(find.text('12'), findsOneWidget);

    // 设为 B：附加项收回，target 写入回显字段
    await tester.tap(find.text('设为 B'));
    await tester.pumpAndSettle();
    expect(find.textContaining('附加项'), findsNothing);
    expect(find.text('类型为B，已写入回显字段'), findsOneWidget);

    // x-pattern 初始态
    expect(find.text('SYS-2026-100'), findsOneWidget);
    expect(find.text('只读详情展示'), findsOneWidget);
  });

  testWidgets('控制器页：路径读写、数组增删、策略写入与级联校验',
      (tester) async {
    await tester.pumpWidget(_wrap(const ControllerApiPage()));
    await tester.pumpAndSettle();

    // 级联校验：info.name 必填为空 → 提交失败
    await _tapOp(tester, find.text('submit 校验'));
    expect(find.textContaining('passed=false'), findsOneWidget);

    // 嵌套路径写入
    await _tapOp(tester, find.text('嵌套路径写入'));
    expect(find.textContaining('路径写入的张三'), findsWidgets);

    // 再次提交：必填已满足 → 通过
    await _tapOp(tester, find.text('submit 校验'));
    expect(find.textContaining('passed=true'), findsOneWidget);

    // 数组 append：新增一项（联系人 0 电话）
    await _tapOp(tester, find.text('数组 append'));
    expect(find.textContaining('联系人 0 电话'), findsWidgets);

    // merge：仅更新给出的键，嵌套结构保留
    await _tapOp(tester, find.text('setValues merge'));
    expect(find.textContaining('info/contacts 保留 → true'), findsOneWidget);

    // overwrite：整表替换，未给出的键被清空
    await _tapOp(tester, find.text('setValues overwrite'));
    expect(find.textContaining('info.name=null'), findsOneWidget);

    // 级联校验通过后继续：setFieldState 禁用 + query 通配
    await _tapOp(tester, find.text('setFieldState 禁用'));
    await _tapOp(tester, find.text('query 通配'));
    expect(find.textContaining('query(**) 命中'), findsOneWidget);

    // 数组 removeAt（经确认框，录制实现直接放行）
    await _tapOp(tester, find.text('数组 removeAt'));
    expect(interactions.messages, contains('confirm:确定移除？'));
  });

  testWidgets('Effects 页：初始化事件、输入与程序赋值事件区分',
      (tester) async {
    await tester.pumpWidget(_wrap(const EffectsDemoPage()));
    await tester.pumpAndSettle();

    expect(find.textContaining('form:init'), findsOneWidget);
    expect(find.textContaining('field:init name'), findsOneWidget);

    // 用户输入：input + value 双事件
    await tester.enterText(find.byType(TextField).first, '张三');
    await tester.pumpAndSettle();
    expect(find.textContaining('form:input name=张三'), findsOneWidget);
    expect(find.textContaining('form:values name=张三'), findsOneWidget);

    // 程序赋值：只有 value 事件，没有 input 事件
    await tester.tap(find.text('程序赋值 name'));
    await tester.pumpAndSettle();
    expect(find.textContaining('form:values name=程序赋值'), findsWidgets);
    expect(find.textContaining('form:input name=程序赋值'), findsNothing);

    // 提交触发校验事件（无必填项 → 通过）
    await tester.tap(find.text('提交（触发校验事件）'));
    await tester.pumpAndSettle();
    expect(find.textContaining('form:validateEnd valid=true'), findsOneWidget);
  });
}
