import 'package:flutter/widgets.dart';

import '../fields/content_field.dart';
import '../fields/date_range_field.dart';
import '../fields/date_time_field.dart';
import '../fields/select_fields.dart';
import '../fields/switch_field.dart';
import '../fields/text_fields.dart';
import '../model/constants.dart';
import '../model/form_item.dart';

/// FormItem -> Widget 映射工厂。
///
/// 上层扩展库实现本类接管 ecp 特有组件，未识别的类型返回 null
/// 即级联到 [DefaultMapperFactory]。
abstract class MapperFactory {
  const MapperFactory();

  ///根据[formItem]映射相应的Widget，无法识别返回 null
  Widget? mapperWidget(FormItem formItem);
}

/// 默认映射工厂：核心库内置的通用字段。
class DefaultMapperFactory extends MapperFactory {
  const DefaultMapperFactory();

  @override
  Widget? mapperWidget(FormItem formItem) {
    // 纯展示内容（x-content）：显式 Content 组件，或无组件但有 x-content
    if (formItem.component == ComponentType.content ||
        (formItem.component == null && formItem.content != null)) {
      return DFormContentField(formItem: formItem);
    }
    switch (formItem.component) {
      case ComponentType.input:
        return DFormTextField(formItem: formItem);
      case ComponentType.inputNumber:
      case ComponentType.elInputNumber:
        return DFormNumberField(formItem: formItem);
      case ComponentType.textArea:
      case ComponentType.remark:
        return DFormTextAreaField(formItem: formItem);
      case ComponentType.datePicker:
        final type = formItem.componentProps?[ComponentProps.type];
        if (type == DatePickerType.dateRange ||
            type == DatePickerType.dateTimeRange) {
          return DFormDateRangeField(formItem: formItem);
        }
        return DFormDateTimeField(formItem: formItem);
      case ComponentType.timePicker:
      case ComponentType.yiTimeDate:
        return DFormDateTimeField(formItem: formItem);
      case ComponentType.radioGroup:
        return DFormSingleSelectField(formItem: formItem);
      case ComponentType.select:
        // 2.x Select 支持 multiple：多选时保存为逗号拼接串，与 2.x 协议一致
        final multiple =
            formItem.componentProps?[ComponentProps.multiple] == true;
        final limit = formItem.componentProps?[ComponentProps.multipleLimit] ??
            formItem.componentProps?[ComponentProps.limitCount];
        if (multiple && limit != 1) {
          return DFormMultiSelectField(
            formItem: formItem,
            joinSavedValue: true,
          );
        }
        return DFormSingleSelectField(formItem: formItem);
      case ComponentType.checkBoxGroup:
        return DFormMultiSelectField(formItem: formItem);
      case ComponentType.switchType:
        return DFormSwitchField(formItem: formItem);
      default:
        return null;
    }
  }
}
