# dform_core 对标 Formily 能力差距与补全路线

> 对标对象：Formily 2.x（`@formily/core` / `@formily/json-schema` / `@formily/validator` 2.3.7，含 `@formily/antd` 布局与组件层）
> 本库现状：`dform_core 1.0.0-dev.2`（`feature/3.0-dform-core` 分支）
> 结论依据：Formily 官方类型定义（Schema / Form / Field / ArrayField / Validator / Reactions / Effects）与 dform_core 源码逐项核对。
> 文档用途：作为 dform_core 后续能力补全的路线图；可作为 AI 实施时的输入规格。

---

## 0. 一句话结论

dform_core 已覆盖 Formily 的**主干**——Schema 驱动、字段映射、基础联动、同步/异步校验、只读态、嵌套子表单、主题与文案；
差距集中在四层：

1. **协议层**：`x-validator`、`x-content`、`x-value`、`x-display: none`、`x-pattern: disabled/readPretty`、`x-visible/x-hidden/x-disabled/x-editable` 等 Schema 语义。
2. **联动层**：`x-reactions` 只实现了 `fulfill.state.value` 单值写入，缺 `when/otherwise/target/fulfill.schema/run/effects` 与函数式 reactions。
3. **状态与 API 层**：缺 `values/initialValues` 双模型、`setValuesIn/getValuesIn/query`、`setFieldState/getFieldState`、`errors/warnings/successes` 汇总、生命周期 effects。
4. **结构层**：字段 `name` 为扁平键，缺路径系统；缺 Void/Object/ArrayField 字段类型体系、`decorator` 与 `component` 分离、数组操作 API、FormGrid/FormStep/FormTab/FormCollapse/FormDetail 等布局形态。

移动端不必照搬 web 的全部能力（尤其是 designable、Antd 组件层、全量生命周期、全量响应式），但**协议兼容性**（x-validator / x-reactions / display / pattern）直接决定「同一份后端 Schema 能否在移动端少改甚至不改地渲染」，应优先补齐。

---

## 0.1 实施进度（dform_core 1.0.0-dev.5）

已完成（P0 全部 7 项 + P1 的 #8/#9/#10）：

- **#1 x-validator**：required / format（13 种）/ pattern / len / min-max / enum / whitespace / multipleOf / uniqueItems；首错即停、自定义 message、warning/success 级别；`date` 为严格校验（越界日期拦截）；13 种 format 正反例全量锁定（`format_rules_test.dart`）。
- **#2 reactions 完整语义**：`ReactionEngine` 模型层引擎（when/otherwise/target/effects/fulfill.state/fulfill.schema/fulfill.run），字段隐藏/未挂载时联动依旧生效。
- **#3 display/pattern 扩展**：`none` / `disabled` / `readPretty`。
- **#4 x-content/x-value 与布尔属性**：`DFormContentField`、静态初值、x-visible 等归一化。
- **#5 表单状态 API**：values/initialValues 双模型、`reset`、`setValues(merge|overwrite)`、`setValuesIn/getValuesIn/deleteValuesIn`、`setFieldState/getFieldState`、`errors/warnings/valid`。
- **#6 effects**：`DFormEffects` 钩子体系（表单级 12 个 + 字段级 7 个），`DForm(effects:)` 注入。
- **#7 校验时机与级别**：warning/success 分级（warning 不阻断提交）；triggerType/validateFirst 仍为解析保留、未消费。
- **#8 路径系统**：`FormPath`（getIn/setIn/deleteIn/existIn、`*`/`**` 查询通配）；嵌套子表单内层控制器自动注册，路径写值逐层透传。
- **#9 字段类型体系（子集）**：`type: object/array/void` 语义分流（无组件节点），对象聚合 Map、数组按 `items` 模板渲染、void 拍平。
- **#10 数组操作 API**：`insert/move/swap/moveUp/moveDown/clear` + `minItems/maxItems` 协议。

未开始（P1 收尾 + P2）：

- #11 布局容器（FormGrid 响应式、FormStep/FormTab/FormCollapse/FormDetail/ArrayCards）
- #12 decorator 渲染（x-decorator-props 的 description/tooltip 等）
- P2：Query 中间件模式、@formily/reactive 级响应式、merge strategy 细化（deepMerge/shallowMerge）、$ref/definitions、i18n 资源包、devtools

