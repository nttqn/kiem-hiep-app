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

/// Rã đồ Hoàng Kim (1.32.0): the item dialog's Đúc lại + Rã buttons and the
/// confirm fit small landscape phones with the game's fonts at x1.1 text.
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
    testWidgets('Rã đồ fits ${s.width.toInt()}x${s.height.toInt()}', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final h = HeroData(name: 'Tiểu Hiệp', hanh: Hanh.tho)
        ..level = 99
        ..gold = goldBreakFee * 2;
      final worn = makeGoldItem(set: goldSetById['thuy']!, slot: Slot.weapon, level: 80, sect: h.sect, rng: math.Random(1))
        ..plus = maxPlus
        ..star = 7;
      h.bag.add(worn);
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
      final brk = find.textContaining('Rã ·');
      expect(brk, findsOneWidget);
      expect(tester.renderObject<RenderParagraph>(brk).didExceedMaxLines, isFalse);
      final re = find.textContaining('Đúc cấp');
      expect(tester.renderObject<RenderParagraph>(re).didExceedMaxLines, isFalse);
      expect(tester.getRect(brk).bottom, lessThan(s.height - 20));
      await tester.tap(brk);
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(find.textContaining('sẽ mất'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('goldBreakOk')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      expect(h.bag.contains(worn), isFalse);
      expect(h.goldShards, goldBreakShards(worn));
    });
  }
}
