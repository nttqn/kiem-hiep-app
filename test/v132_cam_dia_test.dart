import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/cam_dia.dart';
import 'package:kiem_hiep/core/codex.dart';
import 'package:kiem_hiep/core/content.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/world.dart';
import 'package:kiem_hiep/services/save.dart';
import 'package:kiem_hiep/ui/lists.dart';
import 'package:kiem_hiep/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Huyết Hải Cấm Địa (1.32.0): a ticketed field for Hóa Thần heroes.
HeroData _hero({int dao = camDiaDao, int gold = camDiaFee * 5}) => HeroData(name: 'T', hanh: Hanh.thuy)
  ..level = 99
  ..rebirths = 6
  ..daoLv = dao
  ..gold = gold;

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
  test('opens from Hóa Thần in the sixth life only', () {
    expect(_hero().camDiaOpen, isTrue);
    expect(_hero(dao: camDiaDao - 1).camDiaOpen, isFalse);
    expect((_hero()..rebirths = 5).camDiaOpen, isFalse);
    expect(camDiaMap.ticketed, isTrue);
    expect(huyetHaiMap.ticketed, isFalse);
    expect(mapById[camDiaMap.id], camDiaMap);
    expect(codexAllLands.any((m) => m.id == camDiaMap.id), isFalse);
  });

  test('tickets: fee, minutes, three a day, a new day resets', () {
    final h = _hero();
    expect(h.buyCamDia('20261205'), isTrue);
    expect(h.gold, camDiaFee * 4);
    expect(h.bcLeft, camDiaMinutes * 60);
    expect(h.buyCamDia('20261205'), isTrue);
    expect(h.buyCamDia('20261205'), isTrue);
    expect(h.camDiaCantBuy('20261205'), isNotNull);
    expect(h.buyCamDia('20261205'), isFalse);
    expect(h.bcLeft, 3 * camDiaMinutes * 60);
    expect(h.buyCamDia('20261206'), isTrue);
    expect(h.camDiaBought('20261206'), 1);
    expect(_hero(gold: camDiaFee - 1).buyCamDia('20261205'), isFalse);
    expect(_hero(dao: 10).buyCamDia('20261205'), isFalse);
  });

  test('the ticket survives a save', () {
    final h = _hero()..buyCamDia('20261205');
    h.bcLeft = 1234.4;
    final back = HeroData.fromJson(h.toJson());
    expect(back.bcLeft, 1234);
    expect(back.bcDay, '20261205');
    expect(back.bcBuys, 1);
    expect(HeroData.fromJson(_hero().toJson()).bcLeft, 0);
  });

  test('runs down only inside, then sends the hero home', () {
    final h = _hero()..bcLeft = 3;
    h.recompute();
    final out = World.field(h, huyetHaiMap, seed: 1);
    for (var i = 0; i < 120; i++) {
      out.update(1 / 30);
    }
    expect(h.bcLeft, 3);
    final w = World.field(h, camDiaMap, seed: 1);
    var sent = 0;
    for (var i = 0; i < 30 * 5; i++) {
      w.update(1 / 30);
      sent += w.events.where((e) => e.kind == EvKind.ticketOut).length;
      w.events.clear();
    }
    expect(h.bcLeft, 0);
    expect(sent, 1);
    expect(w.ticketOut, isTrue);
  });

  test('more monsters, boss back sooner', () {
    expect(camDiaMap.bossRespawn, lessThan(huyetHaiMap.bossRespawn));
    expect(fieldBossWait(0, 30000, camDiaMap.bossRespawn), 30);
    expect(fieldBossWait(0, 30000), fieldBossRespawnSec - 30);
    final h = _hero()..bcLeft = 999;
    h.recompute();
    final a = World.field(h, huyetHaiMap, seed: 1).mobs.length;
    final b = World.field(h, camDiaMap, seed: 1).mobs.length;
    expect(b, greaterThan(a * 1.3));
  });

  group('map list', () {
    setUpAll(_fonts);
    for (final s in const [Size(700, 330), Size(760, 344)]) {
      testWidgets('ticket row and dialog fit ${s.width.toInt()}x${s.height.toInt()}', (tester) async {
        SharedPreferences.setMockInitialValues({});
        final h = _hero();
        h.recompute();
        SaveService.instance.slots[0] = h;
        SaveService.instance.active = 0;
        tester.view.physicalSize = s * 2.75;
        tester.view.devicePixelRatio = 2.75;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          theme: buildTheme(),
          builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.1)), child: child!),
          home: const MapListScreen(),
        ));
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        // The last map: to the end of the list.
        for (var i = 0; i < 4; i++) {
          await tester.drag(find.byType(ListView), const Offset(0, -2000));
          await tester.pump(const Duration(milliseconds: 300));
        }
        expect(find.text('Mua vé'), findsOneWidget);
        expect(tester.takeException(), isNull);
        for (final t in [find.text('Huyết Hải Cấm Địa'), find.textContaining('tối đa 3 vé')]) {
          expect(tester.renderObject<RenderParagraph>(t).didExceedMaxLines, isFalse);
        }
        await tester.tap(find.text('Mua vé'));
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        final buy = find.byKey(const ValueKey('camDiaBuy'));
        expect(tester.getRect(buy).bottom, lessThan(s.height));
        await tester.tap(buy);
        await tester.pump(const Duration(milliseconds: 100));
        expect(h.bcBuys, 1);
        expect(h.gold, camDiaFee * 4);
        // In it goes; drop the field and let its timers run out.
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 10));
      });
    }
  });
}
