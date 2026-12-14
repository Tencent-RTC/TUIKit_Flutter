library;

import 'package:flutter/material.dart';

class VoiceLoungeSheetHeader extends StatelessWidget {
  const VoiceLoungeSheetHeader(
      {super.key, required this.title, this.onClose, this.showClose = true});

  final String title;
  final VoidCallback? onClose;
  final bool showClose;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Stack(
        children: <Widget>[
          Center(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (showClose)
            Positioned(
              right: 8,
              top: 0,
              bottom: 0,
              child: IconButton(
                onPressed: onClose ?? () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white, size: 22),
              ),
            ),
        ],
      ),
    );
  }
}

class VoiceLoungeSwitch extends StatelessWidget {
  const VoiceLoungeSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.color,
    this.width = 51,
    this.height = 31,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final Color color;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
        toggled: value,
        enabled: onChanged != null,
        child: GestureDetector(
          onTap: onChanged == null ? null : () => onChanged!(!value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: width,
            height: height,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: value ? color : const Color(0x33FFFFFF),
              borderRadius: BorderRadius.circular(height / 2),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 180),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: height - 4,
                height: height - 4,
                decoration: const BoxDecoration(
                    color: Colors.white, shape: BoxShape.circle),
              ),
            ),
          ),
        ),
      );
}

class VoiceLoungeVolumeSlider extends StatelessWidget {
  const VoiceLoungeVolumeSlider({
    super.key,
    required this.value,
    required this.onChanged,
    required this.color,
    this.thumbRadius = 6,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final Color color;
  final double thumbRadius;

  @override
  Widget build(BuildContext context) => SliderTheme(
        data: SliderTheme.of(context).copyWith(
          trackHeight: 3,
          activeTrackColor: color,
          inactiveTrackColor: const Color(0x1AFFFFFF),
          thumbColor: Colors.white,
          thumbShape: RoundSliderThumbShape(enabledThumbRadius: thumbRadius),
          overlayShape: SliderComponentShape.noOverlay,
        ),
        child: Slider(
          value: value.clamp(0, 100).toDouble(),
          min: 0,
          max: 100,
          onChanged: (next) => onChanged(next.round()),
        ),
      );
}

class VoiceLoungeDefaultCheck extends StatelessWidget {
  const VoiceLoungeDefaultCheck({
    super.key,
    required this.value,
    required this.label,
    required this.color,
    required this.onChanged,
  });

  final bool value;
  final String label;
  final Color color;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
        checked: value,
        child: GestureDetector(
          onTap: () => onChanged(!value),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: value ? color : Colors.transparent,
                    border: Border.all(
                        color: value ? color : const Color(0x59FFFFFF)),
                  ),
                  child: value
                      ? const Icon(Icons.check, color: Colors.white, size: 12)
                      : null,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(label,
                      style: const TextStyle(
                          color: Color(0xBFFFFFFF), fontSize: 12)),
                ),
              ],
            ),
          ),
        ),
      );
}

class VoiceLoungeToolButton extends StatelessWidget {
  const VoiceLoungeToolButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.isActive = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color:
                  isActive ? const Color(0x24FFFFFF) : const Color(0x1AFFFFFF),
              borderRadius: const BorderRadius.all(Radius.circular(16)),
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class VoiceLoungePrimaryButton extends StatelessWidget {
  const VoiceLoungePrimaryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color = const Color(0xFF3370FF),
    this.isEnabled = true,
  });

  final String label;
  final VoidCallback onTap;
  final Color color;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isEnabled ? onTap : null,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: isEnabled ? color : color.withAlpha(90),
          borderRadius: const BorderRadius.all(Radius.circular(25)),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class VoiceLoungeAvatar extends StatelessWidget {
  const VoiceLoungeAvatar({
    super.key,
    required this.url,
    required this.name,
    this.size = 40,
  });

  final String url;
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Widget placeholder = Image.asset(
      'assets/livekit_voice_default_avatar.png',
      package: 'tencent_live_uikit',
      fit: BoxFit.cover,
    );
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFF1E2029),
      ),
      clipBehavior: Clip.antiAlias,
      child: url.isEmpty
          ? placeholder
          : Image.network(url,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => placeholder),
    );
  }
}
