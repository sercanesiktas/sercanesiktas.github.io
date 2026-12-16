import 'dart:math';
import 'models.dart';

export 'models.dart';

const int kTurnsPerTier = 10;
const int kPromotionThreshold = 55;

class GameEngine {
  final List<GameEvent> _events;
  final Random _rng;
  final Set<String> _used = {};
  String? _lastId;
  bool over = false;
  TurnResult? _finalResult;
  GameState state;

  /// Aynı olay havuzuyla sıfırdan yeni bir oyun.
  GameEngine restart() => GameEngine(_events, rng: _rng);

  GameEngine(List<GameEvent> events, {Random? rng, GameState? state})
      : _events = events,
        _rng = rng ?? Random(),
        state = state ?? GameState();

  /// Mevcut basamağın havuzundan, tükenene kadar tekrar etmeyen bir olay seçer.
  GameEvent nextEvent() {
    final pool = _events.where((e) => e.tier == state.tier).toList();
    if (pool.isEmpty) {
      throw StateError('Basamak ${state.tier} için olay yok');
    }
    var fresh = pool.where((e) => !_used.contains(e.id)).toList();
    if (fresh.isEmpty) {
      _used.removeAll(pool.map((e) => e.id));
      fresh = pool.length > 1 ? pool.where((e) => e.id != _lastId).toList() : pool;
    }
    final pick = fresh[_rng.nextInt(fresh.length)];
    _used.add(pick.id);
    _lastId = pick.id;
    return pick;
  }

  TurnResult choose(GameEvent event, int choiceIndex) {
    if (over) return _finalResult ?? TurnResult.dismissed;

    final choice = event.choices[choiceIndex];
    choice.effects.forEach((stat, delta) {
      state.stats[stat] = (state.stats[stat]! + delta).clamp(0, 100);
    });
    state.turn++;
    state.turnsInTier++;

    if (state.stats.values.any((v) => v <= 0)) {
      over = true;
      return _finalResult = TurnResult.dismissed;
    }

    final ready = state.turnsInTier >= kTurnsPerTier &&
        state.stats.values.every((v) => v >= kPromotionThreshold);
    if (!ready) return TurnResult.continued;

    if (state.tier >= kTierTitles.length - 1) {
      over = true;
      state.rankIndex = kFinalRank;
      return _finalResult = TurnResult.completed;
    }
    state.tier++;
    state.rankIndex = kTierRanks[state.tier];
    state.turnsInTier = 0;
    return TurnResult.promoted;
  }
}
