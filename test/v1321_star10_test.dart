import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/arena.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/hero_look.dart';
import 'package:kiem_hiep/core/items.dart';
import 'package:kiem_hiep/core/sects.dart';
import 'package:kiem_hiep/core/star_up.dart';
import 'package:kiem_hiep/render/art_chibi.dart';
import 'package:kiem_hiep/render/art_figures.dart';
import 'package:kiem_hiep/render/art_fx.dart';
import 'package:kiem_hiep/ui/theme.dart';

/// 1.32.1 Bộ ★10: all seven worn pieces at ★10 add attack and HP and a
/// ring of red stars; ★10 tiles get a red rim.
Item _piece(Slot s, int star) => Item(
      slot: s,
      level: 99,
      rarity: Rarity.legend,
      base: const {},
      bonus: const {},
      name: 'Thử',
      plus: maxPlus,
      star: star,
    );

HeroData _hero(int tenStars) {
  final h = HeroData(name: 'Thất Tinh', hanh: Hanh.hoa)..level = 99;
  for (final s in Slot.values) {
    h.equip[s] = _piece(s, s.index < tenStars ? maxStar : 9);
  }
  h.recompute();
  return h;
}

void main() {
  test('six ★10 pieces give nothing extra, the seventh lights the set', () {
    final six = _hero(6), seven = _hero(7);
    expect(maxStarPieces(six.equip.values), 6);
    expect(fullMaxStars(six.equip.values), isFalse);
    expect(fullMaxStars(seven.equip.values), isTrue);
    // The seventh piece (the ring) adds its half line, its thức tỉnh
    // line and the 7-piece tier.
    final lines6 = starBonuses(six.equip.values), lines7 = starBonuses(seven.equip.values);
    final ring = starLines[Slot.ring]!;
    final hp = starLines[Slot.hat]!;
    expect(lines7[Bonus.atkPct]! - lines6[Bonus.atkPct]!, closeTo(0.05 + ring.per * 0.5 + starAwaken[Slot.ring]![Bonus.atkPct]!, 1e-9));
    expect(lines7[Bonus.hpPct]! - lines6[Bonus.hpPct]!, closeTo(0.05, 1e-9), reason: 'the ring gives no HP');
    expect(hp.bonus, Bonus.hpPct);
    expect(seven.allBonuses()[Bonus.atkPct]! - six.allBonuses()[Bonus.atkPct]!, greaterThan(0.05));
  });

  test('one ★10 piece wakes its line; 3 and 5 pieces reach their tiers', () {
    final none = starBonuses(_hero(0).equip.values), one = starBonuses(_hero(1).equip.values);
    // _hero(1): only the weapon (slot 0) is ★10.
    final w = starLines[Slot.weapon]!;
    expect(one[Bonus.skillDmg]! - none[Bonus.skillDmg]!, closeTo(w.per * 0.5 + 0.10, 1e-9));
    expect(one[Bonus.atkPct] ?? 0, closeTo(none[Bonus.atkPct] ?? 0, 1e-9), reason: 'no tier at one piece');
    double atk(int n) => starBonuses(_hero(n).equip.values)[Bonus.atkPct] ?? 0;
    double hp(int n) => starBonuses(_hero(n).equip.values)[Bonus.hpPct] ?? 0;
    // Slots 0..6: weapon, hat, armor, belt, boots, amulet, ring.
    expect(Slot.values.map((s) => s.name).toList(), ['weapon', 'hat', 'armor', 'belt', 'boots', 'amulet', 'ring']);
    // Third piece (armor): its awaken hp 3% plus the 3-piece tier 2% / 2%.
    expect(atk(3) - atk(2), closeTo(0.02, 1e-9));
    expect(hp(3) - hp(2), closeTo(0.02 + 0.03, 1e-9));
    // Fifth piece (boots): the 5-piece tier.
    expect(atk(5) - atk(4), closeTo(0.02, 1e-9));
    expect(hp(5) - hp(4), closeTo(0.02, 1e-9));
    // A full set: tiers 9% / 9% over none, plus ring 6% / hat, belt 6% each, armor 3%.
    expect(atk(7) - atk(0), closeTo(0.09 + 0.06 + starLines[Slot.ring]!.per * 0.5, 1e-9));
  });

  test("another player's look tells whether they wear the set", () {
    final rival = ArenaRival(
        name: 'R', hanh: Hanh.hoa, level: 99, rebirths: 3, power: 1, look: lookRow(_hero(7)) as Map<String, dynamic>);
    expect(fullMaxStars(lookItems(rival.look)), isTrue);
    final short = lookRow(_hero(6)) as Map<String, dynamic>;
    expect(fullMaxStars(lookItems(short)), isFalse);
  });

  test('a ★10 weapon alone lights the blade, on the hero and on a rival', () {
    expect(Slot.weapon.index, 0);
    final one = _hero(1), none = _hero(0);
    expect(lookOfHero(one).starBlade, isTrue);
    expect(lookOfHero(none).starBlade, isFalse);
    expect(fullMaxStars(one.equip.values), isFalse);
    final rival = ArenaRival(
        name: 'R', hanh: Hanh.hoa, level: 99, rebirths: 3, power: 1, look: lookRow(one) as Map<String, dynamic>);
    expect(rivalLook(rival).starBlade, isTrue);
  });

  testWidgets('the aura, the ★10 tile and ★10 blades draw', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 320));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final h = _hero(7);
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: Scaffold(
        backgroundColor: const Color(0xFF3A4A2A),
        body: Row(
          children: [
            RepaintBoundary(
              child: SizedBox(
                width: 300,
                height: 300,
                child: CustomPaint(painter: _AuraPainter(h, 1.3)),
              ),
            ),
            ItemTile(item: h.equip[Slot.weapon], size: 64),
            for (final hanh in Hanh.values)
              RepaintBoundary(
                child: SizedBox(
                  width: 120,
                  height: 300,
                  child: CustomPaint(painter: _BladePainter(hanh, 0.7)),
                ),
              ),
          ],
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    if (Platform.environment['SHOT'] == '1') {
      await expectLater(find.byType(Scaffold), matchesGoldenFile('goldens/star10.png'));
    }
  });
}

class _BladePainter extends CustomPainter {
  _BladePainter(this.hanh, this.t);
  final Hanh hanh;
  final double t;

  @override
  void paint(Canvas c, Size s) {
    final h = HeroData(name: 'K', hanh: hanh)..level = 99;
    h.equip[Slot.weapon] = _piece(Slot.weapon, maxStar);
    c.translate(s.width / 2, s.height * 0.8);
    c.scale(2.6);
    drawChibi(c, lookOfHero(h), t: t);
  }

  @override
  bool shouldRepaint(_BladePainter old) => false;
}

class _AuraPainter extends CustomPainter {
  _AuraPainter(this.h, this.t);
  final HeroData h;
  final double t;

  @override
  void paint(Canvas c, Size s) {
    c.translate(s.width / 2, s.height * 0.8);
    c.scale(2.6);
    drawRebirthAura(c, 3, t);
    drawStarAura(c, t, front: false);
    drawChibi(c, lookOfHero(h), t: t);
    drawStarAura(c, t, front: true);
  }

  @override
  bool shouldRepaint(_AuraPainter old) => false;
}
