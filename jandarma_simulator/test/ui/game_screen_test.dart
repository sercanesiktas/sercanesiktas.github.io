import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jandarma_simulator/data/save_store.dart';
import 'package:jandarma_simulator/engine/game_engine.dart';
import 'package:jandarma_simulator/ui/game_screen.dart';
import 'package:jandarma_simulator/ui/home_screen.dart';
import 'package:jandarma_simulator/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

GameEvent ev(String id, Map<Stat, int> fx, {int tier = 0}) => GameEvent(
    id: id,
    tier: tier,
    text: 'Olay $id',
    choices: [Choice(text: 'Seç-$id', effects: fx), Choice(text: 'Diğer-$id', effects: fx)]);

Widget app(Widget home) => MaterialApp(theme: buildTheme(), home: home);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('choosing an option updates stat bars and shows next event',
      (t) async {
    final events = [ev('a', {Stat.trust: 10}), ev('b', {Stat.trust: 10})];
    final engine = GameEngine(events, rng: Random(1));
    await t.pumpWidget(app(GameScreen(engine: engine, store: SaveStore())));
    await t.pumpAndSettle();
    expect(find.text('Teğmen · Karakol Komutanı'), findsOneWidget);
    expect(find.byKey(const Key('stat-trust')), findsOneWidget);
    expect(find.text('50'), findsNWidgets(4));
    final first = engine.state.turn;
    await t.tap(find.textContaining('Seç-').first);
    await t.pumpAndSettle();
    expect(engine.state.turn, first + 1);
    expect(find.text('60'), findsOneWidget);
    expect(find.textContaining('Olay '), findsOneWidget);
  });

  testWidgets('dismissal shows end screen with restart button', (t) async {
    final engine = GameEngine([ev('a', {Stat.trust: -80})], rng: Random(1));
    await t.pumpWidget(app(GameScreen(engine: engine, store: SaveStore())));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Seç-'));
    await t.pumpAndSettle();
    expect(find.text('Görevden Alındın'), findsOneWidget);
    expect(find.text('Yeniden Başla'), findsOneWidget);
  });

  testWidgets('continue button loads saved game', (t) async {
    final store = SaveStore();
    await store.save(GameState(tier: 1, rankIndex: 3, turn: 12, turnsInTier: 2));
    await t.pumpWidget(app(HomeScreen(
        events: [ev('x', {Stat.trust: 1}, tier: 1)], store: store)));
    await t.pumpAndSettle();
    await t.tap(find.text('Devam Et'));
    await t.pumpAndSettle();
    expect(find.text('Yüzbaşı · İlçe Jandarma Komutanı'), findsOneWidget);
  });

  testWidgets('no save hides continue button', (t) async {
    await t.pumpWidget(app(HomeScreen(
        events: [ev('x', {Stat.trust: 1})], store: SaveStore())));
    await t.pumpAndSettle();
    expect(find.text('Devam Et'), findsNothing);
    expect(find.text('Yeni Oyun'), findsOneWidget);
  });
}
