# dform_core API 参考

> Schema 驱动的 Flutter 动态表单引擎核心库。
> 零二方依赖（仅 Flutter SDK + `expressions ^0.2.5`）。
> 版本：1.0.0-dev.5 · Flutter >= 3.35.0 · Dart >= 3.0.0
>
> 相关文档：[FORMILY_GAP_ANALYSIS.md](FORMILY_GAP_ANALYSIS.md)（能力对照与路线）·
> [FORMILY_ALIGNMENT_REPORT.md](FORMILY_ALIGNMENT_REPORT.md)（结构对齐报告）·
> [TEST_REPORT_PROTOCOL_LAYER.md](TEST_REPORT_PROTOCOL_LAYER.md)（协议层测试报告）·
> `example/`（可运行示例，四组演示页覆盖全部能力面）

## 目录

1. [快速开始](#1-快速开始)
2. [DForm 表单组件](#2-dform-表单组件)
3. [DFormController 表单控制器](#3-dformcontroller-表单控制器)
4. [DFormFieldBinding 字段绑定](#4-dformfieldbinding-字段绑定)
5. [字段控制器与数组操作](#5-字段控制器与数组操作)
6. [模型层：FormItem / FormReaction / ValidatorRule](#6-模型层)
7. [校验体系](#7-校验体系)
8. [FormPath 路径系统](#8-formpath-路径系统)
9. [ReactionEngine 联动引擎](#9-reactionengine-联动引擎)
10. [DFormEffects 生命周期钩子](#10-dformeffects-生命周期钩子)
11. [内置字段组件库](#11-内置字段组件库)
12. [组合式架构三件套](#12-组合式架构三件套)
13. [嵌套结构三件套](#13-嵌套结构三件套)
14. [主题与文案](#14-主题与文案)
15. [交互注入 DFormInteractions](#15-交互注入-dforminteractions)
16. [解析与映射扩展点](#16-解析与映射扩展点)
17. [常量与工具函数](#17-常量与工具函数)

---

## 1. 快速开始

```yaml
dependencies:
  dform_core: ^1.0.0-dev.5   # 或 path 依赖
```

```dart
import 'package:dform_core/dform_core.dart';

final controller = DFormController();

DForm(
  jsonSchema: schemaJsonString, // Schema 驱动
  data: {'username': '张三'},     // 初值（可省）
  controller: controller,
  effects: MyEffects(),          // 生命周期钩子（可省）
);

// 读值 / 校验 / 提交
final values = controller.nonNullValue;
final passed = await controller.submit();
```

三种渲染方式：`jsonSchema`（Schema 驱动）、`items`（直接给 FormItem 列表）、
`builder`（自定义布局直接摆放字段组件，不经过 Schema）。

## 2. DForm 表单组件

```dart
DForm({
  List<FormItem>? items,          // 字段列表（与 jsonSchema 二选一）
  String? jsonSchema,             // Schema JSON 串（与 items 二选一）
  String? dataSchema,            // 协议初值 JSON 串（data 打底、dataSchema 覆盖）
  Map<String, dynamic>? data,     // 初值 Map
  DFormController? controller,   // 表单控制器（不传则内部自建）
  MapperFactory? mapperFactory,  // 组件映射工厂，默认 DefaultMapperFactory
  FormParse parse,               // Schema 解析协议，默认 DefaultParse
  List<FormItemPermission>? permissions, // 字段权限（可整体控制显隐/只读）
  bool editable,                 // 表单级只读总开关，默认 true
  bool scrollable,               // 是否内部滚动，默认 true
  EdgeInsets? padding,
  ScrollPhysics? physics,
  List<FormItem> Function(List<FormItem>)? preprocess, // 解析后预处理钩子
  DFormChildBuilder? builder,    // 自定义布局（直接摆放字段组件）
  FieldValueListener? fieldValueUpdateListener, // 任意顶层字段值变化监听
  DFormEffects? effects,         // 生命周期钩子
  WidgetBuilder? loadingBuilder, // Schema 异步解析期间的占位
  WidgetBuilder? emptyBuilder,   // 空表单占位
})
```

要点：

- **值即时保存**：字段变更立即写入结果集，无需额外 save 步骤；
- **Schema 热更新**：`jsonSchema` / `dataSchema` 变化时自动重载（异步防竞态）；
- **type 语义分流**：`object`（无组件）→ 对象容器聚合 Map；`array` + `items`
  模板 → 可增删列表；`void` → 拍平渲染；带 `x-component` 节点保持拍平（兼容 2.x 协议）；
- `DForm` 也提供 `State.reload()` 强制重载。

## 3. DFormController 表单控制器

| 分类 | API | 说明 |
| --- | --- | --- |
| 挂载 | `attach / detach / isAttached / scope` | 由 DFormState 调用，一般不直接使用 |
| 取值 | `Map<String, dynamic> get value` | 全量结果集（含 null 值） |
| | `Map<String, dynamic> get nonNullValue` | 剔除 null 的结果集（提交用） |
| | `String get formValue` | 结果集 JSON 串 |
| | `Map<String, dynamic> get initialValues` | 初值快照（reset 回滚基准） |
| | `dynamic getValue(String name)` | 顶层字段读值 |
| 路径读写 | `dynamic getValuesIn(String path)` | 嵌套路径读值，如 `info.name`、`items.0.title` |
| | `void setValuesIn(String path, dynamic value)` | 嵌套路径写值（缺失层级自动补建，数组越界失败；嵌套内层控制器自动透传） |
| | `void deleteValuesIn(String path)` | 路径删除 |
| | `bool existValuesIn(String path)` | 路径存在判断 |
| 顶层写值 | `void setValue(String name, dynamic newValue)` | 单字段写值（广播监听链） |
| | `void setValues(Map values, {MergeStrategy strategy})` | 批量写入；`merge`（默认，只更新给出的键）/ `overwrite`（整表替换） |
| 状态 | `Future<void> reset({bool forceClear})` | 回滚到 initialValues；`forceClear: true` 清空 |
| | `void setFieldState(String name, void Function(DFormFieldBinding) mutator)` | 字段状态写入（对齐 Formily setFieldState） |
| | `DFormFieldBinding? getFieldState(String name)` / `findBinding(name)` | 字段状态读取 |
| | `List<DFormFieldBinding> query(String pattern)` | 通配查询：`*` 单段、`**` 多段 |
| 校验 | `bool validate({scrollToError, showMessage})` | 同步全表校验 |
| | `Future<bool> validateAsync(...)` | 含异步校验器（嵌套级联走此处） |
| | `Future<bool> submit({scrollToError, showMessage})` | 同步 + 异步校验，全部通过返回 true |
| | `Map<String, String> get errors / warnings` | 错误/警告按字段名汇总 |
| | `bool get valid` | errors 是否为空 |
| | `void clearErrors()` / `List<FormItem> get errorFields` | 清错 / 出错字段清单 |

```dart
controller.setValuesIn('info.name', '张三');
controller.setValues({'level': '高级'});                 // merge：其余键保留
controller.setValues({'level': 'X'}, strategy: MergeStrategy.overwrite);
controller.setFieldState('level', (f) => f.setPattern(FormPattern.disabled));
controller.query('**').map((b) => b.formItem.name);
```

## 4. DFormFieldBinding 字段绑定

每个挂载字段一个绑定实例（`ChangeNotifier`），承载值、校验与状态写入：

| 分类 | API | 说明 |
| --- | --- | --- |
| 值 | `T? get value` / `String get displayText` / `dynamic get savedValue` | 当前值 / 展示值（displayTransform）/ 协议保存值（saveTransform） |
| | `void didChange(T? newValue)` | 用户输入路径（触发 input 事件 + 校验 + 广播） |
| | `void setValue(T? newValue)` | 程序赋值路径（触发 value 事件，不触发 input） |
| | `void setRawValue(dynamic raw)` | 协议原始值写入（parseTransform 宽松转换，兼容数字/字符串互转） |
| | `void syncFromSaved()` | 从结果集回读并广播（嵌套外层同步用） |
| 校验 | `bool validate()` / `Future<bool> validateAsync()` / `clearError()` | 先 x-validator 规则，再注入校验器；空值不短路注入校验器 |
| | `String? get errorText / warningText` | 当前错误/警告文案 |
| 状态写入 | `setDisplay / setVisible / setPattern / setRequired / setTitle / setComponentProps / setOptions / applySchemaPatch / setRawValue` | 对齐 Formily setFieldState 语义；显隐切换触发字段列表重建 |
| 其它 | `bool get editable` / `FormItem get formItem` / `GlobalKey get fieldKey` | 只读态（disabled/readOnly/readPretty 统一 false）/ 元数据 / 滚动定位键 |

`DFormFieldConfig<T>`（构造注入）：

```dart
const DFormFieldConfig<T>({
  SaveTransform<T>? saveTransform,    // T? -> 协议保存值
  ParseTransform<T>? parseTransform,  // 协议值 -> T?（宽松转换）
  DisplayTransform<T>? displayTransform, // T? -> 只读/详情态展示文本
  List<FormValidator<T>> validators,  // 同步校验器
  AsyncFieldValidator<T>? asyncValidator, // 异步校验器
})
```

## 5. 字段控制器与数组操作

`DFormFieldController<T>`——不依赖 BuildContext 的字段值控制器：

| API | 说明 |
| --- | --- |
| `attach(binding) / detach(binding)` | 绑定挂接 |
| `T? get value` | 当前值 |
| `void setValue(T? newValue)` | 静默赋值（不触发 valueChanged/input 事件；未挂载时暂存，挂载后回放） |
| `void updateValue(T? newValue)` | 赋值并触发 valueChanged 回调（走 didChange 用户输入路径；2.x `updateValue` 语义） |

`DFormNestedListController extends DFormFieldController<List<Map<String, dynamic>>>`
——数组字段控制器（对齐 Formily ArrayField）：

| API | 说明 |
| --- | --- |
| `append() / add()` | 末尾新增一项 |
| `insert(int index, [Map? item])` | 指定位置插入 |
| `removeAt(int index) / removeValue(int index)` | 移除项（弹确认框，不低于 minLimitNum） |
| `move(from, to) / swap(a, b) / moveUp(i) / moveDown(i)` | 重排 |
| `clear()` | 清空全部项 |

## 6. 模型层

### FormItem（协议字段模型）

构造参数：`originalJsonMap / component / decorator / display / name / pattern /
componentProps / type / title / index / required / reaction / defaultValue /
validatorRules / content / staticValue / children`。

`FormItem.fromJson` 支持的协议键：

| 协议键 | 归一化目标 |
| --- | --- |
| `x-component` / `x-decorator` / `x-index` / `type` / `title` / `name` / `default` / `x-component-props` | 直存 |
| `x-display`（visible/hidden/none） | `display`（显式优先） |
| `x-hidden: true` / `x-visible: false` | 归一化为 `display: hidden` |
| `x-pattern`（editable/disabled/readOnly/readPretty） | `pattern`（显式优先） |
| `x-disabled / x-read-only / x-read-pretty / x-editable` | 归一化为 `pattern` |
| `x-content` / `x-value` | `content`（纯展示）/ `staticValue`（静态初值） |
| `x-validator` | `ValidatorRule` 列表（`required` 规则同步归一化必填星号） |
| `x-reactions` | `FormReaction` |
| `required`（含 `x-component-props.required` 布尔归一化） | `required` |

常用派生：`titleWithoutColon`（去中英文冒号）、`hidden / readOnly / disabled /
readPretty / editable`、`options`（enum 选项懒解析并缓存）、
`resolveWithPermission(permissions)`（权限重写，Schema 显式 pattern 优先）、
`toJson()`（协议键回写）。

### FormReaction（x-reactions 结构）

```json
{
  "dependencies": [{"name": "type", "property": "value"}],
  "target": "otherField",
  "when": "{{$deps.type === 'A'}}",
  "otherwise": "{{$deps.type !== 'A'}}",
  "effects": ["onFieldValueChanged"],
  "fulfill": {
    "state": {"visible": true, "required": true, "value": "{{$deps.price * $deps.count}}",
               "display": "...", "pattern": "...", "title": "...",
               "componentProps": {}, "dataSource": []},
    "schema": {},
    "run": "语句"
  }
}
```

表达式上下文：`$deps`（依赖值）、`$self`、`$form`、`$values`；支持 `{{ }}` 模板。
JS 风格 `===` / `!==` 归一支持；数字字符串按数值参与算术/比较。

### ValidatorRule（x-validator 规则）

`ValidatorRule.parse(raw)`：支持数组（多规则）、单 Map、字符串简写（`'phone'` → `{format: 'phone'}`）。
规则键：`required / format / pattern / len / minLength / maxLength / min / max /
maximum / minimum / exclusiveMaximum / exclusiveMinimum / minItems / maxItems /
enum / const / whitespace / multipleOf / uniqueItems / message / type
（warning/success 反馈级别）/ validator / triggerType（解析保留，未消费）。

## 7. 校验体系

### RuleValidator（规则执行器）

| API | 说明 |
| --- | --- |
| `static String? firstError(value, rules, item, strings)` | 首错即停，返回错误文案 |
| `static RuleValidatorFeedback firstFeedback(...)` | 返回 error/warning/success 分级结果 |
| `static String requiredMessage(...)` / `formatLabel(format)` | 文案工具 |

**内置 13 种 format**（对齐 `@formily/validator` `ValidatorFormats`，全部有正反例测试锁定）：

| format | 中文名 | 判定 |
| --- | --- | --- |
| `url` | 网址 | `http(s)://` 开头 |
| `email` | 邮箱 | 常规邮箱正则 |
| `phone` | 手机号 | `^1[3-9]\d{9}$` |
| `idcard` | 身份证 | 15 位或 18 位（末位 X/x） |
| `number` / `integer` | 数字 / 整数 | 宽松数字解析 / 整数解析 |
| `money` | 金额 | `^\d+(\.\d{1,2})?$` |
| `zh` | 中文 | `^[\u4e00-\u9fa5]+$` |
| `date` | 日期 | `yyyy-MM-dd` **严格校验**（越界日期如 `2026-02-30` 拦截） |
| `zip` | 邮编 | 6 位、非 0 开头 |
| `qq` | QQ 号 | 5–11 位、非 0 开头 |
| `ipv4` / `ipv6` | IP 地址 | 分段范围校验 / 冒号十六进制 |

空值仅受 `required` / `whitespace` 约束；未识别 format 直接通过（自定义 format 由宿主自行校验）。

### FormValidator（注入式校验器）

```dart
abstract class FormValidator<T> {
  String? validate(T? value, FormItem item, DFormStrings strings);
}
```

内置：`LimitLengthValidator`（超长）、`NumberValidator`（数字）、
`PatternValidator`（正则）。经 `DFormFieldHost(config:)` 或
`DFormTextField(validators:)` 注入，在 x-validator 规则之后执行。

### 分级校验

规则 `type: 'warning'` / `'success'`：warning 不阻断提交，经主题
`warningStyle` 展示；`errors / warnings` 分级汇总。

## 8. FormPath 路径系统

| API | 说明 |
| --- | --- |
| `static List<String> segments(String path)` | 点路径分段：`a.b.0.c` → `[a, b, 0, c]` |
| `static dynamic getIn(source, path)` | 读值（数组下标、缺失返回 null） |
| `static bool setIn(Map source, path, value)` | 写值（缺失层级自动补建；数组越界失败） |
| `static bool deleteIn(source, path)` | 删除（数组项删除后索引前移） |
| `static bool existIn(source, path)` | 存在判断 |
| `static bool matches(pattern, path)` | 通配匹配：`*` 单段、`**` 任意多段 |

## 9. ReactionEngine 联动引擎

联动注册在**表单作用域**而非字段 Widget 生命周期——字段隐藏/未挂载时联动依旧生效
（状态直写 FormItem、值直写结果集）。由 DFormState 自动装载，一般不直接使用：

| API | 说明 |
| --- | --- |
| `ReactionEngine(DFormScopeState scope)` | 构造 |
| `void setup(List<FormItem> items)` | 装载（须在 scope.reset 与初值注入之后） |
| `void dispose()` | 卸载监听 |

## 10. DFormEffects 生命周期钩子

`DForm(effects: MyEffects())` 注入；回调属性直接赋值即可：

| 钩子 | 说明 |
| --- | --- |
| `onFormInit / onFormMount / onFormUnmount` | 表单初始化（Schema 解析、初值注入后）/ 挂载 / 卸载 |
| `onFormValuesChange(name, value)` | 任意值变化（含程序赋值/联动写入） |
| `onFormInputChange(name, value)` | 仅用户输入 |
| `onFormValidateEnd(valid)` / `onFormReset` | 校验结束 / 重置 |
| `onFormSubmitStart / onFormSubmitEnd / onFormSubmitValidateSuccess / onFormSubmitValidateFailed` | 提交管线事件 |
| `onFieldInit / onFieldMount / onFieldUnmount` | 字段初始化 / 挂载 / 卸载 |
| `onFieldValueChange` / `onFieldInputChange` | 字段值变化（含程序赋值）/ 仅用户输入 |
| `onFieldInitialValueChange` | 初始值回写（x-value / defaultValue） |
| `onFieldValidateEnd(field, passed)` | 字段校验结束 |

`DFormEffects.fieldEvents`：reactions `effects` 键的合法事件名清单。

```dart
class MyEffects extends DFormEffects {
  MyEffects() {
    onFieldInit = (field) {
      if (field.formItem.name == 'city') {
        field.formItem.optionsLoader = () => fetchCities();
      }
    };
  }
}
```

## 11. 内置字段组件库

均接收 `FormItem`（必填），由 `MapperFactory` 按 `x-component` 自动路由，
也可在 builder 布局中直接摆放：

| 组件 | x-component | 说明 |
| --- | --- | --- |
| `DFormTextField` | `Input` | 文本；`maxLength / validators / asyncValidator` 可注入 |
| `DFormNumberField` | `InputNumber` / `ElInputNumber` | 数字 |
| `DFormTextAreaField` | `Input.TextArea` / `remark` | 多行文本 |
| `DFormSingleSelectField` | `Select` / `Radio.Group` | 单选（BottomSheet 选择） |
| `DFormMultiSelectField` | `Checkbox.Group`；`Select + multiple: true` | 多选；`joinSavedValue: true` 时保存为逗号串（2.x 协议） |
| `DFormDateTimeField` | `DatePicker` / `TimePicker` / `YiTimeDate` | 日期/时间；`x-component-props: type(date/daterange/...)、format、value-format` |
| `DFormDateRangeField` | `DatePicker + type: daterange` | 日期区间 |
| `DFormSwitchField` | `Switch` | 开关 |
| `DFormContentField` | `Content` | x-content 纯展示，无输入控件 |

## 12. 组合式架构三件套

自建字段组件的标准拼装方式：

| 组件 | 职责 |
| --- | --- |
| `DFormFieldHost<T>({formItem, config, onValueChanged, controller, builder})` | 值绑定 + 校验 + 状态管理（build 收到 binding） |
| `DFormFieldScaffold({formItem, content, trailing, errorText, warningText, onTap, vertical, showDivider})` | 标题/必填星号/错误文案/分割线骨架 |
| `DFormFieldConfig<T>` | 值转换与校验器注入（见第 4 节） |

## 13. 嵌套结构三件套

| 组件 | 说明 |
| --- | --- |
| `DFormNestedFormField({formItem, builder/items, initialValue, permissions, fieldValueListener, controller})` | 对象容器：值为 `Map<String, dynamic>`；内层控制器自动注册，外层路径读写透传；级联校验（内层必填空则外层失败） |
| `DFormNestedListField({formItem, childItemBuilder/childItems/childFormBuilder, minLimitNum/maxLimitNum, controller(DFormNestedListController), showAppendBtn, appendBtnText, fillInitialValue, onAppend/onRemove, ...})` | 数组容器：值为 `List<Map>`；自动补足最小项数、上限拦截 |
| `DFormNestedItemField({formItem, builder/items, initialValue, ...})` | 列表单项内容 |

辅助：`castFormValueMap` / `castFormValueMapList`（宽松 Map/List 转换）、
`cascadeValidateAsync(controller)`（级联异步校验）。

## 14. 主题与文案

### DFormThemeData（ThemeExtension）

```dart
MaterialApp(
  theme: ThemeData(extensions: const [DFormThemeData()]),
)
```

| 属性 | 说明 |
| --- | --- |
| `titleStyle / contentStyle / hintStyle / errorStyle / warningStyle / requiredMarkStyle` | 文字样式（warning 供分级校验展示） |
| `readOnlyContentColor / dividerColor / backgroundColor` | 颜色 |
| `fieldPadding / titleContentGap` | 间距 |

### DFormStrings（文案模板，支持国际化）

`pleaseInputTemplate / pleaseSelectTemplate / cannotBeEmptyTemplate /
exceedMaxLengthTemplate / invalidNumberTemplate / exceedSelectLimitTemplate /
checkPrompt / confirm / cancel / emptyPlaceholder / rangeSeparator /
appendItem / tipsTitle / removeConfirm / maxItemsTemplate / minItemsTemplate /
invalidFormatTemplate / notMatchPatternTemplate / lengthInvalidTemplate /
valueRangeTemplate / notInOptionsTemplate / cannotBeWhitespaceTemplate /
arrayLengthTemplate / uniqueItemsTemplate`，
及便捷方法 `pleaseInput(title)` / `invalidFormat(title, formatLabel)` 等。

## 15. 交互注入 DFormInteractions

全局单例 `DFormInteractions.instance`（默认 `DefaultDFormInteractions`，
全部为 Flutter 原生实现：SnackBar / AlertDialog / BottomSheet / showDatePicker /
showTimePicker）。替换为产品线风格时继承覆写：

| 方法 | 说明 |
| --- | --- |
| `showMessage(context, message)` | 消息提示 |
| `confirm(context, {title, message})` | 确认框 |
| `pickSingle(context, {title, options, ...})` | 单选面板 |
| `pickMulti(context, {title, options, limit, ...})` | 多选面板（含超限提示） |
| `pickDate / pickDateRange / pickTime` | 日期 / 区间 / 时间选择 |

## 16. 解析与映射扩展点

| 扩展点 | 说明 |
| --- | --- |
| `abstract class FormParse` → `DefaultParse` | Schema 解析协议：`parse(jsonSchema, dataSchema)`；DefaultParse 支持 x-index 排序、布局容器拍平（`flattenFormItems`）、非法 json 返回空集合 |
| `abstract class MapperFactory` → `DefaultMapperFactory` | `x-component` → 字段组件映射；产品线扩展见 ecp_dform_app 的 `EcpMapperFactory` |

## 17. 常量与工具函数

| 名称 | 说明 |
| --- | --- |
| `ComponentType` | x-component 取值常量（input/inputNumber/textArea/timePicker/datePicker/radioGroup/checkBoxGroup/select/switchType/content/formLayout/formGrid/gridColumn） |
| `ComponentProps` | x-component-props 键常量（required/multiple/multiple-limit/limitCount/format/value-format/type/enumKey 等） |
| `FormDisplay` | `visible / hidden / none` |
| `FormPattern` | `editable / readOnly / disabled / readPretty` |
| `FormPermission` / `FormItemPermission` | 权限类型与权限项（hidden/readOnly/...），`FormItem.resolveWithPermission` 单通道生效 |
| `MergeStrategy` | `merge / overwrite`（setValues 策略） |
| `RadioItem` | 选项模型（label/value） |
| `DateFormats.format(DateTime, pattern)` | 日期格式化（yyyy/yy/MM/M/dd/d/HH/H/mm/m/ss/s） |
| `isEmptyFormValue(value)` | 空值判定（null/空串/空白/空集合） |
| `flattenFormItems(items)` | 拍平布局容器 |
| `DFormFieldEvents` | 字段事件名常量（reactions `effects` 键取值） |
