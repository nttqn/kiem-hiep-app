import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/gems.dart';
import 'package:kiem_hiep/core/gold_sets.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/items.dart';
import 'package:kiem_hiep/core/sects.dart';

HeroData _roundTrip(HeroData h) => HeroData.fromJson(jsonDecode(jsonEncode(h.toJson())) as Map<String, dynamic>);

HeroData _hero(Hanh hanh) {
  final h = HeroData(name: 'T', hanh: hanh);
  while (h.level < 70) {
    h.gainExp(h.expNeeded.toDouble());
  }
  return h;
}

void _wear(HeroData h, GoldSetDef set, int n) {
  for (final s in Slot.values.take(n)) {
    final it = makeGoldItem(set: set, slot: s, level: h.level, sect: h.sect, rng: math.Random(s.index));
    h.addItem(it);
    h.equipItem(it);
  }
  h.recompute();
}

void main() {
  test('Bích Hải gives Nội công, not hồi chiêu', () {
    final thuy = goldSetById['thuy']!;
    expect(thuy.two.containsKey(Bonus.cdr), isFalse);
    expect(thuy.two[Bonus.enePct], greaterThan(0));
    final a = _hero(Hanh.thuy)..recompute();
    final ene = a.stats.attrs[3];
    _wear(a, thuy, 2);
    expect(a.stats.attrs[3], greaterThan(ene));
  });

  test('bản mệnh bonus only for the own phase in full', () {
    final own = _hero(Hanh.kim);
    _wear(own, goldSetById['kim']!, 7);
    expect(goldSetBonuses(goldPieces(own.equip.values), Hanh.kim)[Bonus.skillDmg], goldOwnBonus[Bonus.skillDmg]);
    expect(goldSetBonuses(goldPieces(own.equip.values), Hanh.hoa)[Bonus.skillDmg], isNull);
    final six = _hero(Hanh.kim);
    _wear(six, goldSetById['kim']!, 6);
    expect(goldSetBonuses(goldPieces(six.equip.values), Hanh.kim)[Bonus.skillDmg], isNull);
  });

  test('Rã đồ gives back forge + Khai Quang shards and gems for lượng', () {
    final h = _hero(Hanh.tho);
    final it = makeGoldItem(set: goldSetById['thuy']!, slot: Slot.weapon, level: h.level, sect: h.sect, rng: math.Random(1))
      ..plus = 9
      ..star = 3
      ..glow = 2;
    it.gems[0] = Gem(Hanh.kim, 5);
    h.bag.add(it);
    expect(goldBreakShards(it), 40 + 30 + 60);
    h.gold = goldBreakFee - 1;
    expect(h.breakGold(it), 0); // short of lượng
    h.gold = goldBreakFee + 5;
    it.locked = true;
    expect(h.breakGold(it), 0); // locked
    it.locked = false;
    final gems = h.gemCount(Gem(Hanh.kim, 5));
    expect(h.breakGold(it), 130);
    expect((h.goldShards, h.gold, h.bag.contains(it)), (130, 5, false));
    expect(h.gemCount(Gem(Hanh.kim, 5)), gems + 1);
    // Worn pieces must come off first.
    final worn = makeGoldItem(set: goldSetById['tho']!, slot: Slot.hat, level: h.level, sect: h.sect, rng: math.Random(2));
    h.addItem(worn);
    h.equipItem(worn);
    h.gold = goldBreakFee;
    expect(h.breakGold(worn), 0);
    expect(_roundTrip(h).goldShards, 130);
  });
}
