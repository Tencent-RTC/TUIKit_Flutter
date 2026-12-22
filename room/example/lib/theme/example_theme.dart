import 'package:flutter/material.dart';

/// RoomKit light theme colors, copied by value so the example does not import
/// package internals.
const Color exampleBackground = Color(0xFFF5F4F5);
const Color exampleAccent = Color(0xFF0071E3);
const Color exampleDanger = Color(0xFFFF3B30);

const _buttonStyle = ButtonStyle(
  minimumSize: WidgetStatePropertyAll(Size(0, 46)),
  shape: WidgetStatePropertyAll(
    RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
  ),
);

final exampleTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: exampleAccent,
  ).copyWith(primary: exampleAccent, surface: Colors.white),
  scaffoldBackgroundColor: exampleBackground,
  filledButtonTheme: const FilledButtonThemeData(style: _buttonStyle),
  outlinedButtonTheme: const OutlinedButtonThemeData(style: _buttonStyle),
);
