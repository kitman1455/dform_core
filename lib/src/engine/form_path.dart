/// 表单路径系统（对齐 Formily `@formily/path` 的移动端子集）。
///
/// 支持点路径（`a.b`）、数组下标（`items.0.title`）与查询通配：
/// * `*` 匹配单段；
/// * `**` 匹配任意多段；
/// * 其余按字面精确匹配。
///
/// 分组通配与区间通配（`a.b.*(x,y)` / `a.b.*[10:100]`）为 web 设计器场景，
/// 移动端未实现。
library;

/// 路径工具：解析、嵌套读写、模式匹配。
class FormPath {
  FormPath._();

  ///拆分路径段（`a.b.0.c` -> `[a, b, 0, c]`；空前缀段忽略）
  static List<String> segments(String path) {
    if (path.isEmpty) {
      return const [];
    }
    return path
        .split('.')
        .where((segment) => segment.isNotEmpty)
        .toList(growable: false);
  }

  ///按下标取值：容错 Map/List/dynamic，缺失返回 null
  static dynamic getIn(dynamic source, String path) {
    dynamic current = source;
    for (final segment in segments(path)) {
      if (current is Map) {
        current = current[segment];
      } else if (current is List) {
        final index = int.tryParse(segment);
        if (index == null || index < 0 || index >= current.length) {
          return null;
        }
        current = current[index];
      } else {
        return null;
      }
    }
    return current;
  }

  ///按下标写入（就地修改容器，沿途缺失的 Map 自动补建）。
  ///
  ///返回是否发生写入（路径非法/容器只读返回 false）。
  static bool setIn(Map source, String path, dynamic value) {
    final parts = segments(path);
    if (parts.isEmpty) {
      return false;
    }
    dynamic current = source;
    for (var i = 0; i < parts.length - 1; i++) {
      final segment = parts[i];
      if (current is Map) {
        dynamic next = current[segment];
        if (next is! Map && next is! List) {
          next = <String, dynamic>{};
          current[segment] = next;
        }
        current = next;
      } else if (current is List) {
        final index = int.tryParse(segment);
        if (index == null || index < 0 || index >= current.length) {
          return false;
        }
        current = current[index];
      } else {
        return false;
      }
    }
    final last = parts.last;
    if (current is Map) {
      current[last] = value;
      return true;
    }
    if (current is List) {
      final index = int.tryParse(last);
      if (index == null || index < 0 || index >= current.length) {
        return false;
      }
      current[index] = value;
      return true;
    }
    return false;
  }

  ///按下标删除；返回是否删除了节点
  static bool deleteIn(dynamic source, String path) {
    final parts = segments(path);
    if (parts.isEmpty) {
      return false;
    }
    dynamic current = source;
    for (var i = 0; i < parts.length - 1; i++) {
      final segment = parts[i];
      if (current is Map) {
        current = current[segment];
      } else if (current is List) {
        final index = int.tryParse(segment);
        if (index == null || index < 0 || index >= current.length) {
          return false;
        }
        current = current[index];
      } else {
        return false;
      }
    }
    final last = parts.last;
    if (current is Map && current.containsKey(last)) {
      current.remove(last);
      return true;
    }
    if (current is List) {
      final index = int.tryParse(last);
      if (index != null && index >= 0 && index < current.length) {
        current.removeAt(index);
        return true;
      }
    }
    return false;
  }

  ///路径是否存在于目标容器
  static bool existIn(dynamic source, String path) {
    dynamic current = source;
    for (final segment in segments(path)) {
      if (current is Map) {
        if (!current.containsKey(segment)) {
          return false;
        }
        current = current[segment];
      } else if (current is List) {
        final index = int.tryParse(segment);
        if (index == null || index < 0 || index >= current.length) {
          return false;
        }
        current = current[index];
      } else {
        return false;
      }
    }
    return true;
  }

  ///模式匹配：`pattern` 可含 `*`（单段）与 `**`（多段）。
  ///
  ///支持以 pattern 为前缀匹配多个具体路径，用于 query 批量操作。
  static bool matches(String pattern, String path) {
    if (pattern == path) {
      return true;
    }
    final patternParts = segments(pattern);
    final pathParts = segments(path);
    return _match(patternParts, 0, pathParts, 0);
  }

  static bool _match(
    List<String> pattern,
    int pIndex,
    List<String> path,
    int sIndex,
  ) {
    if (pIndex >= pattern.length) {
      return sIndex >= path.length;
    }
    final part = pattern[pIndex];
    if (part == '**') {
      // `**` 贪婪匹配任意段（含零段）
      for (var i = sIndex; i <= path.length; i++) {
        if (_match(pattern, pIndex + 1, path, i)) {
          return true;
        }
      }
      return false;
    }
    if (sIndex >= path.length) {
      return false;
    }
    if (part == '*' || part == path[sIndex]) {
      return _match(pattern, pIndex + 1, path, sIndex + 1);
    }
    return false;
  }
}
