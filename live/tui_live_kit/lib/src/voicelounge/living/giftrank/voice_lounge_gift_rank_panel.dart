library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../common/live_kit_resources.dart';
import '../../../common/ui/voice_lounge_ui.dart';
import 'voice_lounge_gift_rank_store.dart';

export 'voice_lounge_gift_rank_store.dart' show VoiceLoungeGiftRankController, VoiceLoungeGiftRankEntry;

class VoiceLoungeGiftRankPanel extends StatefulWidget {
  const VoiceLoungeGiftRankPanel({super.key, required this.controller});

  final VoiceLoungeGiftRankController controller;

  @override
  State<VoiceLoungeGiftRankPanel> createState() => _VoiceLoungeGiftRankPanelState();
}

class _VoiceLoungeGiftRankPanelState extends State<VoiceLoungeGiftRankPanel> {
  static const int _podiumCount = 3;
  static const double _designHeight = 460;
  static const double _headerHeight = 60;
  static const double _podiumHeight = 176;
  static const double _rowHeight = 68;
  static const double _selfBarExtra = 12;

  final ScrollController _scroll = ScrollController();
  bool _selfBarVisible = false;
  int _selfListIndex = -1;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_updateSelfBar);
    widget.controller.refresh();
  }

  @override
  void dispose() {
    _scroll.removeListener(_updateSelfBar);
    _scroll.dispose();
    super.dispose();
  }

  double get _scale {
    final Size size = MediaQuery.sizeOf(context);
    final double shortest = math.min(size.width, size.height);
    return (shortest / 430).clamp(0.8, 1.0);
  }

  void _updateSelfBar() {
    if (!mounted) return;
    bool visible = false;
    if (_selfListIndex >= 0 && _scroll.hasClients) {
      final double position = _scroll.position.pixels;
      final double viewport = _scroll.position.viewportDimension;
      final double rowHeight = _rowHeight * _scale;
      final double top = _selfListIndex * rowHeight;
      final double bottom = top + rowHeight;
      visible = top < position || bottom > position + viewport;
    }
    if (visible != _selfBarVisible) setState(() => _selfBarVisible = visible);
  }

  @override
  Widget build(BuildContext context) {
    final double scale = _scale;
    final double selfBarHeight = (_rowHeight + _selfBarExtra) * scale;
    return SizedBox(
      key: const ValueKey<String>('voice_lounge_gift_rank_panel'),
      height: math.min(_designHeight, MediaQuery.sizeOf(context).height),
      child: SafeArea(
        top: false,
        child: Column(children: <Widget>[
          SizedBox(
            height: _headerHeight,
            child: VoiceLoungeSheetHeader(
              title: vl('tuilivekit.voicelounge.rank.title'),
              showClose: false,
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: widget.controller,
              builder: (context, child) {
                final List<VoiceLoungeGiftRankEntry> ranking = widget.controller.ranking;
                final int selfPosition = ranking.indexWhere(
                    (VoiceLoungeGiftRankEntry entry) => entry.userID == widget.controller.session.selfUserID);
                _selfListIndex = selfPosition >= _podiumCount ? selfPosition - _podiumCount : -1;
                if (ranking.isEmpty) {
                  return Padding(
                    padding: EdgeInsets.only(top: 60 * scale),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Text(
                        vl('tuilivekit.voicelounge.rank.empty'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0x99FFFFFF), fontSize: 14),
                      ),
                    ),
                  );
                }
                return Stack(children: <Widget>[
                  Column(children: <Widget>[
                    SizedBox(
                      height: _podiumHeight * scale,
                      child: _GiftRankPodium(entries: ranking, scale: scale),
                    ),
                    Expanded(
                      child: ListView.builder(
                        controller: _scroll,
                        padding: EdgeInsets.only(bottom: _selfListIndex >= 0 ? selfBarHeight : 24 * scale),
                        itemCount: math.max(ranking.length - _podiumCount, 0),
                        itemBuilder: (context, index) => _GiftRankRow(
                          rank: index + _podiumCount + 1,
                          entry: ranking[index + _podiumCount],
                          scale: scale,
                        ),
                      ),
                    ),
                  ]),
                  if (_selfBarVisible && _selfListIndex >= 0)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: selfBarHeight,
                      child: ColoredBox(
                        color: const Color(0x0FFFFFFF),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: _GiftRankRow(
                            rank: selfPosition + 1,
                            entry: ranking[selfPosition],
                            scale: scale,
                          ),
                        ),
                      ),
                    ),
                ]);
              },
            ),
          ),
        ]),
      ),
    );
  }
}

class _GiftRankPodium extends StatelessWidget {
  const _GiftRankPodium({required this.entries, required this.scale});