example 验证发现的已知边界（待修复，见 `example/`）：

- **嵌套级联校验在整表 overwrite 后放行**：`setValues(overwrite)` 整表替换后立即 `submit()`，嵌套字段的 `_NestedFormValidator` 因内层重建期间 `!controller.isAttached` 短路而放行，必填的嵌套子字段未被拦下；待内层重建完成后再校验则行为正常。
- **未挂载字段的 x-value 不注入**：`x-display: hidden` 字段不挂载，其 `x-value`/`defaultValue` 不会进入结果集；协议初值须经 `data`/`dataSchema` 注入才能随表单提交（与 Formily hidden 语义的差异点）。

---

## 1. 对标范围与方法

| 维度 | 说明 |
| --- | --- |
| 协议 | Formily JSON Schema（`ISchema`）的全部 `x-*` 键与 JSON Schema 关键字 |
| 模型 | `Form` / `Field` / `VoidField` / `ObjectField` / `ArrayField`、`FormState` / `FieldState` |
| 联动 | `x-reactions`（dependencies/when/otherwise/fulfill/target/effects）与函数式 reactions |
| 生命周期 | `onForm*` / `onField*` effects 钩子 |
| 校验 | `@formily/validator` 规则集、format、triggerType、validateFirst、错误级别 |
| 状态操作 | Form/Field 的 set/get/query/reset/submit/validate API |
| 路径 | `@formily/path` 匹配语法与字段解构 |
| 布局/组件 | `@formily/antd` 的布局与容器组件（仅取移动端可复用部分） |

核对方式：以 Formily 2.3.7 的 `.d.ts` 为协议基准，以 dform_core 源码为现状基准，逐域判断「已对齐 / 部分对齐 / 缺失」。

---

## 2. 能力矩阵

图例：● 已对齐　◐ 部分对齐　○ 缺失；优先级：P0 高（协议/正确性）、P1 中（结构/体验）、P2 低（性能/工具）。

| 域 | Formily 代表能力 | dform_core 现状 | 判定 | 优先级 |
| --- | --- | --- | --- | --- |
| Schema 属性 | `x-component`、`x-decorator`、`x-component-props`、`x-index`、`x-display`、`x-pattern`、`x-reactions`、`x-validator`、`x-content`、`x-value`、`x-visible/x-hidden/x-disabled/x-editable/x-read-only/x-read-pretty` | 仅解析 component/decorator/display/pattern/componentProps/index/reactions/default；其余未解析 | ◐ | **P0** |
| JSON Schema 关键字 | `type/enum/properties/items/required/format/pattern/max/min/len/...` | `type/enum/properties/required/default` 部分；`items` 未用于数组字段；校验关键字未消费 | ◐ | **P0** |
| 字段模型 | Field / VoidField / ObjectField / ArrayField | 单一 `FormItem` + 各类字段 Widget；无 void/object/array 字段类型语义 | ○ | **P1** |
| 装饰器 | `x-decorator` + `x-decorator-props`（FormItem/FormLayout/FormStep…） | decorator 仅保存，不渲染；布局容器拍平 | ○ | **P1** |
| 联动 | dependencies（含 type/source/property）、when、otherwise、target、effects、fulfill.state/schema/run、函数式 | 仅 `dependencies[].name` + `fulfill.state.value` | ◐ | **P0** |
| 生命周期 | onFormInit/Mount/ValuesChange/Submit*/Validate*、onFieldInit/Mount/ValueChange/InputValueChange/Validate* 等 40+ | 无 effects；仅字段级 reaction | ○ | **P0**（精简集） |
| 校验规则 | required/format/pattern/max/min/len/whitespace/enum/const/multipleOf/uniqueItems/maxItems/...、validator 函数、warning/success | `FormValidator(value,item,strings)` + Number/LimitLength/Pattern；无 schema 规则、无 warning | ◐ | **P0** |
| 校验时机 | triggerType(onInput/onFocus/onBlur)、validateFirst、validatePattern/validateDisplay | 仅提交时校验；错误态后输入复检 | ◐ | **P0** |
| 表单状态 | values/initialValues、valid/invalid/errors/warnings/successes、validating/submitting/loading/modified、pattern/display | savedResult（单值模型）、errorText 字段级、无汇总状态 | ◐ | **P0** |
| 状态操作 API | setValues/setValuesIn/getValuesIn/deleteValuesIn、setInitialValues、reset、setFieldState/getFieldState、setDisplay/setPattern、clearErrors/Warnings/Successes、query | value/nonNullValue/formValue/getValue/setValue/findBinding/validate/validateAsync/submit/clearErrors/errorFields | ◐ | **P0** |
| 路径系统 | 点路径、数组下标、`*`、`~` 扩展、分组通配、区间 `[10:100]`、解构、`$self/$deps/$form/$values` | 扁平 name；嵌套靠独立 DForm 作用域 | ○ | **P1** |
| 数组能力 | ArrayField push/pop/insert/remove/shift/unshift/move/moveUp/moveDown、自动清理 | 嵌套列表 append/removeAt（`DFormNestedListController`） | ◐ | **P1** |
| 布局组件 | FormLayout、FormItem、FormGrid（响应式断点）、FormStep、FormTab、FormCollapse、ArrayTable/ArrayCards/ArrayCollapse、FormDetail、FormButtonGroup、Submit/Reset | FormLayout/FormGrid/GridColumn 仅拍平；无分步/页签/折叠/表格/详情 | ○ | **P1** |
| 响应式 | @formily/reactive 依赖追踪、O(1) 更新 | ChangeNotifier 字段级 + name 监听；重载全量重建 | ◐ | **P2** |
| 主题文案 | 组件库主题 + locale | DFormThemeData + DFormStrings（可整体替换） | ● | — |
| 生态 | SchemaForm、FormProvider/connect、ExpressionScope、devtools、designable | DFormScope（InheritedWidget）、DFormInteractions、example | ◐ | **P2** |

