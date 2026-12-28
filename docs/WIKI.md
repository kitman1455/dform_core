# dform_core 实现原理 Wiki

> 本文档面向维护者与二次开发者，系统性记录 dform_core（动态表单核心引擎）的架构设计与核心实现原理。
> 基于版本：`1.0.0-dev.5`（Dart SDK `>=3.0.0`，Flutter `>=3.35.0`）。
>
> 配套文档：[API_REFERENCE.md](API_REFERENCE.md)（API 查阅）·
> [FORMILY_GAP_ANALYSIS.md](FORMILY_GAP_ANALYSIS.md)（Formily 能力对照与路线）·
> [FORMILY_ALIGNMENT_REPORT.md](FORMILY_ALIGNMENT_REPORT.md)（结构对齐报告）·
> [TEST_REPORT_PROTOCOL_LAYER.md](TEST_REPORT_PROTOCOL_LAYER.md)（协议层测试报告）

## 目录

1. [项目定位](#1-项目定位)
2. [整体架构](#2-整体架构)
3. [Schema 协议](#3-schema-协议)
4. [渲染管线与初始化时序](#4-渲染管线与初始化时序)
5. [作用域与状态共享](#5-作用域与状态共享)
6. [字段绑定：DFormFieldBinding](#6-字段绑定dformfieldbinding)
7. [值模型与数据流](#7-值模型与数据流)
8. [组合式架构三件套](#8-组合式架构三件套)
9. [嵌套结构三件套原理](#9-嵌套结构三件套原理)
10. [联动引擎：ReactionEngine](#10-联动引擎reactionengine)
11. [路径系统：FormPath](#11-路径系统formpath)
12. [校验体系](#12-校验体系)
13. [生命周期事件体系](#13-生命周期事件体系)
14. [主题与交互](#14-主题与交互)
15. [与 Formily 2.x 的关系](#15-与-formily-2x-的关系)
16. [已知边界与后续规划](#16-已知边界与后续规划)
17. [FAQ](#17-faq)

---

## 1. 项目定位

dform_core 是 **Schema 驱动的移动端动态表单引擎核心库**，从 ecp_dform_app 2.x
的继承式引擎重构而来（重构方案见 ecp_dform_app `docs/OPTIMIZATION.md` 第六章）。

| 维度 | 说明 |
| --- | --- |
| 职责边界 | 只做表单内核：解析、渲染、值模型、校验、联动、生命周期；不含业务组件 |
| 依赖 | 零二方依赖（仅 Flutter SDK + `expressions` 表达式求值） |
| 交互默认 | 全部 Flutter 原生实现（BottomSheet / AlertDialog / showDatePicker / SnackBar），宿主可整体替换 |
| 上层扩展 | ecp_dform_app 3.0 在此之上扩展附件/人员/印章/模板下载等业务组件与服务注入 |

与 2.x 的本质区别：**继承式 → 组合式**。2.x 中每种字段继承 `DynamicField`
基类获得骨架与生命周期；3.0 中字段组件是普通 StatelessWidget/StatefulWidget，
骨架、绑定、校验全部由组合件（`DFormFieldHost` + `DFormFieldScaffold` +
`DFormFieldConfig`）装配。

## 2. 整体架构

```text
┌─────────────────────────── DForm（入口组件） ───────────────────────────┐
│  jsonSchema / items / builder（三种渲染来源）                            │
│                                                                        │
│  FormParse ──解析──▶ List<FormItem> ──映射──▶ 字段组件树                │
│  (DefaultParse)        (协议模型)      (MapperFactory)                   │
│                                                                        │
│  DFormScopeState（作用域单点）                                          │
│   ├─ savedResult        结果集（即时保存）                               │
│   ├─ initialValues      初值快照（reset 基准）                            │
│   ├─ _bindings          挂载字段注册表                                   │
│   ├─ 值/字段监听器       ReactionEngine、effects、宿主回调               │
│   └─ nestedControllers  嵌套内层控制器注册表                            │
│                                                                        │
│  DFormController（外部控制面）      ReactionEngine（联动）               │
│  DFormEffects（生命周期）           DFormThemeData / DFormInteractions │
└────────────────────────────────────────────────────────────────────────┘
```

分层职责：

| 层 | 组件 | 职责 |
| --- | --- | --- |
| 解析层 | `FormParse` / `DefaultParse` | Schema JSON → `FormItem` 树；x-index 排序、布局拍平、type 语义分流、非法数据容错 |
| 模型层 | `FormItem` / `FormReaction` / `ValidatorRule` | 协议字段模型；从 `x-*` 键归一化 |
| 映射层 | `MapperFactory` / `DefaultMapperFactory` | `x-component` → 字段组件；产品线可扩展 |
| 作用域层 | `DFormScope` / `DFormScopeState` | 值、绑定、监听、事件的状态单点 |
| 组件层 | `DFormFieldHost` + 字段组件 + `DFormFieldScaffold` | 绑定装配、值渲染、骨架 |
| 引擎层 | `ReactionEngine` / `DFormEffects` / `RuleValidator` / `FormPath` | 联动、生命周期、规则校验、路径读写 |

## 3. Schema 协议

Schema 为 JSON 串，根节点形如 `{"form": {...}, "schema": {"type": "object",
"properties": {...}}}`。解析归一化规则：

| 协议键 | 归一化 |
| --- | --- |
| `x-component` / `x-decorator` / `title` / `name` / `type` / `x-index` / `default` / `x-component-props` / `enum` | 直存 FormItem |
| `x-display: visible\|hidden\|none` | `display`（显式声明优先） |
| `x-hidden: true`、`x-visible: false` | 归一化为 `display: hidden` |
| `x-pattern: editable\|disabled\|readOnly\|readPretty` | `pattern`（显式声明优先） |
| `x-disabled` / `x-read-only` / `x-read-pretty` / `x-editable` | 归一化为 `pattern` |
| `x-validator` | `ValidatorRule` 列表（数组/单 Map/字符串简写） |
| `x-reactions` | `FormReaction`（见第 10 节） |
| `x-content` / `x-value` | `content` 纯展示 / `staticValue` 静态初值 |
| `required`（含 `x-component-props.required` 布尔） | 归一化并联动必填星号与规则 |

**type 语义分流**（对齐 Formily 字段类型体系）：

- `type: object` 且无 `x-component` → 对象容器（`DFormNestedFormField`），值聚合为 Map；
- `type: array` 且无 `x-component` → 数组容器（`DFormNestedListField`），按 `items` 模板渲染可增删列表；
- `type: void` / 布局节点（`FormLayout` / `FormGrid` / `FormGrid.GridColumn`）→ 拍平渲染（`flattenFormItems`）；
- 带 `x-component` 的节点 → 一律拍平，兼容 2.x 协议。

## 4. 渲染管线与初始化时序

`DFormState._load()` 是一切的中枢，五个阶段**顺序严格**：

```text
1. 解析      items = parse.parse(jsonSchema, dataSchema)   —— 异步
2. 初值合并  result = dataSchema 打底，data 覆盖（Map.addAll 语义）
             → initialValues 快照（reset 回滚基准）
3. 权限重写  flattenFormItems(items).resolveWithPermission(permissions)
             （单通道：仅此处生效，Schema 显式 pattern 优先）
4. 注入      setState { scope.reset() → savedResult.addAll(result)
             → effects 装载 → _items 替换 → _generation++ }
5. 联动装载  ReactionEngine(scope)..setup(processed)
             → effects.onFormInit / onFormMount 派发
```

**为什么顺序重要**：

- `scope.reset()` 会清空全部监听器（含联动任务），ReactionEngine 必须在
  reset **之后** setup，否则联动注册被清空；
- 初值注入必须在 reset 之后 savedResult 写入（`reset` 先清空再注入是
  `_load` 内的固定顺序），ReactionEngine 初始求值才能读到数据；
- **并发防竞态**：`_load` 全程异步（parse 是 Future），用自增 token 标记
  加载代次，完成后 `token != _loadToken` 则丢弃——Schema 热更新（didUpdateWidget
  检测 jsonSchema/dataSchema 变化）不会产生旧数据覆盖新数据的竞态。

**重建机制**：`_generation` 自增 + `DFormScope(generation:)` InheritedWidget，
子树据代次判断是否刷新（修复 2.x `mapEquals` 对同一引用恒 true 的问题）。
显隐切换（`setDisplay`/`setVisible`、联动 visible）经 `scope.requestFieldsRebuild()`
请求整表字段重建——因为隐藏字段会**从 Widget 树摘除**，联动无法靠字段自身
生命周期恢复。

## 5. 作用域与状态共享

`DFormScopeState` 是一张表单全部可变状态的**单点**：

| 状态 | 说明 |
| --- | --- |
| `savedResult` | 结果集（`Map<String, dynamic>`），字段变更即时写入 |
| `initialValues` | 初值快照，`reset({forceClear})` 的回滚基准 |
| `_bindings` | 挂载字段的注册表（`register/unregister`，按 name 索引） |
| `_valueListeners` / `_fieldListeners` | 值/字段事件监听（联动任务、effects、宿主回调） |
| `nestedControllers` | 嵌套内层控制器注册表（路径写值逐层透传用） |
| `editable` | 表单级只读总开关（与字段 pattern 取与） |

设计动机：2.x 的 `DynamicSharedForm` 靠字段向上查 InheritedWidget 拿共享态，
字段与容器耦合；3.0 把状态收敛到 scope，字段只持有自己的 binding，
controller、联动、effects 都从 scope 读写，互不感知。

## 6. 字段绑定：DFormFieldBinding

每个挂载字段一个 binding（`ChangeNotifier`），是值的唯一管理者：

| 路径 | API | 语义 |
| --- | --- | --- |
| 用户输入 | `didChange(newValue)` | `_writeSaved(fromUserInput: true)`：写入值 → 即时保存 → 广播值事件（含 input 事件）→ **已处于错误态则即时复检**（增量校验给用户即时反馈） |
| 程序赋值 | `setValue(newValue)` | 同上但 `fromUserInput: false`——派发 value 事件、**不派发 input 事件**（联动回写、控制器 setValue 用此路径） |
| 协议写入 | `setRawValue(raw)` | 先经 `parseTransform` 宽松转换（数字/字符串互转），用于联动表达式结果类型与字段类型不一致的场景（如数字入文本字段） |
| 结果集回读 | `syncFromSaved()` | 从 savedResult 回读并向监听链广播（嵌套外层同步用） |

值的三种形态：

- `value: T?`——字段内存值（组件展示用）；
- `savedValue`——协议保存值（`saveTransform` 转换后写入 savedResult）；
- `displayText`——只读/详情态展示文本（`displayTransform`，readPretty 渲染用）。

状态写入（对齐 Formily `setFieldState`）：`setDisplay / setVisible / setPattern /
setRequired / setTitle / setComponentProps / setOptions / applySchemaPatch`，
全部经 binding 修改 FormItem 后 `notifyListeners()`；显隐类变更额外触发
`requestFieldsRebuild()`（见第 4 节）。

## 7. 值模型与数据流

**即时保存**：无 save 步骤，任何值变化立即落 `savedResult`。

**双值模型**（对齐 Formily `values / initialValues`）：`initialValues` 在 `_load`
阶段快照；`reset()` 用 `setValues(restored, strategy: overwrite)` 整表回滚，
`forceClear: true` 时回滚到全空。

**setValues 两种策略**：

- `MergeStrategy.merge`（默认）——只更新给出的键，未给出的保留
  （嵌套 Map 递归合并）；
- `MergeStrategy.overwrite`——整表替换，未给出的键清空。

**嵌套双写**：嵌套字段的内层表单既驱动已挂载字段的 UI，也要维护外层值树。
上行：内层 `fieldValueUpdateListener` → `binding.didChange(innerCtrl.value)`；
下行：`data: binding.value` 变化 → 内层 DForm 重载。当外部整体替换值
（overwrite / 数组重排）时，用 **valueRevision 代次标记**：列表项检测到
代次变化即丢弃旧项状态、按新初值整体重建并回放——用户输入路径不触发代次
标记，避免打断正在输入的用户。

## 8. 组合式架构三件套

```dart
DFormFieldHost<T>(
  formItem: item,
  config: DFormFieldConfig<T>(     // 值转换与校验注入
    saveTransform: ..., parseTransform: ..., displayTransform: ...,
    validators: [...], asyncValidator: ...,
  ),
  builder: (context, binding) => DFormFieldScaffold(   // 骨架
    formItem: item,
    errorText: binding.errorText,      // 骨架统一渲染错误/警告/必填星号
    warningText: binding.warningText,
    content: MyControl(binding: binding),   // 受控组件
  ),
)
```

| 件 | 职责 | 对应 2.x |
| --- | --- | --- |
| `DFormFieldHost` | attach/detach 作用域、值管线、校验调度、事件派发 | `DynamicField` 基类的全部生命周期逻辑 |
| `DFormFieldScaffold` | 标题/必填星号/错误文案/分割线/只读态骨架 | `buildField()` 标准骨架 |
| `DFormFieldConfig` | save/parse/display 三态转换 + 校验器注入 | `onSave/parseData` 等虚方法 |

收益：字段组件退化为纯展示（多数为 StatelessWidget），新增字段类型不再
需要继承链；校验与转换可独立测试。

## 9. 嵌套结构三件套原理

| 组件 | 值类型 | 机制要点 |
| --- | --- | --- |
| `DFormNestedFormField` | `Map<String, dynamic>` | 内层独立 `DFormController`；`didChangeDependencies` 中 `scope.registerNestedController(name, innerCtrl)` 注册到外层——外层 `setValuesIn('info.name', v)` 逐层透传到内层字段；值下行经 `data: binding.value` 重载 |
| `DFormNestedListField` | `List<Map<String, dynamic>>` | 项控制器为内层 DForm（name 为项索引）；`_reloadTick` 自增强制各项以新初值重建（重排后旧 state 复用会错位）；`minLimitNum` 必填时自动补足、`maxLimitNum` 上限拦截 |
| `DFormNestedItemField` | 项内子表单 | 无标题骨架，渲染项内字段 |

**级联校验**：外层字段的 `config.validators` 注入 `_NestedFormValidator`
（跑内层 `validate()`，失败返回空串——错误由内层字段自身呈现），
`asyncValidator: cascadeValidateAsync(innerCtrl)` 兜底"外层值为空时同步校验器
被跳过"的场景（空值时注入校验器仍执行，嵌套级联依赖此行为）。

**已知边界**：整表 `overwrite` 后立即 `submit()`，内层重建期间
`!controller.isAttached` 短路会放行校验（见第 16 节）。

## 10. 联动引擎：ReactionEngine

**核心设计：联动注册在表单作用域（模型层），而非字段 Widget 生命周期。**

动机：字段隐藏（x-display hidden / 联动收回）会把字段 Widget 从树上摘除，
若 x-reactions 绑在字段 Widget 生命周期上（2.x 方案），"选 A 显 B"类切换在
字段隐藏后即失效。3.0 把任务注册进 `scope._fieldListeners`，字段未挂载时
状态直写 FormItem、值直写结果集，字段重新挂载时按新状态渲染。

装载流程（`setup`）：

```text
flattenFormItems(items)
  → 收集带 x-reactions 的节点 → _ReactionTask
  → 事件键：reaction.effects 为空时默认 [valueChange]
  → 对每个 dependency.name 注册字段事件监听
  → 立即执行一次 _applyTask（初始求值）
```

执行流程（`_applyTask`）：

```text
when 求值（bool 直取；字符串按表达式求值，异常视为 false）
  → condition ? fulfill : otherwise
  → target = reaction.target ?? 自身（按名解析，允许未挂载）
  → fulfill 三种执行方式（按序）：
      state   → 直写 FormItem / binding（visible、required、value、display、
                pattern、title、componentProps、dataSource；value 支持 {{ }} 表达式）
      schema  → applySchemaPatch 局部替换协议
      run     → 执行语句
  → 显隐类 state 变更触发 requestFieldsRebuild()
```

**表达式求值**（`expressions` 包 + 归一化适配）：

- JS 风格 `===` / `!==` 归一为 `==` / `!=`（Formily 语义兼容）；
- 协议保存的数字字符串按数值参与算术/比较（`'3' * '4'` → 12）；
- 上下文：`$deps`（依赖值）、`$self`、`$form`、`$values`；
- **求值异常不抛出**：视为 when=false / 值不写入，保证脏 Schema 不炸表单
  （测试以"异常不抛出"用例锁定）。

## 11. 路径系统：FormPath

静态工具集，支持点路径与数组下标：

| API | 语义 |
| --- | --- |
| `segments('a.b.0.c')` | `['a','b','0','c']` |
| `getIn / setIn` | 读写；`setIn` 缺失层级自动补建（`extra.deep.key` 可直接写），数组越界写入失败 |
| `deleteIn` | 删除；数组项删除后索引前移 |
| `existIn` | 存在判断 |
| `matches(pattern, path)` | `*` 匹配单段、`**` 匹配任意多段（`query('a.**')` 的基础） |

嵌套内层控制器经 `registerNestedController` 注册后，
`setValuesIn('contacts.0.phone', v)` 由外层逐层透传到对应内层——这是
Formily `setValuesIn` 在嵌套场景可用性的关键实现。

## 12. 校验体系

四层校验，按序执行：

```text
① 协议规则层  RuleValidator（x-validator）
     required / 13 种内置 format / pattern / len / min·max / enum / const /
     whitespace / multipleOf / uniqueItems / minItems·maxItems
     首错即停；message 覆盖；type: warning|success 分级
② 注入校验层  FormValidator<T>（DFormFieldConfig.validators / DFormTextField(validators:)）
     LimitLengthValidator / NumberValidator / PatternValidator / 宿主自定义
③ 嵌套级联层  _NestedFormValidator + cascadeValidateAsync
④ 异步校验层  validateAsync / submit 管线（②③的异步形态）
```

关键语义：

- **空值短路**：空值只受 `required` / `whitespace` 约束，其余规则放行；
  但注入校验器**空值仍执行**（嵌套级联依赖此行为）；
- **分级**：`type: 'warning'` 不阻断提交、经主题 `warningStyle` 展示；
  `errors` / `warnings` 分级汇总，`valid = errors.isEmpty`；
- **format 严格度**：13 种内置 format 与 `@formily/validator` 一一对应
  （url/email/ipv4/ipv6/number/integer/idcard/qq/phone/money/zh/date/zip）；
  `date` 为**严格校验**——Dart `DateTime.tryParse` 对越界日期宽松归一
  （`2026-02-30` → 3 月 2 日），实现用"解析后回读比对年月日"拦截；
- **提交管线**：`submit()` = 同步 validate → 异步 validateAsync，全部通过才
  true；`scrollToError` 经 binding 的 `fieldKey` 定位滚动。

## 13. 生命周期事件体系

`DFormEffects`（`DForm(effects:)` 注入）为纯回调属性集，派发点固定：

| 派发点 | 钩子 |
| --- | --- |
| `_load` 完成时 | `onFormInit` / `onFormMount`（每轮加载各派发一次） |
| 字段 register / mount / unmount | `onFieldInit` / `onFieldMount` / `onFieldUnmount` |
| `didChange`（用户输入） | 字段 input + value 双事件、`onFormInputChange` / `onFormValuesChange` |
| `setValue`（程序赋值） | 仅 value 事件——**与用户输入的区分**是 Effects 体系的核心语义 |
| 初值回写（x-value / defaultValue） | `onFieldInitialValueChange` |
| validate / reset / submit 管线 | `onFieldValidateEnd` / `onFormValidateEnd` / `onFormReset` / `onFormSubmit*` |

reactions 的 `effects` 键引用 `DFormFieldEvents` 事件名，可决定联动在
`onFieldValueChanged` / `onFieldInputChange` 等时机触发。

## 14. 主题与交互

- **`DFormThemeData`**（`ThemeExtension`）：字段标题/内容/提示/错误/警告/必填
  星号样式、只读颜色、分割线、间距；经 `ThemeData.extensions` 注入即可全局换肤。
- **`DFormStrings`**：全部文案模板（占位/必填/格式/长度/范围/枚举/空白/数组…），
  国际化 = 替换模板。
- **`DFormInteractions`**：交互单例（`instance`），默认 `DefaultDFormInteractions`
  全 Flutter 原生；产品线风格整体替换（如 ecp 的 `EcpDFormInteractions` 用
  EcpBottomSheetDialog / SmartDialog），测试中用记录式实现替换以避免真实
  SnackBar/Dialog 计时器残留。

## 15. 与 Formily 2.x 的关系

对齐原则：**移动端子集**——协议与语义对齐，Web 形态不搬。

- 已对齐（P0 全部 + P1 #8–#10）：x-validator 规则集、display/pattern 语义、
  x-reactions 完整语义、Form/Field 状态 API、FormPath、生命周期 Effects、
  type 语义分流、数组操作、warning 分级。逐项对照与证据见
  [FORMILY_GAP_ANALYSIS.md](FORMILY_GAP_ANALYSIS.md) 与
  [FORMILY_ALIGNMENT_REPORT.md](FORMILY_ALIGNMENT_REPORT.md)。
- 明确排除：Designable 设计器、拖拉拽、Antd/Next 组件层、ArrayTable、
  FormDialog/FormDrawer、@formily/reactive 全量响应式、Query 中间件、
  40+ 全量生命周期——排除理由见差距分析第 5 节。

## 16. 已知边界与后续规划

example 工程全量验证中发现（含绕开方式）：

| 边界 | 现象 | 影响 | 状态 |
| --- | --- | --- | --- |
| 整表 overwrite 后级联放行 | `setValues(overwrite)` 后立即 `submit()`，`_NestedFormValidator` 因内层重建期间 `!isAttached` 短路而放行 | 必填嵌套子字段未被拦截 | 待修复；内层重建完成后行为正常，example 演示顺序已绕开 |
| 未挂载字段 x-value 不注入 | `x-display: hidden` 字段不挂载，`x-value` 不进结果集 | 隐藏字段协议初值须经 `data`/`dataSchema` 注入 | 语义如此（初值单通道在 `_load`）；与 Formily hidden 的差异点已记录 |

后续规划（P1 收尾 + P2）：布局容器（FormGrid 响应式 / FormStep / FormTab /
ArrayCards）、decorator 渲染、Query 模式、字段级响应式优化、merge 策略细化、
`$ref/definitions`、i18n 资源包——见差距分析第 4 节路线。

## 17. FAQ

**Q：为什么字段隐藏后联动还生效？**
联动任务注册在作用域监听器上（第 10 节），不随字段 Widget 卸载；状态直写
FormItem、值直写结果集，字段重新挂载时按新状态渲染。

**Q：新增一种字段组件要做什么？**
写一个普通 Widget（`DFormFieldHost` + `DFormFieldScaffold` 组合），在
`MapperFactory` 扩展中登记 `x-component` 路由；需要自定义值转换/校验时配
`DFormFieldConfig`。参考 `example/lib/controller_api_page.dart` 的嵌套组合与
`form_mapper.dart` 的路由表。

**Q：为什么 `setValue` 后字段监听器收不到 input 事件？**
这是设计语义：input = 用户输入，value = 任意值变化（含程序赋值/联动写入）。
需要"程序赋值也算输入"时用 `DFormFieldController.updateValue`（走 didChange 路径）。

**Q：测试里怎么避免 SnackBar/Dialog 计时器泄漏？**
用记录式 `DFormInteractions` 替换 `instance`（setUp 注入 / tearDown 恢复），
真实交互在断言坑位上有专门清单（example `test/widget_test.dart` 实现了完整范式）。

**Q：Schema 改了表单没刷新？**
`jsonSchema`/`dataSchema` 是热更新键（didUpdateWidget 检测），`data` 初值变化
也会触发重载；若只是字段 `x-reactions` 目标状态问题，先检查联动装载顺序
（第 4 节）。`State.reload()` 可强制重载。
