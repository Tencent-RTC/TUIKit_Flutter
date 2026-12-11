part of 'room_view_gallery_layout.dart';

class RoomViewGalleryMobileLayout extends StatefulWidget {
  const RoomViewGalleryMobileLayout({
    super.key,
    required this.streams,
    this.onTap,
  });

  final List<ParticipantStream> streams;
  final VoidCallback? onTap;

  @override
  State<RoomViewGalleryMobileLayout> createState() =>
      _GalleryMobileLayoutState();
}

class _GalleryMobileLayoutState extends State<RoomViewGalleryMobileLayout> {
  int _currentPageIndex = 0;
  _PageMove _lastPageMove = _PageMove.none;
  double _horizontalDragDistance = 0;
  bool _dragSpringsBack = false;
  bool _isPageChromeVisible = false;
  Timer? _pageChromeHideTimer;

  int get _totalPages => mobileGalleryPageCount(widget.streams);

  @override
  void didUpdateWidget(RoomViewGalleryMobileLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    final screenStreamID = _screenStreamOf(widget.streams)?.streamID;
    final oldScreenStreamID = _screenStreamOf(oldWidget.streams)?.streamID;
    final startsNewShare =
        screenStreamID != null && screenStreamID != oldScreenStreamID;
    if (startsNewShare || _currentPageIndex > _totalPages - 1) {
      _currentPageIndex = startsNewShare ? 0 : _totalPages - 1;
      _lastPageMove = _PageMove.none;
    }
  }

  @override
  void dispose() {
    _pageChromeHideTimer?.cancel();
    super.dispose();
  }

  void _showPageChrome() {
    _pageChromeHideTimer?.cancel();
    if (_totalPages <= 1) {
      return;
    }
    setState(() => _isPageChromeVisible = true);
    _pageChromeHideTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) {
        setState(() => _isPageChromeVisible = false);
      }
    });
  }

  void _togglePageChrome() {
    if (!_isPageChromeVisible) {
      _showPageChrome();
      return;
    }
    _pageChromeHideTimer?.cancel();
    setState(() => _isPageChromeVisible = false);
  }

  bool _canMove(_PageMove pageMove) {
    final target = _currentPageIndex + pageMove.pageOffset;
    return pageMove != _PageMove.none && target >= 0 && target < _totalPages;
  }

  void _moveToAnotherPage(_PageMove pageMove) {
    if (!_canMove(pageMove)) {
      return;
    }
    setState(() {
      _currentPageIndex += pageMove.pageOffset;
      _lastPageMove = pageMove;
    });
    _showPageChrome();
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
    final reduceMotion = RoomKitTheme.of(context).reduceMotion;
    final totalPages = _totalPages;
    final hasMultiplePages = totalPages > 1;
    final pageStreams = mobileGalleryPageStreams(
      streams: widget.streams,
      pageIndex: _currentPageIndex,
    );
    final screenStream = _screenStreamOf(pageStreams);
    final selfID = LoginStore.shared.loginState.loginUserInfo?.userID;
    final sharerID = screenStream?.participant.userID;
    final sharerCameraStream = screenStream != null && sharerID != selfID
        ? widget.streams
              .where(
                (stream) =>
                    stream.type == VideoStreamType.camera &&
                    stream.participant.userID == sharerID,
              )
              .firstOrNull
        : null;

    final Widget page;
    if (screenStream != null) {
      page = Padding(
        padding: const EdgeInsets.all(8),
        child: SizedBox.expand(
          child: RoomViewParticipantTile(
            key: screenStream.tileGlobalKey,
            stream: screenStream,
            participantAvatarSize: ParticipantAvatarSize.speakerStage,
          ),
        ),
      );
    } else {
      final cameraCount = widget.streams
          .where((stream) => stream.type == VideoStreamType.camera)
          .length;
      page = _MobileGalleryPage(
        streams: pageStreams,
        isPaged: cameraCount > mobileGalleryPageSize,
      );
    }

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              _togglePageChrome();
              widget.onTap?.call();
            },
            onHorizontalDragStart: hasMultiplePages
                ? (_) => _startPageDrag()
                : null,
            onHorizontalDragUpdate: hasMultiplePages
                ? (details) => setState(
                    () => _horizontalDragDistance += details.delta.dx,
                  )
                : null,
            onHorizontalDragEnd: hasMultiplePages
                ? (_) => _finishPageDrag()
                : null,
            onHorizontalDragCancel: hasMultiplePages ? _finishPageDrag : null,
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
                  key: ValueKey(_currentPageIndex),
                  lastPageMove: reduceMotion ? _PageMove.none : _lastPageMove,
                  child: page,
                ),
              ),
            ),
          ),
        ),
        if (sharerCameraStream != null)
          Positioned.fill(
            child: _SharerFloatingWindow(
              key: ValueKey(screenStream!.streamID),
              stream: sharerCameraStream,
            ),
          ),
        if (hasMultiplePages)
          _MobilePageChrome(
            isVisible: _isPageChromeVisible,
            currentPageIndex: _currentPageIndex,
            totalPages: totalPages,
            onPrevious: () => _moveToAnotherPage(_PageMove.previous),
            onNext: () => _moveToAnotherPage(_PageMove.next),
          ),
      ],
    );
  }
}

ParticipantStream? _screenStreamOf(List<ParticipantStream> streams) {
  return streams
      .where((stream) => stream.type == VideoStreamType.screen)
      .firstOrNull;
}

