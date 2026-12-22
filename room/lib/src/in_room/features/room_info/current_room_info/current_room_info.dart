import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';

class CurrentRoomInfo extends StatefulWidget {
  const CurrentRoomInfo({super.key});

  @override
  State<CurrentRoomInfo> createState() => _CurrentRoomInfoState();
}

class _CurrentRoomInfoState extends State<CurrentRoomInfo> {
  Timer? _elapsedTicker;
  bool _isCardOpen = false;

  @override
  void initState() {
    super.initState();
    _elapsedTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _elapsedTicker?.cancel();
    super.dispose();
  }

  void _setCardOpen(bool isOpen) {
    if (isOpen != _isCardOpen) {
      setState(() => _isCardOpen = isOpen);
    }
  }

  static String _formatElapsed(int createTimeMs) {
    var duration = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(createTimeMs),
    );
    if (createTimeMs <= 0 || duration.isNegative) duration = Duration.zero;

    final hours = duration.inHours;
    final minutes = '${duration.inMinutes % 60}'.padLeft(2, '0');
    final seconds = '${duration.inSeconds % 60}'.padLeft(2, '0');
    if (hours == 0) return '$minutes:$seconds';
    return '${'$hours'.padLeft(2, '0')}:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ValueListenableBuilder<RoomInfo?>(
      valueListenable: RoomStore.shared.state.currentRoom,
      builder: (context, room, _) {
        final host = room?.roomOwner;
        final hostName = host == null
            ? ''
            : (host.userName.isNotEmpty ? host.userName : host.userID);
        final roomName = room?.roomName ?? '';
        final roomTitle = roomName.isNotEmpty
            ? roomName
            : l10n.scheduleDefaultTopic(hostName);
        final selfID = LoginStore.shared.loginState.loginUserInfo?.userID;
        final card = _RoomInfoCard(
          roomTitle: roomTitle,
          roomID: room?.roomID ?? '',
          password: room?.password?.trim() ?? '',
          hostName: hostName,
          hostAvatarURL: host?.avatarURL,
          isHostSelf:
              host != null && host.userID.isNotEmpty && host.userID == selfID,
          onClose: () => _setCardOpen(false),
        );
        final chip = _RoomInfoChip(
          roomTitle: roomTitle,
          elapsedText: _formatElapsed(room?.createTime ?? 0),
          isCardOpen: _isCardOpen,
          onPressed: () => _setCardOpen(!_isCardOpen),
        );

        if (RoomKitTheme.of(context).isMobile) {
          return Stack(
            children: [
              chip,
              RoomKitPopup(
                open: _isCardOpen,
                onClose: (_) => _setCardOpen(false),
                child: card,
              ),
            ],
          );
        }
        return RoomKitPopover(
          open: _isCardOpen,
          placement: RoomKitPopoverPlacement.bottom,
          alignment: RoomKitPopoverAlignment.start,
          onClose: () => _setCardOpen(false),
          content: [card],
          child: chip,
        );
      },
    );
  }
}

class _RoomInfoChip extends StatelessWidget {
  const _RoomInfoChip({
    required this.roomTitle,
    required this.elapsedText,
    required this.isCardOpen,
    required this.onPressed,
  });

  final String roomTitle;
  final String elapsedText;
  final bool isCardOpen;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final l10n = AppLocalizations.of(context);
    final radius = tokens.radii.small;
    final medium = tokens.fontSizes.medium;
    final small = tokens.fontSizes.small;
    final arrowColor = !isCardOpen
        ? colors.foregroundTertiary
        : tokens.isLight
        ? colors.accent
        : colors.accentHover;
    final elapsed = Text(
      elapsedText,
      maxLines: 1,
      softWrap: false,
      style: TextStyle(
        fontSize: tokens.isMobile ? medium : small,
        fontWeight: FontWeight.w500,
        fontFeatures: const [FontFeature.tabularFigures()],
        letterSpacing: tokens.isMobile ? null : small * 0.02,
        color: colors.foregroundSecondary,
      ),
    );

