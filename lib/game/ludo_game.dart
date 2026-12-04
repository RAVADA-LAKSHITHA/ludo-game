import 'dart:math';

import 'board.dart';

class MoveResult {
  final bool captured;
  final bool finished;
  final bool extraTurn;
  const MoveResult({
    required this.captured,
    required this.finished,
    required this.extraTurn,
  });
}

/// Pure-Dart Ludo rules engine (no Flutter dependency, easy to unit test).
///
/// Rules implemented:
///  * Roll a 6 to bring a token out of the yard.
///  * A 6, a capture, or getting a token home earns an extra turn.
///  * Three 6s in a row forfeit the turn.
///  * Start cells and star cells are safe from capture.
///  * Tokens need an exact roll to reach the centre.
///  * Play continues until only one player has not finished.
class LudoGame {
  LudoGame({
    required List<PlayerColor> players,
    int Function()? roller,
  })  : assert(players.length >= 2 && players.length <= 4),
        players = List.unmodifiable(players),
        _roller = roller ?? _defaultRoller(),
        tokens = {
          for (final p in players) p: List<int>.filled(4, yardProgress),
        };

  static int Function() _defaultRoller() {
    final rng = Random();
    return () => rng.nextInt(6) + 1;
  }

  final List<PlayerColor> players;
  final int Function() _roller;

  /// Progress of each player's four tokens (see board.dart).
  final Map<PlayerColor, List<int>> tokens;

  /// Players in the order they got all four tokens home.
  final List<PlayerColor> finishOrder = [];

  int _currentIndex = 0;
  int _sixesInRow = 0;

  /// The roll the current player must now spend on a token, if any.
  int? pendingRoll;

  /// The most recent dice value (for display).
  int? lastRoll;

  /// Human-readable description of what just happened.
  String message = '';

  PlayerColor get current => players[_currentIndex];

  bool get isOver => finishOrder.length >= players.length - 1;

  bool get canRoll => !isOver && pendingRoll == null;

  /// Token indices the current player may move with [roll].
  List<int> legalMoves([int? roll]) {
    final r = roll ?? pendingRoll;
    if (r == null) return const [];
    final list = tokens[current]!;
    return [
      for (var i = 0; i < list.length; i++)
        if (_canMove(list[i], r)) i,
    ];
  }

  /// Whether moving the current player's token [tokenIndex] by [roll] (default:
  /// the pending roll) would capture an opponent token.
  bool wouldCapture(int tokenIndex, [int? roll]) {
    final r = roll ?? pendingRoll;
    if (r == null) return false;
    final from = tokens[current]![tokenIndex];
    final to = from == yardProgress ? 0 : from + r;
    if (to > lastTrackProgress) return false;
    final idx = trackIndex(current, to);
    if (safeTrackIndices.contains(idx)) return false;
    for (final other in players) {
      if (other == current) continue;
      for (final q in tokens[other]!) {
        if (q >= 0 && q <= lastTrackProgress && trackIndex(other, q) == idx) {
          return true;
        }
      }
    }
    return false;
  }

  bool _canMove(int progress, int roll) {
    if (progress == yardProgress) return roll == 6;
    if (progress >= finishedProgress) return false;
    return progress + roll <= finishedProgress;
  }

  /// Roll the dice for the current player. Returns the value rolled.
  int roll() {
    if (!canRoll) throw StateError('Cannot roll right now.');
    final value = _roller();
    lastRoll = value;
    _sixesInRow = value == 6 ? _sixesInRow + 1 : 0;

    if (_sixesInRow == 3) {
      message = '${_name(current)} rolled three 6s in a row. Turn lost!';
      _endTurn(extra: false);
      return value;
    }
    if (legalMoves(value).isEmpty) {
      message = '${_name(current)} rolled $value. No moves available.';
      _endTurn(extra: false);
      return value;
    }
    pendingRoll = value;
    message = '${_name(current)} rolled $value. Pick a token to move.';
    return value;
  }

  /// Move the current player's token [tokenIndex] by the pending roll.
  MoveResult move(int tokenIndex) {
    final r = pendingRoll;
    if (r == null) throw StateError('Roll the dice first.');
    if (!legalMoves(r).contains(tokenIndex)) {
      throw ArgumentError('Token $tokenIndex cannot move $r.');
    }

    final mine = tokens[current]!;
    final from = mine[tokenIndex];
    final to = from == yardProgress ? 0 : from + r;
    mine[tokenIndex] = to;

    var captured = false;
    if (to <= lastTrackProgress) {
      final idx = trackIndex(current, to);
      if (!safeTrackIndices.contains(idx)) {
        for (final other in players) {
          if (other == current) continue;
          final theirs = tokens[other]!;
          for (var i = 0; i < theirs.length; i++) {
            final q = theirs[i];
            if (q >= 0 && q <= lastTrackProgress && trackIndex(other, q) == idx) {
              theirs[i] = yardProgress;
              captured = true;
            }
          }
        }
      }
    }

    final finished = to == finishedProgress;
    if (mine.every((p) => p == finishedProgress)) {
      finishOrder.add(current);
    }

    final extra = r == 6 || captured || finished;
    message = _describe(captured: captured, finished: finished, extra: extra);
    final mover = current;
    _endTurn(extra: extra);
    if (finishOrder.contains(mover) && !isOver) {
      message = '$message ${_name(mover)} is home!';
    }
    return MoveResult(captured: captured, finished: finished, extraTurn: extra);
  }

  String _describe({
    required bool captured,
    required bool finished,
    required bool extra,
  }) {
    final who = _name(current);
    final parts = <String>[
      if (captured) '$who captured a token!',
      if (finished) '$who got a token home!',
      if (extra) '$who rolls again.',
    ];
    return parts.isEmpty ? '$who moved.' : parts.join(' ');
  }

  void _endTurn({required bool extra}) {
    pendingRoll = null;
    if (isOver) return;
    if (extra && !finishOrder.contains(current)) return;
    _sixesInRow = 0;
    do {
      _currentIndex = (_currentIndex + 1) % players.length;
    } while (finishOrder.contains(current));
  }

  static String _name(PlayerColor c) =>
      c.name[0].toUpperCase() + c.name.substring(1);

  static String nameOf(PlayerColor c) => _name(c);
}
