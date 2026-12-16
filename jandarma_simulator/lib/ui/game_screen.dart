import 'package:flutter/material.dart';
import '../data/save_store.dart';
import '../engine/game_engine.dart';
import '../l10n/tr.dart';
import 'end_screen.dart';
import 'theme.dart';

class GameScreen extends StatefulWidget {
  final GameEngine engine;
  final SaveStore store;
  const GameScreen({super.key, required this.engine, required this.store});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late GameEvent _event;

  GameEngine get _engine => widget.engine;

  @override
  void initState() {
    super.initState();
    _event = _engine.nextEvent();
  }

  Future<void> _choose(int i) async {
    final result = _engine.choose(_event, i);
    final navigator = Navigator.of(context);
    if (result == TurnResult.dismissed || result == TurnResult.completed) {
      await widget.store.clear();
      if (!mounted) return;
      navigator.pushReplacement(MaterialPageRoute(
          builder: (_) => EndScreen(
                completed: result == TurnResult.completed,
                engine: _engine,
                store: widget.store,
              )));
      return;
    }
    await widget.store.save(_engine.state);
    if (!mounted) return;
    if (result == TurnResult.promoted) {
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text(kPromotedTitle),
          content: Text(
              '${kRanks[_engine.state.rankIndex]} · ${kTierTitles[_engine.state.tier]}'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context), child: const Text(kOk))
          ],
        ),
      );
      if (!mounted) return;
    }
    setState(() => _event = _engine.nextEvent());
  }

  @override
  Widget build(BuildContext context) {
    final s = _engine.state;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text('${kRanks[s.rankIndex]} · ${kTierTitles[s.tier]}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final stat in Stat.values)
                    _StatBar(stat: stat, value: s.stats[stat]!),
                  const SizedBox(height: 16),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween(
                                  begin: const Offset(0.08, 0), end: Offset.zero)
                              .animate(anim),
                          child: child,
                        ),
                      ),
                      child: SingleChildScrollView(
                        key: ValueKey(
                            '${_event.id}-${s.turn}'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Text(_event.text,
                                    style:
                                        Theme.of(context).textTheme.titleMedium),
                              ),
                            ),
                            const SizedBox(height: 12),
                            for (var i = 0; i < _event.choices.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: FilledButton.tonal(
                                  onPressed: () => _choose(i),
                                  style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.all(16),
                                      alignment: Alignment.centerLeft),
                                  child: Text(_event.choices[i].text,
                                      textAlign: TextAlign.left),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatBar extends StatelessWidget {
  final Stat stat;
  final int value;
  const _StatBar({required this.stat, required this.value});

  @override
  Widget build(BuildContext context) {
    final color = value < 25
        ? Colors.redAccent
        : value < 55
            ? Colors.orangeAccent
            : kGold;
    return Padding(
      key: Key('stat-${stat.name}'),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
              width: 140,
              child: Text(kStatLabels[stat.name]!,
                  style: const TextStyle(fontSize: 13))),
          Expanded(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: value / 100),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOut,
              builder: (_, v, __) => ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                    value: v, minHeight: 10, color: color,
                    backgroundColor: Colors.white12),
              ),
            ),
          ),
          SizedBox(
              width: 36,
              child: Text('$value',
                  textAlign: TextAlign.right,
                  style: const TextStyle(fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }
}
