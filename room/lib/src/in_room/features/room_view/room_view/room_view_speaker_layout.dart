import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_view/participant_view_overlay/participant_view_overlay.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_view/room_view/room_layout_template.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_view/room_view/room_view_stream.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_view/room_view/room_view_tile.dart';

class RoomViewSpeakerLayout extends StatelessWidget {
  const RoomViewSpeakerLayout({
    super.key,
    required this.layout,
    required this.mainStream,
    required this.otherStreams,
    required this.onStageSelected,
    required this.isRightListCollapsed,
    required this.onRightListCollapsedChanged,
  });

  final RoomLayoutTemplate layout;
  final ParticipantStream mainStream;
  final List<ParticipantStream> otherStreams;

  final ValueChanged<ParticipantStream> onStageSelected;

  final bool isRightListCollapsed;

  final ValueChanged<bool> onRightListCollapsedChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final gap = tokens.tileGap;
    final onDoubleTap = tokens.isMobile ? null : onStageSelected;
    final mainTile = RoomViewParticipantTile(
      key: mainStream.tileGlobalKey,
      stream: mainStream,
      participantAvatarSize: ParticipantAvatarSize.speakerStage,
    );

    if (layout == RoomLayoutTemplate.cinema) {
      return Column(
        spacing: gap,
        children: [
          if (otherStreams.isNotEmpty)
            _HorizontalStreamList(
              streams: otherStreams,
              onDoubleTap: onDoubleTap,
            ),
          Expanded(child: mainTile),
        ],
      );
    }

    if (otherStreams.isEmpty) {
      return mainTile;
    }

    if (tokens.isMobile) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: [
          Expanded(child: mainTile),
          SizedBox(
            width: 200,
            child: _VerticalStreamList(
              streams: otherStreams,
              onDoubleTap: onDoubleTap,
            ),
          ),
        ],
      );
    }

    return _RightMemberListLayout(
      mainTile: mainTile,
      otherStreams: otherStreams,
      onDoubleTap: onDoubleTap,
      collapsed: isRightListCollapsed,
      onCollapsedChanged: onRightListCollapsedChanged,
    );
  }
}

class _RightMemberListLayout extends StatefulWidget {
  const _RightMemberListLayout({
    required this.mainTile,
    required this.otherStreams,
    required this.onDoubleTap,
    required this.collapsed,
    required this.onCollapsedChanged,
  });

  final Widget mainTile;
  final List<ParticipantStream> otherStreams;
  final ValueChanged<ParticipantStream>? onDoubleTap;
  final bool collapsed;
  final ValueChanged<bool> onCollapsedChanged;

  @override
  State<_RightMemberListLayout> createState() => _RightMemberListLayoutState();
}

class _RightMemberListLayoutState extends State<_RightMemberListLayout> {
  bool _isStageHovered = false;

  late bool _isStripMounted = !widget.collapsed;

