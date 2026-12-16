import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jandarma_simulator/engine/event_loader.dart';
import 'package:jandarma_simulator/engine/models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every tier has at least 12 events', () async {
    final events = await loadEvents(rootBundle);
    for (var t = 0; t < kTierTitles.length; t++) {
      expect(events.where((e) => e.tier == t).length, greaterThanOrEqualTo(12),
          reason: 'tier $t');
    }
  });

  test('every event has 2-3 choices and non-empty effects', () async {
    final events = await loadEvents(rootBundle);
    for (final e in events) {
      expect(e.choices.length, inInclusiveRange(2, 3), reason: e.id);
      for (final c in e.choices) {
        expect(c.effects, isNotEmpty, reason: e.id);
        expect(c.text, isNotEmpty);
      }
    }
  });

  test('ids are unique', () async {
    final events = await loadEvents(rootBundle);
    expect(events.map((e) => e.id).toSet().length, events.length);
  });
}
