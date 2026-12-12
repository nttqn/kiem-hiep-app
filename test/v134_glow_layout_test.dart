import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/gold_sets.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/i18n.dart';
import 'package:kiem_hiep/core/items.dart';
import 'package:kiem_hiep/services/save.dart';
import 'package:kiem_hiep/ui/character_screen.dart';
import 'package:kiem_hiep/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Khai Quang 6-10: the panel fits a small landscape phone in every
/// language, and says what a hero short of the fourth rebirth needs.
void main() {
  setUpAll(() async {
    Future<void> load(String family, List<String> files) async {
      final l = FontLoader(family);
      for (final f in files) {
        l.addFont(Future.value(ByteData.sublistView(File('assets/fonts/$f').readAsBytesSync())));
      }
      await l.load();
    }

    await load('BeVietnam', ['BeVietnamPro-Regular.ttf', 'BeVietnamPro-Bold.ttf', 'BeVietnamPro-ExtraBold.ttf']);
    await load('Playfair', ['PlayfairDisplay.ttf']);
  });
  tearDown(() => setLanguage(Lang.vi, const {}));

  Map<String, String> table(String code) =>
      (jsonDecode(File('assets/i18n/$code.json').readAsStringSync()) as Map<String, dynamic>).cast<String, String>();

  for (final lang in [Lang.vi, Lang.en]) {
    for (final rebirths in [glowHighRebirths - 1, glowHighRebirths]) {
      testWidgets('Khai Quang panel, $lang, rebirth $rebirths', (tester) async {
        SharedPreferences.setMockInitialValues({});
        setLanguage(lang, lang == Lang.vi ? const {} : table('en'));
        final h = HeroData(name: 'P', hanh: Hanh.hoa)
          ..level = 99
          ..rebirths = rebirths
          ..goldShards = 30000;
        for (final s in Slot.values) {
          h.equip[s] = makeGoldItem(set: goldSetById['hoa']!, slot: s, level: 99, sect: h.sect, rng: math.Random(1))..glow = 5;
        }
        h.recompute();
        SaveService.instance.slots[0] = h;
        SaveService.instance.active = 0;
        tester.view.physicalSize = const Size(700, 330) * 2.75;
        tester.view.devicePixelRatio = 2.75;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          theme: buildTheme(),
          builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.1)), child: child!),
          home: const CharacterScreen(tab: 6, forge: true),
        ));
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull, reason: 'forge pane');
        await tester.tap(find.text(tr('Khai Quang')));
        await tester.pump();
        expect(tester.takeException(), isNull);
        if (rebirths < glowHighRebirths) {
          expect(find.text(tr('Cần Chuyển sinh {p0}', {'p0': glowHighRebirths})), findsWidgets);
        } else {
          expect(find.text('${tr('Khai Quang')} · 300'), findsWidgets);
          expect(find.text('${tr('Khai Quang tất cả')} · 18900'), findsOneWidget);
        }
      });
    }
  }
}
