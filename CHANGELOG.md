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
