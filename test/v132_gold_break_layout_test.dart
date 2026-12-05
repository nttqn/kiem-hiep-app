import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/gold_sets.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/items.dart';
import 'package:kiem_hiep/services/save.dart';
import 'package:kiem_hiep/ui/character_screen.dart';
import 'package:kiem_hiep/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Đổi bộ (1.32.0): the item dialog's Đúc lại + Đổi bộ row and the set
/// picker fit small landscape phones with the game's fonts at x1.1 text.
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
    testWidgets('Đổi bộ fits ${s.width.toInt()}x${s.height.toInt()}', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final h = HeroData(name: 'Tiểu Hiệp', hanh: Hanh.tho)
        ..level = 99
        ..goldShards = 999;
      final worn = makeGoldItem(set: goldSetById['thuy']!, slot: Slot.weapon, level: 80, sect: h.sect, rng: math.Random(1))
        ..plus = maxPlus
        ..star = 7;
      h.equip[Slot.weapon] = worn;
      h.recompute();
      SaveService.instance.slots[0] = h;
      SaveService.instance.active = 0;
      tester.view.physicalSize = s * 2.75;
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(),
        builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.1)), child: child!),
        home: Scaffold(
            body: Builder(
                builder: (c) => Center(
                    child: TextButton(
                        onPressed: () => showDialog<void>(context: c, builder: (_) => ItemDialog(item: worn, forge: false)),
                        child: const Text('open'))))),
      ));
      await tester.tap(find.text('open'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      final swap = find.text('Đổi bộ · miễn phí');
      expect(swap, findsOneWidget);
      final re = find.textContaining('Đúc cấp');
      expect(tester.renderObject<RenderParagraph>(re).didExceedMaxLines, isFalse);
      expect(tester.renderObject<RenderParagraph>(swap).didExceedMaxLines, isFalse);
      expect(tester.getRect(swap).bottom, lessThan(s.height - 20));
      await tester.tap(swap);
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      final own = find.text('Hậu Thổ Trấn Nhạc · bản mệnh');
      expect(own, findsOneWidget);
      await tester.ensureVisible(own);
      await tester.pump();
      await tester.tap(own);
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(h.equip[Slot.weapon]!.set, 'tho');
      expect(h.goldSwaps, 1);
    });
  }
}
