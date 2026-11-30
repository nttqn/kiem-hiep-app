import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/content.dart';
import 'package:kiem_hiep/core/gems.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/items.dart';
import 'package:kiem_hiep/core/luan_kiem.dart';
import 'package:kiem_hiep/core/pet_evolve.dart';
import 'package:kiem_hiep/core/pets.dart';
import 'package:kiem_hiep/core/stronger.dart';
import 'package:kiem_hiep/core/weekly_hunt.dart';
import 'package:kiem_hiep/core/world.dart';
import 'package:kiem_hiep/core/world_boss.dart';
import 'package:kiem_hiep/services/leaderboard.dart';
import 'package:kiem_hiep/services/save.dart';
import 'package:kiem_hiep/ui/character_screen.dart';
import 'package:kiem_hiep/ui/luan_kiem_screen.dart';
import 'package:kiem_hiep/ui/pet_screen.dart';
import 'package:kiem_hiep/ui/stronger_dialog.dart';
import 'package:kiem_hiep/ui/theme.dart';
import 'package:kiem_hiep/ui/world_boss_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

HeroData _hero([Hanh hanh = Hanh.kim, int level = 99]) {
  final h = HeroData(name: 'Test', hanh: hanh);
  final rng = math.Random(5);
  while (h.level < level) {
    h.gainExp(h.expNeeded.toDouble());
  }
  for (final s in Slot.values) {
    h.addItem(makeItem(slot: s, level: level, rarity: Rarity.rare, sect: h.sect, rng: rng));
  }
  h.autoEquip();
  h.recompute();
  return h;
}

Map<String, dynamic> _round(HeroData h) => jsonDecode(jsonEncode(h.toJson())) as Map<String, dynamic>;

