library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../settings/voice_lounge_settings.dart';
import '../../common/live_kit_resources.dart';

class VoiceLoungeHostHeroView extends StatefulWidget {
  const VoiceLoungeHostHeroView({
    super.key,
    this.hostName = '',
    this.avatarURL = '',
    this.skin = VoiceLoungeSkin.blue,
    this.layout = VoiceLoungeSeatLayout.oneV8,
    this.active = true,
    this.particles = false,
  });

  final String hostName;
  final String avatarURL;
  final VoiceLoungeSkin skin;
  final VoiceLoungeSeatLayout layout;
  final bool active;
  final bool particles;

  @override
  VoiceLoungeHostHeroViewState createState() => VoiceLoungeHostHeroViewState();
}

class VoiceLoungeHostHeroViewState extends State<VoiceLoungeHostHeroView>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400))
    ..addListener(_advanceParticles);
  final math.Random _random = math.Random();
  final List<_HeroParticle> _particles = <_HeroParticle>[];
  late VoiceLoungeSeatLayout _layout;
  late String _hostName;
  late String _avatarURL;
  late bool _active;
  bool _appActive = true;
  bool _tickerEnabled = true;
  bool _reducedMotion = false;
  bool _animateLayout = true;
  Duration? _lastElapsed;
  double _emitCarry = 0;

  @override
  void initState() {
    super.initState();
    _layout = widget.layout;
    _hostName = widget.hostName;
    _avatarURL = widget.avatarURL;
    _active = widget.active;
    final AppLifecycleState? state = WidgetsBinding.instance.lifecycleState;
    _appActive = state != AppLifecycleState.paused &&
        state != AppLifecycleState.hidden &&
        state != AppLifecycleState.detached;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerEnabled = TickerMode.of(context);
    _reducedMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _updateAnimation();
  }

  @override
  void didUpdateWidget(VoiceLoungeHostHeroView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layout != widget.layout) {
      _layout = widget.layout;
      _animateLayout = true;
    }
    if (oldWidget.hostName != widget.hostName) _hostName = widget.hostName;
    if (oldWidget.avatarURL != widget.avatarURL) _avatarURL = widget.avatarURL;
    if (oldWidget.active != widget.active) _active = widget.active;
    if (oldWidget.particles != widget.particles) {
      _particles.clear();
      _emitCarry = 0;
    }
    _updateAnimation();
  }

  void bind(
      {required String hostName,
      required String avatarURL,
      required VoiceLoungeSkin skin}) {
    setState(() {
      _hostName = hostName;
      _avatarURL = avatarURL;
    });
  }

  void applyLayout(VoiceLoungeSeatLayout layout, {bool animated = true}) {
    setState(() {
      _layout = layout;
      _animateLayout = animated;
    });
  }

  void setActive(bool active) {
    if (_active == active) return;
    setState(() => _active = active);
    if (!active) _emitCarry = 0;
    _updateAnimation();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bool active = state == AppLifecycleState.resumed ||
        state == AppLifecycleState.inactive;
    if (!mounted || _appActive == active) return;
    setState(() => _appActive = active);
    _updateAnimation();
  }

  void _updateAnimation() {
    final bool canAnimate = _appActive && _tickerEnabled && !_reducedMotion;
    if (_reducedMotion) {
      _particles.clear();
      _emitCarry = 0;
    }
    if (canAnimate &&
        (_active || (widget.particles && _particles.isNotEmpty))) {
      if (!_controller.isAnimating) {
        _lastElapsed = null;
        _controller.repeat();
      }
    } else {
      _controller.stop();
      _lastElapsed = null;
      if (_controller.value != 0) _controller.value = 0;
    }
  }

  void _advanceParticles() {
    final Duration? elapsed = _controller.lastElapsedDuration;
    final Duration? previous = _lastElapsed;
    _lastElapsed = elapsed;
    if (!widget.particles || elapsed == null || previous == null) return;
    final double dt =
        ((elapsed - previous).inMicroseconds / Duration.microsecondsPerSecond)
            .clamp(0, 0.05)
            .toDouble();
    if (dt <= 0) return;
    _particles.removeWhere((_HeroParticle particle) {
      particle.age += dt;
      particle.radius += particle.speed * dt;
      particle.angle += particle.drift * dt;
      return particle.age >= particle.life ||
          particle.radius - particle.startRadius >= 26;
    });
    if (_active && !_reducedMotion) {
      _emitCarry += dt * 28;
      while (_emitCarry >= 1) {
        _emitCarry -= 1;
        _particles.add(_makeParticle());
      }
    }
    if (!_active && _particles.isEmpty) _controller.stop();
  }

  _HeroParticle _makeParticle() {
    final double radius =
        (_hasSecondary ? 76 : 96) / 2 + 3 + _random.nextDouble() * 3;
    return _HeroParticle(
      angle: _random.nextDouble() * math.pi * 2,
      startRadius: radius,
      radius: radius,
      speed: 14 + _random.nextDouble() * 8,
      drift: -0.175 + _random.nextDouble() * 0.35,
      life: 1.1 + _random.nextDouble() * 0.5,
      size: 2.4 + _random.nextDouble() * 1.4,
      color: Color.lerp(const Color(0xFFFF86D3), const Color(0xFFA98BFF),
              _random.nextDouble())!
          .withAlpha((255 * (0.85 + _random.nextDouble() * 0.15)).round()),
    );
  }

  bool get _hasSecondary =>
      _layout == VoiceLoungeSeatLayout.twoV8 ||
      _layout == VoiceLoungeSeatLayout.duo;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    _particles.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool secondary = _hasSecondary;
    final bool duo = _layout == VoiceLoungeSeatLayout.duo;
    final double avatarSize = secondary ? 76 : 96;
    final double top = secondary ? (duo ? 40 : 10) : 0;
    final double offset = secondary ? (duo ? 60 : 72) : 0;
    final double nameGap = secondary ? 12 : 20;
    final Duration duration = _reducedMotion || !_animateLayout
        ? Duration.zero
        : const Duration(milliseconds: 220);
    return IgnorePointer(child: LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double center = constraints.maxWidth / 2;
        return AnimatedContainer(
          duration: duration,
          height: top + avatarSize + nameGap + 17,
          child: Stack(clipBehavior: Clip.none, children: <Widget>[
            if (secondary)
              AnimatedPositioned(
                key: const ValueKey<String>('voice_lounge_secondary_hero'),
                duration: duration,
                top: top,
                left: center + offset - 58,
                width: 116,
                child:
                    Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0x0DFFFFFF),
                        border: Border.all(color: const Color(0x1AFFFFFF))),
                    alignment: Alignment.center,
                    child: Image.asset(
                        'assets/livekit_voiceprepare_seat_mic.png',
                        package: 'tencent_live_uikit',
                        width: 22,
                        height: 22,
                        color: const Color(0x80FFFFFF)),
                  ),
                  if (!duo) ...<Widget>[
                    const SizedBox(height: 14),
                    Text(vl('tuilivekit.voicelounge.layout.cohost'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Color(0x8CFFFFFF), fontSize: 13)),
                  ],
                ]),
              ),
            AnimatedPositioned(
              key: const ValueKey<String>('voice_lounge_host_hero'),
              duration: duration,
              top: top,
              left: center - offset - 76,
              width: 152,
              child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
                AnimatedContainer(
                  duration: duration,
                  width: avatarSize,
                  height: avatarSize,
                  child: Stack(
                    clipBehavior: Clip.none,
                    fit: StackFit.expand,
                    children: <Widget>[
                      AnimatedBuilder(
                        animation: _controller,
                        builder: (context, child) => CustomPaint(
                            painter: _HeroHaloPainter(
                          progress: _controller.value,
                          visible: _active && _appActive && _tickerEnabled,
                          reducedMotion: _reducedMotion,
                          particles: widget.particles
                              ? List<_HeroParticle>.of(_particles)
                              : null,
                        )),
                      ),
                      _HeroAvatar(url: _avatarURL),
                    ],
                  ),
                ),
                AnimatedContainer(duration: duration, height: nameGap),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    _hostName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Color(0xEBFFFFFF),
                        fontSize: 14,
                        height: 1.2,
                        shadows: <Shadow>[
                          Shadow(
                              color: Color(0x99000000),
                              offset: Offset(0, 2),
                              blurRadius: 4),
                        ]),
                  ),
                ),
              ]),
            ),
          ]),
        );
      },
    ));
  }
}

