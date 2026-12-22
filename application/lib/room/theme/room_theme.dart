import 'package:flutter/material.dart';

@immutable
class RoomPreTheme {
  const RoomPreTheme({required this.isLight});

  final bool isLight;

  static const Color accent = Color(0xFF0071E3);
  static const Color accentHover = Color(0xFF016BD5);
  static const Color danger = Color(0xFFFF453A);
  static const Color foregroundOnAccent = Color(0xFFFFFFFF);

  Color get canvas => isLight ? const Color(0xFFF5F4F5) : const Color(0xFF0A0A0A);
  Color get surface => isLight ? const Color(0xFFFFFFFF) : const Color(0xFF1C1C1C);
  Color get surfaceSecondary => isLight ? const Color(0xFFEFEEEF) : const Color(0xFF2A2A2A);
  Color get raised => isLight ? const Color(0xFFFFFFFF) : const Color(0xFF333333);
  Color get overlay => isLight ? const Color.fromRGBO(20, 19, 20, 0.32) : const Color.fromRGBO(0, 0, 0, 0.58);
  Color get foregroundPrimary => isLight ? const Color(0xFF1C1B1C) : const Color(0xFFF2F2F2);
  Color get foregroundSecondary => isLight ? const Color(0xFF636263) : const Color(0xFF9A9A9A);
  Color get foregroundTertiary => isLight ? const Color(0xFF8E8D8E) : const Color(0xFF6E6E6E);
  Color get border => foregroundPrimary.withValues(alpha: isLight ? 0.09 : 0.12);
  Color get hover => foregroundPrimary.withValues(alpha: 0.06);
  Color get accentSoft => accent.withValues(alpha: 0.14);
}
