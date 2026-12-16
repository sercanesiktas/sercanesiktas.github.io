enum Stat { trust, order, morale, standing }

/// Rütbe sırası (Asteğmen → Tuğgeneral).
const List<String> kRanks = [
  'Asteğmen',
  'Teğmen',
  'Üsteğmen',
  'Yüzbaşı',
  'Binbaşı',
  'Yarbay',
  'Albay',
  'Tuğgeneral',
];

/// Her basamağın (tier) görev adı.
const List<String> kTierTitles = [
  'Karakol Komutanı',
  'İlçe Jandarma Komutanı',
  'Şube Müdürü',
  'İl Jandarma Komutan Yardımcısı',
  'İl Jandarma Komutanı',
];

/// Her basamakta başlanan rütbenin kRanks içindeki indeksi.
const List<int> kTierRanks = [1, 3, 4, 5, 6];

/// Tamamlanınca ulaşılan rütbe (Tuğgeneral).
const int kFinalRank = 7;

class Choice {
  final String text;
  final Map<Stat, int> effects;
  const Choice({required this.text, required this.effects});
}

class GameEvent {
  final String id;
  final int tier;
  final String text;
  final List<Choice> choices;
  const GameEvent({
    required this.id,
    required this.tier,
    required this.text,
    required this.choices,
  });
}

class GameState {
  int tier;
  int rankIndex;
  int turn;
  int turnsInTier;
  Map<Stat, int> stats;

  GameState({
    this.tier = 0,
    int? rankIndex,
    this.turn = 0,
    this.turnsInTier = 0,
    Map<Stat, int>? stats,
  })  : rankIndex = rankIndex ?? kTierRanks[0],
        stats = stats ?? {for (final s in Stat.values) s: 50};
}

enum TurnResult { continued, promoted, dismissed, completed }