class _HeroAvatar extends StatelessWidget {
  const _HeroAvatar({required this.url});
  final String url;

  @override
  Widget build(BuildContext context) {
    final Widget placeholder = Image.asset(
        'assets/livekit_livelist_default_avatar.png',
        package: 'tencent_live_uikit',
        fit: BoxFit.cover);
    return DecoratedBox(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
            begin: Alignment(-1, -0.46),
            end: Alignment(0.46, 1),
            colors: <Color>[Color(0xFF1E2029), Color(0xFF0D0E14)]),
        boxShadow: <BoxShadow>[
          BoxShadow(
              color: Color(0x73000000), offset: Offset(0, 10), blurRadius: 14),
        ],
      ),
      child: ClipOval(
          child: url.isEmpty
              ? placeholder
              : Image.network(url,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (context, error, stackTrace) => placeholder)),
    );
  }
}

class _HeroParticle {
  _HeroParticle(
      {required this.angle,
      required this.startRadius,
      required this.radius,
      required this.speed,
      required this.drift,
      required this.life,
      required this.size,
      required this.color});

  double angle;
  final double startRadius;
  double radius;
  final double speed;
  final double drift;
  double age = 0;
  final double life;
  final double size;
  final Color color;
}

class _HeroHaloPainter extends CustomPainter {
  const _HeroHaloPainter(
      {required this.progress,
      required this.visible,
      required this.reducedMotion,
      required this.particles});