  @override
  void didUpdateWidget(_RightMemberListLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.collapsed) {
      _isStripMounted = true;
    } else if (RoomKitTheme.of(context).reduceMotion) {
      _isStripMounted = false;
    }
  }

  void _onStripAnimationEnd() {
    if (widget.collapsed && _isStripMounted) {
      setState(() => _isStripMounted = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final motion = tokens.reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 280);
    const curve = Cubic(0.2, 0.8, 0.2, 1);

    return MouseRegion(
      onEnter: (_) {
        if (!_isStageHovered) {
          setState(() => _isStageHovered = true);
        }
      },
      onExit: (_) {
        if (_isStageHovered) {
          setState(() => _isStageHovered = false);
        }
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(child: widget.mainTile),
                Positioned(
                  top: 0,
                  right: 0,
                  bottom: 0,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _RightMemberListRail(
                        collapsed: widget.collapsed,
                        stageHovered: _isStageHovered,
                        onPressed: () =>
                            widget.onCollapsedChanged(!widget.collapsed),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          AnimatedContainer(
            duration: motion,
            curve: curve,
            width: widget.collapsed ? 0 : tokens.tileGap,
          ),
          ClipRect(
            child: AnimatedAlign(
              alignment: Alignment.centerLeft,
              widthFactor: widget.collapsed ? 0 : 1,
              duration: motion,
              curve: curve,
              onEnd: _onStripAnimationEnd,
              child: SizedBox(
                width: 200,
                child: _isStripMounted
                    ? IgnorePointer(
                        ignoring: widget.collapsed,
                        child: _VerticalStreamList(
                          streams: widget.otherStreams,
                          onDoubleTap: widget.onDoubleTap,
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RightMemberListRail extends StatefulWidget {
  const _RightMemberListRail({
    required this.collapsed,
    required this.stageHovered,
    required this.onPressed,
  });

  final bool collapsed;
  final bool stageHovered;
  final VoidCallback onPressed;

  @override
  State<_RightMemberListRail> createState() => _RightMemberListRailState();
}

class _RightMemberListRailState extends State<_RightMemberListRail> {
  bool _isFocused = false;
  bool _isKnobHovered = false;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);
    final colors = tokens.colors;
    final l10n = AppLocalizations.of(context);
    final label = widget.collapsed
        ? l10n.screenShareVideoWindowExpand
        : l10n.screenShareVideoWindowCollapse;
    final visible = _isFocused || (widget.stageHovered && tokens.supportsHover);
    final motion = tokens.reduceMotion ? Duration.zero : null;

    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: motion ?? const Duration(milliseconds: 160),
        curve: Curves.ease,
        child: RoomKitTooltip(
          content: label,
          size: RoomKitTooltipSize.sm,
          child: Semantics(
            button: true,
            expanded: !widget.collapsed,
            label: label,
            excludeSemantics: true,
            onTap: widget.onPressed,
            child: FocusableActionDetector(
              mouseCursor: tokens.supportsHover
                  ? SystemMouseCursors.click
                  : MouseCursor.defer,
              onShowFocusHighlight: (value) {
                if (_isFocused != value) {
                  setState(() => _isFocused = value);
                }
              },
              onShowHoverHighlight: (value) {
                if (_isKnobHovered != value) {
                  setState(() => _isKnobHovered = value);
                }
              },
              actions: {
                ActivateIntent: CallbackAction<ActivateIntent>(
                  onInvoke: (_) {
                    widget.onPressed();
                    return null;
                  },
                ),
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onPressed,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(6),
                    ),
                    boxShadow: _isFocused
                        ? [BoxShadow(color: colors.accent, spreadRadius: 2)]
                        : null,
                  ),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(6),
                    ),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                      child: AnimatedContainer(
                        duration: motion ?? const Duration(milliseconds: 150),
                        curve: Curves.ease,
                        width: 16,
                        height: 32,
                        alignment: Alignment.center,
                        color: colors.foregroundPrimary.withValues(
                          alpha: _isKnobHovered && tokens.supportsHover
                              ? 0.14
                              : 0.08,
                        ),
                        child: AnimatedRotation(
                          turns: widget.collapsed ? 0.25 : -0.25,
                          duration: motion ?? const Duration(milliseconds: 200),
                          curve: Curves.ease,
                          child: RoomKitIcon(
                            name: RoomKitIconName.collapse,
                            size: 12,
                            color: colors.foregroundSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VerticalStreamList extends StatelessWidget {
  const _VerticalStreamList({required this.streams, required this.onDoubleTap});

  final List<ParticipantStream> streams;
  final ValueChanged<ParticipantStream>? onDoubleTap;

  @override
  Widget build(BuildContext context) {
    final gap = RoomKitTheme.of(context).tileGap;

    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: ListView.builder(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        cacheExtent: 0,
        addAutomaticKeepAlives: false,
        itemCount: streams.length,
        findChildIndexCallback: (key) => _indexOf(streams, key),
        itemBuilder: (context, index) {
          final stream = streams[index];
          return Padding(
            key: ValueKey(stream.streamID),
            padding: EdgeInsets.only(top: index == 0 ? 0 : gap),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: _MemberStripTile(stream: stream, onDoubleTap: onDoubleTap),
            ),
          );
        },
      ),
    );
  }
}

class _HorizontalStreamList extends StatelessWidget {
  const _HorizontalStreamList({
    required this.streams,
    required this.onDoubleTap,
  });

  final List<ParticipantStream> streams;
  final ValueChanged<ParticipantStream>? onDoubleTap;

  @override
  Widget build(BuildContext context) {
    final gap = RoomKitTheme.of(context).tileGap;
    const tileWidth = 184.0;
    const tileHeight = tileWidth / (16 / 9);

    return Padding(
      padding: const EdgeInsets.fromLTRB(3, 4, 3, 6),
      child: SizedBox(
        height: tileHeight,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final contentWidth =
                streams.length * tileWidth +
                math.max(0, streams.length - 1) * gap;
            final sidePadding = math.max(
              0.0,
              (constraints.maxWidth - contentWidth) / 2,
            );

            return ScrollConfiguration(
              behavior: ScrollConfiguration.of(
                context,
              ).copyWith(scrollbars: false),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: sidePadding),
                cacheExtent: 0,
                addAutomaticKeepAlives: false,
                itemCount: streams.length,
                findChildIndexCallback: (key) => _indexOf(streams, key),
                itemBuilder: (context, index) {
                  final stream = streams[index];
                  return Padding(
                    key: ValueKey(stream.streamID),
                    padding: EdgeInsets.only(left: index == 0 ? 0 : gap),
                    child: SizedBox(
                      width: tileWidth,
                      height: tileHeight,
                      child: _MemberStripTile(
                        stream: stream,
                        onDoubleTap: onDoubleTap,
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MemberStripTile extends StatelessWidget {
  const _MemberStripTile({required this.stream, required this.onDoubleTap});

  final ParticipantStream stream;
  final ValueChanged<ParticipantStream>? onDoubleTap;

  @override
  Widget build(BuildContext context) {
    final selectStage = onDoubleTap;
    final tile = RoomViewParticipantTile(
      key: stream.tileGlobalKey,
      stream: stream,
      participantAvatarSize: ParticipantAvatarSize.participantThumbnail,
      moreButtonClaimsTap: selectStage != null,
    );
    if (selectStage == null) {
      return tile;
    }
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onDoubleTap: () => selectStage(stream),
        child: tile,
      ),
    );
  }
}

int? _indexOf(List<ParticipantStream> streams, Key key) {
  final index = streams.indexWhere(
    (stream) => ValueKey(stream.streamID) == key,
  );
  return index < 0 ? null : index;
}
