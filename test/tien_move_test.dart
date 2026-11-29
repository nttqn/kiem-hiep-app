import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/items.dart';
import 'package:kiem_hiep/core/star_up.dart';
import 'package:kiem_hiep/core/tien_khi.dart';

/// Đổi cả cường hóa và Tiên phẩm (1.28.0): Tiên phẩm swaps along with the
/// + and stars; no Tiên Ngọc is lost or asked, the fee is gold.
void main() {
  late HeroData h;
  late Item a, b;

  setUp(() {
    h = HeroData(name: 'T', hanh: Hanh.kim)
      ..level = 99
      ..gold = 999999999
      ..starStones = 9999
      ..tienJade = 7;
    final rng = math.Random(2);
    Item piece() => makeItem(slot: Slot.ring, level: 99, rarity: Rarity.legend, sect: h.sect, rng: rng);
    a = piece()
      ..plus = maxPlus
      ..star = 5
      ..tien = 3;
    b = piece()..plus = 4;
    h.equipItem(a);
    h.bag.add(b);
  });

  test('phẩm, + and stars all move; Tiên Ngọc untouched; gold fee', () {
    final sunk = tienJadeSunk([a, b]);
    final fee = h.starMoveGoldTotal(a, b, withPlus: true);
    expect(tienMoveGold(a, b), ((tienGoldCost(1) + tienGoldCost(2) + tienGoldCost(3)) * tienMoveFeePct).round());
    expect(fee, starMoveGold(a, b) + plusMoveGold(a, b) + tienMoveGold(a, b));
    final gold = h.gold;
    expect(h.moveStars(a, b, withPlus: true), isTrue);
    expect([a.plus, a.star, a.tien], [4, 0, 0]);
    expect([b.plus, b.star, b.tien], [maxPlus, 5, 3]);
    expect(h.gold, gold - fee);
    expect(h.tienJade, 7);
    expect(tienJadeSunk([a, b]), sunk);
  });

  test('stars only leaves phẩm where it is', () {
    b.plus = maxPlus;
    expect(h.moveStars(a, b), isTrue);
    expect(b.star, 5);
    expect(a.tien, 3);
    expect(b.tien, 0);
  });

  test('two pieces differing only in phẩm can swap it', () {
    b
      ..plus = maxPlus
      ..star = 5;
    expect(h.starMoveTargets(a), isEmpty);
    expect(h.starMoveTargets(a, withPlus: true), [b]);
    expect(h.starMoveBlock(a, b, withPlus: true), isNull);
    expect(h.moveStars(a, b, withPlus: true), isTrue);
    expect([a.tien, b.tien], [0, 3]);
    expect(h.starMoveBlock(a, b, withPlus: true), isNull);
    b.tien = 0;
    expect(h.starMoveBlock(a, b, withPlus: true), StarMoveBlock.noStars);
  });
}
