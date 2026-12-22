import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/theme_state.dart';

/// Navigation-bar back chevron from the WeChat design (24pt box). Mirrors
/// automatically in RTL layouts.
class ChatNavBackIcon extends StatelessWidget {
  final Color? color;
  final double size;

  const ChatNavBackIcon({super.key, this.color, this.size = 24});

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final icon = SvgPicture.asset(
      'chat_assets/icon/nav_back.svg',
      package: 'tencent_chat_uikit',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(
        color ?? BaseThemeProvider.colorsOf(context).textColorPrimary,
        BlendMode.srcIn,
      ),
    );
    if (!isRtl) return icon;
    return Transform.flip(flipX: true, child: icon);
  }
}
