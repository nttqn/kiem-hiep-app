import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/items.dart';
import 'package:kiem_hiep/core/tien_khi.dart';

/// Hoàn Tiên phẩm (1.28.1): a piece's phẩm comes off for 70% of its Tiên
/// Ngọc, no gold, and the rest of the piece stays as it was.
void main() {
  test('Tiên 6 + two Tiên 5 give back 64 of 95 Tiên Ngọc', () {
    final h = HeroData(name: 'R', hanh: Hanh.thuy)
      ..level = 99
      ..tienJade = 3;
    final rng = math.Random(7);
    Item piece(Slot s, int tien) =>
        makeItem(slot: s, level: 99, rarity: Rarity.legend, sect: h.sect, rng: rng)
          ..plus = maxPlus
          ..star = 5
          ..tien = tien;
    final weapon = piece(Slot.weapon, 6), ring = piece(Slot.ring, 5), amulet = piece(Slot.amulet, 5);
    h.bag.addAll([weapon, ring, amulet]);
    expect(tienJadeSunk(h.bag), 95);
    expect([tienRefundJade(weapon), tienRefundJade(ring)], [28, 18]);
    final gold = h.gold;
    for (final it in [weapon, ring, amulet]) {
      expect(h.refundTien(it), isTrue);
    }
    expect(h.tienJade, 3 + 28 + 18 + 18);
    expect(h.gold, gold);
    expect(tienJadeSunk(h.bag), 0);
    expect([weapon.plus, weapon.star], [maxPlus, 5]);
    expect(h.refundTien(weapon), isFalse);
    expect(h.tienJade, 67);
    final back = HeroData.fromJson(jsonDecode(jsonEncode(h.toJson())) as Map<String, dynamic>);
    expect(back.tienJade, 67);
  });
}