---

## 3. 重点差距详解

### 3.1 `x-validator` 协议缺失（P0）

**Formily**

```json
{
  "x-validator": [
    {"required": true, "message": "姓名不能为空"},
    {"minLength": 2},
    {"format": "phone"},
    {"pattern": "^[a-z]+$"},
    {"validator": "{{$self.value !== 'admin'}}"}
  ]
}
```

规则键（`IValidatorRules`）：`required`、`format`、`pattern`、`max/min`、`maximum/minimum`、`exclusiveMaximum/exclusiveMinimum`、`maxLength/minLength`、`len`、`whitespace`、`enum`、`const`、`multipleOf`、`uniqueItems`、`maxItems/minItems`、`maxProperties/minProperties`、`message`、`validator`。
内置 format：`url/email/ipv4/ipv6/number/integer/idcard/qq/phone/money/zh/date/zip`。
校验结果可为 `error / warning / success` 三档。

**dform_core**：原只有 `FormValidator<T>.validate(value, item, strings)`、`LimitLengthValidator`、`NumberValidator`、`PatternValidator`。

> 实施进度（1.0.0-dev.3）：`x-validator` 已支持，规则由 `RuleValidator` 执行，覆盖 required/format/pattern/长度/数值范围/枚举/空白等；warning/success 与 triggerType 尚未消费。

**影响**：后端/设计器下发的校验规则需要逐个改写成 Dart 代码，迁移与动态化能力受损。

**建议设计**

```dart
// model/validator_spec.dart
class ValidatorRule {
  bool? required;
  String? format;      // phone/email/idcard/...
  String? pattern;
  num? min, max, len;
  int? minLength, maxLength;
  bool? whitespace;
  List<dynamic>? enumValues;
  String? message;
  String? triggerType; // onInput/onBlur/onSubmit
  FieldValidatorCallback? validator;
  ValidatorRule.fromJson(dynamic json);
}

// 解析进 FormItem
class FormItem {
  List<ValidatorRule>? validatorRules; // x-validator
}

// engine/rule_validator.dart：把规则编译成 FormValidator<T>
FormValidator<String> buildRuleValidator(List<ValidatorRule> rules, {bool validateFirst = true});
```

落地要点：
- 保留现有 `FormValidator` 注入方式，规则校验器作为其中一种实现（`RuleFormValidator`）。
- `message` 缺省时按 `DFormStrings` 生成（新增 `formatMessages` 映射）。
- warning/success 需要 `DFormFieldBinding` 增加 `selfWarnings/selfSuccesses`，或先只做 error（P0 最小集）。

