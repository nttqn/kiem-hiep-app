import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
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

  test('Đổi bộ keeps the piece, free 7 times then costs shards', () {
    final h = _hero(Hanh.tho);
    _wear(h, goldSetById['thuy']!, 7);
    h.goldShards = 15;
    final w = h.equip[Slot.weapon]!
      ..plus = 9
      ..star = 3
      ..glow = 2;
    final out = h.swapGold(w, goldSetById['tho']!)!;
    expect(h.equip[Slot.weapon], same(out));
    expect((out.set, out.plus, out.star, out.glow, out.level), ('tho', 9, 3, 2, w.level));
    expect(out.bonus, w.bonus);
    expect(out.name.startsWith('Trấn Nhạc'), isTrue);
    expect(h.swapGold(out, goldSetById['tho']!), isNull); // same set
    for (final s in Slot.values.skip(1)) {
      h.swapGold(h.equip[s]!, goldSetById['tho']!);
    }
    expect((h.goldSwaps, h.goldShards, h.goldSwapPrice), (7, 15, goldSwapCost));
    expect(h.swapGold(h.equip[Slot.hat]!, goldSetById['kim']!), isNotNull);
    expect(h.goldShards, 5);
    expect(h.swapGold(h.equip[Slot.ring]!, goldSetById['kim']!), isNull); // short
    expect(_roundTrip(h).goldSwaps, 8);
    expect(_hero(Hanh.kim).toJson().containsKey('gsw'), isFalse);
  });
}
