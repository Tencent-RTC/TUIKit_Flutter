import 'dart:async';
import 'dart:math' as math;

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/widgets.dart';

import 'package:tencent_conference_uikit/src/base/base.dart';
import 'package:tencent_conference_uikit/src/i18n/app_localizations.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_view/participant_view_overlay/participant_view_overlay.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_view/room_view/room_view_stream.dart';
import 'package:tencent_conference_uikit/src/in_room/features/room_view/room_view/room_view_tile.dart';

part 'room_view_gallery_mobile.dart';

enum _PageMove {
  none,

  previous,

  next;

  int get pageOffset => switch (this) {
    none => 0,
    previous => -1,
    next => 1,
  };
}

class RoomViewGalleryLayout extends StatefulWidget {
  const RoomViewGalleryLayout({
    super.key,
    required this.streams,
    required this.initialPage,
    required this.onPageChanged,
  });

  final List<ParticipantStream> streams;
  final int initialPage;
  final ValueChanged<int> onPageChanged;

  @override
  State<RoomViewGalleryLayout> createState() => _GalleryLayoutState();
}

class _GalleryLayoutState extends State<RoomViewGalleryLayout> {
  static const _streamsPerPage = 9;

  late int _currentPageIndex = widget.initialPage;
  _PageMove _lastPageMove = _PageMove.none;
  bool _isHovered = false;
  double _horizontalDragDistance = 0;

  bool _dragSpringsBack = false;

  int get _totalPages =>
      math.max(1, (widget.streams.length / _streamsPerPage).ceil());

  @override
  void initState() {
    super.initState();
    _currentPageIndex = _currentPageIndex.clamp(0, _totalPages - 1);
  }

  @override
  void didUpdateWidget(RoomViewGalleryLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    final lastPageIndex = _totalPages - 1;
    if (_currentPageIndex > lastPageIndex) {
      _currentPageIndex = lastPageIndex;
      _lastPageMove = _PageMove.none;
      widget.onPageChanged(_currentPageIndex);
    }
  }

  bool _canMove(_PageMove pageMove) {
    final target = _currentPageIndex + pageMove.pageOffset;
    return pageMove != _PageMove.none && target >= 0 && target < _totalPages;
  }

  void _moveToAnotherPage(_PageMove pageMove) {
    if (!_canMove(pageMove)) {
      return;
    }
    final targetPageIndex = _currentPageIndex + pageMove.pageOffset;
    setState(() {
      _currentPageIndex = targetPageIndex;
      _lastPageMove = pageMove;
    });
    widget.onPageChanged(targetPageIndex);
  }

  void _setHovered(bool hovered) {
    if (_isHovered != hovered) {
      setState(() => _isHovered = hovered);
    }
  }

  void _startPageDrag() {
    setState(() {
      _dragSpringsBack = false;
      _horizontalDragDistance = 0;
    });
  }

