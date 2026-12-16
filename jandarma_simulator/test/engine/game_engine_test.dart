import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:jandarma_simulator/engine/game_engine.dart';
import 'package:jandarma_simulator/engine/models.dart';

GameEvent ev(String id, int tier, Map<Stat, int> fx) => GameEvent(
      id: id,
      tier: tier,
      text: id,
      choices: [Choice(text: 'a', effects: fx), Choice(text: 'b', effects: fx)],
    );

GameEngine engine(Map<Stat, int> fx, {int tiers = 5, int perTier = 2}) {
  final events = [
    for (var t = 0; t < tiers; t++)
      for (var i = 0; i < perTier; i++) ev('e$t-$i', t, fx),
  ];
  return GameEngine(events, rng: Random(1));
}

void main() {
  test('starts as Teğmen at tier 0 with all stats 50', () {
    final e = engine({Stat.trust: 1});
    expect(e.state.tier, 0);
    expect(kRanks[e.state.rankIndex], 'Teğmen');
    expect(e.state.stats.values.every((v) => v == 50), isTrue);
  });

  test('effects are clamped to 0..100', () {
    final e = engine({Stat.trust: 500, Stat.order: -30});
    final r = e.choose(e.nextEvent(), 0);
    expect(e.state.stats[Stat.trust], 100);
    expect(e.state.stats[Stat.order], 20); // 50-30
    expect(r, TurnResult.continued);
  });

  test('any stat at 0 returns dismissed exactly once', () {
    final e = engine({Stat.trust: -50, Stat.order: -50});
    final r = e.choose(e.nextEvent(), 0);
    expect(r, TurnResult.dismissed);
    expect(e.state.stats[Stat.trust], 0);
    expect(e.state.stats[Stat.order], 0);
    expect(e.over, isTrue);
    // sonraki çağrı yeni bir sonuç üretmez
    expect(e.choose(e.nextEvent(), 0), TurnResult.dismissed);
    expect(e.state.turn, 1);
  });

  test('promotes after 10 turns when all stats >= 55 and advances tier and rank',
      () {
    final e = engine({Stat.trust: 1, Stat.order: 1, Stat.morale: 1, Stat.standing: 1});
    // başlangıç 50; 10 tur * 1 = 60 >= 55
    TurnResult? last;
    for (var i = 0; i < 10; i++) {
      last = e.choose(e.nextEvent(), 0);
    }
    expect(last, TurnResult.promoted);
    expect(e.state.tier, 1);
    expect(kRanks[e.state.rankIndex], 'Yüzbaşı');
  });

  test('does not promote when a stat stays below 55', () {
    final e = engine({Stat.trust: 5});
    for (var i = 0; i < 12; i++) {
      expect(e.choose(e.nextEvent(), 0), TurnResult.continued);
    }
    expect(e.state.tier, 0);
  });

  test('at final tier promotion returns completed', () {
    final e = engine({Stat.trust: 1, Stat.order: 1, Stat.morale: 1, Stat.standing: 1});
    e.state.tier = 4;
    e.state.rankIndex = kTierRanks[4];
    TurnResult? last;
    for (var i = 0; i < 10; i++) {
      last = e.choose(e.nextEvent(), 0);
    }
    expect(last, TurnResult.completed);
    expect(e.over, isTrue);
    expect(kRanks[e.state.rankIndex], 'Tuğgeneral');
    expect(e.state.tier, 4);
  });

  test('nextEvent reuses events when tier pool is exhausted', () {
    final e = engine({Stat.trust: 0}, perTier: 2);
    final ids = {for (var i = 0; i < 6; i++) e.nextEvent().id};
    expect(ids.length, lessThanOrEqualTo(2));
    expect(ids, isNotEmpty);
  });

  test('nextEvent only returns events of the current tier', () {
    final e = engine({Stat.trust: 0});
    for (var i = 0; i < 5; i++) {
      expect(e.nextEvent().tier, 0);
    }
  });
}