    return RoomKitPressable(
      semanticsLabel:
          '${l10n.scheduleShareTitleDetail}, $roomTitle, $elapsedText',
      expanded: isCardOpen,
      onPressed: onPressed,
      builder: (context, isHovered, isPressed) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.ease,
        height: tokens.isMobile ? null : 24,
        constraints: const BoxConstraints(maxWidth: 460),
        padding: tokens.isMobile
            ? const EdgeInsets.symmetric(horizontal: 6, vertical: 4)
            : const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: isPressed
              ? colors.backgroundHoverStrong
              : (isHovered || isCardOpen) && !tokens.isMobile
              ? colors.backgroundHover
              : colors.backgroundHover.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: tokens.isMobile ? 7 : 8,
          children: [
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 220),
                child: Text(
                  roomTitle,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: medium,
                    fontWeight: FontWeight.w600,
                    letterSpacing: medium * -0.01,
                    color: colors.foregroundPrimary,
                  ),
                ),
              ),
            ),
            if (tokens.isMobile)
              Container(
                padding: const EdgeInsetsDirectional.only(start: 7),
                decoration: BoxDecoration(
                  border: BorderDirectional(
                    start: BorderSide(
                      color: colors.foregroundPrimary.withValues(alpha: 0.22),
                    ),
                  ),
                ),
                child: elapsed,
              )
            else
              elapsed,
            Padding(
              padding: EdgeInsetsDirectional.only(
                start: tokens.isMobile ? 0 : 2,
              ),
              child: AnimatedRotation(
                turns: isCardOpen ? 0.5 : 0,
                duration: tokens.reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 250),
                curve: const Cubic(0.16, 1, 0.3, 1),
                child: RoomKitIcon(
                  name: RoomKitIconName.collapse,
                  size: tokens.isMobile ? 11 : 12,
                  color: arrowColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _CopyTarget { roomID, password, link, invitation }

typedef _CopyField = ({
  _CopyTarget target,
  String label,
  String copyLabel,
  String value,
});

class _RoomInfoCard extends StatefulWidget {
  const _RoomInfoCard({
    required this.roomTitle,
    required this.roomID,
    required this.password,
    required this.hostName,
    required this.hostAvatarURL,
    required this.isHostSelf,
    required this.onClose,
  });

  final String roomTitle;
  final String roomID;

  final String password;

  final String hostName;
  final String? hostAvatarURL;
  final bool isHostSelf;
  final VoidCallback onClose;

  @override
  State<_RoomInfoCard> createState() => _RoomInfoCardState();
}

class _RoomInfoCardState extends State<_RoomInfoCard> {
  _CopyTarget? _copiedTarget;
  Timer? _copiedResetTimer;

  @override
  void dispose() {
    _copiedResetTimer?.cancel();
    super.dispose();
  }

  String get _shareLink =>
      RoomKitConfig.shareLinkOf(widget.roomID)?.trim() ?? '';

  String _buildInvitationText(AppLocalizations l10n) {
    final shareLink = _shareLink;
    return [
      widget.roomTitle,
      l10n.roomInfoInvitationRoomId(widget.roomID),
      if (widget.password.isNotEmpty)
        l10n.roomInfoInvitationPassword(widget.password),
      if (shareLink.isNotEmpty) l10n.roomInfoInvitationLink(shareLink),
    ].join('\n');
  }

  void _copyToClipboard(_CopyTarget target) {
    final text = switch (target) {
      _CopyTarget.roomID => widget.roomID,
      _CopyTarget.password => widget.password,
      _CopyTarget.link => _shareLink,
      _CopyTarget.invitation => _buildInvitationText(
        AppLocalizations.of(context),
      ),
    };
    unawaited(Clipboard.setData(ClipboardData(text: text)).catchError((_) {}));

    _copiedResetTimer?.cancel();
    setState(() => _copiedTarget = target);
    _copiedResetTimer = Timer(
      Duration(milliseconds: target == _CopyTarget.invitation ? 2000 : 1800),
      () {
        if (mounted) {
          setState(() => _copiedTarget = null);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shareLink = _shareLink;
    final List<_CopyField> fields = [
      (
        target: _CopyTarget.roomID,
        label: l10n.invitationRoomId,
        copyLabel: l10n.scheduleCopyRoomId,
        value: widget.roomID,
      ),
      if (widget.password.isNotEmpty)
        (
          target: _CopyTarget.password,
          label: l10n.schedulePassword,
          copyLabel: l10n.scheduleCopyPassword,
          value: widget.password,
        ),
      if (shareLink.isNotEmpty)
        (
          target: _CopyTarget.link,
          label: l10n.invitationLink,
          copyLabel: l10n.scheduleCopyLink,
          value: shareLink,
        ),
    ];
    if (RoomKitTheme.of(context).isMobile) {
      return _MobileRoomInfoCard(
        roomTitle: widget.roomTitle,
        hostName: widget.isHostSelf
            ? l10n.roomInfoNameYou(widget.hostName)
            : widget.hostName,
        fields: fields,
        copiedTarget: _copiedTarget,
        onCopy: _copyToClipboard,
      );
    }

    return Semantics(
      container: true,
      label: l10n.scheduleShareTitleDetail,
      child: SizedBox(
        width: 236,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CardHeader(title: widget.roomTitle, onClose: widget.onClose),
            const SizedBox(height: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                for (final field in fields)
                  _CopyableField(
                    label: field.label,
                    copyLabel: field.copyLabel,
                    value: field.value,
                    isCopied: _copiedTarget == field.target,
                    onCopy: () => _copyToClipboard(field.target),
                  ),
              ],
            ),
            _HostRow(
              name: widget.hostName,
              avatarURL: widget.hostAvatarURL,
              isSelf: widget.isHostSelf,
            ),
            const SizedBox(height: 10),
            _CopyInvitationButton(
              isCopied: _copiedTarget == _CopyTarget.invitation,
              onPressed: () => _copyToClipboard(_CopyTarget.invitation),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardHeader extends StatelessWidget {
  const _CardHeader({required this.title, required this.onClose});

  final String title;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final small = tokens.fontSizes.small;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: small,
              fontWeight: FontWeight.w600,
              height: 16 / small,
              letterSpacing: small * -0.012,
              color: tokens.colors.foregroundPrimary,
            ),
          ),
        ),
        _CloseButton(onPressed: onClose),
      ],
    );
  }
}

class _MobileRoomInfoCard extends StatelessWidget {
  const _MobileRoomInfoCard({
    required this.roomTitle,
    required this.hostName,
    required this.fields,
    required this.copiedTarget,
    required this.onCopy,
  });

  final String roomTitle;
  final String hostName;
  final List<_CopyField> fields;
  final _CopyTarget? copiedTarget;
  final ValueChanged<_CopyTarget> onCopy;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final large = tokens.fontSizes.large;
    final labelStyle = TextStyle(
      fontSize: large,
      height: 1.2,
      color: colors.foregroundSecondary,
    );
    final valueStyle = labelStyle.copyWith(color: colors.foregroundPrimary);

    TableRow row(String label, String value, Widget copy) => TableRow(
      children: [
        SizedBox(
          height: 42,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(label, style: labelStyle),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 16),
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: valueStyle,
          ),
        ),
        copy,
      ],
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            roomTitle,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: large + 1,
              fontWeight: FontWeight.w500,
              height: 1.3,
              color: colors.foregroundPrimary,
            ),
          ),
          Container(
            height: 1,
            margin: const EdgeInsets.only(top: 16, bottom: 8),
            color: colors.foregroundPrimary.withValues(alpha: 0.06),
          ),
          Table(
            columnWidths: const {
              0: IntrinsicColumnWidth(),
              1: FlexColumnWidth(),
              2: FixedColumnWidth(22),
            },
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              row(
                AppLocalizations.of(context).roomInfoHost,
                hostName,
                const SizedBox.shrink(),
              ),
              for (final field in fields)
                row(
                  field.label,
                  field.value,
                  _CopyButton(
                    semanticsLabel: field.copyLabel,
                    isCopied: copiedTarget == field.target,
                    isRowHovered: false,
                    onPressed: () => onCopy(field.target),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          _CopyInvitationButton(
            isCopied: copiedTarget == _CopyTarget.invitation,
            onPressed: () => onCopy(_CopyTarget.invitation),
          ),
        ],
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final radius = tokens.radii.small;

    return RoomKitPressable(
      semanticsLabel: AppLocalizations.of(context).roomCommonClose,
      onPressed: onPressed,
      builder: (context, isHovered, isPressed) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        curve: Curves.ease,
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isPressed
              ? colors.backgroundPressed
              : isHovered
              ? colors.backgroundHoverStrong
              : colors.backgroundHoverStrong.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: RoomKitIcon(
          name: RoomKitIconName.close,
          size: 12,
          color: isHovered || isPressed
              ? colors.foregroundPrimary
              : colors.foregroundTertiary,
        ),
      ),
    );
  }
}

