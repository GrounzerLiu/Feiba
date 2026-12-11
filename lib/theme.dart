import 'package:flutter/material.dart';

/// Feiba 可选主题种子色（设置页可切换）。
const List<Color> feibaSeedColors = <Color>[
  Color(0xFF2F7D6B),
  Color(0xFF2D5DA3),
  Color(0xFF7A4FA3),
  Color(0xFFB05C2A),
  Color(0xFFA33B5E),
  Color(0xFF3E7CB1),
];

ThemeData buildFeibaTheme({required Brightness brightness, required Color seedColor}) {
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(seedColor: seedColor, brightness: brightness),
    visualDensity: VisualDensity.adaptivePlatformDensity,
  );
}
