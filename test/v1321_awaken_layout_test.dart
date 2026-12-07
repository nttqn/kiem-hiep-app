import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/items.dart';
import 'package:kiem_hiep/services/save.dart';
import 'package:kiem_hiep/ui/character_screen.dart';
import 'package:kiem_hiep/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 1.32.1 ★10 thức tỉnh and the Bộ ★10 tiers in the item dialog fit
/// small landscape phones with the game's fonts at x1.1 text.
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

void main() {
  setUpAll(_fonts);

  for (final s in const [Size(700, 330), Size(760, 344)]) {
    for (final star in [maxStar - 1, maxStar]) {
      testWidgets('★10 lines fit ${s.width.toInt()}x${s.height.toInt()} (★$star)', (tester) async {
        SharedPreferences.setMockInitialValues({});
        final h = HeroData(name: 'Tiểu Hiệp', hanh: Hanh.hoa)
          ..level = 99
          ..gold = 99999999
          ..starStones = 9999;
        for (final slot in Slot.values) {
          h.equip[slot] = makeItem(slot: slot, level: 99, rarity: Rarity.legend, sect: h.sect, rng: math.Random(slot.index))
            ..plus = maxPlus
            ..star = slot.index < 4 ? maxStar : 8;
        }
        final it = h.equip[Slot.weapon]!..star = star;
        h.recompute();
        SaveService.instance.slots[0] = h;
        SaveService.instance.active = 0;
        tester.view.physicalSize = s * 2.75;
        tester.view.devicePixelRatio = 2.75;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          theme: buildTheme(),
          builder: (c, child) => RepaintBoundary(key: const ValueKey('shot'), child: MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.1)), child: child!)),
          home: Scaffold(
              body: Builder(
                  builder: (c) => Center(
                      child: TextButton(
                          onPressed: () => showDialog<void>(context: c, builder: (_) => ItemDialog(item: it, forge: false)),
                          child: const Text('open'))))),
        ));
        await tester.tap(find.text('open'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        expect(find.textContaining('★10 thức tỉnh'), findsWidgets);
        if (star == maxStar) expect(find.text('Bộ ★10 (4/7)'), findsOneWidget);
        if (Platform.environment['SHOT'] == '1') {
          await tester.pump(const Duration(seconds: 1));
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
          await tester.pump();
          await expectLater(find.byKey(const ValueKey('shot')), matchesGoldenFile('goldens/awaken_${s.width.toInt()}_$star.png'));
        }
      });
    }
  }
}
