import 'package:flutter/material.dart';

import 'game/board.dart';
import 'ui/game_screen.dart';

void main() => runApp(const LudoApp());

class LudoApp extends StatelessWidget {
  const LudoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ludo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // 2 players sit opposite each other; 3 and 4 fill in clockwise.
  static const _setups = <int, List<PlayerColor>>{
    2: [PlayerColor.red, PlayerColor.yellow],
    3: [PlayerColor.red, PlayerColor.green, PlayerColor.yellow],
    4: [
      PlayerColor.red,
      PlayerColor.green,
      PlayerColor.yellow,
      PlayerColor.blue,
    ],
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Ludo',
                  style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Pass-and-play on one device'),
              const SizedBox(height: 32),
              for (final entry in _setups.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: SizedBox(
                    width: 220,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => GameScreen(players: entry.value),
                        ),
                      ),
                      child: Text('${entry.key} players'),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