  void _finishPageDrag() {
    final pageMove = _horizontalDragDistance < -48
        ? _PageMove.next
        : _horizontalDragDistance > 48
        ? _PageMove.previous
        : _PageMove.none;
    final turnsPage = _canMove(pageMove);
    setState(() {
      _dragSpringsBack = !turnsPage;
      _horizontalDragDistance = 0;
    });
    if (turnsPage) {
      _moveToAnotherPage(pageMove);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final reduceMotion = RoomKitTheme.of(context).reduceMotion;
    final totalPages = _totalPages;
    final currentPageIndex = math.min(_currentPageIndex, totalPages - 1);
    final hasMultiplePages = totalPages > 1;
    final currentPageStreams = widget.streams
        .skip(currentPageIndex * _streamsPerPage)
        .take(_streamsPerPage)
        .toList(growable: false);

    return MouseRegion(
      onEnter: (_) => _setHovered(true),
      onExit: (_) => _setHovered(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: hasMultiplePages
            ? (_) => _startPageDrag()
            : null,
        onHorizontalDragUpdate: hasMultiplePages
            ? (details) =>
                  setState(() => _horizontalDragDistance += details.delta.dx)
            : null,
        onHorizontalDragEnd: hasMultiplePages ? (_) => _finishPageDrag() : null,
        onHorizontalDragCancel: hasMultiplePages ? _finishPageDrag : null,
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(
                  child: ClipRect(
                    child: AnimatedContainer(
                      duration: _dragSpringsBack && !reduceMotion
                          ? const Duration(milliseconds: 180)
                          : Duration.zero,
                      curve: Curves.ease,
                      transform: Matrix4.translationValues(
                        _horizontalDragDistance * 0.42,
                        0,
                        0,
                      ),
                      child: _PageTurningAnimation(
                        key: ValueKey(currentPageIndex),
                        lastPageMove: reduceMotion
                            ? _PageMove.none
                            : _lastPageMove,
                        child: _GalleryGrid(
                          streams: currentPageStreams,
                          hasMultiplePages: hasMultiplePages,
                        ),
                      ),
                    ),
                  ),
                ),
                if (hasMultiplePages)
                  Opacity(
                    opacity: _isHovered ? 1 : 0,
                    child: _PageIndicator(
                      text: '${currentPageIndex + 1} / $totalPages',
                    ),
                  ),
              ],
            ),
            if (hasMultiplePages)
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _PageButton(
                        label: l10n.roomViewPrevPage,
                        quarterTurns: 1,
                        visible: _isHovered,
                        onPressed: currentPageIndex > 0
                            ? () => _moveToAnotherPage(_PageMove.previous)
                            : null,
                      ),
                      _PageButton(
                        label: l10n.roomViewNextPage,
                        quarterTurns: 3,
                        visible: _isHovered,
                        onPressed: currentPageIndex < totalPages - 1
                            ? () => _moveToAnotherPage(_PageMove.next)
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GalleryGrid extends StatelessWidget {
  const _GalleryGrid({required this.streams, required this.hasMultiplePages});

  final List<ParticipantStream> streams;
  final bool hasMultiplePages;

  @override
  Widget build(BuildContext context) {
    if (streams.isEmpty) {
      return const SizedBox.expand();
    }
    if (!hasMultiplePages && streams.length == 1) {
      return Padding(
        padding: const EdgeInsets.all(5),
        child: SizedBox.expand(
          child: RoomViewParticipantTile(
            key: streams.single.tileGlobalKey,
            stream: streams.single,
            participantAvatarSize: ParticipantAvatarSize.gallery,
          ),
        ),
      );
    }

    final tileGap = RoomKitTheme.of(context).tileGap;
    final streamCount = math.min(
      streams.length,
      _GalleryLayoutState._streamsPerPage,
    );
    final columns = hasMultiplePages
        ? 3
        : math.min(3, math.sqrt(streamCount).ceil());
    final rows = hasMultiplePages
        ? 3
        : math.min(3, (streamCount / columns).ceil());

    return Padding(
      padding: const EdgeInsets.all(5),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final widthLimit =
              (constraints.maxWidth - (columns - 1) * tileGap) / columns;
          final heightLimit =
              (constraints.maxHeight - (rows - 1) * tileGap) / rows;
          final tileWidth = math
              .max(0.0, math.min(widthLimit, heightLimit * (16 / 9)))
              .floorToDouble();
          final tileHeight = tileWidth / (16 / 9);

          return Align(
            alignment: Alignment.center,
            child: SizedBox(
              width: columns * tileWidth + (columns - 1) * tileGap,
              height: rows * tileHeight + (rows - 1) * tileGap,
              child: Wrap(
                spacing: tileGap,
                runSpacing: tileGap,
                alignment: hasMultiplePages
                    ? WrapAlignment.start
                    : WrapAlignment.center,
                children: [
                  for (final stream in streams)
                    SizedBox(
                      key: ValueKey(stream.streamID),
                      width: tileWidth,
                      height: tileHeight,
                      child: RoomViewParticipantTile(
                        key: stream.tileGlobalKey,
                        stream: stream,
                        participantAvatarSize: ParticipantAvatarSize.gallery,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PageTurningAnimation extends StatelessWidget {
  const _PageTurningAnimation({
    super.key,
    required this.lastPageMove,
    required this.child,
  });

  final _PageMove lastPageMove;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => TweenAnimationBuilder<double>(
        tween: Tween(begin: lastPageMove == _PageMove.none ? 0 : 1, end: 0),
        duration: const Duration(milliseconds: 220),
        curve: Curves.ease,
        builder: (context, animationValue, child) => Transform.translate(
          offset: Offset(
            lastPageMove.pageOffset *
                0.16 *
                constraints.maxWidth *
                animationValue,
            0,
          ),
          child: Opacity(opacity: 1 - 0.3 * animationValue, child: child),
        ),
        child: child,
      ),
    );
  }
}

class _PageButton extends StatelessWidget {
  const _PageButton({
    required this.label,
    required this.quarterTurns,
    required this.visible,
    required this.onPressed,
  });

  final String label;
  final int quarterTurns;
  final bool visible;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final interactive = visible && enabled;
    final motion = RoomKitTheme.of(context).reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 160);

    return AnimatedOpacity(
      duration: motion,
      curve: Curves.ease,
      opacity: !enabled ? 0.22 : (visible ? 1 : 0),
      child: AnimatedScale(
        duration: motion,
        curve: Curves.ease,
        scale: visible ? 1 : 0.92,
        child: IgnorePointer(
          ignoring: !interactive,
          child: Semantics(
            button: true,
            enabled: enabled,
            label: label,
            excludeSemantics: true,
            onTap: onPressed,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: onPressed,
                child: Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: Color.fromRGBO(0, 0, 0, 0.42),
                    shape: BoxShape.circle,
                  ),
                  child: RotatedBox(
                    quarterTurns: quarterTurns,
                    child: const RoomKitIcon(
                      name: RoomKitIconName.collapse,
                      size: 14,
                      color: Color(0xFFFFFFFF),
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

class _PageIndicator extends StatelessWidget {
  const _PageIndicator({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);

    return Container(
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: const Color.fromRGBO(0, 0, 0, 0.42),
        borderRadius: BorderRadius.circular(tokens.radii.small),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          text,
          style: TextStyle(
            fontSize: tokens.fontSizes.small,
            fontWeight: FontWeight.w500,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: const Color(0xFFFFFFFF),
          ),
        ),
      ),
    );
  }
}
