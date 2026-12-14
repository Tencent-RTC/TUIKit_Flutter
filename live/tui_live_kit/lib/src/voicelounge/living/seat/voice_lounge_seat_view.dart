library;

import 'dart:math' as math;
import 'package:atomic_x_core/atomicxcore.dart';
import 'package:flutter/material.dart';
import '../../../common/live_kit_resources.dart';
import '../../voice_lounge_session.dart';
import '../../settings/theme/voice_lounge_theme.dart';

class VoiceLoungeSeatView extends StatelessWidget {
  const VoiceLoungeSeatView(
      {super.key,
      required this.seat,
      required this.isSpeaking,
      required this.isMine,
      required this.onTap,
      this.avatarSize = 52,
      this.isHost = false,
      this.isCohost = false,
      this.emptyLabel,
      this.isAdmin = false,
      this.isMuted,
      this.accentColor,
      this.isDuo = false});

  final SeatInfo seat;
  final bool isSpeaking;
  final bool isMine;
  final VoidCallback? onTap;
  final double avatarSize;
  final bool isHost;
  final bool isCohost;
  final String? emptyLabel;
  final bool isAdmin;
  final bool? isMuted;
  final Color? accentColor;
  final bool isDuo;

  @override
  Widget build(BuildContext context) {
    final bool occupied = seat.userInfo.userID.isNotEmpty;
    final bool micOn =
        !(isMuted ?? (seat.userInfo.microphoneStatus != DeviceStatus.on || !seat.userInfo.allowOpenMicrophone));
    final bool compact = avatarSize == 40;
    final String name = occupied ? seat.userInfo.userName : '';
    final String userID = seat.userInfo.userID;
    final String label = occupied
        ? (name.isEmpty ? userID : name)
        : seat.isLocked
            ? ''
            : isHost
                ? vl('tuilivekit.voicelounge.prepare.seat_host')
                : isCohost
                    ? vl('tuilivekit.voicelounge.layout.cohost')
                    : emptyLabel ?? '';
    final Color accent = accentColor ?? VoiceLoungeTheme(VoiceLoungeScope.of(context).config.skin).mid;
    return GestureDetector(
      onTap: onTap,
      child: Column(children: <Widget>[
        const SizedBox(height: 4),
        VoiceLoungeSeatHalo(
          size: avatarSize,
          active: occupied && isSpeaking && micOn,
          particles: isDuo,
          child: Stack(clipBehavior: Clip.none, children: <Widget>[
            if (occupied)
              _SeatAvatar(url: seat.userInfo.avatarURL, name: name.isEmpty ? userID : name, size: avatarSize)
            else
              Container(
                  width: avatarSize,
                  height: avatarSize,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isHost || isCohost || isDuo
                          ? VoiceLoungeTheme.emptySeatFocusBackground
                          : VoiceLoungeTheme.emptySeatBackground,
                      border: Border.all(color: VoiceLoungeTheme.emptySeatBorder)),
                  child: seat.isLocked
                      ? Image.asset('assets/livekit_voicelounge_empty_seat_lock.png',
                          package: 'tencent_live_uikit',
                          width: avatarSize,
                          height: avatarSize,
                          color: VoiceLoungeTheme.emptySeatIcon)
                      : Center(
                          child: Image.asset('assets/voice_livekit_coguest_seat_mic.png',
                              package: 'tencent_live_uikit',
                              width: avatarSize * 0.5,
                              height: avatarSize * 0.5,
                              color: VoiceLoungeTheme.emptySeatIcon))),
            if (isAdmin && occupied)
              Positioned(
                  left: (avatarSize - 30) / 2,
                  bottom: -7,
                  child: Container(
                      constraints: const BoxConstraints(minWidth: 30),
                      height: 16,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(7)),
                      child: Text(vl('tuilivekit.voicelounge.seat.badge_admin'),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 10, height: 1, fontWeight: FontWeight.bold)))),
          ]),
        ),
        SizedBox(height: compact ? 4 : 8),
        SizedBox(
          height: 20,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: <Widget>[
            if (occupied && !micOn) ...<Widget>[
              Image.asset('assets/voice_livekit_coguest_seat_muted.png',
                  package: 'tencent_live_uikit',
                  width: compact ? 8 : 11,
                  height: compact ? 8 : 11,
                  color: Colors.white70),
              const SizedBox(width: 3),
            ],
            Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: occupied ? const Color(0xD9FFFFFF) : const Color(0xB3FFFFFF), fontSize: 13, height: 1))),
          ]),
        ),
        const SizedBox(height: 4),
      ]),
    );
  }
}

class _SeatAvatar extends StatelessWidget {
  const _SeatAvatar({required this.url, required this.name, required this.size});

