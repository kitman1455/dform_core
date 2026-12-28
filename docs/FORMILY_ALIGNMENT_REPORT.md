# dform_core 对齐 Formily 设计结构报告

| 项 | 值 |
| --- | --- |
| 版本 | `dform_core 1.0.0-dev.4` / `ecp_dform_app 3.0.0-dev.4` |
| 对齐对象 | Formily 2.x（`@formily/core` 2.3.7：Form/Field/ArrayField 模型、Reactions、Effects、Validator、Path） |
| 范围约定 | **移动端只负责渲染与模型**；设计器（designable）、表单拖拉拽、Web 组件库层（Antd/Next 组件、ArrayTable、FormDialog/FormDrawer）、全量响应式（@formily/reactive）不在实现范围 |
| 验证 | `fvm flutter analyze` 无问题；dform_core 53 用例、ecp 3 用例、example 2 用例全部通过 |
| 日期 | 2026-12-25 |

---

## 1. 结构映射（Formily → dform_core）

| Formily 概念 | dform_core 对应 | 说明 |
| --- | --- | --- |
| `Form` 模型 | `DFormScopeState` + `DFormController` | values（savedResult）/ initialValues 双模型、reset、路径读写、setFieldState、query、errors/warnings 汇总 |
| `Field` / `VoidField` / `ObjectField` / `ArrayField` | `DFormFieldBinding` + `type` 语义分流 | object（无组件）→ 对象容器聚合 Map；array + `items` 模板 → 可增删列表；void → 拍平；带 `x-component` 保持拍平（兼容 2.x 协议） |
| `@formily/path` | `FormPath` | 点路径/数组下标读写；`*` 单段、`**` 多段查询通配；分组/区间通配未实现（web 设计器场景） |
| `x-reactions`（SchemaReaction） | `ReactionEngine`（模型层） | when/otherwise/target/effects/fulfill.state/fulfill.schema/fulfill.run；注册在表单作用域而非字段 Widget 生命周期，**字段隐藏/未挂载时联动依旧生效** |
| effects（onForm*/onField*） | `DFormEffects` | 表单级 12 钩子 + 字段级 7 钩子；`DForm(effects:)` / `EcpDForm(effects:)` 注入；程序赋值与用户输入事件区分派发 |
| `setFieldState` / `getFieldState` | `DFormController.setFieldState` + binding 状态写入 | setDisplay/setVisible/setPattern/setRequired/setTitle/setComponentProps/setOptions/applySchemaPatch/setRawValue |
| `ArrayField` 数组操作 | `DFormNestedListController` | push（append）/pop（removeAt）/insert/remove/move/moveUp/moveDown/swap/clear + `minItems/maxItems` 协议 |
| `@formily/validator` | `RuleValidator` + `FormValidator` | x-validator 规则全量、format 13 种、warning/success 分级（warning 不阻断提交） |
| 值联动表达式 | `_evalExpression` | `{{...}}` 模板、`$deps.*` 上下文、`===`/`!==` JS 归一、数字字符串按数值参与算术 |

## 2. 关键设计决策（与 Formily 的差异点）

| 决策 | 理由 |
| --- | --- |
| 联动为模型层引擎，非字段内订阅 | 字段隐藏会摘除 Widget；若联动随 Widget 生命周期，显隐切换类联动会失效。引擎按字段名在作用域注册，未挂载目标直写 FormItem/结果集，重新挂载自然生效 |
| 显隐切换触发字段列表重建 | dform_core 无虚拟 DOM；`display` 变化需重建字段树才能摘除/恢复节点 |
| 数组路径写值双写（内层控制器 + 外层值树） | 内层驱动已挂载字段 UI；外层兜底目标项未挂载时的取值与重建（`valueRevision` 机制整体重建各项） |
| `syncFromSaved` 回写广播 | 程序赋值后向监听链（嵌套外层、联动依赖）广播，保证逐层回写外层结果 |
| 值类型兼容 `setRawValue` | 联动表达式结果类型与字段值类型可能不一致（数字写入文本字段），按 2.x 行做数字/字符串兼容，不中断其余 state 键 |
| 带组件节点不套容器 | `type: object/array` 且带 `x-component` 时保持拍平，兼容 2.x 已有 Schema 的数据协议 |

## 3. 验证结果

| 套件 | 用例 | 结果 |
| --- | --- | --- |
| `formily_alignment_test.dart`（新增） | 13 | 通过（FormPath 3、Reactions 3、Effects 1、Form API 3、类型分流 2、数组操作 1） |
| `dform_core_test.dart`（含 ReactionEngine 模型层用例） | 12 | 通过 |
| `nested_form_fields_test.dart` | 9 | 通过 |
| `select_and_date_test.dart` | 5 | 通过 |
| `protocol_layer_test.dart` | 14 | 通过 |
| `ecp_dform_app` | 3 | 通过 |
| `example` | 2 | 通过 |

静态分析：dform_core / example 无问题；ecp_dform_app 仅剩 path 依赖发布警告。

## 4. 已知边界（对齐子集之外）

| 项 | 说明 |
| --- | --- |
| 函数式 reactions / `run` 语义 | JSON 无法表达函数；`run` 按「求值结果写入目标值」近似 |
| `dependencies.property/source` | 仅 `value` 语义（无字段状态响应式快照查询） |
| `triggerType` / `validateFirst` 开关 | 规则中解析保留，当前校验时机仍为提交/错误态复检，规则内部固定首错即停 |
| Formily `hidden`（渲染但隐藏） | 3.0 的 hidden/none 均为不渲染；需保留占位时用 `Visibility` 包裹自定义布局 |
| 路径分组/区间通配 | `a.b.*(x,y)`、`a.b.*[10:100]` 未实现（设计器场景） |
| 布局容器 | FormGrid 响应式断点、FormStep/FormTab/FormCollapse/FormDetail/ArrayCards 未做（P1 #11） |
| Query 中间件模式 | 以 `query(pattern)` 返回绑定集合替代 |
| 嵌套数组项字段深层路径的 UI 直写 | `field.0.x` 写值经内层控制器透传（已挂载项）或外层值树（未挂载项，整体重建回放） |

## 5. 复现命令

```bash
cd dform_core
fvm flutter pub get
fvm flutter analyze
fvm flutter test --concurrency=1

cd ../ecp_dform_app
fvm flutter test && cd example && fvm flutter test
```