void main() {
  group('Linh thú tiến hóa', () {
    final p = petById['tiger']!;

    test('needs the level cap, Linh Nguyên and gold; raises the cap', () {
      final h = _hero();
      expect(h.petEvolveBlock(p), PetEvolveBlock.notOwned);
      h.petLevels[p.id] = 19;
      expect(h.petEvolveBlock(p), PetEvolveBlock.level);
      h.petLevels[p.id] = 20;
      h.gold = 100000000;
      expect(h.levelPet(p), isFalse, reason: 'at the cap');
      expect(h.petEvolveBlock(p), PetEvolveBlock.souls);
      h.petSouls = 1000;
      final g = h.gold;
      expect(h.evolvePet(p), isTrue);
      expect(h.gold, g - petEvolveGold[0]);
      expect(h.petSouls, 1000 - petEvolveSouls[0]);
      expect(h.petCap(p.id), 30);
      expect(p.nameAt(1), p.evolved[0]);
      while (h.levelPet(p)) {}
      expect(h.petLevels[p.id], 30);
      expect(h.evolvePet(p), isTrue);
      while (h.levelPet(p)) {}
      expect(h.petLevels[p.id], 40);
      expect(h.petEvolveBlock(p), PetEvolveBlock.maxed);
    });

    test('is saved, and a plain save keeps its level 20 cap', () {
      final h = _hero();
      h.petLevels[p.id] = 35;
      h.petStages[p.id] = 2;
      h.petSouls = 7;
      final b = HeroData.fromJson(_round(h));
      expect(b.petLevels[p.id], 35);
      expect(b.petStage(p.id), 2);
      expect(b.petSouls, 7);
      final m = _round(h)..remove('pe');
      expect(HeroData.fromJson(m).petLevels[p.id], 20);
    });

    test('levels past 20 are worth half; 1 to 20 as before', () {
      expect(p.bonusAt(1), p.base);
      expect(p.bonusAt(20), closeTo(p.base + p.perLv * 19, 1e-9));
      expect(p.bonusAt(40), closeTo(p.base + p.perLv * 29, 1e-9));
      expect(petPower(20), closeTo(0.87, 1e-9));
    });

    test('Linh Nguyên: none from low monsters, always from big ones', () {
      final h = _hero();
      final rng = math.Random(1);
      expect(h.rollPetSoul(39, true, rng), 0);
      expect(h.rollPetSoul(40, true, rng), 1);
      var n = 0;
      for (var i = 0; i < 10000; i++) {
        n += h.rollPetSoul(80, false, rng);
      }
      expect(n, inInclusiveRange(15, 50));
    });

    test('every thần thông fires in the field without trouble', () {
      for (final d in pets) {
        final h = _hero(Hanh.hoa, 60);
        h.petLevels[d.id] = 30;
        h.petStages[d.id] = 2;
        h.activePet = d.id;
        h.hpPots = 50;
        h.recompute();
        final w = World.field(h, maps[4], seed: 3)..auto = true;
        expect(w.pet!.stage, 2);
        var lo = 99.0;
        for (var i = 0; i < 60 * 30; i++) {
          w.update(1 / 30);
          if (w.pet!.powerCd < lo) lo = w.pet!.powerCd;
          w.events.clear();
          if (!w.player.alive) w.revive();
        }
        expect(lo, lessThan(0.1), reason: d.id);
      }
    });
  });

  group('Luận Kiếm', () {
    test('the model hero is the same whatever the real one has', () {
      for (final hn in Hanh.values) {
        final weak = HeroData(name: 'A', hanh: hn);
        final strong = _hero(hn)
          ..rebirths = 6
          ..divine = 100
          ..gold = 999999999;
        strong.recompute();
        final a = fairHero(weak), b = fairHero(strong);
        expect(a.power, b.power);
        expect(a.freePoints, 0);
        expect(a.equip.length, Slot.values.length);
        expect(a.notices, isEmpty);
      }
    });

    test('the fight leaves the real hero as it was and drops nothing', () {
      final real = _hero(Hanh.kim);
      final before = jsonEncode(real.toJson());
      final w = World.dungeon(lkDungeon(real, 1).fairHero!, lkDungeon(real, 1), seed: 2)..auto = true;
      var cleared = false;
      while (!w.finished && w.time < lkTime + 2) {
        w.update(1 / 30);
        for (final e in w.events) {
          if (e.kind == EvKind.cleared) cleared = true;
        }
        w.events.clear();
        expect(w.drops, isEmpty);
      }
      expect(cleared, isTrue);
      expect(w.finishTime * 10, greaterThan(lkMinTenths));
      expect(jsonEncode(real.toJson()), before);
    });

    test('every week has real bosses and a real land', () {
      for (final w in lkWeeks) {
        expect(mapById[w.mapId], isNotNull);
        expect(w.bosses.length, lkBosses);
        for (final b in w.bosses) {
          expect(mobById[b]?.boss, isTrue, reason: b);
        }
      }
    });

    test('tries a day, milestones once a week, only the best time stays', () {
      final h = _hero();
      final day = vnDayKey();
      for (var i = 0; i < lkTriesPerDay; i++) {
        expect(h.lkStart(day), isTrue);
      }
      expect(h.lkStart(day), isFalse);
      final rng = math.Random(1);
      final iron0 = h.divineIron;
      h.lkResult(120, h.lkWeek, rng);
      expect(h.lkBest, 1200);
      expect(h.divineIron - iron0, lkMarks[0].iron + lkMarks[1].iron);
      h.lkResult(150, h.lkWeek, rng);
      expect(h.lkBest, 1200);
      expect(h.divineIron - iron0, lkMarks[0].iron + lkMarks[1].iron, reason: 'paid once');
      h.lkResult(90, h.lkWeek, rng);
      expect(h.lkBest, 900);
      expect(h.lkFull, 1);
      expect(h.lkResult(80, h.lkWeek - 1, rng).length, 1, reason: 'a run of another week');
      expect(h.lkBest, 900);
      expect(h.gold, h.goldIn - h.goldOut);
      final b = HeroData.fromJson(_round(h));
      expect((b.lkBest, b.lkPaid, b.lkTries, b.lkFull), (900, h.lkPaid, lkTriesPerDay, 1));
    });

    test('a new week keeps the old time for its place, paid once', () {
      final h = _hero();
      h.lkRoll('20261130');
      h.lkBest = 950;
      final w = h.lkWeek;
      h.lkRoll('20261208');
      expect(h.lkWeek, w + 1);
      expect((h.lkBest, h.lkLastWeek, h.lkLastBest, h.lkRankDue), (0, w, 950, true));
      final iron = h.divineIron;
      expect(h.payLkRank(1), isNotEmpty);
      expect(h.divineIron, iron + lkRanks.first.iron);
      expect(h.seasonTitles, contains(lkTitle));
      expect(h.payLkRank(1), isEmpty);
    });

    test('four full weeks earn the outfit', () {
      final h = _hero();
      final rng = math.Random(1);
      for (var i = 0; i < lkCostumeWeeks; i++) {
        h.lkRoll(vnDayKey());
        h.lkPaid = 0;
        h.lkResult(90, h.lkWeek, rng);
      }
      expect(h.ownedCostumes, contains('lk_bachy'));
    });

    test('the label and the week number', () {
      expect(lkTimeLabel(834), '1:23.4');
      expect(lkTimeLabel(605), '1:00.5');
      expect(huntWeekOf('20261130'), 6);
    });
  });

  group('Gợi ý mạnh hơn', () {
    test('each tip gives what it says, and the hero is not touched', () {
      final h = _hero();
      h.gold = 5000000;
      h.freePoints = 20;
      h.addGem(const Gem(Hanh.kim, 6), 5);
      final before = jsonEncode(h.toJson());
      final tips = strongTips(h, limit: 20);
      expect(jsonEncode(h.toJson()), before);
      expect(tips.length, greaterThan(2));
      expect(tips.map((t) => t.kind).toSet().length, tips.length, reason: 'one a kind');
      for (final t in tips) {
        expect(t.gain, greaterThan(0));
        expect(t.cost, lessThanOrEqualTo(h.gold));
      }
      final pts = tips.firstWhere((t) => t.kind == StrongKind.points);
      final p0 = h.power;
      h.autoSpend();
      expect(h.power - p0, pts.gain);
    });

    test('is quick enough to open on a tap', () {
      final h = _hero();
      h.gold = 900000000;
      for (final hn in Hanh.values) {
        for (var t = 1; t <= 8; t++) {
          h.addGem(Gem(hn, t), 50);
        }
      }
      final s = Stopwatch()..start();
      strongTips(h);
      expect(s.elapsedMilliseconds, lessThan(1500));
    });

    test('nothing to do gives nothing', () {
      final h = HeroData(name: 'N', hanh: Hanh.moc)..gold = 0;
      h.freePoints = 0;
      h.skillPoints = 0;
      expect(strongTips(h).where((t) => t.cost > 0), isEmpty);
    });
  });

  group('small phones', () {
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

    Future<void> pump(WidgetTester t, Widget w, Size size) async {
      SharedPreferences.setMockInitialValues({});
      final h = _hero(Hanh.tho);
      for (final (i, p) in pets.indexed) {
        h.petLevels[p.id] = 20 + 10 * (i % 3);
        if (i % 3 > 0) h.petStages[p.id] = i % 3;
      }
      h.activePet = 'tiger';
      h.petSouls = 500;
      h.gold = 50000000;
      h.addGem(const Gem(Hanh.kim, 6), 5);
      h.lkRoll(vnDayKey());
      h.lkBest = 934;
      h.recompute();
      SaveService.instance.slots[0] = h;
      SaveService.instance.active = 0;
      Leaderboard.instance.debugEntries = const [];
      Leaderboard.instance.debugLk = [
        for (var i = 0; i < 12; i++)
          LbEntry(id: 'u${i}_0', name: 'Người chơi số $i', hanh: 4, level: 99, rebirths: 1, power: 800 + i * 13, tower: 0),
      ];
      addTearDown(() {
        Leaderboard.instance.debugLk = null;
        Leaderboard.instance.debugEntries = null;
      });
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        theme: buildTheme(),
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.1)),
          child: child!,
        ),
        home: w,
      ));
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
    }

    for (final size in const [Size(700, 330), Size(760, 344), Size(915, 412)]) {
      final at = '${size.width.round()}x${size.height.round()}';
      testWidgets('Luận Kiếm fits $at', (t) async {
        await pump(t, const LuanKiemScreen(), size);
        expect(t.takeException(), isNull);
        expect(find.textContaining('Khiêu chiến'), findsOneWidget);
        expect(t.getRect(find.textContaining('Khiêu chiến')).bottom, lessThan(size.height));
      });
      testWidgets('Linh thú fits $at and evolves', (t) async {
        await pump(t, const PetScreen(), size);
        expect(t.takeException(), isNull);
        final b = find.text('Tiến hóa');
        expect(b, findsWidgets);
        expect(t.getRect(b.first).bottom, lessThan(size.height));
        await t.tap(b.first);
        await t.pump(const Duration(milliseconds: 400));
        expect(t.takeException(), isNull);
        expect(find.textContaining('Linh Nguyên:'), findsOneWidget);
      });
      testWidgets('Thuộc tính and Thử thách fit $at', (t) async {
        await pump(t, const CharacterScreen(), size);
        expect(t.takeException(), isNull);
        await pump(t, const ChallengeScreen(), size);
        expect(t.takeException(), isNull);
      });
      testWidgets('Gợi ý mạnh hơn fits $at', (t) async {
        await pump(
            t,
            Scaffold(
              backgroundColor: lacquerDeep,
              body: Builder(
                builder: (c) => Center(child: TextButton(onPressed: () => showStrongerDialog(c), child: const Text('mở'))),
              ),
            ),
            size);
        await t.tap(find.text('mở'));
        await t.pump(const Duration(milliseconds: 400));
        expect(t.takeException(), isNull);
        expect(find.text('Gợi ý mạnh hơn'), findsOneWidget);
        expect(find.text('Đi'), findsWidgets);
      });
    }
  });
}
