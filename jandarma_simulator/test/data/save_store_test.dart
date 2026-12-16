import 'package:flutter_test/flutter_test.dart';
import 'package:jandarma_simulator/data/save_store.dart';
import 'package:jandarma_simulator/engine/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('round trip keeps state', () async {
    final s = GameState(tier: 2, rankIndex: 4, turn: 17, turnsInTier: 3, stats: {
      Stat.trust: 61,
      Stat.order: 47,
      Stat.morale: 80,
      Stat.standing: 12,
    });
    final store = SaveStore();
    await store.save(s);
    final loaded = await store.load();
    expect(loaded, isNotNull);
    expect(loaded!.tier, 2);
    expect(loaded.rankIndex, 4);
    expect(loaded.turn, 17);
    expect(loaded.turnsInTier, 3);
    expect(loaded.stats, s.stats);
  });

  test('corrupt json returns null', () async {
    SharedPreferences.setMockInitialValues({'save_v1': '{not json'});
    expect(await SaveStore().load(), isNull);
  });

  test('missing key returns null', () async {
    expect(await SaveStore().load(), isNull);
  });

  test('out-of-range values return null', () async {
    SharedPreferences.setMockInitialValues(
        {'save_v1': '{"tier":99,"rankIndex":1,"turn":0,"turnsInTier":0,"stats":{}}'});
    expect(await SaveStore().load(), isNull);
  });

  test('clear removes the save', () async {
    final store = SaveStore();
    await store.save(GameState());
    await store.clear();
    expect(await store.load(), isNull);
  });
}
