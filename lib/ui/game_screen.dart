import 'package:flutter/material.dart';

import '../game/board.dart';
import '../game/ludo_game.dart';
import 'board_painter.dart';
import 'palette.dart';

class GameScreen extends StatefulWidget {
  final List<PlayerColor> players;
  const GameScreen({super.key, required this.players});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late LudoGame game;

  @override
  void initState() {
    super.initState();
    game = LudoGame(players: widget.players);
  }

  void _roll() => setState(game.roll);

  void _move(PlayerColor owner, int tokenIndex) {
    if (owner != game.current) return;
    if (!game.legalMoves().contains(tokenIndex)) return;
    setState(() => game.move(tokenIndex));
  }

  void _restart() => setState(() => game = LudoGame(players: widget.players));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ludo'),
        actions: [
          IconButton(
            tooltip: 'Restart',
            icon: const Icon(Icons.refresh),
            onPressed: _restart,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: AspectRatio(aspectRatio: 1, child: _buildBoard()),
            ),
            Expanded(child: _buildControls()),
          ],
        ),
      ),
    );
  }

  Widget _buildBoard() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cell = constraints.maxWidth / 15;
        final tokenSize = cell * 0.8;
        final movable = game.pendingRoll == null
            ? const <int>[]
            : game.legalMoves();

        // Collect every token with its position so stacked tokens can be
        // nudged apart.
        final entries = <_TokenEntry>[];
        for (final color in game.players) {
          final list = game.tokens[color]!;
          for (var i = 0; i < list.length; i++) {
            entries.add(_TokenEntry(color, i, list[i]));
          }
        }
        final seen = <String, int>{};

        final children = <Widget>[
          Positioned.fill(
            child: const CustomPaint(painter: BoardPainter()),
          ),
        ];

        for (final e in entries) {
          final pos = tokenCenter(e.color, e.index, e.progress);
          final key = '${pos.row}_${pos.col}';
          final n = seen[key] ?? 0;
          seen[key] = n + 1;
          final nudge = e.progress == yardProgress ? 0.0 : n * cell * 0.18;
          final isMovable = e.color == game.current &&
              !game.isOver &&
              movable.contains(e.index);

          children.add(
            AnimatedPositioned(
              key: ValueKey('${e.color.name}_${e.index}'),
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              left: pos.col * cell - tokenSize / 2 + nudge,
              top: pos.row * cell - tokenSize / 2 - nudge,
              width: tokenSize,
              height: tokenSize,
              child: GestureDetector(
                onTap: () => _move(e.color, e.index),
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colorOf(e.color),
                    border: Border.all(
                      color: isMovable ? Colors.black : Colors.white,
                      width: isMovable ? 3 : 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isMovable ? Colors.black54 : Colors.black26,
                        blurRadius: isMovable ? 8 : 2,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return Stack(children: children);
      },
    );
  }

  Widget _buildControls() {
    final accent = colorOf(game.current);

    if (game.isOver) {
      final order = [
        ...game.finishOrder,
        ...game.players.where((p) => !game.finishOrder.contains(p)),
      ];
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('Game over!',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          for (var i = 0; i < order.length; i++)
            Text('${i + 1}. ${LudoGame.nameOf(order[i])}',
                style: TextStyle(
                    fontSize: 18,
                    color: colorOf(order[i]),
                    fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          FilledButton(onPressed: _restart, child: const Text('Play again')),
        ],
      );
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "${LudoGame.nameOf(game.current)}'s turn",
          style: TextStyle(
              fontSize: 22, fontWeight: FontWeight.bold, color: accent),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _DiceFace(value: game.lastRoll),
            const SizedBox(width: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: accent),
              onPressed: game.canRoll ? _roll : null,
              icon: const Icon(Icons.casino),
              label: const Text('Roll'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            game.message.isEmpty ? 'Roll the dice to start.' : game.message,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

class _TokenEntry {
  final PlayerColor color;
  final int index;
  final int progress;
  const _TokenEntry(this.color, this.index, this.progress);
}

class _DiceFace extends StatelessWidget {
  final int? value;
  const _DiceFace({required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black54, width: 2),
      ),
      child: Text(
        value?.toString() ?? '?',
        style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
      ),
    );
  }
}
