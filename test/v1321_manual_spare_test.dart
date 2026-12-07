import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/manuals.dart';

/// 1.32.1: bí kíp pages go to schools not yet full; spare ones, and those
/// saved past a full school, turn into cống hiến.
List<String> _keys(HeroData h) => [
      for (final i in manualSkills(h.sect))
        for (final k in manualKindsFor(h.sect.skills[i])) manualKey(h.sect.skills[i].id, k),
    ];

void main() {
  test('drops skip full schools while one has room', () {
    final h = HeroData(name: 'B', hanh: Hanh.moc)..level = 99;
    final keys = _keys(h);
    final open = keys.last;
    for (final k in keys) {
      if (k != open) h.addManualPage(k, manualFullPages);
    }
    final coins = h.sectCoins;
    final rng = math.Random(1);
    for (var i = 0; i < 10; i++) {
      h.gainManualPage(rng);
    }
    expect(h.manualPagesOf(open), 10);
    expect(h.sectCoins, coins);
  });

  test('once all are full a page becomes cống hiến', () {
    final h = HeroData(name: 'B', hanh: Hanh.kim)..level = 99;
    for (final k in _keys(h)) {
      h.addManualPage(k, manualFullPages);
    }
    final coins = h.sectCoins;
    final line = h.gainManualPage(math.Random(2));
    expect(h.sectCoins, coins + sparePageCoins);
    expect(line, contains('cống hiến'));
    expect(_keys(h).every((k) => h.manualPagesOf(k) == manualFullPages), isTrue);
    // A bought page on a full school pays the same.
    h.addManualPage(_keys(h).first, 3);
    expect(h.sectCoins, coins + 4 * sparePageCoins);
    // Part of a batch fills, the rest turns.
    final g = HeroData(name: 'C', hanh: Hanh.kim)..addManualPage(_keys(h).first, 14);
    g.addManualPage(_keys(h).first, 3);
    expect(g.manualPagesOf(_keys(h).first), manualFullPages);
    expect(g.sectCoins, 2 * sparePageCoins);
  });

  test('a save with spare pages turns them once, with a notice', () {
    final h = HeroData(name: 'B', hanh: Hanh.thuy)..level = 99;
    final keys = _keys(h);
    final json = h.toJson();
    json['manual'] = [
      {keys[0]: 22, keys[1]: 15, keys[2]: 4},
      <String, int>{},
    ];
    final coins = h.sectCoins;
    final back = HeroData.fromJson(jsonDecode(jsonEncode(json)) as Map<String, dynamic>);
    expect(back.manualPagesOf(keys[0]), manualFullPages);
    expect(back.manualPagesOf(keys[2]), 4);
    expect(back.sectCoins, coins + 7 * sparePageCoins);
    expect(back.notices.any((n) => n.text.contains('7')), isTrue);
    final again = HeroData.fromJson(jsonDecode(jsonEncode(back.toJson())) as Map<String, dynamic>);
    expect(again.sectCoins, back.sectCoins, reason: 'only once');
  });
}
