import 'package:flutter/material.dart';

import '../game/board.dart';

Color colorOf(PlayerColor c) => switch (c) {
      PlayerColor.red => const Color(0xFFE53935),
      PlayerColor.green => const Color(0xFF43A047),
      PlayerColor.yellow => const Color(0xFFFDD835),
      PlayerColor.blue => const Color(0xFF1E88E5),
    };

Color lightOf(PlayerColor c) => Color.lerp(colorOf(c), Colors.white, 0.55)!;