class _MobileGalleryPage extends StatelessWidget {
  const _MobileGalleryPage({required this.streams, required this.isPaged});

  static const _tileGap = 4.0;
  static const _tileAspectRatio = 9 / 16;

  final List<ParticipantStream> streams;
  final bool isPaged;

  @override
  Widget build(BuildContext context) {
    if (streams.isEmpty) {
      return const SizedBox.expand();
    }
    if (!isPaged && streams.length == 1) {
      return Padding(
        padding: const EdgeInsets.all(8),
        child: SizedBox.expand(child: _buildTile(streams.single)),
      );
    }

    final columns = isPaged ? 3 : math.min(3, math.sqrt(streams.length).ceil());
    final rows = isPaged ? 2 : (streams.length / columns).ceil();

    return Padding(
      padding: const EdgeInsets.all(8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final widthLimit =
              (constraints.maxWidth - (columns - 1) * _tileGap) / columns;
          final heightLimit =
              (constraints.maxHeight - (rows - 1) * _tileGap) / rows;
          final tileWidth = math
              .max(0.0, math.min(widthLimit, heightLimit * _tileAspectRatio))
              .floorToDouble();
          final tileHeight = tileWidth / _tileAspectRatio;

          return Center(
            child: SizedBox(
              width: columns * tileWidth + (columns - 1) * _tileGap,
              child: Wrap(
                spacing: _tileGap,
                runSpacing: _tileGap,
                alignment: WrapAlignment.center,
                children: [
                  for (final stream in streams)
                    SizedBox(
                      key: ValueKey(stream.streamID),
                      width: tileWidth,
                      height: tileHeight,
                      child: _buildTile(stream),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTile(ParticipantStream stream) {
    return RoomViewParticipantTile(
      key: stream.tileGlobalKey,
      stream: stream,
      participantAvatarSize: ParticipantAvatarSize.speakerStage,
    );
  }
}

class _MobilePageChrome extends StatelessWidget {
  const _MobilePageChrome({
    required this.isVisible,
    required this.currentPageIndex,
    required this.totalPages,
    required this.onPrevious,
    required this.onNext,
  });

  final bool isVisible;
  final int currentPageIndex;
  final int totalPages;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fade = RoomKitTheme.of(context).reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 160);

    return Positioned.fill(
      child: AnimatedOpacity(
        opacity: isVisible ? 1 : 0,
        duration: fade,
        curve: Curves.ease,
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _PageButton(
                      label: l10n.roomViewPrevPage,
                      quarterTurns: 1,
                      visible: isVisible,
                      onPressed: currentPageIndex > 0 ? onPrevious : null,
                    ),
                    _PageButton(
                      label: l10n.roomViewNextPage,
                      quarterTurns: 3,
                      visible: isVisible,
                      onPressed: currentPageIndex < totalPages - 1
                          ? onNext
                          : null,
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 8,
              child: IgnorePointer(
                child: Center(
                  child: _PageIndicator(
                    text: '${currentPageIndex + 1} / $totalPages',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SharerFloatingWindow extends StatefulWidget {
  const _SharerFloatingWindow({super.key, required this.stream});

  final ParticipantStream stream;

  @override
  State<_SharerFloatingWindow> createState() => _SharerFloatingWindowState();
}

class _SharerFloatingWindowState extends State<_SharerFloatingWindow> {
  static const _width = 84.0;
  static const _height = _width * 16 / 9;
  static const _edgeInset = 16.0;

  Offset? _draggedPosition;
  bool _isSnapping = false;

  @override
  Widget build(BuildContext context) {
    final tokens = RoomKitTheme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxLeft = math.max(
          _edgeInset,
          constraints.maxWidth - _width - _edgeInset,
        );
        final maxTop = math.max(
          _edgeInset,
          constraints.maxHeight - _height - _edgeInset,
        );
        final position = _draggedPosition ?? Offset(maxLeft, _edgeInset);
        final left = position.dx.clamp(_edgeInset, maxLeft);
        final top = position.dy.clamp(_edgeInset, maxTop);
        final isCloserToLeft = left - _edgeInset <= maxLeft - left;

        return Stack(
          children: [
            AnimatedPositioned(
              duration: _isSnapping && !tokens.reduceMotion
                  ? const Duration(milliseconds: 180)
                  : Duration.zero,
              curve: Curves.ease,
              left: left,
              top: top,
              width: _width,
              height: _height,
              child: GestureDetector(
                onPanStart: (_) => setState(() {
                  _isSnapping = false;
                  _draggedPosition = Offset(left, top);
                }),
                onPanUpdate: (details) => setState(() {
                  _draggedPosition = Offset(
                    (left + details.delta.dx).clamp(_edgeInset, maxLeft),
                    (top + details.delta.dy).clamp(_edgeInset, maxTop),
                  );
                }),
                onPanEnd: (_) => setState(() {
                  _isSnapping = true;
                  _draggedPosition = Offset(
                    isCloserToLeft ? _edgeInset : maxLeft,
                    top,
                  );
                }),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(tokens.radii.tile),
                    boxShadow: tokens.elevation.medium,
                  ),
                  child: RoomViewParticipantTile(
                    key: widget.stream.tileGlobalKey,
                    stream: widget.stream,
                    participantAvatarSize:
                        ParticipantAvatarSize.participantThumbnail,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
