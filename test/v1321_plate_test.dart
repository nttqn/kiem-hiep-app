import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/arena.dart';
import 'package:kiem_hiep/core/costumes.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/hero_look.dart';
import 'package:kiem_hiep/core/items.dart';
import 'package:kiem_hiep/render/art_chibi.dart';
import 'package:kiem_hiep/render/art_figures.dart';

/// 1.32.1 Giáp vảy: level-80+ armour draws the chest as iron scales, over
/// an outfit too.
Item _armor(int level) => Item(
    slot: Slot.armor, level: level, rarity: Rarity.legend, base: const {}, bonus: const {}, name: 'Giáp');

HeroData _hero(Hanh hanh, int armorLv, {bool female = false}) =>
    HeroData(name: 'G', hanh: hanh, female: female)
      ..level = 99
      ..equip[Slot.armor] = _armor(armorLv)
      ..equip[Slot.weapon] = Item(
          slot: Slot.weapon, level: armorLv, rarity: Rarity.legend, base: const {}, bonus: const {}, name: 'K');

void main() {
  test('level-80 armour turns the chest to plates, outfit or not; 79 does not', () {
    expect(lookOfHero(_hero(Hanh.kim, 80)).plate, isTrue);
    expect(lookOfHero(_hero(Hanh.kim, 79)).plate, isFalse);
    final dressed = _hero(Hanh.kim, 99)..costume = costumes.first.id;
    expect(lookOfHero(dressed).plate, isTrue);
    final rival = ArenaRival(
        name: 'R', hanh: Hanh.moc, level: 99, rebirths: 1, power: 1,
        look: lookRow(_hero(Hanh.moc, 90)) as Map<String, dynamic>);
    expect(rivalLook(rival).plate, isTrue);
  });

  testWidgets('every sect in plates draws', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 840));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Widget fig(HeroData h) => SizedBox(
          width: 120,
          height: 260,
          child: CustomPaint(painter: _Fig(h)),
        );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        backgroundColor: const Color(0xFF3A4A2A),
        body: RepaintBoundary(
          child: Column(children: [
            Row(children: [
              for (final s in Hanh.values) fig(_hero(s, 60)),
              for (final s in Hanh.values) fig(_hero(s, 60, female: true)),
            ]),
            Row(children: [
              for (final o in costumes.take(10)) fig(_hero(Hanh.values[o.id.length % 5], 99)..costume = o.id),
            ]),
            Row(children: [
              for (final s in Hanh.values) fig(_hero(s, 99)),
              for (final s in Hanh.values) fig(_hero(s, 99, female: true)),
            ]),
          ]),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    if (Platform.environment['SHOT'] == '1') {
      await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('goldens/plate.png'));
    }
  });
}

class _Fig extends CustomPainter {
  _Fig(this.h);
  final HeroData h;

  @override
  void paint(Canvas c, Size s) {
    c.translate(s.width / 2, s.height * 0.92);
    c.scale(3.2);
    drawChibi(c, lookOfHero(h), t: 0.4);
  }

  @override
  bool shouldRepaint(_Fig old) => false;
}