**验收**：同一份含 `x-validator` 的 Schema，不写任何 Dart 校验器即可完成必填/格式/长度校验。

---

### 3.2 `x-reactions` 只实现单值写入（P0）

**Formily `SchemaReaction`**

```ts
{
  dependencies?: Array<string | {name, type, source, property}> | Record<string, string>;
  when?: string | boolean;
  target?: string;
  effects?: string[];
  fulfill?: { state?: Partial<FieldState>; schema?: ISchema; run?: string };
  otherwise?: { state?: Partial<FieldState>; schema?: ISchema; run?: string };
}
// 或函数式：reactions: (field, scope) => { ... }
```

可写状态：`visible/hidden/display`、`editable/disabled/readOnly/readPretty/pattern`、`value/initialValue`、`required`、`dataSource`、`componentProps`（通过 schema）。

**dform_core**：`FormReaction` 只解析 `dependencies[].name` 与 `fulfill.state.value`，用 `expressions` 求值后写值；其余字段全部忽略。

**影响**：常见的「选择 A 后显示 B」「按类型切换组件」「动态改标题/必填/只读」全部要业务手写监听。

**建议设计**

```dart
class ReactionFulfill {
  Map<String, dynamic>? state;   // visible/display/pattern/value/required/title...
  Map<String, dynamic>? schema;  // 覆盖当前字段 schema（component/componentProps）
  String? run;                   // 表达式副作用
}

class FormReaction {
  List<ReactionDependency>? dependencies;
  dynamic when;                  // bool 或表达式
  String? target;
  List<String>? effects;
  ReactionFulfill? fulfill;
  ReactionFulfill? otherwise;
}
```

引擎内新增 `ReactionRuntime`：
1. 依赖字段变化 → 求值 `when`（缺省 true）；
2. 按结果应用 `fulfill` 或 `otherwise`；
3. `state` 中白名单键写入 `DFormFieldBinding` / `FormItem`；
4. `schema` 变更触发该字段 Widget 重建（mapper 重新映射）；
5. `run` 作为表达式副作用（可写表单级状态）。

**验收**：`when + otherwise` 控制显隐/只读/必填；`fulfill.schema` 能替换组件类型或属性。

---

### 3.3 display / pattern 语义不全（P0）

| 概念 | Formily | dform_core |
| --- | --- | --- |
| display | `visible` / `hidden` / `none` | `visible` / `hidden`（实现为不渲染，等价于 `none`） |
| pattern | `editable` / `readOnly` / `disabled` / `readPretty` | `editable` / `readOnly` |

差异语义：
- Formily 中 `display: none` **不渲染组件实例**（不占布局），`hidden` 仍渲染组件、仅视觉隐藏；两者值都保留。
- dform_core 目前只有 `hidden`，且实现为「跳过构建」（等价 Formily 的 `none`）；若需 Formily 的 `hidden` 语义（保留布局占位），需单独支持。
- `pattern: disabled`：展示值、不可编辑、**以禁用样式呈现**（仍占位、仍校验）。
- `pattern: readPretty`：以「详情/只读态组件」渲染（不是纯文本），常见于详情页。

**实施进度（1.0.0-dev.3）**：已新增 `FormDisplay.none`、`FormPattern.disabled/readPretty` 与 `FormItem.readPretty/disabled/displayNone`；`editable` 对 disabled/readOnly/readPretty 统一返回 false，字段按只读文本渲染。`prettyBuilder`（自定义详情渲染）尚未提供。

---

### 3.4 `x-content` / `x-value` / 布尔属性未映射（P0）

Formily 支持：

| 键 | 语义 | dform_core |
| --- | --- | --- |
| `x-content` | 纯展示内容（VoidField 的 content） | 未解析 |
| `x-value` | 静态值（不参与用户输入） | 未解析 |
| `x-visible` / `x-hidden` | 显隐 | 未解析（只认 `x-display`） |
| `x-disabled` / `x-editable` | 禁用/可编辑 | 未解析（只认 `x-pattern`） |
| `x-read-only` / `x-read-pretty` | 只读/详情态 | 未解析 |

**实施进度（1.0.0-dev.3）**：布尔键已归一化（显式 `x-display/x-pattern` 优先）；`content`、`staticValue` 已加入 `FormItem`；`x-content` 由 `DFormContentField` 渲染（轻量 VoidField，不含表达式求值）。

