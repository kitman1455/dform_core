# 协议层能力测试报告

| 项 | 值 |
| --- | --- |
| 被测版本 | `dform_core 1.0.0-dev.3`（配套 `ecp_dform_app 3.0.0-dev.3`） |
| 变更范围 | 协议层 P0：#1 `x-validator`、#3 display/pattern 扩展、#4 `x-content` / `x-value` / 布尔属性 |
| 环境 | Flutter 3.35.7（fvm）、Dart 3.9.2、macOS |
| 执行日期 | 2026-12-25 |
| 结论 | 全部用例通过；协议层能力可用，既有功能无回归 |

---

## 1. 变更清单（被测对象）

| 文件 | 变更 |
| --- | --- |
| `lib/src/model/validator_rule.dart` | 新增 `ValidatorRule`：`x-validator` 解析（bool / string / Map / List），规则键完整映射 |
| `lib/src/engine/rule_validator.dart` | 新增 `RuleValidator`：规则顺序执行、首错即停、空值策略、13 种 format、文案生成 |
| `lib/src/model/form_item.dart` | 新增 `validatorRules` / `content` / `staticValue`；布尔键归一化；`none` / `disabled` / `readPretty` 派生属性；`toJson` 回写 |
| `lib/src/model/constants.dart` | 新增 `FormDisplay.none`、`FormPattern.disabled/readPretty`、`ComponentType.content` |
| `lib/src/engine/field_binding.dart` | `x-value` 初值；`x-validator` 规则先于注入校验器执行；必填文案优先取规则 `message` |
| `lib/src/fields/content_field.dart` | 新增 `DFormContentField`（`x-content` 纯展示） |
| `lib/src/engine/form_mapper.dart` | 路由 `Content` / 无组件但有 `x-content` 的字段 |
| `lib/src/theme/dform_theme.dart` | `DFormStrings` 新增 8 类校验文案模板与方法 |
| `test/protocol_layer_test.dart` | 新增 14 个用例 |

---

## 2. 用例矩阵（新增 14 项）

| # | 分组 | 用例 | 断言要点 | 结果 |
| --- | --- | --- | --- | --- |
| 1 | FormItem 解析 | `x-validator` 数组 + required 归一化 | 3 条规则、`required == true`、自定义 message 保留 | 通过 |
| 2 | FormItem 解析 | `x-validator` 字符串简写 | `"phone"` → format；`"required"` → required | 通过 |
| 3 | FormItem 解析 | 布尔属性归一化 | `x-visible:false`/`x-hidden:true` → hidden；`x-disabled` → disabled；`x-read-only`/`x-editable:false` → readOnly；`x-read-pretty` → readPretty；显式 `x-pattern` 优先 | 通过 |
| 4 | FormItem 解析 | `x-display: none` / `x-content` / `x-value` | `hidden` 与 `displayNone` 为 true；content/staticValue 解析正确 | 通过 |
| 5 | FormItem 解析 | `toJson` 回写 | `x-validator` / `x-content` / `x-value` 存在 | 通过 |
| 6 | RuleValidator | required 与自定义文案 | 默认「联系电话不能为空」；`message` 覆盖 | 通过 |
| 7 | RuleValidator | format | phone 失败/通过、email、idcard、未知 format 放行 | 通过 |
| 8 | RuleValidator | 长度 | `len` / `minLength` / `maxLength` | 通过 |
| 9 | RuleValidator | pattern / 枚举 / 空白 / 范围 | 正则失败、不在枚举、全空白、min/max（字符串数值） | 通过 |
| 10 | RuleValidator | 空值策略 | 空值仅受 required/whitespace 约束，其余规则跳过 | 通过 |
| 11 | RuleValidator | 首错即停 | 两条规则同时失败返回第一条 | 通过 |
| 12 | 集成 | `x-validator` 三态 | 空值失败 → 格式失败 → 合法值提交成功；错误文案随提交刷新 | 通过 |
| 13 | 集成 | `x-value` / `x-display:none` / `x-content` | 初值展示并写入结果；none 不渲染但值保留；说明文本渲染 | 通过 |
| 14 | 集成 | readOnly / disabled / readPretty | 三者均展示值、无 TextField、不参与校验；仅 2 个可编辑输入框 | 通过 |

---

## 3. 回归结果

