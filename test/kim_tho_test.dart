import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/auto_config.dart';
import 'package:kiem_hiep/core/content.dart';
import 'package:kiem_hiep/core/gems.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/items.dart';
import 'package:kiem_hiep/core/sects.dart';
import 'package:kiem_hiep/core/world.dart';
import 'package:kiem_hiep/core/world_boss.dart';

/// Kim Cang Tự (La Hán Trận pull, Phản chấn) and Huyền Thổ Quán (Hậu Thổ,
/// Khiên nổ, Trấn Địa), the Mộc gem's crit damage and the Thủy gem's
/// skill power, after 1.28.1.

HeroData _hero(Hanh hanh, int level) {
  final h = HeroData(name: 'T', hanh: hanh);
  while (h.level < level) {
    h.gainExp(h.expNeeded.toDouble());
  }
  h.autoSpend();
  for (var i = 0; i < 6; i++) {
    h.skillLv[i] = 1;
  }
  h.recompute();
  return h;
}

/// A field with one monster [dx] to the right of the hero, the rest far off.
(World, Mob) _field(HeroData h, double dx, {bool attacks = false}) {
  final w = World.field(h, maps.first, seed: 3);
  final p = w.player;
  p.mp = h.stats.maxMp;
  final m = w.mobs.firstWhere((m) => !m.def.boss);
  for (final o in w.mobs) {
    if (o == m) continue;
    o
      ..x = p.x + 5000
      ..y = p.y
      ..state = MobState.idle
      ..attackCd = 999;
  }
  m
    ..x = p.x + dx
    ..y = p.y
    ..state = attacks ? MobState.chase : MobState.idle;
  // Hard enough not to fall to a reflected blow or two.
  m.maxHp = m.hp = 1e7;
  p.aimX = 1;
  p.aimY = 0;
  return (w, m);
}

void _step(World w, double secs, {Mob? noAttack}) {
  for (var t = 0.0; t < secs; t += 1 / 30) {
    if (noAttack != null) noAttack.attackCd = 99;
    w.update(1 / 30);
  }
}

double _dist(World w, Mob m) => math.sqrt(math.pow(m.x - w.player.x, 2) + math.pow(m.y - w.player.y, 2));

