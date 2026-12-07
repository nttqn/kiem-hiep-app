import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/arena.dart';
import 'package:kiem_hiep/core/gems.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/ledger.dart';
import 'package:kiem_hiep/core/sect_duty.dart';
import 'package:kiem_hiep/services/save.dart';
import 'package:kiem_hiep/ui/arena_screen.dart';
import 'package:kiem_hiep/ui/sect_screen.dart';
import 'package:kiem_hiep/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 1.32.1 weekly endgame wares of Tàng Kinh Các and Tiệm Uy danh.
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

const _sizes = [Size(700, 330), Size(760, 344)];
void main() {
  setUpAll(_fonts);

  HeroData hero() => HeroData(name: 'B', hanh: Hanh.moc)
    ..level = 99
    ..rebirths = 3
    ..sectRank = 6
    ..sectCoins = 100000
    ..arenaCoins = 100000;

  test('Tàng Kinh Các weekly wares give and stop at their limit', () {
    final h = hero();
    final rng = math.Random(1);
    final stones = sectOffers.firstWhere((o) => o.kind == SectWare.stones);
    final s0 = h.starStones;
    for (var i = 0; i < stones.perWeek; i++) {
      expect(h.sectBuy(stones, rng), isTrue);
    }
    expect(h.sectBuy(stones, rng), isFalse);
    expect(h.starStones, s0 + 50);
    expect(h.sectCoins, 100000 - 5 * 150);
    final iron = sectOffers.firstWhere((o) => o.kind == SectWare.iron);
    expect(h.sectBuy(iron, rng), isTrue);
    expect(h.divineIron, 30);
    final gem = sectOffers.firstWhere((o) => o.kind == SectWare.gem7);
    expect(h.sectBuy(gem, rng, hanh: Hanh.thuy), isTrue);
    expect(h.gemCount(Gem(Hanh.thuy, 7)), 1);
    expect(h.sectBuy(gem, rng, hanh: Hanh.thuy), isFalse, reason: 'one a week');
    // A new week opens them again; the limit survives a save.
    final back = HeroData.fromJson(jsonDecode(jsonEncode(h.toJson())) as Map<String, dynamic>);
    expect(back.wareLeft(stones.wareId, stones.perWeek), 0);
    back.wareWeek -= 1;
    expect(back.wareLeft(stones.wareId, stones.perWeek), 5);
  });

  test('Tiệm Uy danh weekly wares, and the ceilings make room for them', () {
    final h = hero();
    final rng = math.Random(2);
    final shop = arenaShop(99);
    final souls = shop.firstWhere((o) => o.kind == ArenaWare.souls);
    final jade = shop.firstWhere((o) => o.kind == ArenaWare.jade);
    final stones = shop.firstWhere((o) => o.kind == ArenaWare.stones);
    for (final o in [souls, jade, stones]) {
      for (var i = 0; i < o.perWeek; i++) {
        expect(h.arenaBuy(o, rng), isTrue);
      }
      expect(h.arenaBuy(o, rng), isFalse);
    }
    expect(h.beastSouls, 2);
    expect(h.tienJade, 10);
    expect(h.starStones, 30);
    // Ceilings grow by a week's buys from week 7 on.
    expect(soulCeiling(9) - soulCeiling(8), 14 + 2);
    expect(stoneCeiling(9, 0) - stoneCeiling(8, 0), 900 + 80);
    expect(jadeCeiling(9, 0) - jadeCeiling(8, 0), 100 + 10);
    expect(soulCeiling(6), 15 + 14 * 5, reason: 'no change before the shops');
  });

  for (final s in _sizes) {
    for (final shop in ['Tàng Kinh Các', 'Tiệm Uy danh']) {
      testWidgets('$shop fits ${s.width.toInt()}x${s.height.toInt()}', (tester) async {
        SharedPreferences.setMockInitialValues({});
        final h = hero();
        h.recompute();
        SaveService.instance.slots[0] = h;
        SaveService.instance.active = 0;
        tester.view.physicalSize = s * 2.75;
        tester.view.devicePixelRatio = 2.75;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          theme: buildTheme(),
          builder: (c, child) => RepaintBoundary(
              key: const ValueKey('shot'),
              child: MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.1)), child: child!)),
          home: shop == 'Tàng Kinh Các' ? const SectScreen() : const ArenaScreen(),
        ));
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        final last = find.textContaining(shop == 'Tàng Kinh Các' ? 'Ngọc bậc 7' : '10 Tinh Thạch');
        // The shop's own list: the one under its title's column.
        final list = find
            .descendant(
                of: find.ancestor(of: find.text(shop), matching: find.byType(Column)).first,
                matching: find.byType(Scrollable))
            .first;
        await tester.scrollUntilVisible(last, 40, scrollable: list);
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.textContaining('tuần này còn'), findsWidgets);
        if (Platform.environment['SHOT'] == '1') {
          await expectLater(find.byKey(const ValueKey('shot')), matchesGoldenFile('goldens/shop_${shop.length}_${s.width.toInt()}.png'));
        }
      });
    }
  }
}
