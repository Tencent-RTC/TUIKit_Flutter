import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:tencent_conference_uikit/src/base/theme/roomkit_theme.dart';

enum RoomKitIconName {
  agendaEmpty,
  ai,
  arrow,
  arrowRight,
  auth,
  ban,
  calendar,
  calendarCancel,
  cam,
  camOff,
  cameraS,
  caption,
  chat,
  chatEmpty,
  chatFail,
  chatOff,
  chatVideo,
  checkSm,
  chevronLeft,
  chevronRight,
  clear,
  close,
  cohostBadge,
  collapse,
  collapseUp,
  copy,
  crown,
  delete,
  device,
  down,
  download,
  earpiece,
  editMeeting,
  ellipse,
  emoji,
  endCall,
  endMeet,
  eraser,
  eye,
  eyeOff,
  fast,
  file,
  flipCam,
  fullscreen,
  globe,
  gridView,
  hand,
  hash,
  image,
  info,
  kick,
  kit,
  laser,
  layout,
  leave,
  leaveMeet,
  line,
  lock,
  login,
  mark,
  members,
  mic,
  micOff,
  micOffTiny,
  micS,
  micVolTiny,
  mirror,
  moon,
  more,
  net,
  no,
  pause,
  pen,
  phone,
  photo,
  play,
  plus,
  podium,
  pointer,
  recall,
  record,
  rect,
  redo,
  reset,
  rename,
  revokeAdmin,
  roleUser,
  roster,
  save,
  scheduleEmpty,
  search,
  searchEmpty,
  select,
  send,
  setAdmin,
  settings,
  shape,
  share,
  shareLink,
  shareStop,
  sideList,
  slow,
  speaker,
  spkView,
  sun,
  text,
  toastError,
  toastInfo,
  toastSuccess,
  toastWarning,
  topList,
  transferOwner,
  translate,
  triangle,
  trophy,
  trophyUi,
  undo,
  up,
  upload,
  userPlus,
  videoOff,
  videoOffTiny,
  virtualBg,
  whiteboard,
  yes;

  String get assetPath => 'lib/src/base/assets/icons/$name.svg';
}

class RoomKitIcon extends StatelessWidget {
  const RoomKitIcon({
    super.key,
    required this.name,
    this.size,
    this.color,
    this.semanticsLabel,
  }) : assert(size == null || size > 0);

  final RoomKitIconName name;
  final double? size;
  final Color? color;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final effectiveSize = size ?? iconTheme.size!;
    final effectiveColor = color ?? iconTheme.color!;
    final colors = RoomKitTheme.of(context).colors;
    final icon = SvgPicture.asset(
      name.assetPath,
      package: 'tencent_conference_uikit',
      width: effectiveSize,
      height: effectiveSize,
      fit: BoxFit.contain,
      theme: SvgTheme(currentColor: effectiveColor),
      colorMapper: _ThemeColorMapper(colors),
      excludeFromSemantics: true,
    );

    if (semanticsLabel == null) {
      return icon;
    }

    return Semantics(label: semanticsLabel, image: true, child: icon);
  }
}

class _ThemeColorMapper extends ColorMapper {
  const _ThemeColorMapper(this.colors);

  final RoomKitColorTokens colors;

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) {
    return switch (id) {
      'agendaEmpty-ground' => colors.agendaEmptyGround,
      'agendaEmpty-back' => colors.agendaEmptyBack,
      'agendaEmpty-face' => colors.agendaEmptyFace,
      'agendaEmpty-dot' => colors.agendaEmptyDot,
      'agendaEmpty-line-accent' => colors.agendaEmptyLineAccent,
      'agendaEmpty-line' => colors.agendaEmptyLine,
      'agendaEmpty-line-last' => colors.agendaEmptyLineLast,
      'searchEmpty-shadow' => colors.foregroundPrimary,
      'searchEmpty-back' =>
        attributeName == 'stroke'
            ? colors.border
            : colors.backgroundSurfaceSecondary,
      'searchEmpty-card' =>
        attributeName == 'stroke'
            ? colors.border
            : Color.lerp(
                colors.backgroundSurface,
                colors.foregroundPrimary,
                0.04,
              )!,
      'searchEmpty-line-1' ||
      'searchEmpty-line-2' ||
      'searchEmpty-line-3' => colors.foregroundPrimary,
      'searchEmpty-lens' when attributeName == 'fill' => Color.lerp(
        colors.backgroundSurface,
        colors.accent,
        0.10,
      )!,
      'scheduleEmpty-shadow' ||
      'scheduleEmpty-lines' => colors.foregroundPrimary,
      'scheduleEmpty-back' =>
        attributeName == 'stroke'
            ? colors.border
            : colors.backgroundSurfaceSecondary,
      'scheduleEmpty-card' =>
        attributeName == 'stroke'
            ? colors.border
            : Color.lerp(
                colors.backgroundSurface,
                colors.foregroundPrimary,
                0.04,
              )!,
      'scheduleEmpty-head' => Color.lerp(
        colors.backgroundSurface,
        colors.accent,
        0.22,
      )!,
      final id? when id.endsWith('-slash') => colors.iconSlash,
      _ => color,
    };
  }

  @override
  bool operator ==(Object other) {
    return other is _ThemeColorMapper && identical(other.colors, colors);
  }

  @override
  int get hashCode => identityHashCode(colors);
}
