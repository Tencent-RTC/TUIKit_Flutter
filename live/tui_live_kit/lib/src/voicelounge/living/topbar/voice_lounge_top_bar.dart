library;

import '../confirm/voice_lounge_confirmation.dart';
import 'dart:async';

import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';

import '../../../player/living/follow_service.dart';
import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';
import '../../settings/theme/voice_lounge_theme.dart';
import '../../../common/ui/voice_lounge_ui.dart';
import '../giftrank/voice_lounge_gift_rank_panel.dart';
import '../status/voice_lounge_status_panel.dart';

class VoiceLoungeTopBar extends StatelessWidget {
  const VoiceLoungeTopBar({
    super.key,
    required this.onLeave,
    this.onAudienceTap,
    this.giftRank,
    this.isHifiEnabled = true,
  });

  final VoidCallback onLeave;
  final VoidCallback? onAudienceTap;
  final VoiceLoungeGiftRankController? giftRank;
  final bool isHifiEnabled;

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    final stores = session.stores;
    final Color accent = VoiceLoungeTheme(session.config.skin).mid;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        child: ListenableBuilder(
          listenable: Listenable.merge(<Listenable?>[
            stores?.audience.liveAudienceState.audienceCount,
            stores?.audience.liveAudienceState.audienceList,
            stores?.like.likeState.totalLikeCount,
            stores?.gift.giftState.userGiftStatisticsList,
            giftRank,
          ]),
          builder: (context, child) {
            final int likes = stores?.like.likeState.totalLikeCount.value ?? 0;
            final int gifts = giftRank?.giftCount ??
                stores?.gift.giftState.userGiftStatisticsList.value
                    .fold<int>(0, (sum, item) => sum + item.totalGiftCount) ??
                0;
            final users = stores?.audience.liveAudienceState.audienceList.value;
            final List<LiveUserInfo> visibleUsers = users?.take(3).toList() ?? const <LiveUserInfo>[];
            return Column(children: <Widget>[
              SizedBox(
                height: 46,
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: <Widget>[
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
                      decoration: BoxDecoration(color: VoiceLoungeTheme.card, borderRadius: BorderRadius.circular(23)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
                        VoiceLoungeAvatar(url: session.hostAvatarURL, name: session.hostName, size: 38),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(session.hostName.isEmpty ? session.hostUserID : session.hostName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textWidthBasis: TextWidthBasis.longestLine,
                                  style:
                                      const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
                              const SizedBox(height: 2),
                              Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
                                _StatTicker(likes: likes, gifts: gifts),
                                if (isHifiEnabled) ...<Widget>[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                    decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(7),
                                        border: Border.all(color: Colors.white30)),
                                    child: Text('HiFi',
                                        style: TextStyle(
                                            color: VoiceLoungeTheme(session.config.skin).light,
                                            fontSize: 8,
                                            fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ]),
                            ],
                          ),
                        ),
                        if (!session.isHost && session.hostUserID.isNotEmpty) ...<Widget>[
                          const SizedBox(width: 6),
                          _FollowButton(key: ValueKey<String>(session.hostUserID), userID: session.hostUserID),
                        ],
                      ]),
                    ),
                  ),
                  Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
                    const SizedBox(width: 8),
                    GestureDetector(
                      key: const ValueKey<String>('voice_lounge_audience_list'),
                      behavior: HitTestBehavior.opaque,
                      onTap: onAudienceTap,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (visibleUsers.isNotEmpty)
                            SizedBox(
                              width: 26 + (visibleUsers.length - 1) * 17.0,
                              height: 26,
                              child: Stack(children: <Widget>[
                                for (int index = visibleUsers.length - 1; index >= 0; index--)
                                  Positioned(
                                    left: index * 17.0,
                                    child: Container(
                                      width: 26,
                                      height: 26,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(color: const Color(0x33FFFFFF), width: 1),
                                      ),
                                      child: ClipOval(
                                        child: VoiceLoungeAvatar(
                                          url: visibleUsers[index].avatarURL,
                                          name: visibleUsers[index].userName,
                                          size: 26,
                                        ),
                                      ),
                                    ),
                                  ),
                              ]),
                            ),
                          if (visibleUsers.isNotEmpty) const SizedBox(width: 4),
                          Container(
                            constraints: const BoxConstraints(minWidth: 26, maxWidth: 44),
                            height: 26,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            decoration:
                                BoxDecoration(color: VoiceLoungeTheme.card, borderRadius: BorderRadius.circular(13)),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text('${stores?.audience.liveAudienceState.audienceCount.value ?? 0}',
                                  style: const TextStyle(color: Colors.white, fontSize: 10)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      key: const ValueKey<String>('voice_lounge_end'),
                      onTap: onLeave,
                      child: Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: VoiceLoungeTheme.card),
                          child: Center(
                              child: Image.asset('assets/livekit_voiceprepare_close.png',
                                  package: 'tencent_live_uikit', width: 16, height: 16))),
                    ),
                  ]),
                ]),
              ),
              const SizedBox(height: 10),
              Row(children: <Widget>[
                _TopPill(
                    label: vl('tuilivekit.voicelounge.rank.title'),
                    color: accent,
                    onTap: () {
                      final VoiceLoungeGiftRankController? controller = giftRank;
                      if (controller == null) return;
                      unawaited(showVoiceLoungeSheet<void>(
                          context: context, builder: (context) => VoiceLoungeGiftRankPanel(controller: controller)));
                    }),
                const Spacer(),
                if (session.isHost)
                  _TopPill(
                      label: vl('tuilivekit.voicelounge.living.plaza'),
                      color: accent,
                      arrow: true,
                      onTap: () => unawaited(showVoiceLoungeSheet<void>(
                          context: context, builder: (context) => const VoiceLoungeStatusPanel()))),
              ]),
            ]);
          },
        ),
      ),
    );
  }
}

