import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_game/game/ai.dart';
import 'package:ludo_game/game/board.dart';
import 'package:ludo_game/game/ludo_game.dart';

LudoGame gameWith(int roll) => LudoGame(
      players: [PlayerColor.red, PlayerColor.yellow],
      roller: () => roll,
    );

void main() {
  test('prefers a capture over a plain move', () {
    final g = gameWith(2);
    g.tokens[PlayerColor.red]![0] = 10; // captures yellow below
    g.tokens[PlayerColor.red]![2] = 20;
    g.tokens[PlayerColor.yellow]![1] = 38; // track index 12
    g.roll();
    expect(g.wouldCapture(0), isTrue);
    expect(chooseToken(g), 0);
  });

  test('prefers finishing a token', () {
    final g = gameWith(2);
    g.tokens[PlayerColor.red]![0] = 10;
    g.tokens[PlayerColor.red]![1] = 54;
    g.roll();
    expect(chooseToken(g), 1);
  });

  test('brings a token out of the yard on a six', () {
    final g = gameWith(6);
    g.tokens[PlayerColor.red]![3] = 10;
    g.roll();
    expect(chooseToken(g), isNot(3));
  });

  test('returns a legal move', () {
    final g = gameWith(4);
    g.tokens[PlayerColor.red]![0] = 5;
    g.tokens[PlayerColor.red]![1] = 30;
    g.roll();
    expect(g.legalMoves(), contains(chooseToken(g)));
  });
}
