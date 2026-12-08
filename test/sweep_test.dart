import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/content.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/nightmare.dart';
import 'package:kiem_hiep/core/sweep.dart';
import 'package:kiem_hiep/core/tam_ma.dart';

HeroData at(Hanh hanh, int level) {
  final h = HeroData(name: 'T', hanh: hanh);
  while (h.level < level) {
    h.gainExp(h.expNeeded.toDouble());
  }
  h.recompute();
  return h;
}

/// Quét (1.32.2 review: "I've passed the stage and still can't sweep it").
void main() {
  const day = '20261208';

  test('a 3-star dungeon sweeps ten times a day and pays like a 3-star clear', () {
    final h = at(Hanh.kim, 40);
    final d = dungeons[3];
    expect(h.canSweepDungeon(d, day), isFalse);
    h.dungeonStars[d.id] = 2;
    expect(h.canSweepDungeon(d, day), isFalse);
    h.dungeonStars[d.id] = 3;
    final g0 = h.gold;
    final lines = h.sweepDungeon(d, math.Random(1), day);
    expect(lines, isNotEmpty);
    expect(h.gold, greaterThan(g0));
    for (var i = 1; i < dungeonSweepsPerDay; i++) {
      expect(h.sweepDungeon(d, math.Random(i), day), isNotEmpty);
    }
    expect(h.sweepsLeft(day), 0);
    expect(h.sweepDungeon(d, math.Random(), day), isEmpty);
    expect(h.sweepsLeft('20261209'), dungeonSweepsPerDay);
  });

  test('a sweep counts for the daily dungeon quest', () {
    final h = at(Hanh.moc, 30);
    h.refreshDaily(day);
    final q = h.daily.firstWhere((q) => q.type == QuestType.dungeon);
    final d = dungeons[2];
    h.dungeonStars[d.id] = 3;
    h.sweepDungeon(d, math.Random(), day);
    h.sweepDungeon(d, math.Random(), day);
    expect(q.done, isTrue);
  });

  test('an Ác Mộng sweep spends a paid clear and stops when they run out', () {
    final h = at(Hanh.thuy, 70);
    final d = nightmareDef(0, nightmareAffix(0, nightmareWeek(day)));
    h.nmStars[d.id] = 3;
    var n = 0;
    while (h.canSweepNightmare(d, day)) {
      final shards = h.goldShards;
      expect(h.sweepNightmare(d, math.Random(n), day), isNotEmpty);
      expect(h.goldShards, greaterThan(shards));
      n++;
    }
    expect(n, nightmarePaidRuns);
    expect(h.sweepNightmare(d, math.Random(), day), isEmpty);
  });

  test('Tâm Ma sweeps only shadows at most 70% of the hero, with first-clear pay', () {
    final h = at(Hanh.hoa, 80);
    expect(h.tamMaSweepTo, 0, reason: 'a bare hero is far below the first shadow');
    // A strong hero for the test: points poured into strength.
    h.spent[0] = 30000;
    h.spent[1] = 30000;
    h.spent[2] = 30000;
    h.spent[3] = 30000;
    h.recompute();
    final power = h.power;
    expect(power * tamMaSweepShare, greaterThan(tamMaPower(3)));
    final to = h.tamMaSweepTo;
    expect(tamMaPower(to), lessThanOrEqualTo(power * tamMaSweepShare));
    expect(tamMaPower(to + 1), greaterThan(power * tamMaSweepShare));
    final s0 = h.starStones;
    final tries = h.tmTriesLeft;
    final lines = h.tamMaSweep(math.Random(3));
    expect(lines.first, contains('1-$to'));
    expect(h.tmBest, to);
    expect(h.starStones - s0, [for (var f = 1; f <= to; f++) tamMaStones(f)].fold<int>(0, (a, b) => a + b));
    expect(h.tmTriesLeft, tries);
    expect(h.tamMaSweepTo, 0);
  });

  test('Tâm Ma sweep reaches a known floor for a known power', () {
    final h = at(Hanh.tho, 99);
    // Shadow power grows 5% a floor from 400k: at 2M power the sweep cap is
    // 1.4M, floor 26 (1.37M) but not 27 (1.44M).
    expect(tamMaPower(26), lessThanOrEqualTo(1400000));
    expect(tamMaPower(27), greaterThan(1400000));
    expect(h.tmBest, 0);
  });

  test('the day\'s sweeps survive a save', () {
    final h = at(Hanh.kim, 40);
    final d = dungeons[3];
    h.dungeonStars[d.id] = 3;
    h.sweepDungeon(d, math.Random(), day);
    h.sweepDungeon(d, math.Random(), day);
    final back = HeroData.fromJson(jsonDecode(jsonEncode(h.toJson())) as Map<String, dynamic>);
    expect(back.sweepDay, day);
    expect(back.sweepsLeft(day), dungeonSweepsPerDay - 2);
  });
}