---

### 3.5 表单值模型与 API 不全（P0）

Formily：

- `values` 与 `initialValues` 分离；`reset()` 回到 initialValues。
- `setValues(values, strategy)`（overwrite/merge/deepMerge/shallowMerge）。
- 路径化读写：`setValuesIn/getValuesIn/deleteValuesIn/existValuesIn`。
- 字段状态：`setFieldState/getFieldState`，可直接改 `visible/pattern/value/required`。
- 汇总状态：`valid/invalid/errors/warnings/successes`。

dform_core：单一 `savedResult`，`setValue(name, value)` 仅顶层键；无 initialValues、无 reset、无字段状态操作、无汇总。

**建议 API 草案**

```dart
class DFormController {
  Map<String, dynamic> get values;
  Map<String, dynamic> get initialValues;
  Map<String, dynamic> get errors;      // name -> message
  bool get valid;

  void setValues(Map<String, dynamic> values, {MergeStrategy strategy = MergeStrategy.merge});
  void setValuesIn(String path, dynamic value);
  dynamic getValuesIn(String path);
  void deleteValuesIn(String path);
  Future<void> reset({bool forceClear = false});
  void setFieldState(String name, void Function(DFormFieldState state) mutate);
  DFormFieldState getFieldState(String name);
}
```

> `reset` 依赖 initialValues 快照，建议在 `DForm._load` 时记录；`DFormFieldState` 为可变视图（作用于 binding + formItem）。

---

### 3.6 生命周期 effects 缺失（P0，精简集）

Formily 的 effects 是业务逻辑的主要入口（初始化赋值、值变化联动、提交前后处理、字段挂载初始化选项等）。

dform_core 无任何表单级钩子（只有 `fieldValueUpdateListener` 单回调）。

**建议**：不做 40+ 全量，先落 10 个高频钩子：

```dart
class DFormEffects {
  void Function(DFormController form)? onFormInit;
  void Function(DFormController form)? onFormMount;
  void Function(DFormController form)? onFormValuesChange;
  void Function(DFormController form)? onFormSubmit;
  void Function(DFormController form, bool success)? onFormSubmitEnd;
  void Function(DFormFieldBinding field)? onFieldInit;
  void Function(DFormFieldBinding field)? onFieldMount;
  void Function(DFormFieldBinding field)? onFieldValueChange;
  void Function(DFormFieldBinding field)? onFieldInputChange; // 仅用户输入，不含联动写入
  void Function(DFormFieldBinding field, bool passed)? onFieldValidateEnd;
}

EcpDForm(effects: const MyEffects(), ...)
```

实现要点：
- `DFormFieldBinding` 区分 `didChange`（用户输入）与 `setValue`（程序/联动），分别派发 input/value 事件；
- 全局 `DFormEffectsRegistry`（类似 `DFormInteractions`）或表单实例级 effects；
- 事件派发必须防重入（联动写入不再触发 value 事件）。

---

### 3.7 路径系统与字段类型体系（P1）

Formily 的字段地址是路径（`user.name`、`items.0.title`），支持通配与区间，ArrayField 的项是真实子字段；ObjectField 负责对象容器。

dform_core 的 `FormItem.name` 是扁平键；嵌套子表单是**独立 DForm 实例**（内层作用域独立），导致：
- 外层无法用 `getValue('a.b')` 取内层值；
- 联动不能跨层依赖；
- 数组项无法做 `insert/move/swap`。

**建议分两步**：

1. **路径解析工具**（不改架构）：`FormPath` 支持 `a.b`、`a.0.b`、`*`、`[10:100]`，`DFormController` 的 `getValue/setValue` 接受路径，嵌套子表单注册时使用完整路径（`parentPath + name`）。
2. **字段类型语义**：`FormItem.type == 'void'/'object'/'array'` 分别走 VoidField（布局/纯内容）、ObjectField（对象容器）、ArrayField（数组容器 + 操作 API）。

> 迁移成本：路径化会改变嵌套字段的注册键与保存结果结构，需要与 2.x/3.0 的保存协议做兼容（建议保存结果仍按原结构展开，路径仅用于运行时索引）。

---

### 3.8 数组操作 API 不全（P1）

Formily `ArrayField`：`push/pop/insert/remove/shift/unshift/move/moveUp/moveDown`（均返回 Promise，内部触发字段重建与校验清理）。

