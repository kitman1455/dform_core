## 1.0.0-dev.7

* [契约][去 UI 化准备] 新增 `DFormFeedback` 提示通道（`instance` + `showMessage`）：引擎不再直接依赖 `DFormInteractions` 展示失败提示；未安装时回退旧实现，存量行为不变。
* [契约][去 UI 化准备] 新增 `DFormLocalizations`（纯文案 InheritedWidget）：`DFormScopeState.strings` 优先从这里取，未注册再回退 `DFormThemeData.strings`。
* [契约][去 UI 化准备] `DFormStrings` 从 `dform_theme.dart` 拆到独立 `model/strings.dart`（原路径经 export 保持可用）：为 2.0.0 移除组件与主题做准备，校验器不再需要主题文件。
* [导出] `dform_core.dart` 新增导出 `strings.dart` / `dform_feedback.dart` / `dform_localizations.dart`。
* [测试] 既有 69 用例全部回归通过；`dart analyze` 无告警。

## 1.0.0-dev.6

* [发布] example 源码（lib/test/pubspec.yaml/README）随包发布，pub.dev 包页可展示 Examples；android/ios 平台脚手架与 pubspec.lock 仍不随包，避免消费者下载死重。

## 1.0.0-dev.5

* [校验] `date` format 规则严格化：Dart `DateTime.tryParse` 对越界日期宽松归一（如 `2026-02-30` 会被归一为 3 月 2 日而放行），改为严格回读比对年月日，对齐 Formily/dayjs 的严格日期语义；`2026-13-01` 等非法日期同样拦截。
* [测试] 新增 `format_rules_test.dart`（16 用例）：Formily `@formily/validator` 内置 13 种 format（url/email/ipv4/ipv6/number/integer/idcard/qq/phone/money/zh/date/zip）逐一锁定正反例与错误文案（带中文名），另含 Schema 端到端用例（`x-validator` format 随提交生效，三字段拦截→改值通过）。
* [示例] 新增 `example/` 示例工程（四组演示页：Schema 全组件 / 联动与字段状态 / 控制器 API / 生命周期 Effects，5 个 widget 用例；平台配置复用产品线 3.35.7 适配基线：Android Kotlin DSL Gradle 8.14.5 / AGP 8.13 / compileSdk 36，iOS 15 + UIScene；debug APK 构建通过）。
* [发布] `environment.flutter` 抬升至 `>=3.35.0`（此前漏改仍为 >=3.10.0）；`.pubignore` 排除 `example/` 平台工程，避免签名密钥等平台文件随包公开发布（示例代码见 Gitee 仓库）。
* [文档] 新增 `docs/API_REFERENCE.md` 完整 API 参考（17 章：DForm/控制器/绑定/模型层/校验/路径/联动/Effects/字段组件库/组合式与嵌套三件套/主题/交互/扩展点/常量工具），README 补链接。
* [文档] 新增 `docs/WIKI.md` 完整实现原理 Wiki（17 章：架构分层/Schema 协议/渲染管线五阶段时序/作用域/字段绑定双事件路径/值模型与嵌套双写/组合式与嵌套机制/联动引擎/校验四层/Effects 派发点/主题交互/Formily 关系/已知边界/FAQ）。
* [文档] README 新增示例工程说明；`docs/FORMILY_GAP_ANALYSIS.md` 补充 example 验证发现的两个已知边界（整表 `overwrite` 后嵌套级联校验放行、未挂载字段 `x-value` 不注入）。

## 1.0.0-dev.4

