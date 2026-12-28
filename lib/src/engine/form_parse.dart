import 'dart:convert';

import '../model/constants.dart';
import '../model/form_item.dart';

/// Schema 解析器抽象，上层可自定义协议。
abstract class FormParse {
  const FormParse();

  ///将[jsonSchema]以及[dataSchema]转换成[FormItem]集合
  Future<List<FormItem>> parse(String? jsonSchema, String? dataSchema);
}

/// 默认解析器：Formily 风格 `x-component` 协议。
///
/// 递归定位 `schema` 节点后按 `properties` 展开，并按 `x-index` 排序。
class DefaultParse extends FormParse {
  const DefaultParse();

  @override
  Future<List<FormItem>> parse(String? jsonSchema, String? dataSchema) async {
    if (jsonSchema == null || jsonSchema.isEmpty) {
      return [];
    }
    final decoded = jsonDecode(jsonSchema);
    if (decoded is! Map) {
      return [];
    }
    final schema = findSchema(decoded);
    final props = schema?[SchemaKeys.properties];
    return resolveFormItemList(props is Map ? props : null) ?? [];
  }

  ///深度优先查找 `schema` 节点
  Map? findSchema(Map json) {
    if (json.containsKey(SchemaKeys.schema)) {
      final schema = json[SchemaKeys.schema];
      return schema is Map ? schema : null;
    }
    for (final value in json.values) {
      if (value is Map) {
        final schema = findSchema(value);
        if (schema != null) {
          return schema;
        }
      }
    }
    return null;
  }

  ///将 properties 递归展开为 [FormItem] 树，并按 x-index 排序
  List<FormItem>? resolveFormItemList(Map? props) {
    if (props == null) {
      return null;
    }
    final list = <FormItem>[];
    props.forEach((key, value) {
      if (value is! Map) {
        return;
      }
      final formItem = FormItem.fromJson(value);
      formItem.name = key as String?;
      var children = resolveFormItemList(
        value[SchemaKeys.properties] is Map
            ? value[SchemaKeys.properties] as Map
            : null,
      );
      // JSON Schema `items`：数组项模板（Formily ArrayField 协议）
      if (children == null || children.isEmpty) {
        final items = value['items'];
        Map? template;
        if (items is Map) {
          template = items;
        } else if (items is List && items.isNotEmpty && items.first is Map) {
          template = items.first as Map;
        }
        if (template?[SchemaKeys.properties] is Map) {
          children = resolveFormItemList(
            template![SchemaKeys.properties] as Map,
          );
        }
      }
      formItem.children = children;
      list.add(formItem);
    });
    list.sort((a, b) => (a.index ?? 0) - (b.index ?? 0));
    return list;
  }
}

/// 将 [FormItem] 树拍平为叶子列表（布局容器只贡献子节点）。
List<FormItem> flattenFormItems(List<FormItem> items) {
  final result = <FormItem>[];
  for (final item in items) {
    final children = item.children;
    if (children != null && children.isNotEmpty) {
      result.addAll(flattenFormItems(children));
    } else if (!item.isLayout) {
      result.add(item);
    }
  }
  return result;
}
