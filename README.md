# dform_core

[English](./README_EN.md) | 简体中文

Schema 驱动的 Flutter 动态表单引擎核心库。承载与业务无关的表单能力：Schema 解析、组件映射、状态管理、字段联动、同步/异步校验与主题管理。

> 本库为 [ecp_dform_app](https://gitee.com/kitman/ecp_dform_app) 3.0 架构重构（核心库抽离）的产物，设计规则与背景见其 `docs/OPTIMIZATION.md` 第六章。
>
> 组件与主题层已拆分至 [dform_mobile](https://github.com/kitman1455/dform_mobile)（移动端实现）；自 2.0.0 起 core 将只保留引擎与协议。过渡契约（`DFormFeedback` / `DFormLocalizations` / 容器节点 mapper 直通）已于 1.0.0-dev.7 落地。

## 设计原则

1. **零二方依赖**：仅依赖 Flutter SDK 与 `expressions`（联动表达式引擎），不依赖任何 `ecp_*` / `dict_*` 内部库；
2. **组合代替继承**：字段组件由三个正交部件组合装配，不使用继承扩展——
   - `DFormFieldBinding<T>`：值绑定与生命周期（注册/保存/校验/联动/值转换），全部字段共用；
   - `DFormFieldScaffold`：布局骨架（标题/必填*/内容槽/尾部槽/错误），样式全部取自主题；
   - 具体字段：薄壳 Widget，通过 `DFormFieldHost` 组合以上二者，仅实现自己的内容区；
3. **主题统一管理**：所有默认样式与文案由 `DFormThemeData`（`ThemeExtension`）提供，构造参数仅作实例级覆盖；
4. **交互可注入**：弹窗/选择器/消息提示通过 `DFormInteractions` 注入点替换，默认实现基于 Flutter 原生组件。

## 快速开始

```dart
// 1.（可选）注册主题与交互实现
MaterialApp(
  theme: ThemeData(extensions: const [DFormThemeData()]),
);

// 2. 渲染表单
final controller = DFormController();

DForm(
  jsonSchema: jsonSchemaString, // 样式 Json（Formily 风格 x-* 协议）
  dataSchema: dataJsonString,   // 数据 Json（name -> value 扁平键值对）
  controller: controller,
  editable: true,
);

// 3. 提交
final ok = await controller.submit(); // 校验失败自动滚动到错误字段
final data = controller.value;
```

## 内置字段

| ComponentType | 组件 |
|---|---|
| `Input` | `DFormTextField` |
| `InputNumber` / `ElInputNumber` | `DFormNumberField` |
| `Input.TextArea` / `remark` | `DFormTextAreaField` |
| `DatePicker` / `TimePicker` / `YiTimeDate` | `DFormDateTimeField` |
| `Radio.Group` / `Select` | `DFormSingleSelectField` |
| `Checkbox.Group` | `DFormMultiSelectField` |
| `Switch` | `DFormSwitchField` |
| `FormGrid` / `FormGrid.GridColumn` | 布局容器（递归渲染子组件） |

未识别的组件类型由上层扩展库通过自定义 `MapperFactory` 接管（如 ecp 特有的上传、人员选择等组件）。

## 扩展点

| 扩展点 | 用途 |
|---|---|
| `MapperFactory` | 自定义 FormItem → Widget 映射（可级联到默认工厂） |
| `FormParse` | 自定义 Schema 解析协议 |
| `DFormThemeData` | 样式与文案定制（含国际化） |
| `DFormInteractions` | 替换确认框/选择器/日期选择/消息提示的实现 |
| `DFormFieldConfig<T>` | 字段级值转换（save/parse/display）与校验器注入 |
| `DFormFieldScaffold` + `DFormFieldHost` | 自行拼装全新字段组件 |

## 对标 Formily 的能力规划

完整 API 参考（全部公开类/方法/协议键/组件清单，含签名与示例）见 [API_REFERENCE.md](docs/API_REFERENCE.md)。
实现原理与架构设计（渲染管线 / 值流 / 组合式与嵌套机制 / 联动引擎 / 校验体系 / FAQ）见 [WIKI.md](docs/WIKI.md)。
与 Formily 2.x 的逐项能力对照、差距分层与补全路线（P0/P1/P2）见 [FORMILY_GAP_ANALYSIS.md](docs/FORMILY_GAP_ANALYSIS.md)。
协议层（x-validator / display-pattern / x-content / x-value）的实施与测试结果见 [TEST_REPORT_PROTOCOL_LAYER.md](docs/TEST_REPORT_PROTOCOL_LAYER.md)。
结构对齐（FormPath 路径系统 / Form 模型 API / ReactionEngine 联动引擎 / 生命周期 Effects / 数组操作 / warning 校验）的实施与测试结果见 [FORMILY_ALIGNMENT_REPORT.md](docs/FORMILY_ALIGNMENT_REPORT.md)。

## 示例工程（example/）

`example/` 为可运行的完整示例（Android Kotlin DSL / Gradle 8.14.5 / AGP 8.13 / compileSdk 36，fvm 锁定 Flutter 3.35.7），四组演示页覆盖核心引擎全部能力面：

| 演示页 | 验证内容 |
| --- | --- |
| Schema 全组件表单 | jsonSchema + 初值渲染、全部内置组件、hidden/disabled/readPretty、必填校验与结果汇总 |
| 联动与字段状态 | when/otherwise 显隐与必填、表达式合计、target 跨字段写入、x-pattern |
| 控制器 API | builder 组合布局、嵌套子表单/列表、路径读写、merge/overwrite、reset、setFieldState、query 通配、数组增删移动 |
| 生命周期 Effects | 表单/字段事件实时订阅，输入与程序赋值事件区分 |

运行：`cd example && fvm flutter run`；行为回归：`fvm flutter test`（5 个用例）。

## 相关仓库

| 仓库 | 角色 |
|---|---|
| [dform_mobile](https://github.com/kitman1455/dform_mobile) | 移动端组件实现层：22 字段 / 10 布局 / 16 弹层（Gitee 同步仓库 [→](https://gitee.com/kitman/dform_mobile)） |
| 本仓库 Gitee 镜像 | [gitee.com/kitman/dform_core](https://gitee.com/kitman/dform_core) |

## License

[Apache-2.0](./LICENSE) © 2026 kitman
