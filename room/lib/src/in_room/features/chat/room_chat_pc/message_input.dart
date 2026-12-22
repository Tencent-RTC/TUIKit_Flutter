import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

import 'emoji_message.dart';

class MessageInput extends StatelessWidget {
  const MessageInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.disabled,
    required this.toolsDisabled,
    required this.sending,
    required this.emojiOpen,
    required this.placeholder,
    required this.onToggleEmoji,
    required this.onCloseEmoji,
    required this.onInsertEmoji,
    required this.onPickImage,
    required this.onSend,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool disabled;
  final bool toolsDisabled;
  final bool sending;
  final bool emojiOpen;
  final String placeholder;
  final VoidCallback onToggleEmoji;
  final VoidCallback onCloseEmoji;
  final ValueChanged<String> onInsertEmoji;
  final VoidCallback onPickImage;
  final VoidCallback onSend;

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    final isEnter =
        event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter;
    final isComposing =
        controller.value.composing.isValid &&
        !controller.value.composing.isCollapsed;
    if (event is! KeyDownEvent ||
        !isEnter ||
        HardwareKeyboard.instance.isShiftPressed ||
        isComposing) {
      return KeyEventResult.ignored;
    }

    onSend();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final l10n = AppLocalizations.of(context);
    final tools = [
      TextFieldTapRegion(
        child: _MessageInputTool(
          icon: RoomKitIconName.emoji,
          label: l10n.roomChatEmoji,
          onPressed: toolsDisabled ? null : onToggleEmoji,
        ),
      ),
      _MessageInputTool(
        icon: RoomKitIconName.image,
        label: l10n.roomChatImage,
        onPressed: toolsDisabled ? null : onPickImage,
      ),
    ];
    final composer = [
      Expanded(
        child: Focus(
          onKeyEvent: _onKey,
          child: _ChatField(
            controller: controller,
            focusNode: focusNode,
            disabled: disabled,
            placeholder: placeholder,
          ),
        ),
      ),
      TextFieldTapRegion(
        child: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) => _MessageSendButton(
            enabled: !disabled && !sending && value.text.trim().isNotEmpty,
            onPressed: onSend,
          ),
        ),
      ),
    ];

    if (tokens.isMobile) {
      return _withEmojiPicker(
        context,
        width: MediaQuery.sizeOf(context).width - 16,
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 16, 12),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: tokens.colors.border)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 6,
            children: [
              SizedBox(height: 34, child: Row(spacing: 6, children: tools)),
              Expanded(
                child: Opacity(
                  opacity: disabled ? 0.6 : 1,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: 8,
                    children: composer,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _withEmojiPicker(
          context,
          width: tokens.skin.sidebarWidth - 16,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
            child: Row(spacing: 4, children: tools),
          ),
        ),
        Opacity(
          opacity: disabled ? 0.6 : 1,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 8,
              children: composer,
            ),
          ),
        ),
      ],
    );
  }

  Widget _withEmojiPicker(
    BuildContext context, {
    required double width,
    required Widget child,
  }) {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: RoomKitPopover(
        open: emojiOpen,
        alignment: RoomKitPopoverAlignment.start,
        onClose: onCloseEmoji,
        content: [
          TextFieldTapRegion(
            child: SizedBox(
              width: width,
              height: 176,
              child: GridView.extent(
                padding: EdgeInsets.zero,
                maxCrossAxisExtent: 36,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                childAspectRatio: 1,
                children: [
                  for (final emoji in EmojiMessage.supportedEmojis)
                    _EmojiPickerItem(
                      emoji: emoji,
                      onPressed: () => onInsertEmoji(emoji),
                    ),
                ],
              ),
            ),
          ),
        ],
        child: child,
      ),
    );
  }
}

class _ChatField extends StatelessWidget {
  const _ChatField({
    required this.controller,
    required this.focusNode,
    required this.disabled,
    required this.placeholder,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool disabled;
  final String placeholder;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final skin = tokens.skin.chatInput;
    final textStyle = TextStyle(
      fontSize: tokens.fontSizes.medium,
      height: 1.4,
      color: colors.foregroundPrimary,
    );

    return Container(
      constraints: BoxConstraints(
        minHeight: skin?.minHeight ?? 34,
        maxHeight: skin?.maxHeight ?? 96,
      ),
      decoration: BoxDecoration(
        color:
            skin?.background ??
            Color.lerp(
              tokens.isLight
                  ? colors.backgroundCanvas
                  : colors.backgroundSurface,
              colors.accent,
              tokens.isLight ? 0.016 : 0.04,
            ),
        borderRadius: BorderRadius.circular(skin?.radius ?? 17),
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        enabled: !disabled,
        maxLines: null,
        keyboardType: TextInputType.multiline,
        onTapOutside: tokens.isMobile ? (_) => focusNode.unfocus() : null,
        style: textStyle,
        cursorColor: colors.accent,
        decoration: InputDecoration(
          isCollapsed: true,
          border: InputBorder.none,
          contentPadding:
              skin?.padding ?? const EdgeInsets.fromLTRB(14, 11, 14, 3),
          hintText: placeholder,
          hintStyle: textStyle.copyWith(color: colors.foregroundTertiary),
        ),
      ),
    );
  }
}

class _MessageInputTool extends StatelessWidget {
  const _MessageInputTool({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final RoomKitIconName icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final size = tokens.isMobile ? 24.0 : 32.0;

    return RoomKitTooltip(
      content: label,
      placement: RoomKitTooltipPlacement.top,
      size: RoomKitTooltipSize.sm,
      child: RoomKitPressable(
        onPressed: onPressed,
        semanticsLabel: label,
        excludeSemantics: false,
        disabledCursor: SystemMouseCursors.basic,
        builder: (context, isHovered, _) => AnimatedContainer(
          width: size,
          height: size,
          duration: const Duration(milliseconds: 120),
          curve: Curves.ease,
          decoration: BoxDecoration(
            color: isHovered ? tokens.colors.backgroundSurface : null,
            borderRadius: BorderRadius.circular(
              tokens.isMobile ? 8 : tokens.radii.small,
            ),
          ),
          child: Center(
            child: RoomKitIcon(
              name: icon,
              size: 16,
              color: isHovered
                  ? tokens.colors.foregroundPrimary
                  : tokens.colors.foregroundTertiary,
            ),
          ),
        ),
      ),
    );
  }
}

class _EmojiPickerItem extends StatefulWidget {
  const _EmojiPickerItem({required this.emoji, required this.onPressed});

  final String emoji;
  final VoidCallback onPressed;

  @override
  State<_EmojiPickerItem> createState() => _EmojiPickerItemState();
}

class _EmojiPickerItemState extends State<_EmojiPickerItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onPressed,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _hovered && tokens.supportsHover
                ? tokens.colors.backgroundHover
                : null,
            borderRadius: BorderRadius.circular(tokens.radii.small),
          ),
          child: Text(
            widget.emoji,
            style: TextStyle(fontSize: tokens.fontSizes.extraLarge),
          ),
        ),
      ),
    );
  }
}

class _MessageSendButton extends StatelessWidget {
  const _MessageSendButton({required this.enabled, required this.onPressed});

  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = RoomKitTheme.of(context).colors;

    return RoomKitPressable(
      onPressed: enabled ? onPressed : null,
      builder: (context, isHovered, _) => Opacity(
        opacity: enabled ? 1 : 0.38,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: isHovered ? colors.accentHover : colors.accent,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: RoomKitIcon(
              name: RoomKitIconName.send,
              size: 16,
              color: colors.foregroundOnAccent,
            ),
          ),
        ),
      ),
    );
  }
}