void main() {
  test('Hậu Thổ: Thổ gems raise a Huyền Thổ Quán hero\'s attack, nobody else\'s', () {
    for (final hn in [Hanh.tho, Hanh.kim]) {
      final h = _hero(hn, 40);
      final it = makeItem(slot: Slot.weapon, level: 40, rarity: Rarity.legend, sect: h.sect, rng: math.Random(1));
      h.addItem(it);
      h.autoEquip();
      h.recompute();
      final atk0 = h.stats.atk;
      final worn = h.equip[Slot.weapon]!;
      for (var i = 0; i < worn.gems.length; i++) {
        worn.gems[i] = const Gem(Hanh.tho, 5);
      }
      h.recompute();
      if (hn == Hanh.tho) {
        expect(h.stats.atk, greaterThan(atk0 * 1.05));
      } else {
        expect(h.stats.atk, closeTo(atk0, 1e-6));
      }
    }
  });

  test('La Hán Trận pulls monsters in instead of throwing them out', () {
    final h = _hero(Hanh.kim, 20);
    final (w, m) = _field(h, 150);
    w.input.skills.add(2);
    _step(w, 0.4, noAttack: m);
    expect(_dist(w, m), lessThan(100));
    expect(_dist(w, m), greaterThan(30));
  });

  test('La Hán Trận stuns what it pulls; set to push it throws out and does not stun', () {
    for (final push in [false, true]) {
      final h = _hero(Hanh.kim, 20);
      h.autoCfg.laHanPush = push;
      final (w, m) = _field(h, 110);
      w.input.skills.add(2);
      _step(w, 0.3, noAttack: m);
      if (push) {
        expect(_dist(w, m), greaterThan(130));
        expect(m.stunUntil, lessThan(w.time));
      } else {
        expect(_dist(w, m), lessThan(100));
        expect(m.stunUntil, greaterThan(w.time));
        expect(m.stunUntil, lessThanOrEqualTo(w.time + laHanStun));
      }
    }
  });

  test('La Hán Trận: the choice is saved, old saves pull', () {
    final c = AutoConfig()..laHanPush = true;
    expect(AutoConfig.fromJson(c.toJson()).laHanPush, isTrue);
    expect(AutoConfig.fromJson(AutoConfig().toJson().sublist(0, 9)).laHanPush, isFalse);
  });

  test('Phản chấn: blows on Kim Chung Tráo hurt the attacker', () {
    double lost(bool bell) {
      final h = _hero(Hanh.kim, 20);
      final (w, m) = _field(h, 60, attacks: true);
      if (bell) w.input.skills.add(1);
      final hp0 = m.hp;
      _step(w, 4);
      return hp0 - m.hp;
    }

    expect(lost(false), 0, reason: 'the hero does not attack by themselves');
    expect(lost(true), greaterThan(0));
  });

  test('Phản chấn grows with attack, by rebirths', () {
    expect(phanChanAtk(0), 1);
    expect(phanChanAtk(6), 4);
    expect(phanChanAtk(9), 4);
    double perBlow(int rebirths) {
      final h = _hero(Hanh.kim, 20)..rebirths = rebirths;
      h.recompute();
      h.stats.crit = 0;
      final (w, m) = _field(h, 60, attacks: true);
      w.input.skills.add(1);
      var blow = 0.0, hp = m.hp;
      for (var t = 0.0; t < 8 && blow == 0; t += 1 / 30) {
        w.update(1 / 30);
        blow = hp - m.hp;
        hp = m.hp;
      }
      return blow / h.stats.atk;
    }

    expect(perBlow(0), greaterThan(0));
    expect(perBlow(6), greaterThan(perBlow(0) + 1));
  });

  test('autopilot rings Kim Chung Tráo on a lone boss', () {
    for (final (hn, rings) in [(Hanh.kim, true), (Hanh.tho, false)]) {
      final h = _hero(hn, 60);
      final w = World.dungeon(h, worldBossDef(DateTime.utc(2026, 11, 30)), seed: 1)..auto = true;
      var rang = false;
      // Unhurt throughout, so only the boss can be the reason.
      while (!w.finished && w.time < 20) {
        w.player.hp = w.player.maxHp;
        w.update(1 / 30);
        if (w.player.bellUntil > w.time) rang = true;
        w.events.clear();
      }
      expect(rang, rings);
    }
  });

  test('Khiên nổ: Thổ Linh Hộ Thể bursts on the monsters around when it runs out', () {
    final h = _hero(Hanh.tho, 20);
    final (w, m) = _field(h, 120);
    w.input.skills.add(1);
    _step(w, 0.2, noAttack: m);
    expect(w.player.shield, greaterThan(0));
    final hp0 = m.hp;
    w.player.shieldUntil = w.time;
    _step(w, 0.2, noAttack: m);
    expect(w.player.shield, 0);
    expect(m.hp, lessThan(hp0));
  });

  test('Trấn Địa: Địa Chấn Quyết marks what it hits', () {
    final h = _hero(Hanh.tho, 20);
    final (w, m) = _field(h, 110);
    w.input.skills.add(2);
    _step(w, 0.6, noAttack: m);
    expect(m.tranUntil, greaterThan(w.time));
    expect(m.tranUntil, lessThanOrEqualTo(w.time + 4));
  });

  test('Ngọc Mộc: chí mạng and crit damage, which a capped hero still uses', () {
    final e = gemEffect(const Gem(Hanh.moc, 6));
    expect(e[Bonus.crit], closeTo(0.048, 1e-9));
    expect(e[Bonus.critDmg], closeTo(0.18, 1e-9));
    final h = _hero(Hanh.moc, 99);
    final it = makeItem(slot: Slot.weapon, level: 99, rarity: Rarity.legend, sect: h.sect, rng: math.Random(2));
    h.addItem(it);
    h.autoEquip();
    h.recompute();
    final cd0 = h.stats.critDmg;
    final worn = h.equip[Slot.weapon]!;
    for (var i = 0; i < worn.gems.length; i++) {
      worn.gems[i] = const Gem(Hanh.moc, 6);
    }
    h.recompute();
    expect(h.stats.critDmg, greaterThan(cd0 + 0.18 * 1.5 * worn.gems.length - 1e-9));
  });

  test('Ngọc Thủy: 0.018 a tier, Bích Thủy Am keeps 0.045', () {
    final e = gemEffect(const Gem(Hanh.thuy, 6));
    expect(e[Bonus.mpPct], closeTo(0.24, 1e-9));
    expect(e[Bonus.skillDmg], closeTo(0.108, 1e-9));
    final own = gemGives(const Gem(Hanh.thuy, 6), banMenh: true);
    expect(own[Bonus.skillDmg], closeTo(0.27, 1e-9));
    expect(own[Bonus.mpPct], closeTo(0.36, 1e-9));
    expect(gemGives(const Gem(Hanh.kim, 6), banMenh: true)[Bonus.atkPct], closeTo(0.225, 1e-9));
  });

  test('Vòng Ngũ Hành: full sets count, by their lowest gem, at most six', () {
    List<Gem> set(int n, int tier) => [for (final hn in Hanh.values) ...List.filled(n, Gem(hn, tier))];
    expect(ngoRing(const []), (0, 0.0));
    expect(ngoRing(List.filled(31, const Gem(Hanh.thuy, 8))).$1, 0);
    expect(ngoRing(set(2, 8)).$2, closeTo(0.14, 1e-9));
    expect(ngoRing(set(8, 8)).$1, 6);
    expect(ngoRing(set(8, 8)).$2, closeTo(0.42, 1e-9));
    // One Thô gem drags its own set down, not the other.
    final l = set(2, 8)..remove(const Gem(Hanh.tho, 8));
    final r = ngoRing([...l, const Gem(Hanh.tho, 1)]);
    expect(r.$1, 2);
    expect(r.$2, closeTo(0.07 + 0.07 / 9.5, 1e-9));
  });

  test('Vòng Ngũ Hành multiplies attack and HP', () {
    final h = _hero(Hanh.kim, 60);
    for (final s in Slot.values) {
      h.equip[s] = makeItem(slot: s, level: 60, rarity: Rarity.legend, sect: h.sect, rng: math.Random(1));
    }
    final worn = h.equip.values.toList();
    for (var i = 0; i < 5; i++) {
      worn[i].gems[0] = Gem(Hanh.values[i], 8);
    }
    h.recompute();
    final a = h.stats.atk, hp = h.stats.maxHp;
    expect(h.gemRing.$1, 1);
    // Thổ swapped for a lesser one: hpPct moves too, so only attack is compared.
    worn[4].gems[0] = const Gem(Hanh.tho, 1);
    h.recompute();
    expect(a / h.stats.atk, closeTo(1.07 / (1 + 0.07 / 9.5), 1e-6));
    expect(hp, greaterThan(h.stats.maxHp));
  });
}
