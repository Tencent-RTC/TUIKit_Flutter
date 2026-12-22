import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:tencent_conference_uikit/src/base/icon/icon.dart';
import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

enum RoomKitInputType { text, password, number, textarea }

enum RoomKitInputSize { sm, md, lg }

enum RoomKitInputStatus { normal, error }

class RoomKitInput extends StatefulWidget {
  const RoomKitInput({
    super.key,
    this.controller,
    this.focusNode,
    this.type = RoomKitInputType.text,
    this.size = RoomKitInputSize.md,
    this.height,
    this.status = RoomKitInputStatus.normal,
    this.textAlign = TextAlign.start,
    this.keyboardType,
    this.placeholder,
    this.disabled = false,
    this.clearable = false,
    this.showPassword = false,
    this.autofocus = false,
    this.maxLength,
    this.rows = 3,
    this.prefix,
    this.suffix,
    this.onInput,
    this.onChange,
    this.onFocus,
    this.onBlur,
    this.onSubmitted,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final RoomKitInputType type;
  final RoomKitInputSize size;
  final double? height;
  final RoomKitInputStatus status;
  final TextAlign textAlign;
  final TextInputType? keyboardType;
  final String? placeholder;
  final bool disabled;
  final bool clearable;
  final bool showPassword;
  final bool autofocus;
  final int? maxLength;
  final int rows;
  final Widget? prefix;
  final Widget? suffix;
  final ValueChanged<String>? onInput;
  final ValueChanged<String>? onChange;
  final VoidCallback? onFocus;
  final VoidCallback? onBlur;
  final ValueChanged<String>? onSubmitted;

  @override
  State<RoomKitInput> createState() => _RoomKitInputState();
}

class _RoomKitInputState extends State<RoomKitInput> {
  TextEditingController? _ownController;
  FocusNode? _ownFocusNode;
  late TextEditingValue _lastValue;
  late String _committed;
  bool _isFocused = false;
  bool _isRevealed = false;

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  bool get _isPassword => widget.type == RoomKitInputType.password;
  bool get _isTextarea => widget.type == RoomKitInputType.textarea;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didUpdateWidget(RoomKitInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      (oldWidget.controller ?? _ownController)?.removeListener(
        _handleValueChanged,
      );
      _listen();
    }
    if (widget.autofocus && !oldWidget.autofocus) _focusNode.requestFocus();
  }

  @override
  void dispose() {
    _controller.removeListener(_handleValueChanged);
    _ownController?.dispose();
    _ownFocusNode?.dispose();
    super.dispose();
  }

  void _listen() {
    _controller.addListener(_handleValueChanged);
    _lastValue = _controller.value;
    _committed = _lastValue.text;
  }

  void _handleValueChanged() {
    final value = _controller.value;
    final isCommittedAsIs =
        !_lastValue.composing.isCollapsed &&
        value.composing.isCollapsed &&
        value.text == _lastValue.text;
    _lastValue = value;
    if (isCommittedAsIs) widget.onInput?.call(value.text);
    setState(() {});
  }

  void _handleChanged(String text) {
    if (_controller.value.composing.isCollapsed) widget.onInput?.call(text);
  }

  void _handleFocusChanged(bool focused) {
    setState(() => _isFocused = focused);
    if (focused) {
      widget.onFocus?.call();
      return;
    }
    widget.onBlur?.call();
    _commit();
  }

  void _handleSubmitted(String text) {
    widget.onSubmitted?.call(text);
    _commit();
  }

  void _commit() {
    final text = _controller.text;
    if (text == _committed) return;
    _committed = text;
    widget.onChange?.call(text);
  }

  void _clear() {
    _controller.clear();
    widget.onInput?.call('');
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final l10n = AppLocalizations.of(context);
    final isError = widget.status == RoomKitInputStatus.error;
    final isSmall =
        widget.size == RoomKitInputSize.sm ||
        widget.type == RoomKitInputType.number;
    final showReveal = widget.showPassword && _isPassword;
    final textStyle = TextStyle(
      fontSize: isSmall ? tokens.fontSizes.small : tokens.fontSizes.medium,
      color: widget.disabled
          ? colors.foregroundTertiary
          : colors.foregroundPrimary,
    );
    final iconColor = _isFocused ? colors.accent : colors.foregroundTertiary;
    final hasRing = _isFocused && (isError || !isSmall);

    final field = TextField(
      controller: _controller,
      focusNode: _focusNode,
      autofocus: widget.autofocus,
      enabled: !widget.disabled,
      obscureText: _isPassword && !_isRevealed,
      textAlign: widget.textAlign,
      style: textStyle,
      cursorColor: colors.accent,
      keyboardType:
          widget.keyboardType ??
          switch (widget.type) {
            RoomKitInputType.number => const TextInputType.numberWithOptions(
              signed: true,
              decimal: true,
            ),
            RoomKitInputType.textarea => TextInputType.multiline,
            _ => TextInputType.text,
          },
      minLines: _isTextarea ? widget.rows : 1,
      maxLines: _isTextarea ? widget.rows : 1,
      inputFormatters: [
        if (widget.type == RoomKitInputType.number)
          TextInputFormatter.withFunction(
            (old, next) =>
                RegExp(r'^-?\d*\.?\d*$').hasMatch(next.text) ? next : old,
          ),
        if (widget.maxLength != null)
          LengthLimitingTextInputFormatter(widget.maxLength),
      ],
      decoration: InputDecoration(
        isCollapsed: true,
        border: InputBorder.none,
        contentPadding: EdgeInsets.symmetric(vertical: _isTextarea ? 10 : 0),
        hintText: widget.placeholder,
        hintStyle: textStyle.copyWith(color: colors.foregroundTertiary),
      ),
      onChanged: _handleChanged,
      onEditingComplete: tokens.isMobile ? null : _controller.clearComposing,
      onSubmitted: _handleSubmitted,
      onTapOutside: tokens.isMobile ? (_) => _focusNode.unfocus() : null,
    );

    return TextFieldTapRegion(
      child: MouseRegion(
        cursor: widget.disabled
            ? SystemMouseCursors.forbidden
            : SystemMouseCursors.text,
        child: Container(
          height: _isTextarea ? null : widget.height ?? (isSmall ? 32 : 44),
          padding: EdgeInsets.symmetric(horizontal: isSmall ? 10 : 14),
          decoration: BoxDecoration(
            color: widget.disabled
                ? colors.backgroundSurfaceSecondary
                : colors.backgroundSurface,
            borderRadius: BorderRadius.circular(
              isSmall ? tokens.radii.pill : tokens.radii.control,
            ),
            border: Border.all(
              color: isError
                  ? colors.danger
                  : _isFocused
                  ? (isSmall ? colors.borderStrong : colors.accent)
                  : colors.border,
            ),
            boxShadow: hasRing
                ? [
                    BoxShadow(
                      color: isError ? colors.dangerSoft : colors.accentSoft,
                      spreadRadius: 3,
                    ),
                  ]
                : null,
          ),
          child: IconTheme.merge(
            data: IconThemeData(color: iconColor, size: 14),
            child: Row(
              spacing: 6,
              children: [
                if (widget.prefix != null && !_isTextarea) widget.prefix!,
                if (showReveal && widget.textAlign == TextAlign.center)
                  const SizedBox(width: 16),
                Expanded(
                  child: Focus(
                    skipTraversal: true,
                    includeSemantics: false,
                    onFocusChange: _handleFocusChanged,
                    child: field,
                  ),
                ),
                if (widget.clearable &&
                    !widget.disabled &&
                    _controller.text.isNotEmpty)
                  _InputAction(
                    label: l10n.scheduleClearInput,
                    icon: RoomKitIconName.close,
                    onTap: _clear,
                  ),
                if (showReveal)
                  _InputAction(
                    label: l10n.scheduleShowPassword,
                    icon: _isRevealed
                        ? RoomKitIconName.eye
                        : RoomKitIconName.eyeOff,
                    onTap: () => setState(() => _isRevealed = !_isRevealed),
                  ),
                if (widget.suffix != null && !_isTextarea) widget.suffix!,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InputAction extends StatelessWidget {
  const _InputAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final RoomKitIconName icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: RoomKitIcon(
            name: icon,
            size: 16,
            color: RoomKitTheme.of(context).colors.foregroundSecondary,
          ),
        ),
      ),
    );
  }
}
