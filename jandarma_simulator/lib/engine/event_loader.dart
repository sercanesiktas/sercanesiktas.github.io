import 'dart:convert';
import 'package:flutter/services.dart';
import 'models.dart';

Stat _stat(String name) => Stat.values.byName(name);

GameEvent _parseEvent(Map<String, dynamic> j) => GameEvent(
      id: j['id'] as String,
      tier: j['tier'] as int,
      text: j['text'] as String,
      choices: [
        for (final c in j['choices'] as List)
          Choice(
            text: c['text'] as String,
            effects: {
              for (final e in (c['effects'] as Map<String, dynamic>).entries)
                _stat(e.key): e.value as int,
            },
          ),
      ],
    );

Future<List<GameEvent>> loadEvents(AssetBundle bundle) async {
  final events = <GameEvent>[];
  for (var t = 0; t < kTierTitles.length; t++) {
    final raw = await bundle.loadString('assets/events/tier$t.json');
    for (final j in jsonDecode(raw) as List) {
      events.add(_parseEvent(j as Map<String, dynamic>));
    }
  }
  return events;
}
