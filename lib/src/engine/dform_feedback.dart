import 'package:flutter/widgets.dart';

/// 表单提示通道：引擎 → UI 的唯一出口。
///
/// 核心库只负责「该提示了」，不负责「怎么提示」：
/// 宿主或实现层设置 [instance] 后，`submit()/validate()` 的失败提示
/// 会走这里；未设置时回退到旧版 `DFormInteractions.instance.showMessage`，
/// 保证拆分过渡期存量代码行为不变。
abstract class DFormFeedback {
  ///全局实例；为空时回退旧交互实现
  static DFormFeedback? instance;

  const DFormFeedback();

  ///轻提示（校验失败等）
  void showMessage(BuildContext context, String message);
}