class _CopyableField extends StatefulWidget {
  const _CopyableField({
    required this.label,
    required this.copyLabel,
    required this.value,
    required this.isCopied,
    required this.onCopy,
  });

  final String label;
  final String copyLabel;
  final String value;

  final bool isCopied;
  final VoidCallback onCopy;

  @override
  State<_CopyableField> createState() => _CopyableFieldState();
}

class _CopyableFieldState extends State<_CopyableField> {
  bool _isRowHovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final small = tokens.fontSizes.small;
    final extraSmall = tokens.fontSizes.extraSmall;

    return MouseRegion(
      onEnter: (_) => setState(() => _isRowHovered = true),
      onExit: (_) => setState(() => _isRowHovered = false),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 6,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: extraSmall,
                    fontWeight: FontWeight.w500,
                    height: 13 / extraSmall,
                    letterSpacing: extraSmall * 0.01,
                    color: colors.foregroundTertiary,
                  ),
                ),
                Text(
                  widget.value,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: small,
                    fontWeight: FontWeight.w500,
                    height: 16 / small,
                    letterSpacing: small * 0.02,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: colors.foregroundPrimary,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 20,
            height: 16,
            child: OverflowBox(
              maxHeight: 20,
              child: _CopyButton(
                semanticsLabel: widget.copyLabel,
                isCopied: widget.isCopied,
                isRowHovered: _isRowHovered && tokens.supportsHover,
                onPressed: widget.onCopy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CopyButton extends StatelessWidget {
  const _CopyButton({
    required this.semanticsLabel,
    required this.isCopied,
    required this.isRowHovered,
    required this.onPressed,
  });

  final String semanticsLabel;
  final bool isCopied;
  final bool isRowHovered;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final radius = tokens.radii.small;
    final size = tokens.isMobile ? 22.0 : 20.0;

    return RoomKitPressable(
      semanticsLabel: semanticsLabel,
      onPressed: onPressed,
      builder: (context, isHovered, isPressed) => AnimatedScale(
        duration: const Duration(milliseconds: 100),
        scale: isPressed && !tokens.reduceMotion ? 0.88 : 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.ease,
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isCopied
                ? colors.success.withValues(alpha: 0.12)
                : isHovered && !tokens.isMobile
                ? colors.backgroundHoverStrong
                : colors.backgroundHoverStrong.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(radius),
          ),
          child: _CopyIcon(
            isCopied: isCopied,
            size: tokens.isMobile ? 16 : 12,
            color: isCopied
                ? Color.lerp(colors.foregroundPrimary, colors.success, 0.8)!
                : tokens.isMobile
                ? colors.accent
                : isHovered
                ? colors.foregroundPrimary
                : isRowHovered
                ? colors.foregroundSecondary
                : colors.foregroundTertiary,
          ),
        ),
      ),
    );
  }
}

