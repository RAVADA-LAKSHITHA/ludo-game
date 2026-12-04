import 'board.dart';
import 'ludo_game.dart';

/// Picks which token the current player should move with the pending roll.
///
/// A simple scoring heuristic: finish > capture > leave the yard > enter the
/// home column > land on a safe square, with penalties for ending a move
/// within reach of an opponent and bonuses for escaping from one.
int chooseToken(LudoGame game) {
  final roll = game.pendingRoll;
  if (roll == null) throw StateError('Roll the dice first.');
  final options = game.legalMoves(roll);
  if (options.isEmpty) throw StateError('No legal moves.');

  var best = options.first;
  var bestScore = double.negativeInfinity;
  for (final i in options) {
    final s = _score(game, i, roll);
    if (s > bestScore) {
      bestScore = s;
      best = i;
    }
  }
  return best;
}

double _score(LudoGame game, int tokenIndex, int roll) {
  final from = game.tokens[game.current]![tokenIndex];
  final to = from == yardProgress ? 0 : from + roll;
  var score = 0.0;

  if (to == finishedProgress) score += 100;
  if (game.wouldCapture(tokenIndex, roll)) score += 80;
  if (from == yardProgress) score += 50;
  if (to > lastTrackProgress && from <= lastTrackProgress) score += 30;
  if (to <= lastTrackProgress &&
      safeTrackIndices.contains(trackIndex(game.current, to))) {
    score += 20;
  }

  final wasThreatened = _threatened(game, from);
  final willBeThreatened = _threatened(game, to);
  if (wasThreatened && !willBeThreatened) score += 15;
  if (willBeThreatened) score -= 25;

  // Prefer advancing tokens that are further along.
  score += to / 10;
  return score;
}

/// Whether a token of the current player at [progress] could be hit by an
/// opponent token that is 1-6 squares behind it.
bool _threatened(LudoGame game, int progress) {
  if (progress < 0 || progress > lastTrackProgress) return false;
  final idx = trackIndex(game.current, progress);
  if (safeTrackIndices.contains(idx)) return false;
  for (final other in game.players) {
    if (other == game.current) continue;
    for (final q in game.tokens[other]!) {
      if (q < 0 || q > lastTrackProgress) continue;
      final d = (idx - trackIndex(other, q) + trackLength) % trackLength;
      if (d >= 1 && d <= 6) return true;
    }
  }
  return false;
}
