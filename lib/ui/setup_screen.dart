import 'package:flutter/material.dart';

import '../game/board.dart';
import '../game/ludo_game.dart';
import 'game_screen.dart';
import 'palette.dart';

enum _Slot { human, computer, off }

/// Lets the player choose, for each colour, Human, Computer or Off.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  // Default: you (red) against one computer opponent (yellow).
  final Map<PlayerColor, _Slot> _slots = {
    PlayerColor.red: _Slot.human,
    PlayerColor.green: _Slot.off,
    PlayerColor.yellow: _Slot.computer,
    PlayerColor.blue: _Slot.off,
  };

  List<PlayerColor> get _players => [
        for (final c in PlayerColor.values)
          if (_slots[c] != _Slot.off) c,
      ];

  Set<PlayerColor> get _computers => {
        for (final c in PlayerColor.values)
          if (_slots[c] == _Slot.computer) c,
      };

  void _start() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GameScreen(players: _players, computers: _computers),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canStart = _players.length >= 2;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 8),
                const Text(
                  'Ludo',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Choose who plays each colour',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                for (final color in PlayerColor.values) _row(color),
                const SizedBox(height: 16),
                if (!canStart)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text(
                      'Pick at least two players.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                FilledButton(
                  onPressed: canStart ? _start : null,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Start game', style: TextStyle(fontSize: 18)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(PlayerColor color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CircleAvatar(radius: 12, backgroundColor: colorOf(color)),
          const SizedBox(width: 10),
          SizedBox(
            width: 60,
            child: Text(
              LudoGame.nameOf(color),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: SegmentedButton<_Slot>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: _Slot.human, label: Text('Human')),
                ButtonSegment(value: _Slot.computer, label: Text('CPU')),
                ButtonSegment(value: _Slot.off, label: Text('Off')),
              ],
              selected: {_slots[color]!},
              onSelectionChanged: (s) =>
                  setState(() => _slots[color] = s.first),
            ),
          ),
        ],
      ),
    );
  }
}