  final List<VoiceLoungeGiftRankEntry> entries;
  final double scale;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final double center = constraints.maxWidth / 2;
          final double sideWidth = 100 * scale;
          final double shift = 104 * scale;
          return Stack(clipBehavior: Clip.none, children: <Widget>[
            Positioned(
              top: 52 * scale,
              left: center - sideWidth / 2 - shift,
              width: sideWidth,
              child: _PodiumSlot(entry: entries.length > 1 ? entries[1] : null, rank: 2, scale: scale),
            ),
            Positioned(
              top: 28 * scale,
              left: center - 55 * scale,
              width: 110 * scale,
              child: _PodiumSlot(entry: entries.isNotEmpty ? entries[0] : null, rank: 1, scale: scale),
            ),
            Positioned(
              top: 52 * scale,
              left: center - sideWidth / 2 + shift,
              width: sideWidth,
              child: _PodiumSlot(entry: entries.length > 2 ? entries[2] : null, rank: 3, scale: scale),
            ),
          ]);
        },
      );
}

class _PodiumSlot extends StatelessWidget {
  const _PodiumSlot({required this.entry, required this.rank, required this.scale});

  final VoiceLoungeGiftRankEntry? entry;
  final int rank;
  final double scale;

  static const List<Color> _rankColors = <Color>[
    Color(0xFFFFD14D),
    Color(0xFFC7D1E6),
    Color(0xFFD69966),
  ];

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeGiftRankEntry? current = entry;
    if (current == null) return const SizedBox.shrink();
    final Color color = _rankColors[rank - 1];
    final double avatarSize = (rank == 1 ? 72 : 60) * scale;
    final double stroke = 2.5 * scale;
    final double ringSize = avatarSize + 2 * stroke - 1;
    final double badgeSize = (rank == 1 ? 28 : 24) * scale;
    final double badgeGap = 2 * scale;
    final String name = current.name.isEmpty ? current.userID : current.name;
    return Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
      SizedBox(
        width: ringSize,
        height: ringSize,
        child: Stack(clipBehavior: Clip.none, children: <Widget>[
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: color, width: stroke)),
            ),
          ),
          Positioned(
            left: stroke,
            top: stroke,
            child: VoiceLoungeAvatar(url: current.avatarURL, name: name, size: avatarSize),
          ),
          Positioned(
            right: -(4 * scale + badgeGap),
            bottom: 6 * scale - badgeGap,
            child: Container(
              width: badgeSize + 2 * badgeGap,
              height: badgeSize + 2 * badgeGap,
              padding: EdgeInsets.all(badgeGap),
              decoration: const BoxDecoration(color: Color(0xFF181620), shape: BoxShape.circle),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Text('$rank',
                    style: TextStyle(
                        color: Colors.white, fontSize: rank == 1 ? 14 : 12, height: 1, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
          if (rank == 1)
            Positioned(
              top: -14 * scale,
              left: (ringSize - 34 * scale) / 2,
              child: Image.asset('assets/livekit_voicelounge_crown.png',
                  package: 'tencent_live_uikit', width: 34 * scale, height: 16 * scale, color: color),
            ),
        ]),
      ),
      SizedBox(height: 8 * scale),
      SizedBox(
        width: avatarSize,
        child: Text(name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
      ),
      SizedBox(height: 2 * scale),
      Text('${current.coins}', style: const TextStyle(color: Color(0x8CFFFFFF), fontSize: 12)),
    ]);
  }
}

class _GiftRankRow extends StatelessWidget {
  const _GiftRankRow({required this.rank, required this.entry, required this.scale});

  final int rank;
  final VoiceLoungeGiftRankEntry entry;
  final double scale;

  @override
  Widget build(BuildContext context) => SizedBox(
        key: ValueKey<String>('voice_lounge_gift_rank_row_${entry.userID}'),
        height: _VoiceLoungeGiftRankPanelState._rowHeight * scale,
        child: Stack(children: <Widget>[
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20 * scale),
            child: Row(children: <Widget>[
              SizedBox(
                width: 24 * scale,
                child: Text(
                  '$rank',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0x80FFFFFF), fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ),
              SizedBox(width: 10 * scale),
              VoiceLoungeAvatar(
                  url: entry.avatarURL, name: entry.name.isEmpty ? entry.userID : entry.name, size: 44 * scale),
              SizedBox(width: 12 * scale),
              Expanded(
                child: Text(
                  entry.name.isEmpty ? entry.userID : entry.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ),
              SizedBox(width: 10 * scale),
              Text('${entry.coins}',
                  style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 14, fontWeight: FontWeight.w500)),
            ]),
          ),
          Positioned(
            left: 20 * scale,
            right: 20 * scale,
            bottom: 0,
            child: const SizedBox(height: 1, child: ColoredBox(color: Color(0x14FFFFFF))),
          ),
        ]),
      );
}
