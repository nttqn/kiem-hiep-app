import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/codex.dart';
import 'package:kiem_hiep/core/codex_more.dart';
import 'package:kiem_hiep/core/content.dart';
import 'package:kiem_hiep/core/costumes.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/live_event.dart';
import 'package:kiem_hiep/core/mounts.dart';
import 'package:kiem_hiep/core/pets.dart';
import 'package:kiem_hiep/core/sects.dart';
import 'package:kiem_hiep/core/word_event.dart';
import 'package:kiem_hiep/core/world_boss.dart' show vnDayKey;
import 'package:kiem_hiep/core/festival.dart' show dayAfter;

HeroData hero() => HeroData(name: 'Thử', hanh: Hanh.kim)..level = 60;

HeroData roundTrip(HeroData h) => HeroData.fromJson(jsonDecode(jsonEncode(h.toJson())) as Map<String, dynamic>);

/// Every monster and the boss of [m] beaten [n] / [boss] times.
void beat(HeroData h, MapDef m, int n, int boss) {
  for (final id in m.mobs) {
    h.mobKills[id] = n;
  }
  h.bossKillsById[m.boss] = boss;
}

void main() {
  tearDown(() => liveEvents = const []);

  group('Vạn thú phổ stars', () {
    test('★2 needs ★1 taken, ★3 needs ★2, each adds half the bonus', () {
      final h = hero();
      final m = codexLands.first;
      final (b, v) = codexLandBonus[m.id]!;
      beat(h, m, codexMobGoals[2], codexBossGoals[2]);
      expect(h.codexClaimable(codexLandPage(m.id, 2)), isFalse);
      expect(h.codexClaimable(codexLandPage(m.id, 3)), isFalse);
      expect(h.codexClaim(codexLandPage(m.id)), isNotEmpty);
      expect(h.codexClaimable(codexLandPage(m.id, 3)), isFalse);
      final g0 = h.gold, e0 = h.essence;
      expect(h.codexClaim(codexLandPage(m.id, 2)), isNotEmpty);
      expect(h.gold - g0, codexLandGold(0) * codexStarGoldMul[1]);
      expect(h.essence - e0, codexStarEssence[1]);
      expect(h.codexClaim(codexLandPage(m.id, 3)), isNotEmpty);
      expect(h.codexLandStars(m), 3);
      expect(h.codexBonuses()[b], closeTo(v * (1 + 2 * codexStarBonusShare), 1e-9));
    });

    test('★2 counts its own goals', () {
      final h = hero();
      final m = codexLands[2];
      beat(h, m, codexMobGoal, codexBossGoal);
      h.codexClaim(codexLandPage(m.id));
      expect(h.codexLandProgress(m, 2), (0, m.mobs.length + 1));
      beat(h, m, codexMobGoals[1], codexBossGoals[1] - 1);
      expect(h.codexClaimable(codexLandPage(m.id, 2)), isFalse);
      h.bossKillsById[m.boss] = codexBossGoals[1];
      expect(h.codexClaimable(codexLandPage(m.id, 2)), isTrue);
    });

    test('kills now count up to the ★3 goal and survive a save', () {
      final h = hero();
      final mob = mobById[codexLands.first.mobs.first]!;
      for (var i = 0; i < codexMobGoals[2] + 50; i++) {
        h.codexKill(mob);
      }
      expect(h.mobKills[mob.id], codexMobGoals[2]);
      expect(roundTrip(h).mobKills[mob.id], codexMobGoals[2]);
    });

    test('Cửu U and Huyết Hải have pages but not in the title', () {
      expect(codexAllLands.map((m) => m.id), containsAll(['cuuu', 'huyethai']));
      expect(codexLands.map((m) => m.id), isNot(contains('cuuu')));
      final h = hero();
      beat(h, abyssMap, codexMobGoal, codexBossGoal);
      expect(h.codexClaimable(codexLandPage('cuuu')), isTrue);
      h.codexClaim(codexLandPage('cuuu'));
      expect(h.codexBonuses()[Bonus.atkPct], closeTo(codexLandBonus['cuuu']!.$2, 1e-9));
    });

    test('all open lands at ★3 give the star title', () {
      final h = hero();
      for (final m in codexLands) {
        beat(h, m, codexMobGoals[2], codexBossGoals[2]);
        for (var s = 1; s <= codexStars; s++) {
          h.codexClaim(codexLandPage(m.id, s));
        }
      }
      expect(h.seasonTitles, containsAll([codexLandTitle, codexLandStarTitle]));
    });
  });

  group('Boss phổ', () {
    test('runs count up to the goal, a page pays once and saves', () {
      final h = hero();
      final e = bossBookEntries.first;
      expect(e.kind, BossKind.world);
      for (var i = 0; i < e.goal + 3; i++) {
        h.bossBookNote(BossKind.world, e.id);
      }
      expect(h.bossBookCount(e), e.goal);
      // Unknown ids are ignored.
      h.bossBookNote(BossKind.golden, 'nobody');
      expect(h.bossBook.length, 1);
      final back = roundTrip(h);
      expect(back.bossBookCount(e), e.goal);
      final g0 = h.gold;
      expect(h.codexClaim(e.page), isNotEmpty);
      expect(h.gold - g0, bossPageGold(e));
      expect(h.codexClaim(e.page), isEmpty);
      expect(h.codexBonuses()[e.bonus], greaterThanOrEqualTo(e.value - 1e-9));
    });

    test('every page together gives the title', () {
      final h = hero();
      for (final e in bossBookEntries) {
        for (var i = 0; i < e.goal; i++) {
          h.bossBookNote(e.kind, e.id);
        }
        expect(h.codexClaimable(e.page), isTrue, reason: e.key);
        h.codexClaim(e.page);
      }
      expect(h.seasonTitles, contains(bossBookTitle));
      expect(h.codexReady, 0);
    });
  });

  group('Sưu tập phổ', () {
    test('a pet page wants every form', () {
      final h = hero();
      final p = collectPages.firstWhere((p) => p.kind == CollectKind.pet);
      expect(h.collectProgress(p), (0, maxPetStage + 1));
      h.petLevels[p.id] = 1;
      expect(h.collectProgress(p), (1, maxPetStage + 1));
      h.petStages[p.id] = maxPetStage;
      expect(h.codexClaimable(p.page), isTrue);
      expect(h.codexClaim(p.page), isNotEmpty);
    });

    test('paid outfits are in no group; every other outfit is', () {
      final grouped = costumeGroups.values.expand((g) => g.$2).toSet();
      for (final c in costumes) {
        final paid = c.source == CostumeSource.firstPay || c.source == CostumeSource.pass;
        expect(grouped.contains(c.source), !paid, reason: c.id);
      }
      final mountFrom = mountGroups.values.expand((g) => g.$2).toSet();
      for (final m in mounts) {
        expect(mountFrom, contains(m.source), reason: m.id);
      }
    });

    test('owning everything fills both titles', () {
      final h = hero();
      for (final p in pets) {
        h.petLevels[p.id] = 1;
        h.petStages[p.id] = maxPetStage;
      }
      for (final m in mounts) {
        h.mountLevels[m.id] = 1;
      }
      h.ownedCostumes.addAll(costumes.map((c) => c.id));
      for (final p in collectPages) {
        expect(h.codexClaim(p.page), isNotEmpty, reason: p.page);
      }
      expect(h.seasonTitles, containsAll([collectPetTitle, collectLookTitle]));
    });
  });

  group('Ghép chữ', () {
    void runFor(int days, {String id = 'noel'}) {
      final today = vnDayKey();
      liveEvents = [LiveEvent(id: id, chu: 'thienha', from: today, until: dayAfter(today, days))];
    }

    test('a console document with only chu is an event', () {
      final e = LiveEvent.fromMap('x', {'chu': 'thienha', 'from': '20261218', 'until': '20261228'});
      expect(e, isNotNull);
      expect(e!.chu, 'thienha');
      expect(e.perks, isEmpty);
    });

    test('no run, no letters; a run drops them up to the day cap', () {
      final h = hero();
      final rng = math.Random(3);
      final mob = mobById[codexLands.first.mobs.first]!;
      expect(h.wordKill(big: true, boss: true, rng: rng), isEmpty);
      runFor(3);
      var got = 0;
      for (var i = 0; i < 20000; i++) {
        got += h.wordKill(big: mob.boss, boss: false, rng: rng).length;
      }
      expect(got, wordDayCap);
      expect(h.wordLetters.values.fold(0, (a, b) => a + b), wordDayCap);
      // Rare letters are rarer.
      expect(h.wordHave('VÕ'), greaterThan(h.wordHave('ĐỆ')));
    });

    test('a low-level hero gets none', () {
      final h = hero()..level = 5;
      runFor(3);
      expect(h.wordKill(big: true, boss: true, rng: math.Random(1)), isEmpty);
    });

    test('a trade takes the letters, pays and counts toward its limit', () {
      final h = hero();
      runFor(3);
      final w = wordSetById['thienha']!;
      final top = w.phrases.last;
      for (final l in w.letters.keys) {
        h.wordLetters[l] = 20;
      }
      h.wordRoll('noel', vnDayKey());
      final s0 = h.starStones;
      expect(h.wordTrade(top, math.Random(1)), isNotEmpty);
      expect(h.seasonTitles, contains(top.title));
      expect(h.starStones - s0, 8);
      expect(h.wordHave('ĐỆ'), 19);
      // The title only once; the rest still pays.
      final lines = h.wordTrade(top, math.Random(1));
      expect(lines.any((l) => l.contains(top.title)), isFalse);
      for (var i = 2; i < top.limit; i++) {
        h.wordTrade(top, math.Random(1));
      }
      expect(h.wordTradedOf(top), top.limit);
      expect(h.wordCanTrade('noel', top), isFalse);
      // A new run starts the limits over, the letters stay.
      runFor(3, id: 'tet');
      final left = h.wordHave('HIỆP');
      expect(h.wordTrade(top, math.Random(1)), isNotEmpty);
      expect(h.wordTradedOf(top), 1);
      expect(h.wordHave('HIỆP'), left - 1);
    });

    test('not enough letters, no trade', () {
      final h = hero();
      runFor(3);
      final p = wordSetById['thienha']!.phrases.first;
      h.wordLetters['VÕ'] = 1;
      expect(h.wordTrade(p, math.Random(1)), isEmpty);
      expect(h.wordHave('VÕ'), 1);
    });

    test('the exchange stays open after the drops end, then closes', () {
      final today = vnDayKey();
      liveEvents = [LiveEvent(id: 'old', chu: 'thienha', from: dayAfter(today, -10), until: dayAfter(today, -2))];
      expect(wordRunOn(today), isNull);
      expect(wordShopOn(today), isNotNull);
      final h = hero();
      expect(h.wordKill(big: true, boss: true, rng: math.Random(1)), isEmpty);
      liveEvents = [LiveEvent(id: 'old', chu: 'thienha', from: dayAfter(today, -10), until: dayAfter(today, -wordShopDays - 1))];
      expect(wordShopOn(today), isNull);
    });

    test('melting turns five of one letter into another', () {
      final h = hero();
      runFor(3);
      h.wordLetters['VÕ'] = 7;
      final got = h.wordMelt('VÕ', math.Random(2));
      expect(got, isNotNull);
      expect(got, isNot('VÕ'));
      expect(h.wordHave('VÕ'), 2);
      expect(h.wordHave(got!), 1);
      expect(h.wordMelt('VÕ', math.Random(2)), isNull);
    });

    test('letters and trades survive a save', () {
      final h = hero();
      runFor(3);
      h.wordKill(big: false, boss: true, rng: math.Random(1));
      h.wordTraded['volam'] = 4;
      final back = roundTrip(h);
      expect(back.wordLetters, h.wordLetters);
      expect(back.wordTraded['volam'], 4);
      expect(back.wordRun, 'noel');
      expect(back.wordToday, wordBossLetters);
    });
  });
}
