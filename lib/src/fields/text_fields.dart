import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine/field_binding.dart';
import '../engine/form_validator.dart';
import '../model/form_item.dart';
import '../theme/dform_theme.dart';
import 'field_host.dart';
import 'field_scaffold.dart';

/// 单行文本字段。
///
/// 组合式薄壳：`DFormFieldHost` 管理绑定，`DFormFieldScaffold` 负责布局，
/// 本组件只装配 [TextField] 内容区。
class DFormTextField extends StatefulWidget {
  const DFormTextField({
    super.key,
    required this.formItem,
    this.maxLength,
    this.validators = const [],
    this.asyncValidator,
  });

  final FormItem formItem;

  ///最大长度限制（null 不限制）
  final int? maxLength;

  ///附加校验器
  final List<FormValidator<String>> validators;

  ///异步校验器
  final AsyncFieldValidator<String>? asyncValidator;

  @override
  State<DFormTextField> createState() => _DFormTextFieldState();
}

class _DFormTextFieldState extends State<DFormTextField> {
  @override
  Widget build(BuildContext context) {
    return _TextFieldCore(
      formItem: widget.formItem,
      validators: [
        if (widget.maxLength != null) LimitLengthValidator(widget.maxLength!),
        ...widget.validators,
      ],
      asyncValidator: widget.asyncValidator,
    );
  }
}

/// 数字输入字段（保存值仍为字符串，与 2.x 协议保持一致）。
class DFormNumberField extends StatefulWidget {
  const DFormNumberField({
    super.key,
    required this.formItem,
    this.validators = const [],
    this.asyncValidator,
  });

  final FormItem formItem;
  final List<FormValidator<String>> validators;
  final AsyncFieldValidator<String>? asyncValidator;

  @override
  State<DFormNumberField> createState() => _DFormNumberFieldState();
}

class _DFormNumberFieldState extends State<DFormNumberField> {
  @override
  Widget build(BuildContext context) {
    return _TextFieldCore(
      formItem: widget.formItem,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]')),
      ],
      validators: [const NumberValidator(), ...widget.validators],
      asyncValidator: widget.asyncValidator,
    );
  }
}

/// 多行文本字段（标题在上，无分割线）。
class DFormTextAreaField extends StatefulWidget {
  const DFormTextAreaField({
    super.key,
    required this.formItem,
    this.maxLines = 5,
    this.maxLength,
    this.validators = const [],
    this.asyncValidator,
  });

  final FormItem formItem;
  final int maxLines;
  final int? maxLength;
  final List<FormValidator<String>> validators;
  final AsyncFieldValidator<String>? asyncValidator;

  @override
  State<DFormTextAreaField> createState() => _DFormTextAreaFieldState();
}

class _DFormTextAreaFieldState extends State<DFormTextAreaField> {
  @override
  Widget build(BuildContext context) {
    return _TextFieldCore(
      formItem: widget.formItem,
      vertical: true,
      showDivider: false,
      maxLines: widget.maxLines,
      maxLength: widget.maxLength,
      validators: [
        if (widget.maxLength != null) LimitLengthValidator(widget.maxLength!),
        ...widget.validators,
      ],
      asyncValidator: widget.asyncValidator,
    );
  }
}

/// 文本类字段公共内核（私有组合件，非继承基类）。
class _TextFieldCore extends StatefulWidget {
  const _TextFieldCore({
    required this.formItem,
    this.keyboardType,
    this.inputFormatters,
    this.validators = const [],
    this.asyncValidator,
    this.vertical = false,
    this.showDivider,
    this.maxLines = 1,
    this.maxLength,
  });

  final FormItem formItem;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final List<FormValidator<String>> validators;
  final AsyncFieldValidator<String>? asyncValidator;
  final bool vertical;
  final bool? showDivider;
  final int maxLines;
  final int? maxLength;

  @override
  State<_TextFieldCore> createState() => _TextFieldCoreState();
}

class _TextFieldCoreState extends State<_TextFieldCore> {
  late final TextEditingController _controller = TextEditingController();
  late final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    // 2.x 中 _focusNode 未释放导致内存泄漏，此处一并释放
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DFormFieldHost<String>(
      formItem: widget.formItem,
      config: DFormFieldConfig<String>(
        parseTransform: (saved) => saved == null ? null : '$saved',
        validators: widget.validators,
        asyncValidator: widget.asyncValidator,
      ),
      builder: (context, binding) {
        final theme = DFormThemeData.of(context);
        _syncController(binding.value);
        return DFormFieldScaffold(
          formItem: widget.formItem,
          vertical: widget.vertical,
          showDivider: widget.showDivider,
          errorText: binding.errorText,
          warningText: binding.warningText,
          content: _buildContent(theme, binding),
        );
      },
    );
  }

  void _syncController(String? value) {
    final text = value ?? '';
    // 聚焦输入期间的变化来自用户本身，跳过回写避免光标跳动
    if (_controller.text != text && !_focusNode.hasFocus) {
      _controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
  }

  Widget _buildContent(DFormThemeData theme, DFormFieldBinding<String> binding) {
    if (!binding.editable) {
      final text = binding.displayText;
      return Text(
        text.isEmpty ? theme.strings.emptyPlaceholder : text,
        style: theme.contentStyle.copyWith(color: theme.readOnlyContentColor),
      );
    }
    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      keyboardType: widget.keyboardType,
      inputFormatters: widget.inputFormatters,
      maxLines: widget.maxLines,
      maxLength: widget.maxLength,
      style: theme.contentStyle,
      textAlign: widget.vertical ? TextAlign.start : TextAlign.end,
      decoration: InputDecoration(
        isDense: true,
        border: InputBorder.none,
        counterText: '',
        hintText:
            theme.strings.pleaseInput(widget.formItem.titleWithoutColon),
        hintStyle: theme.hintStyle,
      ),
      onChanged: binding.didChange,
    );
  }
}
