/// 控制器 API 演示页（builder 组合式布局 + 嵌套结构）。
///
/// 通过 [DForm.builder] 直接摆放字段组件（不经过 Schema），
/// 配合 [DFormNestedFormField] / [DFormNestedListField] 演示：
/// - 路径读写：setValuesIn / getValuesIn / deleteValuesIn / existValuesIn；
/// - 整表写入：setValues（merge / overwrite 两种策略）；
/// - reset / setFieldState / query 通配；
/// - 数组操作：append / removeAt / moveUp（经 DFormNestedListController）。
library;

import 'dart:convert';

import 'package:dform_core/dform_core.dart';
import 'package:flutter/material.dart';

class ControllerApiPage extends StatefulWidget {
  const ControllerApiPage({super.key});

  @override
  State<ControllerApiPage> createState() => _ControllerApiPageState();
}

class _ControllerApiPageState extends State<ControllerApiPage> {
  final DFormController _controller = DFormController();
  final DFormNestedListController _listCtrl = DFormNestedListController();

  final List<String> _logs = ['操作日志：'];

  void _log(String line) => setState(() => _logs.insert(1, line));

  String get _snapshot =>
      const JsonEncoder.withIndent('  ').convert(_controller.nonNullValue);

  /// 嵌套子表单：object 结构
  Widget _buildInfo() => DFormNestedFormField(
        formItem: FormItem(name: 'info', title: '基本信息'),
        builder: (_, __) => Column(
          children: [
            DFormTextField(
              formItem: FormItem(name: 'name', title: '姓名', required: true),
            ),
            DFormTextField(formItem: FormItem(name: 'city', title: '城市')),
          ],
        ),
      );

  /// 嵌套列表：array 结构，项内为电话字段
  Widget _buildContacts() => DFormNestedListField(
        formItem: FormItem(name: 'contacts', title: '紧急联系人'),
        controller: _listCtrl,
        childItemBuilder: (_, index, node) => DFormTextField(
          formItem: FormItem(name: 'phone', title: '联系人 ${'$index'} 电话'),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('控制器 API')),
      body: Column(
        children: [
          Expanded(
            child: DForm(
              controller: _controller,
              scrollable: true,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              builder: (_, __) => Column(
                children: [
                  DFormTextField(
                    formItem: FormItem(
                      name: 'level',
                      title: '等级',
                    ),
                  ),
                  _buildInfo(),
                  _buildContacts(),
                ],
              ),
            ),
          ),
          Expanded(
            // SingleChildScrollView 全量构建子树，日志在视口外也可被断言定位
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: () {
                        _controller.setValuesIn('info.name', '路径写入的张三');
                        _log("setValuesIn('info.name') → "
                            "${_controller.getValuesIn('info.name')}");
                      },
                      child: const Text('嵌套路径写入'),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        _controller.setValue('level', '高级');
                        _log("setValue('level','高级') → "
                            "${_controller.getValue('level')}");
                      },
                      child: const Text('setValue / getValue'),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        _controller.setValues(
                          {'level': '合并值'},
                          strategy: MergeStrategy.merge,
                        );
                        _log('setValues(merge)：只更新给出的键，'
                            'info/contacts 保留 → ${_controller.getValue('info') != null}');
                      },
                      child: const Text('setValues merge'),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        _controller.setValues(
                          {'level': '整表值'},
                          strategy: MergeStrategy.overwrite,
                        );
                        _log('setValues(overwrite)：整表替换，'
                            'info.name=${_controller.getValuesIn('info.name')}');
                      },
                      child: const Text('setValues overwrite'),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        _controller.setFieldState(
                          'level',
                          (field) =>
                              field.setPattern(FormPattern.disabled),
                        );
                        _log("setFieldState('level') → 禁用（setPattern=disabled）");
                      },
                      child: const Text('setFieldState 禁用'),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        final matched =
                            _controller.query('**').map((b) => b.formItem.name);
                        _log('query(**) 命中 ${matched.length} 个字段：'
                            '${matched.join(', ')}');
                      },
                      child: const Text('query 通配'),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        _controller.deleteValuesIn('info.city');
                        _log("deleteValuesIn('info.city') → exist="
                            "${_controller.existValuesIn('info.city')}");
                      },
                      child: const Text('deleteValuesIn'),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        _listCtrl.append();
                        _log('数组 append() → 新增一项');
                      },
                      child: const Text('数组 append'),
                    ),
                    OutlinedButton(
                      onPressed: () {
                        _listCtrl.removeAt(0);
                        _log('数组 removeAt(0)');
                      },
                      child: const Text('数组 removeAt'),
                    ),
                    OutlinedButton(
                      onPressed: () async {
                        await _controller.reset();
                        _log('reset() → 恢复初值');
                      },
                      child: const Text('reset'),
                    ),
                    OutlinedButton(
                      onPressed: () async {
                        final passed =
                            await _controller.submit(scrollToError: false);
                        _log('submit() → passed=$passed，'
                            'errors=${_controller.errors.keys.toList()}');
                      },
                      child: const Text('submit 校验'),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Text('当前表单值（nonNullValue）：',
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(_snapshot,
                    style: const TextStyle(fontSize: 12, fontFamily: 'monospace')),
                const Divider(height: 24),
                ..._logs.map(Text.new),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
