import 'package:flutter/material.dart';

import '../model/form_item.dart';
import '../theme/dform_theme.dart';

/// dform 交互注入点。
///
/// 核心库不依赖任何弹窗/选择器二方库（如 ecp_widget、smart_dialog），
/// 默认实现全部基于 Flutter 原生组件；上层可整体替换：
/// ```dart
/// DFormInteractions.instance = MyEcpInteractions();
/// ```
abstract class DFormInteractions {
  ///全局实例，可被上层替换
  static DFormInteractions instance = const DefaultDFormInteractions();

  const DFormInteractions();

  ///轻提示（校验失败等）
  void showMessage(BuildContext context, String message);

  ///确认框（嵌套列表移除等），确认返回 true。
  ///
  ///提供默认实现，上层可覆写接入自有弹窗。
  Future<bool> confirm(
    BuildContext context, {
    String? title,
    required String message,
  }) async {
    final strings = DFormThemeData.of(context).strings;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title ?? strings.tipsTitle),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(strings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(strings.confirm),
          ),
        ],
      ),
    );
    return result == true;
  }

  ///单选选择器，返回选中项；取消返回 null
  Future<RadioItem?> pickSingle(
    BuildContext context, {
    required List<RadioItem> items,
    RadioItem? selected,
    String? title,
  });

  ///多选选择器，返回选中项列表；取消返回 null
  Future<List<RadioItem>?> pickMulti(
    BuildContext context, {
    required List<RadioItem> items,
    List<RadioItem>? selected,
    int? limit,
    String? title,
  });

  ///日期选择
  Future<DateTime?> pickDate(
    BuildContext context, {
    DateTime? initial,
    DateTime? first,
    DateTime? last,
  });

  ///日期范围选择
  Future<DateTimeRange?> pickDateRange(
    BuildContext context, {
    DateTimeRange? initial,
    DateTime? first,
    DateTime? last,
  });

  ///时间选择
  Future<TimeOfDay?> pickTime(BuildContext context, {TimeOfDay? initial});
}

/// 默认交互实现（纯 Flutter 原生）。
class DefaultDFormInteractions extends DFormInteractions {
  const DefaultDFormInteractions();

  @override
  void showMessage(BuildContext context, String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Future<RadioItem?> pickSingle(
    BuildContext context, {
    required List<RadioItem> items,
    RadioItem? selected,
    String? title,
  }) {
    return showModalBottomSheet<RadioItem>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.6,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SheetTitle(title: title),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: items.length,
                    itemBuilder: (_, index) {
                      final item = items[index];
                      final checked = item == selected;
                      return ListTile(
                        title: Text(item.label ?? ''),
                        trailing: checked
                            ? Icon(
                                Icons.check,
                                color: Theme.of(ctx).colorScheme.primary,
                              )
                            : null,
                        onTap: () => Navigator.of(ctx).pop(item),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Future<List<RadioItem>?> pickMulti(
    BuildContext context, {
    required List<RadioItem> items,
    List<RadioItem>? selected,
    int? limit,
    String? title,
  }) {
    final strings = DFormThemeData.of(context).strings;
    return showModalBottomSheet<List<RadioItem>>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final checkedItems = List<RadioItem>.of(selected ?? const []);
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.6,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _SheetTitle(
                      title: title,
                      trailing: TextButton(
                        onPressed: () => Navigator.of(ctx).pop(checkedItems),
                        child: Text(strings.confirm),
                      ),
                    ),
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: items.length,
                        itemBuilder: (_, index) {
                          final item = items[index];
                          final checked = checkedItems.contains(item);
                          return CheckboxListTile(
                            value: checked,
                            title: Text(item.label ?? ''),
                            controlAffinity: ListTileControlAffinity.leading,
                            onChanged: (value) {
                              setSheetState(() {
                                if (value == true) {
                                  if (limit != null &&
                                      limit > 0 &&
                                      checkedItems.length >= limit) {
                                    DFormInteractions.instance.showMessage(
                                      ctx,
                                      strings.exceedSelectLimit(limit),
                                    );
                                    return;
                                  }
                                  checkedItems.add(item);
                                } else {
                                  checkedItems.remove(item);
                                }
                              });
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Future<DateTime?> pickDate(
    BuildContext context, {
    DateTime? initial,
    DateTime? first,
    DateTime? last,
  }) {
    return showDatePicker(
      context: context,
      initialDate: initial ?? DateTime.now(),
      firstDate: first ?? DateTime(1900),
      lastDate: last ?? DateTime(2100),
    );
  }

  @override
  Future<DateTimeRange?> pickDateRange(
    BuildContext context, {
    DateTimeRange? initial,
    DateTime? first,
    DateTime? last,
  }) {
    return showDateRangePicker(
      context: context,
      initialDateRange: initial,
      firstDate: first ?? DateTime(1900),
      lastDate: last ?? DateTime(2100),
    );
  }

  @override
  Future<TimeOfDay?> pickTime(BuildContext context, {TimeOfDay? initial}) {
    return showTimePicker(
      context: context,
      initialTime: initial ?? TimeOfDay.now(),
    );
  }
}

class _SheetTitle extends StatelessWidget {
  const _SheetTitle({this.title, this.trailing});

  final String? title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = DFormThemeData.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title ?? '',
              style: theme.titleStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
