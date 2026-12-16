import 'package:flutter/material.dart';
import '../data/save_store.dart';
import '../engine/game_engine.dart';
import '../l10n/tr.dart';
import 'game_screen.dart';
import 'theme.dart';

class EndScreen extends StatelessWidget {
  final bool completed;
  final GameEngine engine;
  final SaveStore store;
  const EndScreen(
      {super.key,
      required this.completed,
      required this.engine,
      required this.store});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(completed ? Icons.military_tech : Icons.report_problem,
                    size: 96, color: completed ? kGold : Colors.redAccent),
                const SizedBox(height: 16),
                Text(completed ? kCompletedTitle : kDismissedTitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Text(completed ? kCompletedBody : kDismissedBody,
                    textAlign: TextAlign.center),
                const SizedBox(height: 8),
                Text('${engine.state.turn} turda · ${kRanks[engine.state.rankIndex]}',
                    style: const TextStyle(color: kGold)),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                          builder: (_) => GameScreen(
                              engine: engine.restart(), store: store))),
                  child: const Text(kRestart),
                ),
                const SizedBox(height: 10),
                TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(kHome)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
