# Ludo (Flutter)

A pass-and-play Ludo game for 2-4 players on one device.

## Getting started

This repo contains `lib/`, `test/` and `pubspec.yaml`, but not the platform
folders (`android/`, `ios/`, ...). Generate them once with:

```bash
flutter create . --project-name ludo_game --platforms=android,ios,web
flutter pub get
flutter test
flutter run
```

`flutter create .` keeps the existing `lib/` and `pubspec.yaml`. If it asks to
overwrite `lib/main.dart` or `test/`, keep ours (restore with `git checkout lib test`
if it replaces them).

## Structure

| Path | Purpose |
| --- | --- |
| `lib/game/board.dart` | Board geometry: 52-cell track, home columns, safe squares |
| `lib/game/ludo_game.dart` | Pure-Dart rules engine (no Flutter imports) |
| `lib/ui/board_painter.dart` | `CustomPainter` that draws the board |
| `lib/ui/game_screen.dart` | Gameplay screen: tokens, dice, turn flow |
| `lib/main.dart` | App entry and player-count picker |
| `test/ludo_game_test.dart` | Unit tests for geometry and rules |

## Rules implemented

- Roll a 6 to bring a token out of the yard.
- A 6, a capture, or getting a token home gives another roll.
- Three 6s in a row forfeit the turn.
- Start cells and star cells are safe from capture.
- Exact roll needed to reach the centre.
- Game ends when only one player has not finished.

## Ideas for next steps

- Dice roll animation and sound
- Step-by-step token movement along the path
- Computer opponents
- Blocks (two same-colour tokens on a cell)
- Online multiplayer