* [重构][Breaking] 对齐 Formily 2.x 设计结构（移动端子集，设计器/拖拉拽/Web 组件层除外）。
* [模型] 新增 `ReactionEngine` 模型层联动引擎：`x-reactions` 完整语义（`when`/`otherwise`/`target`/`effects`/`fulfill.state`（visible/hidden/display/pattern/required/title/value/componentProps/dataSource）/`fulfill.schema`/`fulfill.run`）；联动注册在表单作用域而非字段 Widget 生命周期，字段隐藏/未挂载时依旧生效（状态直写 FormItem、值直写结果集）。
* [模型] 新增 `FormPath` 路径系统：点路径/数组下标读写（`getIn/setIn/deleteIn/existIn`）、`*` 单段与 `**` 多段查询通配。
* [模型] `DFormController` 对齐 Form API：`values`/`initialValues` 双模型与 `reset({forceClear})`；`setValues(values, {overwrite|merge})`（嵌套 Map 递归合并）；`setValuesIn/getValuesIn/deleteValuesIn/existValuesIn`；`setFieldState/getFieldState`；`query(pattern)`；`errors/warnings/valid` 汇总。
* [模型] 字段状态写入（对齐 setFieldState）：`binding.setDisplay/setVisible/setPattern/setRequired/setTitle/setComponentProps/setOptions/applySchemaPatch/setRawValue`；显隐切换触发字段列表重建。
* [事件] 新增 `DFormEffects` 生命周期钩子（表单级：init/mount/unmount/valuesChange/inputChange/validateEnd/reset/submit 系列；字段级：init/mount/unmount/valueChange/inputChange/initialValueChange/validateEnd）；`DForm(effects:)` 注入，`EcpDForm` 同步透传；程序赋值与用户输入事件区分派发。
* [类型] Schema `type` 语义分流：`object`（无组件）→ 对象容器聚合 Map；`array` + `items` 模板 → 可增删列表（`minItems/maxItems` 协议支持）；`void` → 拍平渲染；带 `x-component` 节点保持拍平（兼容 2.x）。
* [数组] `DFormNestedListController` 对齐 ArrayField 操作：`insert/move/swap/moveUp/moveDown/clear`；嵌套子表单内层控制器自动注册，路径写值（`field.0.x`）逐层透传并回写外层。
* [校验] `x-validator` 规则支持 `type: warning/success` 反馈级别：warning 不阻断提交、经主题 `warningStyle` 展示；`errors/warnings` 分级汇总。
* [兼容] 联动表达式支持 JS 风格 `===`/`!==`；依赖值为数字字符串时按数值参与算术/比较；`syncFromSaved` 向监听链广播（嵌套外层同步）。
* [测试] 新增 `formily_alignment_test.dart`（13 用例：路径/Reactions/Effects/Form API/类型分流/数组操作），既有 26 用例全部回归通过。

## 1.0.0-dev.3

* [协议] 新增 `x-validator` 规则校验：required / format（phone、email、idcard、url、number、integer、qq、money、zh、date、zip、ipv4、ipv6）/ pattern / len / minLength / maxLength / min / max / minItems / maxItems / enum / const / whitespace / multipleOf / uniqueItems；支持首错即停、自定义 message、字符串简写，并归一化 `required`（必填星号）。
* [协议] 新增 `x-display: none` 与 `x-pattern: disabled / readPretty`；`x-visible / x-hidden / x-disabled / x-editable / x-read-only / x-read-pretty` 归一化为 display / pattern（显式 `x-display` / `x-pattern` 优先）。
* [协议] 新增 `x-content` 纯展示字段（`DFormContentField`，无输入控件）与 `x-value` 静态初值（无已保存值时写入结果集）。
* [校验] `DFormFieldBinding.validate` 先执行 `x-validator` 规则，再执行注入的 `FormValidator`；必填文案优先取规则的 `message`。
* [文案] `DFormStrings` 新增格式/长度/范围/枚举/空白/数组重复等校验文案模板。
* [测试] 新增 `protocol_layer_test.dart`（14 个用例），覆盖解析归一化、规则执行与渲染集成。

## 1.0.0-dev.2

* [新增] `Select` 支持 `x-component-props.multiple`：多选时映射到 `DFormMultiSelectField`，保存值保持 2.x 的逗号拼接字符串；解析兼容 JSON 数组串与逗号串。
* [新增] 单选/多选选项匹配兼容数字 value 与字符串互转（后端序列化差异不再丢失回显）。
* [新增] 日期/时间/日期范围字段支持 `x-component-props.format` 展示格式（如 `yyyy年MM月dd日`）；保存格式保持 2.x 协议不变。
* [新增] `DateFormats.format(DateTime, pattern)` 公共格式化能力（yyyy/yy/MM/M/dd/d/HH/H/mm/m/ss/s）。
* [测试] 新增 Select 多选协议、Checkbox.Group 数组协议、日期 format 展示与格式化工具测试。

## 1.0.0-dev.1

* 首个开发版：自 ecp_dform_app 2.1.8 抽离核心表单引擎。
* 引擎层：`FormParse` Schema 解析、`MapperFactory` 组件映射、`DFormScope` 状态共享、`DFormController` 表单控制。
* 组合式字段架构：`DFormFieldBinding` + `DFormFieldScaffold` + `DFormFieldHost`，不再使用继承扩展。
* 主题管理：`DFormThemeData`（ThemeExtension）统一样式与文案（支持国际化替换）。
* 交互注入点：`DFormInteractions`（确认框/单选/多选/日期时间/日期范围/消息提示，默认 Flutter 原生实现）。
* 内置字段：文本/数字/多行/日期/时间/日期时间/日期范围（daterange/datetimerange）/单选/下拉/多选/开关。
* 字段控制器：`DFormFieldController`（对应 2.x DynamicFieldController，支持未挂载时暂存值）。
* 自定义布局：`DForm(builder:)` 直接摆放字段组件（对应 2.x FormChildBuilder，支持不经 Schema 单独使用组件）。
* 联动引擎：`x-reactions` 表达式求值（expressions），异常容错。
* 修复自 2.x 迁移的已知缺陷：save 竞态、非必填字段格式校验短路、联动求值异常、权限双通道不一致等。
