import 'package:flutter/material.dart';

import '../game/board.dart';

Color colorOf(PlayerColor c) => switch (c) {
      PlayerColor.red => const Color(0xFFE53935),
      PlayerColor.green => const Color(0xFF43A047),
      PlayerColor.yellow => const Color(0xFFFDD835),
      PlayerColor.blue => const Color(0xFF1E88E5),
    };

Color lightOf(PlayerColor c) => Color.lerp(colorOf(c), Colors.white, 0.55)!;

/// A darker shade of the player's colour that stays readable as text on a
/// light background (plain yellow is not).
Color textColorOf(PlayerColor c) =>
    HSLColor.fromColor(colorOf(c)).withLightness(0.32).toColor();

/// Black or white, whichever is readable on top of [background].
Color onColor(Color background) =>
    ThemeData.estimateBrightnessForColor(background) == Brightness.light
        ? Colors.black87
        : Colors.white;
