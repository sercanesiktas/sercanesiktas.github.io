import 'package:flutter/material.dart';
import '../data/save_store.dart';
import '../engine/game_engine.dart';
import '../l10n/tr.dart';
import 'game_screen.dart';
import 'theme.dart';

class HomeScreen extends StatefulWidget {
  final List<GameEvent> events;
  final SaveStore store;
  const HomeScreen({super.key, required this.events, required this.store});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  GameState? _saved;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final s = await widget.store.load();
    if (mounted) setState(() { _saved = s; _loaded = true; });
  }

  Future<void> _start(GameState? state) async {
    final engine = GameEngine(widget.events, state: state);
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => GameScreen(engine: engine, store: widget.store)));
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.shield, size: 96, color: kGold),
                  const SizedBox(height: 16),
                  Text(kAppName,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: kGold, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(kTagline,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 40),
                  if (_loaded && _saved != null) ...[
                    FilledButton(
                        onPressed: () => _start(_saved),
                        child: const Text(kContinue)),
                    const SizedBox(height: 12),
                  ],
                  _saved == null
                      ? FilledButton(
                          onPressed: () => _start(null),
                          child: const Text(kNewGame))
                      : OutlinedButton(
                          onPressed: () async {
                            await widget.store.clear();
                            await _start(null);
                          },
                          child: const Text(kNewGame)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