dform_core：`DFormNestedListController.append/removeAt`（别名 `add/removeValue`）。

**建议**：扩展 `DFormNestedListController`：

```dart
void insert(int index, Map<String, dynamic> item);
void move(int from, int to);
void swap(int a, int b);
void moveUp(int index);
void moveDown(int index);
void clear();
```

验收：移动后项内字段值跟随、校验错误随项移动/清理。

---

### 3.9 布局与装饰器（P1）

Formily 的 `x-decorator` 决定外观容器：`FormItem`（标题/描述/校验反馈）、`FormLayout`（labelCol/wrapperCol）、`FormGrid`（响应式栅格）、`FormStep/FormTab/FormCollapse`（分组容器）、`ArrayTable/ArrayCards`（数组展示）、`FormDetail`（详情模式）。

dform_core：`FormLayout/FormGrid/GridColumn` 只在解析时拍平（不渲染容器），`decorator` 不参与渲染。

**移动端建议优先级**：
- 必做：`FormItem` 装饰器语义（标题/描述/tooltip/extra/feedbackLayout）——目前 scaffold 已覆盖大部分，可用 `decoratorProps` 补 `description/tooltip`。
- 高价值：`FormGrid` 响应式（maxColumns/minColumns/columnGap/rowGap/breakpoints）——移动端多列布局常用。
- 按需：`FormStep`（分步表单）、`FormTab`（分组页签）、`FormCollapse`（长表单折叠）、`FormDetail`（详情页只读）、`ArrayCards`（移动端卡片列表优于 ArrayTable）。
- 低价值：`ArrayTable`（移动端表格体验差）、`FormDialog/FormDrawer`（用页面/底部弹窗替代）。

---

### 3.10 校验级别与触发策略（P0）

Formily：`error/warning/success` 三档；`triggerType`（onInput/onFocus/onBlur）；`validateFirst`（首错即停）；`validatePattern/validateDisplay`（只校验可编辑/可见字段）。

dform_core：只有 error；校验时机为提交或错误态复检；联动/隐藏字段的校验策略固定（hidden 不校验）。

**建议**：
- `DFormFieldBinding` 增加 `warnings/successes` 与 `validateStatus`；
- 字段级 `validateTrigger`（input/blur/submit）与表单级 `validateFirst`；
- `validatePattern: ['editable']` / `validateDisplay: ['visible']` 配置（默认校验可编辑且可见字段）。

---

## 4. 补全路线

### P0（协议与正确性，建议 1–2 周）

| # | 能力 | 改动点 | 验收 |
| --- | --- | --- | --- |
| 1 | `x-validator` 规则协议 | `FormItem.validatorRules`、`RuleFormValidator`、format 库、`DFormStrings` 消息 | Schema 规则直接生效 |
| 2 | reactions 完整语义 | `FormReaction` 扩展、`ReactionRuntime`、schema 覆盖重建 | when/otherwise/state/schema 生效 |
| 3 | display/pattern 扩展 | `FormDisplay.none`、`FormPattern.disabled/readPretty`、binding 派生属性 | 四种 pattern、三种 display 正确渲染 |
| 4 | 布尔属性与 x-content/x-value | `FormItem.fromJson` 归一化、`content/staticValue`、VoidField 最小实现 | `x-visible/x-hidden/x-disabled/x-editable/x-read-only` 生效 |
| 5 | 表单状态与 API 补齐 | `initialValues` 快照、`setValues/setValuesIn/getValuesIn/deleteValuesIn/reset`、`setFieldState/getFieldState`、`errors/valid` | controller 单测覆盖 |
| 6 | effects 精简集 | `DFormEffects`、事件派发、input/value 区分 | 初始化赋值、值变化、提交前后钩子可用 |
| 7 | 校验时机与级别 | `validateTrigger`、`validateFirst`、warning/success（可选） | 输入即校验/失焦校验可选 |

> P0 状态（1.0.0-dev.4）：#1–#7 全部完成；P1 的 #8/#9/#10 亦已完成，剩 #11/#12。

### P1（结构与体验，建议 2–3 周）