  final String url;
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Widget fallback = ColoredBox(
      color: VoiceLoungeTheme.avatarPlaceholders[name.hashCode.abs() % VoiceLoungeTheme.avatarPlaceholders.length],
      child: Center(
          child: Text(name.isEmpty ? '' : String.fromCharCode(name.runes.first).toUpperCase(),
              style: TextStyle(color: Colors.white, fontSize: size * 0.4))),
    );
    return SizedBox(
        width: size,
        height: size,
        child: ClipOval(
            child: url.isEmpty
                ? fallback
                : Image.network(url, fit: BoxFit.cover, errorBuilder: (context, error, stackTrace) => fallback)));
  }
}

class VoiceLoungeSeatHalo extends StatefulWidget {
  const VoiceLoungeSeatHalo({
    super.key,
    required this.size,
    required this.active,
    required this.child,
    this.particles = false,
  });

  final double size;
  final bool active;
  final Widget child;
  final bool particles;

  @override
  State<VoiceLoungeSeatHalo> createState() => _VoiceLoungeSeatHaloState();
}

class _VoiceLoungeSeatHaloState extends State<VoiceLoungeSeatHalo>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  bool _appActive = true;

  @override
  void initState() {
    super.initState();
    final AppLifecycleState? state = WidgetsBinding.instance.lifecycleState;
    _appActive =
        state != AppLifecycleState.paused && state != AppLifecycleState.hidden && state != AppLifecycleState.detached;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bool active = state == AppLifecycleState.resumed || state == AppLifecycleState.inactive;
    if (!mounted || _appActive == active) return;
    setState(() => _appActive = active);
    _updateAnimation();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateAnimation();
  }

  @override
  void didUpdateWidget(VoiceLoungeSeatHalo oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updateAnimation();
  }

  void _updateAnimation() {
    if (widget.active && _appActive && TickerMode.of(context) && !MediaQuery.disableAnimationsOf(context)) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(clipBehavior: Clip.none, children: <Widget>[
        if (widget.active)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) => CustomPaint(
                    painter: widget.particles
                        ? _VoiceLoungeParticlePainter(_controller.value)
                        : _VoiceLoungeWavePainter(_controller.value)),
              ),
            ),
          ),
        widget.child,
      ]),
    );
  }
}

class _VoiceLoungeWavePainter extends CustomPainter {
  const _VoiceLoungeWavePainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final double radius = size.width / 2 + 2;
    final Offset center = Offset(size.width / 2, size.height / 2);
    for (int index = 0; index < 2; index++) {
      final double phase = const Cubic(0.16, 0.5, 0.4, 1).transform((progress + index / 2) % 1);
      const List<double> times = <double>[0, 0.14, 0.7, 1];
      const List<double> opacities = <double>[0, 0.62, 0.22, 0];
      double opacity = 0;
      for (int point = 1; point < times.length; point++) {
        if (phase <= times[point]) {
          final double fraction = (phase - times[point - 1]) / (times[point] - times[point - 1]);
          opacity = opacities[point - 1] + (opacities[point] - opacities[point - 1]) * fraction;
          break;
        }
      }
      final Paint paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withAlpha((opacity * 0.8 * 255).round());
      canvas.drawCircle(center, radius * (1 + phase * 0.38), paint);
    }
  }

  @override
  bool shouldRepaint(_VoiceLoungeWavePainter oldDelegate) => oldDelegate.progress != progress;
}

class _VoiceLoungeParticlePainter extends CustomPainter {
  const _VoiceLoungeParticlePainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final math.Random random = math.Random(28);
    final Offset center = size.center(Offset.zero);
    final double avatarRadius = size.width / 2;
    canvas.drawCircle(
        center,
        avatarRadius + 1,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0xBAFF86D3));
    for (int index = 0; index < 40; index++) {
      final double age = ((progress + index / 40) % 1) * 1.4;
      final double life = 1.1 + random.nextDouble() * 0.5;
      final double speed = 14 + random.nextDouble() * 8;
      final double spread = age * speed;
      final double radius = avatarRadius + 3 + random.nextDouble() * 3 + spread;
      final double angle = random.nextDouble() * math.pi * 2 + (-0.175 + random.nextDouble() * 0.35) * age;
      final double dotSize = 2.4 + random.nextDouble() * 1.4;
      final double mix = random.nextDouble();
      final double alpha = 0.85 + random.nextDouble() * 0.15;
      if (age >= life || spread >= 26) continue;
      final double k = math.max(age / life, spread / 26);
      final double fade = k < 0.18 ? k / 0.18 : 1 - (k - 0.18) / 0.82;
      final Color color = Color.lerp(const Color(0xFFFF86D3), const Color(0xFFA98BFF), mix)!;
      canvas.drawCircle(center + Offset(math.cos(angle) * radius, math.sin(angle) * radius), dotSize / 2,
          Paint()..color = color.withAlpha((alpha * fade * 255).round().clamp(0, 255)));
    }
  }

  @override
  bool shouldRepaint(_VoiceLoungeParticlePainter oldDelegate) => oldDelegate.progress != progress;
}
