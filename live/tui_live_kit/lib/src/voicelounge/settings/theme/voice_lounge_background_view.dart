library;

import 'package:flutter/widgets.dart';

import '../voice_lounge_settings.dart';

class VoiceLoungeBackgroundAssets {
  const VoiceLoungeBackgroundAssets(this.background);

  final VoiceLoungeBackground background;

  String get image => 'assets/livekit_voicebg_${background.id}.jpg';
  String get preview => 'assets/livekit_voicebg_${background.id}_preview.jpg';
  String? get animation => switch (background) {
        VoiceLoungeBackground.space || VoiceLoungeBackground.travel => null,
        _ => 'assets/livekit_voicebg_${background.id}.gif',
      };
}

class VoiceLoungeBackgroundView extends StatefulWidget {
  const VoiceLoungeBackgroundView({
    super.key,
    required this.background,
    required this.child,
    this.dimColor,
  });

  final VoiceLoungeBackground background;
  final Widget child;
  final Color? dimColor;

  @override
  State<VoiceLoungeBackgroundView> createState() => _VoiceLoungeBackgroundViewState();
}

class _VoiceLoungeBackgroundViewState extends State<VoiceLoungeBackgroundView> with WidgetsBindingObserver {
  bool _active = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _active = WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (mounted) {
      setState(() => _active = state == AppLifecycleState.resumed);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final VoiceLoungeBackgroundAssets assets = VoiceLoungeBackgroundAssets(widget.background);
    final bool animate = _active && TickerMode.of(context) && !MediaQuery.disableAnimationsOf(context);
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Image.asset(assets.image, package: 'tencent_live_uikit', fit: BoxFit.cover),
        if (animate && assets.animation != null)
          Image.asset(
            assets.animation!,
            package: 'tencent_live_uikit',
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (context, error, stackTrace) => const SizedBox(),
          ),
        if (widget.dimColor != null) ColoredBox(color: widget.dimColor!),
        widget.child,
      ],
    );
  }
}