| # | 能力 | 说明 |
| --- | --- | --- |
| 8 | 路径系统 | `a.b` / `a.0.b` / `*` / 区间；嵌套子表单注册完整路径；保存结构保持不变 |
| 9 | Void/Object/Array 字段 | `type` 语义分流；数组容器统一管理项字段 |
| 10 | 数组操作 API | insert/move/swap/moveUp/moveDown/clear + 项级错误清理 |
| 11 | 布局容器 | FormGrid 响应式；FormStep/FormTab/FormCollapse/FormDetail/ArrayCards（按业务需求排序） |
| 12 | decorator 渲染 | `x-decorator-props`（description/tooltip/labelCol 等）与 FormItem 装饰器语义 |

### P2（性能与工具，按需）

| # | 能力 | 说明 |
| --- | --- | --- |
| 13 | Query API | 路径查询 + 批量操作（业务使用频率低，可延后） |
| 14 | 响应式优化 | 字段级依赖图 + 批量事务（超大表单收益明显） |
| 15 | merge strategy | `setValues` 的覆盖/合并策略 |
| 16 | Schema 编译缓存/$ref | Schema 复用与 `$ref/definitions/$namespace` |
| 17 | 国际化 | locale 资源包（DFormStrings 已可整体替换，补标准语言表） |
| 18 | devtools | 字段树/状态面板（移动端价值有限） |

---

## 5. 不建议照搬 Formily 的部分

| Formily 能力 | 不建议原因 | 替代 |
| --- | --- | --- |
| Designable 可视化设计器 | web 专属、工程量大 | 继续用后端/低代码平台产出 Schema |
| Antd/Next 组件层 | 平台不匹配 | 移动端字段组件 + `DFormInteractions` |
| FormDialog / FormDrawer | 移动端交互不同 | 页面路由 / 底部弹窗 |
| 40+ 生命周期全量 | 大部分是 web 组件细节 | 10 个高频钩子（见 3.6） |
| @formily/reactive 全量 | 改造成本高于收益（除非超长表单） | 字段级 ChangeNotifier + 依赖图（P2） |
| Query 中间件模式 | 学习成本高、业务少用 | 直接路径读写 + 简单批量（P2） |
| ArrayTable | 移动端表格体验差 | ArrayCards / 嵌套列表 |

---

## 6. 建议的实施顺序（依赖关系）

```text
x-validator ─┐
display/pattern ─┼─> 表单状态 API ─> effects ─> reactions 完整化
x-content/x-value ┘                        │
                                          └─> 路径系统 ─> Void/Object/ArrayField ─> 数组 API ─> 布局容器
```

理由：
- 状态 API 是 effects 与 reactions 的底座（都要读写字段状态）；
- 路径系统会改变字段注册方式，放在协议类能力稳定之后，避免返工；
- 布局容器最后做，依赖字段类型与装饰器语义。

---

## 附录 A：Formily `ISchema` 键清单（2.3.7）

标准 JSON Schema：`version`、`name`、`title`、`description`、`default`、`readOnly`、`writeOnly`、`type`、`enum`、`const`、`multipleOf`、`maximum`、`exclusiveMaximum`、`minimum`、`exclusiveMinimum`、`maxLength`、`minLength`、`pattern`、`maxItems`、`minItems`、`uniqueItems`、`maxProperties`、`minProperties`、`required`、`format`、`$ref`、`$namespace`、`definitions`、`properties`、`items`、`additionalItems`、`patternProperties`、`additionalProperties`。

扩展键：`x-value`、`x-index`、`x-pattern`、`x-display`、`x-validator`、`x-decorator`、`x-decorator-props`、`x-component`、`x-component-props`、`x-reactions`、`x-content`、`x-data`、`x-visible`、`x-hidden`、`x-disabled`、`x-editable`、`x-read-only`、`x-read-pretty`、`x-compile-omitted`。

## 附录 B：`IFieldProps` / 状态字段

字段属性：`name`、`basePath`、`title`、`description`、`value`、`initialValue`、`required`、`display`、`pattern`、`hidden`、`visible`、`editable`、`disabled`、`readOnly`、`readPretty`、`dataSource`、`validateFirst`、`validatePattern`、`validateDisplay`、`validator`、`decorator`、`component`、`reactions`、`content`、`data`。

字段运行时状态：`active`、`visited`、`modified`、`selfModified`、`validating`、`loading`、`submitting`、`inputValue`、`inputValues`、`feedbacks`、`selfErrors/selfWarnings/selfSuccesses`、`validateStatus`。