class _HostRow extends StatelessWidget {
  const _HostRow({
    required this.name,
    required this.avatarURL,
    required this.isSelf,
  });

  final String name;
  final String? avatarURL;
  final bool isSelf;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final l10n = AppLocalizations.of(context);
    final small = tokens.fontSizes.small;
    final extraSmall = tokens.fontSizes.extraSmall;

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Row(
        spacing: 8,
        children: [
          RoomKitAvatar(src: avatarURL, alt: name, size: 22),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isSelf ? l10n.roomInfoNameYou(name) : name,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: small,
                    fontWeight: FontWeight.w500,
                    height: 15 / small,
                    color: colors.foregroundPrimary,
                  ),
                ),
                Text(
                  l10n.roomInfoHost,
                  style: TextStyle(
                    fontSize: extraSmall,
                    fontWeight: FontWeight.w400,
                    height: 13 / extraSmall,
                    color: colors.foregroundTertiary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CopyInvitationButton extends StatelessWidget {
  const _CopyInvitationButton({
    required this.isCopied,
    required this.onPressed,
  });

  final bool isCopied;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final l10n = AppLocalizations.of(context);
    final isMobile = tokens.isMobile;
    final fontSize = isMobile ? tokens.fontSizes.large : tokens.fontSizes.small;
    final successForeground = Color.lerp(
      colors.foregroundPrimary,
      colors.success,
      0.8,
    )!;
    final foreground = isCopied
        ? successForeground
        : isMobile
        ? colors.foregroundOnAccent
        : Color.lerp(colors.foregroundPrimary, colors.accent, 0.82)!;

    return RoomKitPressable(
      semanticsLabel: l10n.roomInfoInvitation,
      onPressed: onPressed,
      builder: (context, isHovered, isPressed) => AnimatedScale(
        duration: const Duration(milliseconds: 100),
        scale: isPressed && !tokens.reduceMotion ? 0.985 : 1,
        child: AnimatedContainer(
          duration: isMobile
              ? Duration.zero
              : const Duration(milliseconds: 150),
          curve: Curves.ease,
          height: isMobile ? 44 : 28,
          decoration: BoxDecoration(
            color: isCopied
                ? colors.success.withValues(alpha: 0.14)
                : isMobile
                ? colors.accent
                : isHovered
                ? colors.accentSoftStrong
                : colors.accentSoft,
            borderRadius: BorderRadius.circular(
              isMobile ? 8 : tokens.radii.small,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 6,
            children: [
              if (!isMobile || isCopied)
                _CopyIcon(isCopied: isCopied, size: 12, color: foreground),
              ConstrainedBox(
                constraints: BoxConstraints(minWidth: fontSize * 6),
                child: Text(
                  isCopied ? l10n.roomCommonCopied : l10n.roomInfoInvitation,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: isMobile ? FontWeight.w400 : FontWeight.w600,
                    letterSpacing: isMobile ? null : fontSize * -0.005,
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CopyIcon extends StatelessWidget {
  const _CopyIcon({
    required this.isCopied,
    required this.size,
    required this.color,
  });

  final bool isCopied;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (!isCopied) {
      return RoomKitIcon(name: RoomKitIconName.copy, size: size, color: color);
    }
    final check = RoomKitIcon(
      name: RoomKitIconName.checkSm,
      size: size,
      color: color,
    );
    if (RoomKitTheme.of(context).reduceMotion) {
      return check;
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: const Cubic(0.22, 1.3, 0.36, 1),
      builder: (context, progress, child) => Opacity(
        opacity: progress.clamp(0.0, 1.0),
        child: Transform.scale(scale: 0.6 + 0.4 * progress, child: child),
      ),
      child: check,
    );
  }
}
