/// Schema 驱动的 Flutter 动态表单引擎核心库。
///
/// 零二方依赖（仅 Flutter SDK + expressions），
/// 组合式字段架构（Binding + Scaffold + Host），
/// 主题统一管理（DFormThemeData），交互可注入（DFormInteractions）。
library dform_core;

// model
export 'src/model/constants.dart';
export 'src/model/form_item.dart';
export 'src/model/strings.dart';
export 'src/model/form_reaction.dart';
export 'src/model/validator_rule.dart';

// engine
export 'src/engine/dform.dart';
export 'src/engine/dform_effects.dart';
export 'src/engine/dform_feedback.dart';
export 'src/engine/dform_localizations.dart';
export 'src/engine/form_path.dart';
export 'src/engine/dform_controller.dart';
export 'src/engine/dform_scope.dart';
export 'src/engine/field_binding.dart';
export 'src/engine/field_controller.dart';
export 'src/engine/form_mapper.dart';
export 'src/engine/form_parse.dart';
export 'src/engine/form_validator.dart';
export 'src/engine/reaction_engine.dart';
export 'src/engine/rule_validator.dart';

// theme
export 'src/theme/dform_interactions.dart';
export 'src/theme/dform_theme.dart';

// fields
export 'src/fields/content_field.dart';
export 'src/fields/date_range_field.dart';
export 'src/fields/date_time_field.dart';
export 'src/fields/field_host.dart';
export 'src/fields/field_scaffold.dart';
export 'src/fields/nested_form_fields.dart';
export 'src/fields/select_fields.dart';
export 'src/fields/switch_field.dart';
export 'src/fields/text_fields.dart';
