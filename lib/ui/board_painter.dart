import 'package:flutter/material.dart';

import '../game/board.dart';
import 'palette.dart';

/// Paints the static Ludo board (yards, track, home columns, centre).
class BoardPainter extends CustomPainter {
  /// Colours that are playing; the yards of the others are drawn grey.
  final Set<PlayerColor> active;
  const BoardPainter({required this.active});

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 15;
    final fill = Paint()..style = PaintingStyle.fill;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.black54;

    Rect rectOf(int row, int col) =>
        Rect.fromLTWH(col * cell, row * cell, cell, cell);

    canvas.drawRect(Offset.zero & size, fill..color = Colors.white);

    // Yards.
    for (final color in PlayerColor.values) {
      final o = yardOrigin[color]!;
      final outer = Rect.fromLTWH(o.col * cell, o.row * cell, 6 * cell, 6 * cell);
      final playing = active.contains(color);
      canvas.drawRect(
        outer,
        fill..color = playing ? colorOf(color) : Colors.grey.shade400,
      );
      final inner = Rect.fromLTWH(
          (o.col + 1) * cell, (o.row + 1) * cell, 4 * cell, 4 * cell);
      canvas.drawRRect(
        RRect.fromRectAndRadius(inner, Radius.circular(cell * 0.4)),
        fill..color = Colors.white,
      );
      // Token slots.
      for (var i = 0; i < 4; i++) {
        final p = tokenCenter(color, i, yardProgress);
        canvas.drawCircle(
          Offset(p.col * cell, p.row * cell),
          cell * 0.55,
          fill..color = playing ? lightOf(color) : Colors.grey.shade300,
        );
      }
    }

    // Track cells.
    for (final c in trackCells) {
      final r = rectOf(c.row, c.col);
      canvas.drawRect(r, fill..color = Colors.white);
      canvas.drawRect(r, line);
    }

    // Start cells (coloured).
    for (final color in PlayerColor.values) {
      final c = trackCells[startIndex[color]!];
      final r = rectOf(c.row, c.col);
      canvas.drawRect(r, fill..color = colorOf(color));
      canvas.drawRect(r, line);
    }

    // Home columns.
    for (final color in PlayerColor.values) {
      for (final c in homeColumns[color]!) {
        final r = rectOf(c.row, c.col);
        canvas.drawRect(r, fill..color = colorOf(color));
        canvas.drawRect(r, line);
      }
    }

    // Safe star cells (the non-start ones).
    for (final i in safeTrackIndices) {
      if (startIndex.values.contains(i)) continue;
      final c = trackCells[i];
      _paintStar(canvas, rectOf(c.row, c.col), cell);
    }

    // Centre triangles.
    Path tri(double x1, double y1, double x2, double y2) => Path()
      ..moveTo(x1 * cell, y1 * cell)
      ..lineTo(x2 * cell, y2 * cell)
      ..lineTo(7.5 * cell, 7.5 * cell)
      ..close();
    final triangles = {
      PlayerColor.red: tri(6, 6, 6, 9),
      PlayerColor.green: tri(6, 6, 9, 6),
      PlayerColor.yellow: tri(9, 6, 9, 9),
      PlayerColor.blue: tri(6, 9, 9, 9),
    };
    triangles.forEach((color, path) {
      canvas.drawPath(path, fill..color = colorOf(color));
      canvas.drawPath(path, line);
    });
  }

  void _paintStar(Canvas canvas, Rect r, double cell) {
    final tp = TextPainter(
      text: TextSpan(
        text: '★',
        style: TextStyle(fontSize: cell * 0.8, color: Colors.black45),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, r.center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant BoardPainter oldDelegate) =>
      oldDelegate.active.length != active.length ||
      !oldDelegate.active.containsAll(active);
}