class _StatTicker extends StatefulWidget {
  const _StatTicker({required this.likes, required this.gifts});

  final int likes;
  final int gifts;

  @override
  State<_StatTicker> createState() => _StatTickerState();
}

class _StatTickerState extends State<_StatTicker> with SingleTickerProviderStateMixin {
  static const TextStyle _style = TextStyle(color: Colors.white70, fontSize: 9);

  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
  Timer? _timer;
  int _index = 0;
  bool _rolling = false;

  List<String> get _items => <String>[
        vlFormat('tuilivekit.voicelounge.living.stat_like', <String>['${widget.likes}']),
        vlFormat('tuilivekit.voicelounge.living.stat_gift', <String>['${widget.gifts}']),
      ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _advance());
  }

  void _advance() {
    if (!mounted || _rolling) return;
    setState(() => _rolling = true);
    _controller.forward(from: 0).whenComplete(() {
      if (!mounted) return;
      setState(() {
        _index = (_index + 1) % 2;
        _rolling = false;
      });
      _controller.value = 0;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Size _contentSize(BuildContext context, List<String> items, TextStyle style) {
    double width = 0;
    double height = 0;
    for (final String text in items) {
      final TextPainter painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1)
        ..layout();
      if (painter.width > width) width = painter.width;
      if (painter.height > height) height = painter.height;
      painter.dispose();
    }
    return Size(width.ceilToDouble(), height);
  }

  Widget _label(String text, TextStyle style) => Align(
      alignment: Alignment.centerLeft,
      child: Text(text,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          textWidthBasis: TextWidthBasis.longestLine,
          style: style));

  @override
  Widget build(BuildContext context) {
    final List<String> items = _items;
    final TextStyle style = DefaultTextStyle.of(context).style.merge(_style);
    final Size contentSize = _contentSize(context, items, style);
    return SizedBox(
      width: contentSize.width,
      height: contentSize.height,
      child: ClipRect(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final double value = _rolling ? _controller.value : 0;
            return Stack(children: <Widget>[
              Positioned.fill(
                  child: Opacity(
                      opacity: 1 - value,
                      child: Transform.translate(
                          offset: Offset(0, -contentSize.height * value), child: _label(items[_index], style)))),
              if (_rolling)
                Positioned.fill(
                    child: Transform.translate(
                        offset: Offset(0, contentSize.height * (1 - value)),
                        child: _label(items[(_index + 1) % 2], style))),
            ]);
          },
        ),
      ),
    );
  }
}