  final double progress;
  final bool visible;
  final bool reducedMotion;
  final List<_HeroParticle>? particles;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    if (particles != null) {
      for (final _HeroParticle particle in particles!) {
        final double phase = math.max(particle.age / particle.life,
            (particle.radius - particle.startRadius) / 26);
        final double fade =
            phase < 0.18 ? phase / 0.18 : 1 - (phase - 0.18) / 0.82;
        canvas.drawCircle(
            center +
                Offset(math.cos(particle.angle), math.sin(particle.angle)) *
                    particle.radius,
            particle.size / 2,
            Paint()
              ..color = particle.color.withAlpha(
                  (particle.color.a * 255 * fade).round().clamp(0, 255)));
      }
      return;
    }
    if (!visible) return;
    final double radius = size.width / 2 + 2;
    if (reducedMotion) {
      canvas.drawCircle(
          center,
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = const Color(0x76FFFFFF));
      return;
    }
    for (int ring = 0; ring < 2; ring++) {
      final double phase =
          const Cubic(0.16, 0.5, 0.4, 1).transform((progress + ring / 2) % 1);
      const List<double> times = <double>[0, 0.14, 0.7, 1];
      const List<double> opacities = <double>[0, 0.62, 0.22, 0];
      double opacity = 0;
      for (int point = 1; point < times.length; point++) {
        if (phase > times[point]) continue;
        final double fraction =
            (phase - times[point - 1]) / (times[point] - times[point - 1]);
        opacity = opacities[point - 1] +
            (opacities[point] - opacities[point - 1]) * fraction;
        break;
      }
      canvas.drawCircle(
          center,
          radius * (1 + phase * 0.38),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = Colors.white.withAlpha((opacity * 0.8 * 255).round()));
    }
  }

  @override
  bool shouldRepaint(_HeroHaloPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.visible != visible ||
      oldDelegate.reducedMotion != reducedMotion ||
      particles != null ||
      oldDelegate.particles != null;
}
