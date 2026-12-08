import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/mount_stars.dart';
import 'package:kiem_hiep/core/mounts.dart';
import 'package:kiem_hiep/core/sects.dart';

HeroData _hero() => HeroData(name: 'T', hanh: Hanh.kim)
  ..level = 60
  ..gold = 100000000;

void main() {
  final kylan = mountById['kylan']!;

  test('stars need level 10, Mã Hồn and gold, and stop at 5', () {
    final h = _hero()..mountLevels[kylan.id] = 9;
    expect(h.mountStarBlock(kylan), MountStarBlock.level);
    h.mountLevels[kylan.id] = maxMountLevel;
    expect(h.mountStarBlock(kylan), MountStarBlock.souls);
    h.mountSouls = mountStarSouls.reduce((a, b) => a + b);
    final gold = h.gold;
    for (var s = 0; s < maxMountStar; s++) {
      expect(h.starMount(kylan), isTrue);
    }
    expect(h.mountStar(kylan.id), maxMountStar);
    expect(h.mountSouls, 0);
    expect(h.gold, gold - mountStarGold.reduce((a, b) => a + b));
    expect(h.mountStarBlock(kylan), MountStarBlock.maxed);
    expect(h.starMount(kylan), isFalse);
  });

  test('stars lift the ridden mount and open the second stat at ★3', () {
    expect(kylan.secondAt(2), isNull);
    expect(kylan.secondAt(3), (Bonus.critDmg, 0.06));
    expect(kylan.secondAt(5), (Bonus.critDmg, 0.12));
    final b0 = kylan.bonusesAt(10, 0), b5 = kylan.bonusesAt(10, 5);
    expect(b0[Bonus.atkPct], closeTo(kylan.bonusAt(10), 1e-9));
    expect(b5[Bonus.atkPct], closeTo(kylan.bonusAt(10) * 1.6, 1e-9));
    expect(b5[Bonus.move]! - b0[Bonus.move]!, closeTo(0.1, 1e-9));
  });

  test('the stable counts every mount owned, ridden or not', () {
    final h = _hero();
    expect(h.stableBonuses, isEmpty);
    h.mountLevels['nau'] = maxMountLevel;
    h.mountLevels['bachma'] = maxMountLevel;
    h.mountLevels['bachho'] = 4;
    h.mountStars['nau'] = 2;
    h.mountStars['bachma'] = 3;
    h.riding = false;
    final b = h.stableBonuses;
    expect(b[Bonus.hpPct], closeTo(2 * stableHpPerMount, 1e-9));
    expect(b[Bonus.atkPct], closeTo(5 * stableAtkPerStar, 1e-9));
    expect(b[Bonus.defPct], closeTo(5 * stableDefPerStar, 1e-9));
    final all = h.allBonuses();
    expect(all[Bonus.atkPct]! >= 5 * stableAtkPerStar - 1e-9, isTrue);
  });

  test('Mã Hồn only from field bosses of level 60+', () {
    final h = _hero();
    expect(h.rollMountSoul(80, false), 0);
    expect(h.rollMountSoul(59, true), 0);
    expect(h.rollMountSoul(60, true), 1);
    expect(h.mountSouls, 1);
  });

  test('stars and Mã Hồn survive a save, old saves load without them', () {
    final h = _hero()
      ..mountLevels[kylan.id] = maxMountLevel
      ..mountStars[kylan.id] = 4
      ..mountSouls = 37;
    final json = jsonDecode(jsonEncode(h.toJson())) as Map<String, dynamic>;
    final b = HeroData.fromJson(json);
    expect(b.mountStar(kylan.id), 4);
    expect(b.mountSouls, 37);
    json.remove('mst');
    final old = HeroData.fromJson(json);
    expect(old.mountStars, isEmpty);
    expect(old.mountSouls, 0);
    // Stars on a mount not owned or past the cap are dropped or clamped.
    json['mst'] = [5, {kylan.id: 9, 'nope': 2}];
    final odd = HeroData.fromJson(json);
    expect(odd.mountStar(kylan.id), maxMountStar);
    expect(odd.mountStars.containsKey('nope'), isFalse);
  });
}
