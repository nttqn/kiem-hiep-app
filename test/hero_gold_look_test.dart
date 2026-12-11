import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/costumes.dart';
import 'package:kiem_hiep/core/gold_sets.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/items.dart';
import 'package:kiem_hiep/core/sects.dart';
import 'package:kiem_hiep/render/art_figures.dart';

/// [n] pieces of the Hỏa Hoàng Kim set, one per slot.
Map<Slot, Item> _gold(int n) => {
      for (final s in Slot.values.take(n))
        s: makeGoldItem(set: goldSetById['hoa']!, slot: s, level: 70, sect: sectOf(Hanh.hoa), rng: math.Random(s.index)),
    };

void main() {
  test('the Hoàng Kim sprite needs all 7 pieces of one set', () {
    expect(HeroGear.of(_gold(7)).goldSet, isTrue);
    expect(HeroGear.of(_gold(6)).goldSet, isFalse);
    expect(heroLook(Hanh.hoa, gear: HeroGear.of(_gold(7))).goldSet, isTrue);
  });

  test('an outfit keeps the Hoàng Kim sheet (only its cloth is recoloured)', () {
    final look = heroLook(Hanh.hoa, gear: HeroGear.of(_gold(7)), costume: costumes.first);
    expect(look.goldSet, isTrue);
  });
}
