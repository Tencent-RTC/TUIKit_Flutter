import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/common/room_error/room_error.dart';
import 'package:tencent_conference_uikit/src/in_room/features/screen_share/screen_share_button_pc/share_controller.dart';

/// How a room is exited.
enum RoomExitKind {
  /// The current user leaves the room.
  self,

  /// The owner ends the room for everyone.
  all,
}

Future<CompletionHandler> exitRoom(RoomExitKind kind) async {
  await ShareController.instance.stop();
  return kind == RoomExitKind.all
      ? await RoomStore.shared.endRoom()
      : await RoomStore.shared.leaveRoom();
}

bool _isRoomOwner(RoomInfo? room) {
  final ownerID = room?.roomOwner.userID ?? '';
  final selfID = LoginStore.shared.loginState.loginUserInfo?.userID;
  return ownerID.isNotEmpty && ownerID == selfID;
}

class LeaveRoomButton extends StatefulWidget {
  const LeaveRoomButton({super.key, this.onExited});

  final ValueChanged<RoomExitKind>? onExited;

  @override
  State<LeaveRoomButton> createState() => LeaveRoomButtonState();
}

class LeaveRoomButtonState extends State<LeaveRoomButton> {
  bool _isMenuOpen = false;
  bool _isExiting = false;

  void press() {
    if (_isExiting) {
      return;
    }
    if (_isRoomOwner(RoomStore.shared.state.currentRoom.value)) {
      setState(() => _isMenuOpen = !_isMenuOpen);
      return;
    }
    _exit(RoomExitKind.self);
  }

  Future<void> _exit(RoomExitKind kind) async {
    if (_isExiting) {
      return;
    }
    final onExited = widget.onExited;
    setState(() {
      _isMenuOpen = false;
      _isExiting = true;
    });
    final result = await exitRoom(kind);
    if (result.isSuccess) {
      onExited?.call(kind);
      return;
    }
    if (!mounted) {
      return;
    }
    setState(() => _isExiting = false);
    RoomError.showToast(context, result);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<RoomInfo?>(
      valueListenable: RoomStore.shared.state.currentRoom,
      builder: (context, room, _) {
        final canEndRoom = _isRoomOwner(room);
        final isMenuOpen = _isMenuOpen && canEndRoom && !_isExiting;
        final isMobile = RoomKitTheme.of(context).isMobile;

        return RoomKitPopover(
          open: isMenuOpen,
          placement: isMobile
              ? RoomKitPopoverPlacement.bottom
              : RoomKitPopoverPlacement.top,
          alignment: RoomKitPopoverAlignment.end,
          showArrow: true,
          onClose: () => setState(() => _isMenuOpen = false),
          content: [
            _MenuItem(
              variant: RoomKitButtonVariant.danger,
              label: AppLocalizations.of(context).roomEnd,
              onPressed: () => _exit(RoomExitKind.all),
            ),
            _MenuItem(
              variant: RoomKitButtonVariant.ghost,
              label: AppLocalizations.of(context).roomLeave,
              onPressed: () => _exit(RoomExitKind.self),
            ),
          ],
          child: _Trigger(
            isMenuOpen: isMenuOpen,
            canEndRoom: canEndRoom,
            onPressed: _isExiting ? null : press,
          ),
        );
      },
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.variant,
    required this.label,
    required this.onPressed,
  });

  final RoomKitButtonVariant variant;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    return SizedBox(
      width: tokens.isMobile ? 176 : 184,
      height: tokens.isMobile ? 44 : 40,
      child: RoomKitButton(
        variant: variant,
        onPressed: onPressed,
        child: Text(
          label,
          style: TextStyle(
            fontSize: tokens.isMobile ? tokens.fontSizes.large : null,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _Trigger extends StatelessWidget {
  const _Trigger({
    required this.isMenuOpen,
    required this.canEndRoom,
    required this.onPressed,
  });

  final bool isMenuOpen;
  final bool canEndRoom;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final skin = tokens.skin;
    final l10n = AppLocalizations.of(context);
    final label = isMenuOpen ? l10n.roomCommonCancel : l10n.roomLeave;

    return RoomKitPressable(
      onPressed: onPressed,
      semanticsLabel: label,
      expanded: canEndRoom ? isMenuOpen : null,
      disabledCursor: SystemMouseCursors.basic,
      builder: (context, isHovered, isPressed) {
        final background = isMenuOpen
            ? tokens.colors.backgroundPressed
            : isHovered
            ? skin.leaveHoverBackground
            : skin.leaveBackground;
        final foreground = isMenuOpen
            ? tokens.colors.foregroundPrimary
            : isHovered
            ? skin.leaveHoverForeground
            : skin.leaveForeground;
        return AnimatedScale(
          scale: isPressed ? 0.97 : 1,
          duration: const Duration(milliseconds: 80),
          curve: Curves.ease,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: skin.leaveMinWidth,
              minHeight: skin.leaveHeight ?? 0,
              maxHeight: skin.leaveHeight ?? double.infinity,
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              curve: Curves.ease,
              padding: skin.leavePadding,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(skin.leaveRadius),
                boxShadow: isHovered || isMenuOpen
                    ? const []
                    : skin.leaveShadow,
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 150),
                child: isMenuOpen
                    ? Text(
                        label,
                        key: const ValueKey('leave-cancel'),
                        style: TextStyle(
                          color: foreground,
                          fontSize: tokens.fontSizes.medium,
                          fontWeight: tokens.isMobile
                              ? FontWeight.w500
                              : FontWeight.w600,
                        ),
                      )
                    : RoomKitIcon(
                        key: const ValueKey('leave-icon'),
                        name: RoomKitIconName.endCall,
                        size: tokens.isMobile ? 15 : 22,
                        color: foreground,
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}
