import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../game/ai.dart';
import '../game/board.dart';
import '../game/ludo_game.dart';
import 'board_painter.dart';
import 'palette.dart';

class GameScreen extends StatefulWidget {
  final List<PlayerColor> players;

  /// Colours controlled by the computer. Everyone else is a human.
  final Set<PlayerColor> computers;

  const GameScreen({
    super.key,
    required this.players,
    this.computers = const {},
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late LudoGame game;

  final _rng = Random();

  /// True while the dice or a token is animating; input is ignored.
  bool _busy = false;

  /// Dice face shown while the dice is "rolling".
  int? _rollingFace;

  /// Token positions to display while a move is being animated.
  Map<PlayerColor, List<int>>? _display;

  /// Bumped on restart so in-flight animations stop touching new state.
  int _generation = 0;

  Timer? _diceTimer;

  /// True while a computer action is waiting to fire.
  bool _autoPending = false;

  bool get _isComputerTurn =>
      !game.isOver && widget.computers.contains(game.current);

  @override
  void initState() {
    super.initState();
    game = LudoGame(players: widget.players);
    _autoPlay();
  }

  @override
  void dispose() {
    _diceTimer?.cancel();
    super.dispose();
  }

  /// If it is a computer player's turn, roll or move for it after a short
  /// pause so the human can follow what happens.
  void _autoPlay() {
    if (!mounted || _busy || _autoPending || !_isComputerTurn) return;
    _autoPending = true;
    final gen = _generation;
    Future<void>.delayed(const Duration(milliseconds: 700), () {
      _autoPending = false;
      if (!mounted || gen != _generation || _busy || !_isComputerTurn) return;
      if (game.canRoll) {
        _roll();
      } else if (game.pendingRoll != null) {
        _move(game.current, chooseToken(game));
      }
    });
  }

  void _roll() {
    if (_busy || !game.canRoll) return;
    final gen = _generation;
    setState(() {
      _busy = true;
      _rollingFace = _rng.nextInt(6) + 1;
    });
    var ticks = 0;
    _diceTimer?.cancel();
    _diceTimer = Timer.periodic(const Duration(milliseconds: 70), (t) {
      if (!mounted || gen != _generation) {
        t.cancel();
        return;
      }
      ticks++;
      if (ticks < 9) {
        setState(() => _rollingFace = _rng.nextInt(6) + 1);
      } else {
        t.cancel();
        setState(() {
          _rollingFace = null;
          game.roll();
          _busy = false;
        });
        _autoPlay();
      }
    });
  }

  Future<void> _move(PlayerColor owner, int tokenIndex) async {
    if (_busy || owner != game.current) return;
    if (!game.legalMoves().contains(tokenIndex)) return;

    final gen = _generation;
    final before = {
      for (final e in game.tokens.entries) e.key: List<int>.of(e.value),
    };
    final from = before[owner]![tokenIndex];

    // The rules engine applies the whole move at once; the screen then walks
    // the token to its destination while showing the pre-move positions for
    // everything else (so a captured token stays put until the mover lands).
    setState(() {
      _busy = true;
      _display = before;
      game.move(tokenIndex);
    });

    final to = game.tokens[owner]![tokenIndex];
    final steps = from == yardProgress
        ? [0]
        : [for (var p = from + 1; p <= to; p++) p];

    for (final p in steps) {
      await Future<void>.delayed(const Duration(milliseconds: 160));
      if (!mounted || gen != _generation) return;
      setState(() => _display![owner]![tokenIndex] = p);
    }
    await Future<void>.delayed(const Duration(milliseconds: 150));
    if (!mounted || gen != _generation) return;
    setState(() {
      _display = null;
      _busy = false;
    });
    _autoPlay();
  }

  void _restart() {
    _diceTimer?.cancel();
    setState(() {
      _generation++;
      _busy = false;
      _autoPending = false;
      _rollingFace = null;
      _display = null;
      game = LudoGame(players: widget.players);
    });
    _autoPlay();
  }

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
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Leave room for the controls under the board, and never let
            // the board grow bigger than the window or 640px.
            const controlsHeight = 200.0;
            const padding = 12.0;
            final boardSize = [
              constraints.maxWidth - padding * 2,
              constraints.maxHeight - controlsHeight - padding * 2,
              640.0,
            ].reduce(min).clamp(200.0, 640.0).toDouble();

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(padding),
                  child: SizedBox(
                    width: boardSize,
                    height: boardSize,
                    child: _buildBoard(),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 160),
                      child: Center(child: _buildControls()),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBoard() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cell = constraints.maxWidth / 15;
        final tokenSize = cell * 0.8;
        final movable = (game.pendingRoll == null || _busy || _isComputerTurn)
            ? const <int>[]
            : game.legalMoves();
        final shown = _display ?? game.tokens;

        // Collect every token with its position so stacked tokens can be
        // nudged apart.
        final entries = <_TokenEntry>[];
        for (final color in game.players) {
          final list = shown[color]!;
          for (var i = 0; i < list.length; i++) {
            entries.add(_TokenEntry(color, i, list[i]));
          }
        }
        final seen = <String, int>{};

        final children = <Widget>[
          Positioned.fill(
            child: CustomPaint(
              painter: BoardPainter(active: widget.players.toSet()),
            ),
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
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeInOut,
              left: pos.col * cell - tokenSize / 2 + nudge,
              top: pos.row * cell - tokenSize / 2 - nudge,
              width: tokenSize,
              height: tokenSize,
              child: GestureDetector(
                onTap: () {
                  if (widget.computers.contains(e.color)) return;
                  _move(e.color, e.index);
                },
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
                    color: textColorOf(order[i]),
                    fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          FilledButton(onPressed: _restart, child: const Text('Play again')),
        ],
      );
    }

    final computerTurn = _isComputerTurn;
    final label = "${LudoGame.nameOf(game.current)}'s turn"
        '${computerTurn ? ' (computer)' : ''}';

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          label,
          style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: textColorOf(game.current)),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _DiceFace(
              value: _rollingFace ?? game.lastRoll,
              rolling: _rollingFace != null,
            ),
            const SizedBox(width: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: onColor(accent),
              ),
              onPressed:
                  (game.canRoll && !_busy && !computerTurn) ? _roll : null,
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
  final bool rolling;
  const _DiceFace({required this.value, this.rolling = false});

  @override
  Widget build(BuildContext context) {
    return AnimatedRotation(
      turns: rolling ? 0.04 : 0,
      duration: const Duration(milliseconds: 70),
      child: Container(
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
      ),
    );
  }
}
