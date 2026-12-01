import 'dart:math' as math;

import 'auto_config.dart';
import 'content.dart';
import 'gems.dart';
import 'hanh.dart';
import 'hero.dart';
import 'i18n.dart';
import 'items.dart';
import 'tam_ma.dart' show fmtThousands;
import 'weekly_hunt.dart';
import 'world_boss.dart' show vnDayKey;

/// Luận Kiếm (1.30.0): a weekly time trial on equal terms. Whoever enters
/// fights as a model hero of their sect ([fairHero]): the same level, gear,
/// gems and potential for all, with only their own looks, school (lưu phái)
/// and auto-fight settings. Three bosses in a row, the fastest time of the
/// week stands on the sect's own board, so a player of any lực chiến can
/// climb. The real hero is never touched: nothing is dropped, spent or
/// earned in the fight but the rewards below.
const int lkOpenLevel = 40;
const int lkTriesPerDay = 5;
const double lkTime = 240;
const int lkBosses = 3;
const int lkHpPots = 6, lkMpPots = 10;

/// Gear of the model hero.
const int lkPlus = 8, lkGemTier = 6, lkBranchLv = 5;

/// HP and attack of the three bosses over a level-99 monster of their kind
/// (tuned with test/luan_kiem_sim_test.dart).
const lkHpMul = [100.0, 130.0, 175.0];
const lkAtkMul = [2.6, 3.0, 3.5];

/// The bosses' HP and attack by the hero's sect (Kim, Mộc, Thủy, Hỏa, Thổ),
/// so the milestones ask about as much of each.
const lkSectHp = [1.31, 0.92, 1.0, 1.2, 0.83];
const lkSectAtk = [1.1, 0.52, 1.15, 0.7, 1.8];

/// The land and the three bosses of a week.
class LkWeek {
  const LkWeek(this.mapId, this.bosses);
  final String mapId;
  final List<String> bosses;
}

const lkWeeks = [
  LkWeek('vanvu', ['banditBoss', 'yetiKing', 'whiteDragon']),
  LkWeek('hoadiem', ['snakeKing', 'scorpionKing', 'kylin']),
  LkWeek('magiao', ['zombieKing', 'yetiKing', 'demonLord']),
  LkWeek('bangnguyen', ['scorpionKing', 'whiteDragon', 'yetiKing']),
  LkWeek('truclam', ['kylin', 'zombieKing', 'snakeKing']),
];

LkWeek lkWeekOf(int week) => lkWeeks[week % lkWeeks.length];

DungeonDef lkDungeon(HeroData real, int week) => DungeonDef(
      id: 'luankiem',
      name: tr('Luận Kiếm'),
      mapId: lkWeekOf(week).mapId,
      level: 99,
      waves: const [1, 1, 1],
      timeLimit: lkTime,
      fair: week,
      fairHero: fairHero(real),
    );

/// The model hero of [of]'s sect, with [of]'s looks and school.
HeroData fairHero(HeroData of) {
  final h = HeroData(name: of.name, hanh: of.hanh, female: of.female);
  while (h.level < maxLevel) {
    h.gainExp(h.expNeeded.toDouble());
  }
  h.bag.clear();
  // One life lived, for the school.
  h.rebirths = 1;
  h.branch = math.max(0, of.branch);
  h.branchLv = lkBranchLv;
  final rng = math.Random(4099 + of.hanh.index);
  h.equip.clear();
  for (final s in Slot.values) {
    final it = makeItem(slot: s, level: maxLevel, rarity: Rarity.epic, sect: h.sect, rng: rng)..plus = lkPlus;
    for (var i = 0; i < it.gems.length; i++) {
      it.gems[i] = Gem(of.hanh, lkGemTier);
    }
    h.equip[s] = it;
  }
  h.freePoints = (maxLevel - 1) * 5;
  h.spent.fillRange(0, h.spent.length, 0);
  h.autoSpend();
  h.autoLearn();
  h.hpPots = lkHpPots;
  h.mpPots = lkMpPots;
  h.costume = of.costume;
  h.hideHat = of.hideHat;
  h.ownedCostumes.addAll(of.ownedCostumes);
  h.autoCfg = AutoConfig.fromJson(of.autoCfg.toJson());
  h.recompute();
  h.notices.clear();
  return h;
}

/// Tenths of a second as "1:23.4".
String lkTimeLabel(int tenths) {
  final m = tenths ~/ 600, s = (tenths % 600) / 10;
  return '$m:${s.toStringAsFixed(1).padLeft(4, '0')}';
}

/// Times no one can beat (tenths): the rules refuse them as well.
const int lkMinTenths = 400;