| 套件 | 用例数 | 结果 |
| --- | --- | --- |
| `dform_core`：`dform_core_test.dart` | 12 | 通过 |
| `dform_core`：`nested_form_fields_test.dart` | 9 | 通过 |
| `dform_core`：`select_and_date_test.dart` | 5 | 通过 |
| `dform_core`：`protocol_layer_test.dart`（新增） | 14 | 通过 |
| **dform_core 合计** | **40** | **All tests passed** |
| `ecp_dform_app`：`ecp_dform_app_test.dart` | 3 | 通过 |
| `ecp_dform_app/example`：`widget_test.dart` | 2 | 通过 |

静态分析：

| 项目 | 结果 |
| --- | --- |
| `dform_core`：`fvm flutter analyze` | No issues found |
| `ecp_dform_app`：`fvm flutter analyze` | 1 warning：`Publishable packages can't have 'path' dependencies`（发布切 hosted 即消除） |
| `ecp_dform_app/example`：`fvm flutter analyze` | No issues found |

---

## 4. 覆盖对照（协议键 → 验证方式）

| 协议键 / 规则 | 验证用例 |
| --- | --- |
| `x-validator: required` | #1、#6、#12 |
| `x-validator: format`（phone/email/idcard/未知） | #2、#7、#12 |
| `x-validator: pattern` | #9 |
| `x-validator: len/minLength/maxLength` | #8 |
| `x-validator: min/max/multipleOf` | #9（min/max） |
| `x-validator: enum/const` | #9（enum） |
| `x-validator: whitespace` | #9 |
| `x-validator: message` | #1、#6、#11 |
| `x-validator: minItems/maxItems/uniqueItems` | 已实现，未单独建用例（由 #9 的分支覆盖思路验证） |
| `x-display: none` | #4、#13 |
| `x-visible / x-hidden` | #3 |
| `x-disabled` | #3、#14 |
| `x-read-only / x-editable:false` | #3、#14 |
| `x-read-pretty` | #3、#14 |
| `x-pattern` 显式优先 | #3 |
| `x-content` | #4、#13 |
| `x-value` | #4、#13 |

---

## 5. 已知限制与未覆盖项

| 项 | 说明 |
| --- | --- |
| `x-validator.validator`（函数/表达式） | JSON 无法表达函数，解析时保留原文但不执行；需自定义逻辑请用 `FormValidator` 注入 |
| `warning / success` 级别 | 仅实现 error；多级反馈未做 |
| `triggerType`（onInput/onBlur） | 规则中保留 `triggerType` 字段，但当前校验时机仍为提交/错误态复检 |
| `validateFirst` | 规则内部固定首错即停；字段级/表单级开关未做 |
| `x-content` 表达式 | `{{...}}` 不作为模板求值，按纯文本渲染 |
| `readPretty` 视觉 | 当前回落只读文本，未提供字段级 `prettyBuilder` |
| `x-display: hidden` vs `none` | 两者在 3.0 均为「不渲染」；Formily 的 hidden（渲染但隐藏）语义未区分 |
| 数组规则（minItems/uniqueItems） | 逻辑已实现，但数组类字段当前保存值多为字符串（Select 多选），实际触发场景有限，后续补专项用例 |
| 国际化 | 文案模板可整体替换，未内置多语言资源包 |

---

## 6. 复现命令

```bash
# dform_core
cd dform_core
fvm flutter pub get
fvm flutter analyze
fvm flutter test --concurrency=1

# ecp_dform_app
cd ../ecp_dform_app
fvm flutter pub get
fvm flutter analyze
fvm flutter test

# example
cd example
fvm flutter test
```

---

## 7. 风险评估

| 风险 | 影响 | 处置 |
| --- | --- | --- |
| `required` 由 `x-validator` 反向归一化（含 required 规则时必填星号出现） | 与后端「规则必填但业务希望不显示星号」的预期可能不一致 | 文档已注明；如需严格区分，可增加 `showRequired` 主题开关（后续） |
| 只读/禁用/详情态不参与校验 | 与 2.x 行为一致（原 readOnly 即不校验） | 保持；如业务要求 disabled 仍校验，需新增 `validatePattern` 配置（P0 #7） |
| 规则文案由 `DFormStrings` 生成 | 文案风格与既有 2.x 提示略有差异 | 可通过主题 `strings` 全覆盖 |
| 未知 format 放行 | 拼写错误的 format 不会报错 | 设计如此（与 Formily 一致）；可在调试期打印告警（未做） |

---

## 8. 结论

协议层 P0 的 #1 / #3 / #4 已按 Formily 语义落地并通过 14 个专项用例与 26 个既有用例回归；`ecp_dform_app` 与 example 无回归。

下一步建议按原路线推进：reactions 完整化（#2）→ 表单状态 API（#5）→ effects 精简集（#6）→ 校验时机/级别（#7）。
