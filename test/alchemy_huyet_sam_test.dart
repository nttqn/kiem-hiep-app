import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/alchemy.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';

HeroData at(Hanh hanh, int level) {
  final h = HeroData(name: 'T', hanh: hanh);
  while (h.level < level) {
    h.gainExp(h.expNeeded.toDouble());
  }
  h.mountLevels.clear();
  h.activeMount = '';
  h.recompute();
  return h;
}

/// Huyết Sâm piled up once the 30 Tẩy Tủy Đan were eaten (player report):
/// two lv-70 recipes use it, and any herb splits into the tier below.
void main() {
  test('the Huyết Sâm recipes open at level 70 or after a rebirth', () {
    final p = pillById['daihoan']!;
    final h = at(Hanh.kim, 69)..gold = 1000000;
    h.addHerb(3, 10);
    h.addHerb(4, 10);
    expect(h.pillOpen(p), isFalse);
    expect(h.craft(p), isFalse);
    h.rebirths = 1;
    expect(h.craft(p), isTrue);
    expect(h.herbs[3], 8);
    expect(h.herbs[4], 6);
    expect(at(Hanh.kim, 70).pillOpen(p), isTrue);
  });

  test('Đại Hoàn Đan adds HP, attack and defense, and stacks with Cuồng Lực', () {
    final h = at(Hanh.tho, 75);
    final hp = h.stats.maxHp, atk = h.stats.atk;
    h.pills['daihoan'] = 1;
    h.pills['cuongluc'] = 1;
    expect(h.usePill(pillById['daihoan']!), isTrue);
    expect(h.stats.maxHp, greaterThan(hp));
    final atk1 = h.stats.atk;
    expect(atk1, greaterThan(atk));
    expect(h.usePill(pillById['cuongluc']!), isTrue);
    expect(h.stats.atk, greaterThan(atk1));
    expect(h.buffLeft('daihoan'), 30 * 60);
  });

  test('Đại Song Bội Đan feeds Song Bội Đan\'s timer, capped the same', () {
    final h = at(Hanh.moc, 80);
    final big = pillById['daisongboi']!;
    expect(big.buff, 'songboi');
    h.pills['daisongboi'] = 20;
    expect(h.usePill(big), isTrue);
    expect(h.buffLeft('songboi'), 60 * 60);
    expect(h.buffs.containsKey('daisongboi'), isFalse);
    expect(h.expMul, greaterThanOrEqualTo(2));
    expect(h.fillPill(big), 11);
    expect(h.buffLeft('songboi'), maxBuffMinutes * 60);
    expect(h.canUsePill(pillById['daisongboi']!), isFalse);
  });

  test('herbs split one into three of the tier below, never upward', () {
    final h = at(Hanh.thuy, 30);
    h.addHerb(4, 5);
    expect(h.splitHerb(4, 6), isFalse);
    expect(h.splitHerb(0, 1), isFalse);
    expect(h.splitHerb(4, 5), isTrue);
    expect(h.herbs[4], 0);
    expect(h.herbs[3], 5 * herbSplitYield);
    expect(h.splitHerb(3, 1), isTrue);
    expect(h.herbs[2], herbSplitYield);
  });

  test('new pills and a shared buff survive a save', () {
    final h = at(Hanh.hoa, 70);
    h.pills['daihoan'] = 2;
    h.pills['daisongboi'] = 3;
    h.usePill(pillById['daisongboi']!);
    final back = HeroData.fromJson(jsonDecode(jsonEncode(h.toJson())) as Map<String, dynamic>);
    expect(back.pills['daihoan'], 2);
    expect(back.pills['daisongboi'], 2);
    expect(back.buffLeft('songboi'), 60 * 60);
  });

  test('spare herbs sell for gold, and splitting first never pays', () {
    final h = at(Hanh.moc, 99);
    h.addHerb(4, 5);
    h.addHerb(0, 1000);
    final g0 = h.gold;
    expect(h.sellHerb(4, 6), 0);
    expect(h.sellHerb(4, 2), 2 * h.herbGold(4));
    expect(h.herbs[4], 3);
    expect(h.gold, g0 + 2 * h.herbGold(4));
    expect(h.sellHerb(0, 1000), 1000 * h.herbGold(0));
    expect(h.herbs[0], 0);
    for (var t = 1; t < herbNames.length; t++) {
      expect(h.herbGold(t), greaterThan(herbSplitYield * h.herbGold(t - 1)));
    }
    expect(h.goldUnaccounted, 0);
    h.rebirths = 2;
    expect(h.herbGold(4), 2 * herbPrice(4, 99));
  });
}
