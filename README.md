# dform_core

Schema 驱动的 Flutter 动态表单引擎核心库。承载与业务无关的表单能力：Schema 解析、组件映射、状态管理、字段联动、同步/异步校验与主题管理。

> 本库为 [ecp_dform_app](https://gitee.com/kitman/ecp_dform_app) 3.0 架构重构（核心库抽离）的产物，设计规则与背景见其 `OPTIMIZATION.md` 第六章。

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