表单状态：`values`、`initialValues`、`valid/invalid`、`errors/warnings/successes`、`validating/submitting/loading/modified`、`pattern/display/hidden/visible/editable/readOnly/disabled/readPretty`、`fields`、`graph`。

## 附录 C：`x-reactions` 结构

```ts
{
  dependencies?: Array<string | { name, type, source, property }> | Record<string, string>,
  when?: string | boolean,
  target?: string,
  effects?: string[],
  fulfill?: { state?: Partial<FieldState>, schema?: ISchema, run?: string },
  otherwise?: { state?: Partial<FieldState>, schema?: ISchema, run?: string }
} | ((field, scope) => void)
```

表达式上下文：`$self`、`$deps`、`$form`、`$values`、`$record`；支持 `{{ }}` 模板。

## 附录 D：`@formily/validator` 规则

`required`、`format`、`validator`、`pattern`、`max`、`maximum`、`maxItems`、`minItems`、`maxLength`、`minLength`、`exclusiveMaximum`、`exclusiveMinimum`、`minimum`、`min`、`len`、`whitespace`、`enum`、`const`、`multipleOf`、`uniqueItems`、`maxProperties`、`minProperties`、`message`。

内置 format：`url`、`email`、`ipv6`、`ipv4`、`number`、`integer`、`idcard`、`qq`、`phone`、`money`、`zh`、`date`、`zip`。

> 实施进度（1.0.0-dev.5）：13 种内置 format 已在 `RuleValidator` 全量实现并经 `format_rules_test.dart` 逐一锁定正反例与错误文案；`date` 为严格校验（越界日期如 `2026-02-30` 拦截，对齐 dayjs 严格语义）。产品线十项校验规则（URL 地址 / 邮箱 / 数字 / 整数 / 身份证 / 手机号 / 货币 / 中文 / 日期 / 邮编）全部命中内置 format，无需额外扩展。

触发类型：`onInput`、`onFocus`、`onBlur`。结果类型：`error`、`warning`、`success`。

## 附录 E：Form/ArrayField API 速查

Form：`createField/createArrayField/createObjectField/createVoidField`、`setValues/setInitialValues`、`setValuesIn/deleteValuesIn/existValuesIn/getValuesIn`、`setInitialValuesIn/deleteInitialValuesIn/existInitialValuesIn/getInitialValuesIn`、`setLoading/setSubmitting/setValidating/setDisplay/setPattern`、`addEffects/removeEffects/setEffects`、`clearErrors/clearWarnings/clearSuccesses`、`query/queryFeedbacks`、`validate/submit/reset`、`setFieldState/getFieldState`、`setFormState/getFormState`、`getFormGraph/setFormGraph/clearFormGraph`、`subscribe/notify`。

ArrayField：`push/pop/insert/remove/shift/unshift/move/moveUp/moveDown`。

## 附录 F：dform_core 现状 API（1.0.0-dev.2）

- `DForm`：items/jsonSchema/dataSchema/data/controller/mapperFactory/parse/permissions/editable/scrollable/padding/physics/preprocess/builder/fieldValueUpdateListener/loadingBuilder/emptyBuilder，`reload()`。
- `DFormController`：`value/nonNullValue/formValue/getValue/setValue/findBinding/validate/validateAsync/submit/clearErrors/errorFields/isAttached`。
- `DFormFieldBinding<T>`：`value/errorText/editable/displayText/savedValue/hasError/didChange/setValue/syncFromSaved/validate/validateAsync/clearError`。
- `DFormFieldController<T>`：`value/setValue/updateValue`。
- 模型：`FormItem`（component/decorator/display/name/pattern/componentProps/type/title/index/originalJsonMap/children/required/reaction/defaultValue/runtimeExtras/options/optionsLoader/readOnly/editable/hidden/require/isLayout/titleWithoutColon）、`RadioItem`、`FormItemPermission`。
- 校验：`FormValidator<T>.validate(value,item,strings)`、`LimitLengthValidator`、`NumberValidator`、`PatternValidator`、`AsyncFieldValidator<T>`。
- 交互：`DFormInteractions`（showMessage/confirm/pickSingle/pickMulti/pickDate/pickDateRange/pickTime）。
- 主题：`DFormThemeData`、`DFormStrings`。
