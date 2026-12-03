import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_game/game/board.dart';
import 'package:ludo_game/game/ludo_game.dart';

LudoGame gameWith(List<int> rolls) {
  final it = rolls.iterator;
  return LudoGame(
    players: [PlayerColor.red, PlayerColor.yellow],
    roller: () {
      it.moveNext();
      return it.current;
    },
  );
}

void main() {
  group('board', () {
    test('track has 52 unique, contiguous cells', () {
      expect(trackCells.length, 52);
      expect(trackCells.toSet().length, 52);
      var diagonalCorners = 0;
      for (var i = 0; i < trackCells.length; i++) {
        final a = trackCells[i];
        final b = trackCells[(i + 1) % trackCells.length];
        final dr = (a.row - b.row).abs();
        final dc = (a.col - b.col).abs();
        expect(dr <= 1 && dc <= 1, isTrue,
            reason: 'cells $i and ${i + 1} are not neighbours');
        if (dr == 1 && dc == 1) diagonalCorners++;
      }
      // A real Ludo board turns diagonally at exactly four corners.
      expect(diagonalCorners, 4);
    });

    test('home columns do not overlap the track', () {
      for (final col in homeColumns.values) {
        expect(col.length, 5);
        for (final c in col) {
          expect(trackCells.contains(c), isFalse);
        }
      }
    });
  });

  group('rules', () {
    test('needs a six to leave the yard; otherwise turn passes', () {
      final g = gameWith([3]);
      g.roll();
      expect(g.current, PlayerColor.yellow);
      expect(g.pendingRoll, isNull);
    });

    test('a six brings a token out and gives an extra turn', () {
      final g = gameWith([6]);
      g.roll();
      expect(g.legalMoves(), [0, 1, 2, 3]);
      final result = g.move(0);
      expect(g.tokens[PlayerColor.red]![0], 0);
      expect(result.extraTurn, isTrue);
      expect(g.current, PlayerColor.red);
    });

    test('three sixes in a row forfeit the turn', () {
      final g = gameWith([6, 6, 6]);
      g.roll();
      g.move(0);
      g.roll();
      g.move(0);
      g.roll();
      expect(g.current, PlayerColor.yellow);
    });

    test('landing on an opponent captures it', () {
      final g = gameWith([2]);
      g.tokens[PlayerColor.red]![0] = 10; // track index 10
      // Yellow starts at 26; progress 38 -> track index 12.
      g.tokens[PlayerColor.yellow]![1] = 38;
      g.roll();
      final result = g.move(0);
      expect(result.captured, isTrue);
      expect(g.tokens[PlayerColor.yellow]![1], yardProgress);
      expect(g.current, PlayerColor.red); // capture gives an extra turn
    });

    test('safe squares cannot be captured on', () {
      final g = gameWith([2]);
      g.tokens[PlayerColor.red]![0] = 6; // moves to index 8 (a star cell)
      g.tokens[PlayerColor.yellow]![1] = 34; // yellow at (26 + 34) % 52 = 8
      g.roll();
      final result = g.move(0);
      expect(result.captured, isFalse);
      expect(g.tokens[PlayerColor.yellow]![1], 34);
    });

    test('exact roll is required to finish', () {
      final g = gameWith([3, 2]);
      g.tokens[PlayerColor.red]![0] = 54;
      g.roll(); // 54 + 3 = 57 > 56, no legal move
      expect(g.current, PlayerColor.yellow);

      final g2 = gameWith([2]);
      g2.tokens[PlayerColor.red]![0] = 54;
      g2.roll();
      final result = g2.move(0);
      expect(result.finished, isTrue);
      expect(g2.tokens[PlayerColor.red]![0], finishedProgress);
    });

    test('game ends when all but one player have finished', () {
      final g = gameWith([1]);
      g.tokens[PlayerColor.red]!
        ..[0] = finishedProgress
        ..[1] = finishedProgress
        ..[2] = finishedProgress
        ..[3] = 55;
      g.roll();
      g.move(3);
      expect(g.isOver, isTrue);
      expect(g.finishOrder, [PlayerColor.red]);
    });
  });
}