class _FollowButton extends StatefulWidget {
  const _FollowButton({super.key, required this.userID});

  final String userID;

  @override
  State<_FollowButton> createState() => _FollowButtonState();
}

class _FollowButtonState extends State<_FollowButton> {
  final PlayerFollowService _service = PlayerFollowService.shared;
  final Stopwatch _tapClock = Stopwatch()..start();
  VoiceLoungeSession? _session;
  int _generation = 0;
  int _lastTapMilliseconds = -1000;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final VoiceLoungeSession session = VoiceLoungeScope.of(context);
    if (identical(_session, session)) return;
    _session = session;
    _scheduleRefresh();
  }

  @override
  void didUpdateWidget(_FollowButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userID != widget.userID) _scheduleRefresh();
  }

  bool _isCurrent(VoiceLoungeSession session, int generation, String userID) =>
      mounted &&
      generation == _generation &&
      identical(_session, session) &&
      widget.userID == userID &&
      session.hostUserID == userID &&
      !session.isEnding;

  void _scheduleRefresh() {
    final int generation = ++_generation;
    final String userID = widget.userID;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final VoiceLoungeSession? session = _session;
      if (session != null && _isCurrent(session, generation, userID)) {
        unawaited(_refresh(session, generation, userID));
      }
    });
  }

  Future<void> _refresh(VoiceLoungeSession session, int generation, String userID) async {
    final String? error = await _service.refresh(userID);
    if (error != null && _isCurrent(session, generation, userID)) {
      session.showToast(vl('tuilivekit.voicelounge.error.generic'));
    }
  }

  Future<void> _toggle() async {
    final VoiceLoungeSession? session = _session;
    final String userID = widget.userID;
    final int generation = _generation;
    final int now = _tapClock.elapsedMilliseconds;
    if (session == null ||
        session.isHost ||
        !_isCurrent(session, generation, userID) ||
        _service.isLoading(userID) ||
        now - _lastTapMilliseconds < 1000) {
      return;
    }
    _lastTapMilliseconds = now;
    final String? error = await _service.toggle(userID);
    if (error != null && _isCurrent(session, generation, userID)) {
      session.showToast(vl('tuilivekit.voicelounge.error.generic'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _service,
      builder: (context, child) {
        final bool following = _service.isFollowing(widget.userID);
        final bool loading = _service.isLoading(widget.userID);
        return GestureDetector(
          key: ValueKey<String>('voice_lounge_follow_${widget.userID}'),
          onTap: loading ? null : () => unawaited(_toggle()),
          child: Container(
            constraints: const BoxConstraints(minWidth: 52),
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: following ? VoiceLoungeTheme.overlayMarked : VoiceLoungeTheme.rose,
                borderRadius: BorderRadius.circular(14)),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                vl(following ? 'tuilivekit.voicelounge.living.followed' : 'tuilivekit.voicelounge.living.follow'),
                style: TextStyle(
                    color: following ? const Color(0xB3FFFFFF) : Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _generation++;
    _tapClock.stop();
    super.dispose();
  }
}

class _TopPill extends StatelessWidget {
  const _TopPill({required this.label, required this.color, required this.onTap, this.arrow = false});

  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool arrow;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 26,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(color: color.withAlpha(66), borderRadius: BorderRadius.circular(13)),
          child: Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
            Text(label, style: TextStyle(color: Color.lerp(color, Colors.white, 0.35), fontSize: 10)),
            if (arrow)
              Padding(
                padding: const EdgeInsets.only(left: 2),
                child: Image.asset('assets/livekit_living_status_chevron.png',
                    package: 'tencent_live_uikit', width: 5, height: 9, color: const Color(0xB3FFFFFF)),
              ),
          ]),
        ),
      );
}
