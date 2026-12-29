import 'package:flutter/widgets.dart';

import '../model/strings.dart';

/// 表单文案注入点（纯数据，不带任何样式）。
///
/// 校验器与引擎内部文案通过这里取 [DFormStrings]；
/// 未注册时回退到旧版 `DFormThemeData.strings`，再回退默认文案。
/// 实现层（如 dform_mobile）只需在表单外层包一层本组件即可接管文案。
class DFormLocalizations extends InheritedWidget {
  const DFormLocalizations({
    super.key,
    this.strings = const DFormStrings(),
    required super.child,
  });

  final DFormStrings strings;

  ///取当前作用域文案；未注册返回 null（不建立依赖，可在任意时机调用）
  static DFormStrings? maybeStringsOf(BuildContext context) {
    return context
        .getInheritedWidgetOfExactType<DFormLocalizations>()
        ?.strings;
  }

  @override
  bool updateShouldNotify(DFormLocalizations oldWidget) =>
      strings != oldWidget.strings;
}