/// Weekly milestones: a time (seconds) and what reaching it pays once.
class LkMark {
  const LkMark(this.seconds, this.goldMul, this.iron, this.stones, this.gemTier);
  final int seconds;

  /// Gold is this times the hero's rank (level + 100 a rebirth).
  final int goldMul;
  final int iron, stones, gemTier;

  int goldFor(HeroData h) => goldMul * (h.level + h.rebirths * 100);
}

const lkMarks = [
  LkMark(240, 1000, 20, 0, 0),
  LkMark(130, 1500, 30, 5, 0),
  LkMark(95, 2000, 50, 10, 6),
];

/// Board rewards of a finished week, per sect.
class LkRank {
  const LkRank(this.upTo, this.iron, this.stones, [this.title = '']);
  final int upTo, iron, stones;
  final String title;
}

const String lkTitle = 'Luận Kiếm Khôi Thủ';
const lkRanks = [
  LkRank(1, 120, 30, lkTitle),
  LkRank(3, 80, 20),
  LkRank(10, 60, 12),
  LkRank(30, 40, 6),
  LkRank(100, 20, 3),
];

LkRank? lkRankOf(int place) {
  if (place < 1) return null;
  for (final r in lkRanks) {
    if (place <= r.upTo) return r;
  }
  return null;
}

/// Weeks with every milestone that earn the outfit.
const int lkCostumeWeeks = 4;

extension LuanKiem on HeroData {
  bool get lkOpen => level >= lkOpenLevel || rebirths > 0;

  /// A new day's tries; a new week, whose old time waits for its place.
  void lkRoll(String day) {
    final w = huntWeekOf(day);
    if (lkWeek != w) {
      if (lkWeek > 0 && lkBest > 0 && w > lkWeek) {
        lkLastWeek = lkWeek;
        lkLastBest = lkBest;
        lkRankDue = true;
      }
      lkWeek = w;
      lkBest = 0;
      lkPaid = 0;
    }
    if (lkDay != day) {
      lkDay = day;
      lkTries = 0;
    }
  }

  int get lkTriesLeft => math.max(0, lkTriesPerDay - lkTries);

  bool lkStart(String day) {
    lkRoll(day);
    if (!lkOpen || lkTriesLeft <= 0) return false;
    lkTries++;
    return true;
  }

  bool lkMarkPaid(int i) => lkPaid & (1 << i) != 0;

  /// A finished run of [seconds]: the best time, and the milestones it
  /// reaches for the first time this week. A run begun in another week
  /// ([week]) counts for nothing.
  List<String> lkResult(double seconds, int week, math.Random rng) {
    lkRoll(vnDayKey());
    if (week != lkWeek) return [tr('Tuần Luận Kiếm đã đổi, lượt này không tính.')];
    final t = math.max(1, (seconds * 10).round());
    final lines = <String>[];
    if (lkBest == 0 || t < lkBest) {
      lkBest = t;
      lines.add(tr('Kỷ lục tuần mới: {t}', {'t': lkTimeLabel(t)}));
    }
    for (var i = 0; i < lkMarks.length; i++) {
      final m = lkMarks[i];
      if (lkMarkPaid(i) || t > m.seconds * 10) continue;
      lkPaid |= 1 << i;
      final g = m.goldFor(this);
      gold += g;
      divineIron += m.iron;
      starStones += m.stones;
      lines.add(tr('Mốc {s} giây: +{g} lượng, +{iron} Thần Thiết', {'s': m.seconds, 'g': fmtThousands(g), 'iron': m.iron}));
      if (m.stones > 0) lines.add(tr('+{p0} Tinh Thạch', {'p0': m.stones}));
      if (m.gemTier > 0) {
        final gem = Gem(Hanh.values[rng.nextInt(5)], m.gemTier);
        addGem(gem);
        lines.add(gem.name);
      }
      if (i == lkMarks.length - 1) {
        lkFull++;
        unlockCostumes();
      }
    }
    return lines;
  }

  /// Pays the finished week's board [place] once (0: not on the board).
  List<String> payLkRank(int place) {
    if (!lkRankDue) return const [];
    lkRankDue = false;
    final r = lkRankOf(place);
    if (r == null) return const [];
    divineIron += r.iron;
    starStones += r.stones;
    final lines = [
      tr('Hạng {place} Luận Kiếm tuần trước:', {'place': place}),
      tr('+{iron} Thần Thiết', {'iron': r.iron}),
      tr('+{p0} Tinh Thạch', {'p0': r.stones}),
    ];
    if (r.title.isNotEmpty && seasonTitles.add(r.title)) lines.add(tr('Danh hiệu « {rTitle} »', {'rTitle': tr(r.title)}));
    return lines;
  }
}
