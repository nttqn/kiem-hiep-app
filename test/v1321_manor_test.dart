import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/manor.dart';
import 'package:kiem_hiep/core/sects.dart';
import 'package:kiem_hiep/services/save.dart';
import 'package:kiem_hiep/ui/manor_screen.dart';
import 'package:kiem_hiep/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 1.32.1 Trang viên: levels 11-15 (eight fields, a bigger silkworm house,
/// a second row of keepsakes), Tơ priced by rebirth, and Bán hết.
const int t0 = 1800000000000;

Future<void> _fonts() async {
  Future<void> load(String family, List<String> files) async {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(Future.value(ByteData.sublistView(File('assets/fonts/$f').readAsBytesSync())));
    }
    await l.load();
  }

  await load('BeVietnam', ['BeVietnamPro-Regular.ttf', 'BeVietnamPro-Bold.ttf', 'BeVietnamPro-ExtraBold.ttf']);
  await load('Playfair', ['PlayfairDisplay.ttf']);
}

HeroData _endgame() => HeroData(name: 'Trang Chủ', hanh: Hanh.kim)
  ..level = 99
  ..rebirths = 6
  ..gold = 100000000;

void main() {
  test('levels 11-15 open two more fields and cost mostly Tơ', () {
    final h = _endgame();
    h.manor.level = 10;
    h.manor.silk = 9000;
    expect(h.manor.openPlots, 6);
    expect([for (var l = 11; l <= 15; l++) manorUpSilk(l - 1)], [600, 1200, 1800, 2400, 3000]);
    for (var i = 0; i < 5; i++) {
      expect(h.manorUpgrade(t0), isTrue);
    }
    expect(h.manor.level, manorMaxLevel);
    expect(h.manor.openPlots, 8);
    expect(h.manor.silk, 0);
    expect(h.manorCanUpgrade, isFalse);
    expect(h.manorSow(7, crops[4], t0), isTrue, reason: 'eighth field open');
  });

  test('the bigger house holds longer at level 15', () {
    final h = _endgame();
    h.manor.level = 15;
    h.manorVisit(t0);
    expect(silkStoreHours(10), 12);
    expect(silkStoreHours(15), 22);
    expect(h.manor.silkWaiting(t0 + 100 * 3600000), h.manor.silkCap);
    expect(h.manor.silkCap, (22 * silkPerHour(15)).floor());
  });

  test('Tơ sells for more with each rebirth, and all at once', () {
    final h = _endgame()..gold = 0;
    expect(silkPrice(99), 218);
    expect(silkPrice(99, 6), 218 * 7);
    h.manor.silk = 1234;
    expect(h.manorSellSilk(h.manor.silk), 1234 * 218 * 7);
    expect(h.gold, 1234 * 218 * 7);
    expect(h.manor.silk, 0);
  });

  test('second-row keepsakes need the estate level, add stats and survive a save', () {
    final h = _endgame();
    h.manor.level = 11;
    h.manor.silk = 20000;
    expect(keepsakes.length, 13);
    expect(h.manorBuy(keepsakeById['binhngoc']!), isFalse, reason: 'needs TV 12');
    h.recompute();
    final before = h.allBonuses()[Bonus.atkPct] ?? 0;
    expect(h.manorBuy(keepsakeById['thuphap']!), isTrue);
    expect(h.allBonuses()[Bonus.atkPct], closeTo(before + 0.02, 1e-9));
    h.manor.level = 15;
    h.manorSow(7, crops[0], t0);
    final back = HeroData.fromJson(h.toJson());
    expect(back.manor.level, 15);
    expect(back.manor.keepsakesOwned, contains('thuphap'));
    expect(back.manor.plots[7].tier, 0);
  });

  test('an old save with six fields loads into eight', () {
    final old = [10, [for (var i = 0; i < 6; i++) [i < 5 ? i : -1, t0, t0 + 1]], ['koi'], 50, t0, 3];
    final m = Manor.fromJson(old);
    expect(m.level, 10);
    expect(m.plots.length, 8);
    expect(m.plots[4].tier, 4);
    expect(m.plots[7].empty, isTrue);
    expect(m.keepsakesOwned, {'koi'});
  });

  group('layout', () {
    setUpAll(_fonts);
    for (final s in const [Size(700, 330), Size(760, 344)]) {
      testWidgets('Trang viên cấp 13 fits ${s.width.toInt()}x${s.height.toInt()}', (tester) async {
        SharedPreferences.setMockInitialValues({});
        final h = _endgame();
        h.manor
          ..level = 13
          ..silk = 123456;
        h.manorSow(0, crops[4], t0);
        h.manorSow(1, crops[3], t0);
        SaveService.instance.slots[0] = h;
        SaveService.instance.active = 0;
        tester.view.physicalSize = s * 2.75;
        tester.view.devicePixelRatio = 2.75;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          theme: buildTheme(),
          builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.1)), child: child!),
          home: const ManorScreen(),
        ));
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        expect(find.text('Bán hết'), findsOneWidget);
        if (Platform.environment['SHOT'] == '1') {
          await expectLater(find.byType(ManorScreen), matchesGoldenFile('goldens/manor_${s.width.toInt()}.png'));
        }
        await tester.tap(find.text('Bán hết'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Bán'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(h.manor.silk, 0);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 2));
      });
    }
  });
}
