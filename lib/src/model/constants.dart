/// Schema 协议常量集合。
///
/// 与 Formily 风格的 `x-component` 协议保持一致，字符串取值不可修改，
/// 否则将破坏与后端 Schema 的兼容性。
library;

/// 组件类型（`x-component` 取值）。
///
/// 核心库仅收录与业务无关的通用组件类型；
/// ecp 特有组件（附件上传、人员选择、印章等）由上层扩展库定义。
class ComponentType {
  ComponentType._();

  /// 单行文本
  static const String input = "Input";

  /// 数字输入
  static const String inputNumber = "InputNumber";

  /// 数字输入（element-ui 风格别名）
  static const String elInputNumber = "ElInputNumber";

  /// 多行文本
  static const String textArea = "Input.TextArea";

  /// 备注（多行文本别名）
  static const String remark = "remark";

  /// 时间选择
  static const String timePicker = "TimePicker";

  /// 日期选择
  static const String datePicker = "DatePicker";

  /// 日期时间选择（历史协议别名）
  static const String yiTimeDate = "YiTimeDate";

  /// 单选组
  static const String radioGroup = "Radio.Group";

  /// 多选组
  static const String checkBoxGroup = "Checkbox.Group";

  /// 下拉选择
  static const String select = "Select";

  /// 开关
  static const String switchType = "Switch";

  /// 纯展示内容（对应 `x-content`，无输入控件）
  static const String content = "Content";

  /// 布局容器
  static const String formLayout = "FormLayout";

  /// 栅格容器
  static const String formGrid = "FormGrid";

  /// 栅格列容器
  static const String gridColumn = "FormGrid.GridColumn";

  /// 布局容器类型集合（渲染时拍平，不产生输入组件）
  static const Set<String> layoutTypes = {formLayout, formGrid, gridColumn};
}

/// `x-component-props` 内的属性键。
class ComponentProps {
  ComponentProps._();

  static const String required = "required";
  static const String multiple = "multiple";
  static const String multipleLimit = "multiple-limit";
  static const String limitCount = "limitCount";
  static const String format = "format";
  static const String valueFormat = "value-format";
  static const String type = "type";
  static const String enumKey = "enum";
}

/// `x-display` 取值。
class FormDisplay {
  FormDisplay._();

  static const String visible = "visible";
  static const String hidden = "hidden";

  /// 不渲染组件实例（不占布局），值保留
  static const String none = "none";
}

/// `x-pattern` 取值。
class FormPattern {
  FormPattern._();

  static const String editable = "editable";
  static const String readOnly = "readOnly";

  /// 展示值但禁用编辑（禁用样式）
  static const String disabled = "disabled";

  /// 详情态渲染（只读展示组件）
  static const String readPretty = "readPretty";
}

/// 字段权限类型（服务端下发）。
class FormPermission {
  FormPermission._();

  static const int readOnly = 1;
  static const int editable = 2;
  static const int hidden = 3;
}

/// 日期选择类型（`x-component-props.type` 取值）。
class DatePickerType {
  DatePickerType._();

  /// 年
  static const String year = "year";

  /// 月
  static const String month = "month";

  /// 日期
  static const String date = "date";

  /// 多个日期
  static const String dates = "dates";

  /// 日期时刻
  static const String datetime = "datetime";

  /// 日期时刻范围
  static const String dateTimeRange = "datetimerange";

  /// 日期范围
  static const String dateRange = "daterange";
}

/// jsonSchema 结构键。
class SchemaKeys {
  SchemaKeys._();

  static const String schema = "schema";
  static const String properties = "properties";
}
