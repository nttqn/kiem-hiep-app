import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/gems.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/items.dart';
import 'package:kiem_hiep/services/save.dart';
import 'package:kiem_hiep/ui/character_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Nhân vật > Mạnh hơn > Đi switches tabs on the same screen, and Back returns', (t) async {
    SharedPreferences.setMockInitialValues({});
    final h = HeroData(name: 'T', hanh: Hanh.kim);
    while (h.level < 99) {
      h.gainExp(h.expNeeded.toDouble());
    }
    final rng = math.Random(5);
    for (final s in Slot.values) {
      h.addItem(makeItem(slot: s, level: 99, rarity: Rarity.legend, sect: h.sect, rng: rng));
    }
    h.autoEquip();
    h.autoSpend();
    h.autoLearn();
    h.addGem(const Gem(Hanh.kim, 8), 30);
    h.recompute();
    SaveService.instance.slots[0] = h;
    SaveService.instance.active = 0;
    t.view.physicalSize = const Size(1576, 740);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: CharacterScreen()));
    await t.tap(find.text('Mạnh hơn'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('Đi').first);
    await t.pump();
    // The new page never overlaps the closing dialog.
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 20));
      final dialog = find.byType(AlertDialog, skipOffstage: false).evaluate().isNotEmpty;
      final pages = find.byType(CharacterScreen, skipOffstage: false).evaluate().length;
      expect(dialog && pages > 1, isFalse);
    }
    expect(find.byType(CharacterScreen, skipOffstage: false), findsOneWidget);
    expect(find.text('Thợ rèn'), findsOneWidget);
    await t.tap(find.byIcon(Icons.arrow_back));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(find.text('Thuộc tính'), findsOneWidget);
    expect(find.text('Thợ rèn'), findsNothing);
    expect(find.byType(CharacterScreen), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });
}
