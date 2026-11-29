import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/gear_sets.dart';
import 'package:kiem_hiep/core/gems.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/items.dart';

/// Ngọc theo người (1.28.0): putting on a saved set fills the incoming
/// pieces' empty sockets from the pieces taken off.
HeroData _roundTrip(HeroData h) => HeroData.fromJson(jsonDecode(jsonEncode(h.toJson())) as Map<String, dynamic>);

void main() {
  late HeroData h;
  late Item ringA, ringB, bootsA, bootsB;

  setUp(() {
    h = HeroData(name: 'G', hanh: Hanh.thuy)..level = 99;
    final rng = math.Random(4);
    Item piece(Slot s) => makeItem(slot: s, level: 99, rarity: Rarity.legend, sect: h.sect, rng: rng)..plus = maxPlus;
    ringA = piece(Slot.ring);
    bootsA = piece(Slot.boots);
    ringB = piece(Slot.ring);
    bootsB = piece(Slot.boots);
    // Set A wears full sockets, best gems mixed in.
    for (var i = 0; i < ringA.gems.length; i++) {
      ringA.gems[i] = Gem(Hanh.kim, i == 1 ? 8 : 5);
    }
    for (var i = 0; i < bootsA.gems.length; i++) {
      bootsA.gems[i] = const Gem(Hanh.thuy, 7);
    }
    h
      ..equipItem(ringA)
      ..equipItem(bootsA);
    h.saveGearSet(0);
    h
      ..equipItem(ringB)
      ..equipItem(bootsB);
    // Set B saved with no gems: the old pieces still hold theirs.
    for (final it in [ringA, bootsA]) {
      expect(it.gems.every((g) => g != null), isTrue);
    }
    h.saveGearSet(1);
    h.applyGearSet(0);
  });

  test('gems follow the wearer to a set without gems and back again', () {
    final ringGems = ringA.gems.toList(), bootsGems = bootsA.gems.toList();
    final power = h.power;
    final r = h.applyGearSet(1);
    expect(r.changed, 2);
    expect(r.gemsMoved, ringGems.length + bootsGems.length);
    expect(ringB.gems.whereType<Gem>().map((g) => g.key).toList()..sort(),
        ringGems.whereType<Gem>().map((g) => g.key).toList()..sort());
    expect(ringA.gems.every((g) => g == null), isTrue);
    expect(bootsA.gems.every((g) => g == null), isTrue);
    expect(h.gemBag, isEmpty); // nothing spilled
    final back = h.applyGearSet(0);
    expect(back.gemsMoved, r.gemsMoved);
    expect(ringB.gems.every((g) => g == null), isTrue);
    expect(h.power, power);
  });

  test('a set with gems of its own keeps them; fewer sockets take the best', () {
    ringB.gems[0] = const Gem(Hanh.hoa, 3);
    final r = h.applyGearSet(1);
    expect(ringB.gems[0]!.key, const Gem(Hanh.hoa, 3).key);
    // ringB had one socket taken: one of ringA's gems stays behind, a low one.
    final left = ringA.gems.whereType<Gem>().toList();
    expect(left, hasLength(1));
    expect(left.single.tier, 5);
    expect(ringB.gems.whereType<Gem>().where((g) => g.tier == 8), hasLength(1));
    expect(r.gemsMoved, ringB.gems.length - 1 + bootsB.gems.length);
  });

  test('the switch turns it off, and is saved', () {
    h.gearSetGems = false;
    final r = h.applyGearSet(1);
    expect(r.changed, 2);
    expect(r.gemsMoved, 0);
    expect(ringB.gems.every((g) => g == null), isTrue);
    expect(_roundTrip(h).gearSetGems, isFalse);
    h.gearSetGems = true;
    expect(_roundTrip(h).gearSetGems, isTrue);
    expect(h.toJson().containsKey('gsg'), isFalse);
  });
}

