@Tags(['sim'])
library;

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/arena.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/items.dart';
import 'package:kiem_hiep/core/world.dart';

/// Lôi đài by sect (arenaSectHp and arenaRivalSectDmg in core/arena.dart).
/// Run: flutter test test/arena_sect_sim_test.dart --run-skipped -t sim

HeroData _hero(Hanh hanh, int level, int g) {
  final h = HeroData(name: 'Sim', hanh: hanh);
  final rng = math.Random(level * 7 + g);
  while (h.level < level) {
    h.gainExp(h.expNeeded.toDouble());
  }
  for (final s in Slot.values) {
    h.addItem(makeItem(slot: s, level: level, rarity: Rarity.rare, sect: h.sect, rng: rng));
  }
  h.autoSpend();
  h.autoLearn();
  h.autoEquip();
  h.hpPots = 50;
  h.mpPots = 50;
  h.recompute();
  return h;
}

bool _duel(Hanh hh, int lv, Hanh rh, int s) {
  final h = _hero(hh, lv, s);
  final rival = ArenaRival(name: 'Đối thủ', hanh: rh, level: h.level, rebirths: 0, power: h.power);
  final w = World.dungeon(h, arenaDef(rival), seed: s * 13 + rh.index * 3 + lv)..auto = true;
  var won = false;
  while (!w.finished) {
    w.update(1 / 30);
    for (final e in w.events) {
      if (e.kind == EvKind.cleared) won = true;
    }
    w.events.clear();
  }
  return won;
}

/// Win rate for hero sect [hh] (rival null: all), or against rival [rh].
double _rate({Hanh? hh, Hanh? rh}) {
  var w = 0, n = 0;
  for (final lv in const [40, 60, 80, 99]) {
    for (final a in hh == null ? Hanh.values : [hh]) {
      for (final b in rh == null ? Hanh.values : [rh]) {
        for (var s = 0; s < (hh == null || rh == null ? 4 : 1); s++) {
          if (_duel(a, lv, b, s)) w++;
          n++;
        }
      }
    }
  }
  return w / n;
}

void main() {
  // State 2026-11-29 (lv 40/60/80/99, 80 duels a line, autopilot at even
  // lực chiến), win rate of the hero as each sect / against each sect's
  // challenger: Kim 39/54, Mộc 50/49, Thủy 53/45, Hỏa 50/43, Thổ 50/44%.
  // Before arenaSectHp, as hero Kim
  // 90%, Mộc 20%, Thủy 87%, Hỏa 7%, Thổ 100%. The lists were found by
  // bisecting each value toward 45% (rival dmg first, then hero HP, twice).
  test('Lôi đài: every sect wins and loses even duels alike', () {
    for (final h in Hanh.values) {
      final a = _rate(hh: h), b = _rate(rh: h);
      // ignore: avoid_print
      print('${h.label}: as hero ${(a * 100).round()}%, against ${(b * 100).round()}%');
      expect(a, inInclusiveRange(0.25, 0.65), reason: '${h.label} as hero');
      expect(b, inInclusiveRange(0.25, 0.65), reason: '${h.label} as challenger');
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
