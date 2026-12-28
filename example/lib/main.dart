/// dform_core 核心引擎示例入口。
///
/// 零二方依赖（仅 Flutter SDK + expressions），
/// 默认交互全部为 Flutter 原生组件（BottomSheet / DatePicker / TimePicker / SnackBar）。
library;

import 'package:dform_core/dform_core.dart';
import 'package:flutter/material.dart';

import 'controller_api_page.dart';
import 'effects_demo_page.dart';
import 'reaction_demo_page.dart';
import 'schema_form_page.dart';

void main() => runApp(const DFormCoreExampleApp());

class DFormCoreExampleApp extends StatelessWidget {
  const DFormCoreExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'dform_core 示例',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3370FF)),
        useMaterial3: true,
        // 表单样式与文案统一由 DFormThemeData 管理
        extensions: const [DFormThemeData()],
      ),
      home: const HomePage(),
    );
  }
}

/// 演示目录页：四组演示覆盖核心引擎全部能力面。
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final demos = <(String, String, WidgetBuilder)>[
      (
        'Schema 全组件表单',
        'jsonSchema + 初值渲染：文本/数字/单选/多选/下拉/日期/区间/时间/开关/'
            '多行/纯文本，含隐藏、禁用、只读态与提交校验',
        (_) => const SchemaFormPage(),
      ),
      (
        '联动与字段状态',
        'x-reactions：when/otherwise 显隐与必填、表达式合计、target 跨字段写入；'
            'x-pattern 禁用/详情态',
        (_) => const ReactionDemoPage(),
      ),
      (
        '控制器 API',
        'builder 组合式布局 + 嵌套子表单/列表：路径读写 setValuesIn/getValuesIn、'
            'merge/overwrite、reset、setFieldState、query 通配、数组增删移动',
        (_) => const ControllerApiPage(),
      ),
      (
        '生命周期 Effects',
        'onFormInit/onFieldInit、输入与赋值事件区分、重置/校验/提交事件实时订阅',
        (_) => const EffectsDemoPage(),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('dform_core 示例')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context)
                  .colorScheme
                  .primaryContainer
                  .withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '核心引擎零二方依赖，默认交互全部为 Flutter 原生实现。\n'
              '本示例用于验证 dform_core 功能的正确性与完整性。',
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          const SizedBox(height: 8),
          for (final (title, subtitle, builder) in demos)
            Card(
              margin: const EdgeInsets.symmetric(vertical: 6),
              child: ListTile(
                title: Text(title),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(subtitle, style: const TextStyle(fontSize: 12)),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: builder),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
