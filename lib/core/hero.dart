import 'dart:math' as math;

import '../app_version.dart';
import 'activity.dart';
import 'alchemy.dart';
import 'arena.dart';
import 'auto_config.dart';
import 'pass_extras.dart';
import 'body_train.dart';
import 'branches.dart';
import 'bounty.dart';
import 'comeback.dart' show comebackExp, comebackGold;
import 'companions.dart';
import 'essence.dart';
import 'content.dart';
import 'dai_hoi.dart';
import 'costumes.dart';
import 'divine.dart';
import 'fatigue.dart';
import 'funnel.dart';
import 'gold_sets.dart';
import 'fishing.dart';
import 'luan_hoi.dart';
import 'mail.dart';
import 'newbie.dart';
import 'ngo_dao.dart';
import 'tam_ma.dart' show fmtThousands;
import 'tien_khi.dart';
import 'gems.dart';
import 'guild.dart';
import 'guild_war.dart';
import 'hanh.dart';
import 'items.dart';
import 'legacy.dart';
import 'live_event.dart';
import 'codex.dart';
import 'word_event.dart';
import 'mentor.dart';
import 'ky_ngo.dart';
import 'bond.dart';
import 'lore.dart';
import 'manor.dart';
import 'manuals.dart';
import 'meridians.dart';
import 'monthly.dart';
import 'mount_skins.dart';
import 'mount_stars.dart';
import 'mounts.dart';
import 'nightmare.dart';
import 'pet_evolve.dart';
import 'pets.dart';
import 'premium.dart';
import 'realm.dart';
import 'sect_duty.dart';
import 'star_up.dart';
import 'tang_bao.dart';
import 'tower.dart';
import 'treasure.dart';
import 'week_goals.dart';
import 'gear_sets.dart';
import 'ledger.dart';
import 'weekly_hunt.dart';
import 'world_boss.dart';
import 'sects.dart';
import 'stats.dart';
import 'unlocks.dart';
import 'version.dart';
import 'i18n.dart';
import 'newcomer.dart';

/// 1234567 as "1.234.567" (Vietnamese grouping) for reward lines.
String _thousands(int v) {
  final s = v.abs().toString();
  final b = StringBuffer(v < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(thouSep);
    b.write(s[i]);
  }
  return b.toString();
}

const int maxLevel = 99;

/// Nội lực a skill costs, as a multiple of its listed cost, by hero level
/// (1.12.0). Skill costs were fixed while the pool and its regen grew with
/// level, so past level 30 nothing ever ran dry and Nội lực potions went
/// unused (players' feedback; tool/mp_probe_test.dart: a top hero regained
/// twice what casting every skill on cooldown spent). From level 20 the
/// costs grow with level: x1.6 at 44, x3 at 99.
double mpCostMul(int level) => 1 + math.max(0, level - 20) / 40;

/// Share of the Nội lực pool regained a second in a fight (twice that out
/// of one); was 2% before 1.12.0.
const double mpRegenRate = 0.012;

/// Linh Phách Đơn: EXP per pill, and pills per Thần Thiết at Kỳ Trân Các.
const int soulPillExpCost = 1000000;
const int soulPillsPerIron = 5;
const int pointsPerLevel = 5;

// Chuyển sinh: at level 99 with a full EXP bar the hero may be reborn at
// [rebirthLevel], keeping gear, skills, gems, pets and gold, for permanent
// bonuses that stack with each rebirth.
const int maxRebirths = 6;

/// Extra crit damage over the base 150%, with diminishing returns (1.9.0):
/// the first [critSoftFull] counts in full, the rest at [critSoftRate]. A
/// Liệt Hỏa Bang hero stacking 18 bản mệnh Hỏa gems reached about
/// +1,200%, which on its own made lực chiến 2.4x that of the same gear
/// with HP gems. With these values that build loses 18%, the top Hỏa
/// player 10%, heroes under +800% nothing (measured on real saves).
const double critSoftFull = 8;
const double critSoftRate = 0.5;

/// 1.13.4: points past a cap are no longer lost. Each 1% chí mạng over
/// [critCap] gives [overCritToCritDmg]% crit damage, each 1% né tránh over
/// [dodgeCap] that many % HP, each 1% tốc đánh over [aspdCap] that many %
/// attack. Bách Độc Môn (thân pháp: crit, dodge and speed from every point)
/// had the most thrown away, so the same gear gave it the lowest lực chiến.
const double dodgeCap = 0.35;

/// Share of uy lực độc/thiêu that lực chiến counts (1.13.4).
const double powerDotWeight = 0.1;
const double overCritToCritDmg = 0.5;
const double overAspdToAtk = 0.1;

/// Né tránh over [dodgeCap] as extra HP (1.13.6): rising, then levelling
/// off at +[overDodgeHpMax], half of it at [overDodgeHpHalf] over. 1.13.5
/// gave 1% HP per 1% over with no end, and a thân pháp build (some 1,265
/// points, dodge near 200%) tripled its HP: 142k on the board.
const double overDodgeHpMax = 0.4;
const double overDodgeHpHalf = 0.8;

double overDodgeHp(double over) => over <= 0 ? 0 : overDodgeHpMax * over / (over + overDodgeHpHalf);

double critDmgSoftCap(double extra) => extra <= critSoftFull ? extra : critSoftFull + (extra - critSoftFull) * critSoftRate;

/// Lục chuyển (1.6.0): the sixth life needs [lucChuyenExpNeed] times the
/// EXP a level, but every level gives [lucChuyenPoints] more potential.
const int lucChuyen = 6;
const double lucChuyenExpNeed = 4;
const int lucChuyenPoints = 5;

/// Linh Phách Đơn the [n]th rebirth takes (1.6.0): ten per rebirth from
/// the sixth on (60, then 70...), spent when reborn.
int rebirthPillCost(int n) => n >= lucChuyen ? n * 10 : 0;
const int rebirthLevel = 10;
const int rebirthPoints = 40;
const double rebirthHpAtk = 0.05;
const double rebirthDef = 0.04;
const double rebirthExp = 0.5;

/// Monster gold per rebirth (1.11.1), as [rebirthExp].
const double rebirthGold = 0.5;

/// Permanent bonuses after [n] rebirths.
Map<Bonus, double> rebirthBonuses(int n) => n <= 0
    ? const {}
    : {Bonus.hpPct: rebirthHpAtk * n, Bonus.atkPct: rebirthHpAtk * n, Bonus.defPct: rebirthDef * n};
/// Gear slots in the bag; materials sit in Túi đồ → Vật phẩm and take none.
const int bagSize = 60;

// ---------------------------------------------------------------- balance

double mobExpAt(int l) => 8 + 4.0 * l;
int expToNext(int l) => (mobExpAt(l) * (20 + 3.0 * l + 0.25 * l * l) * earlyExpEase(l)).round();

/// The first levels come quicker (1.5.0: half of new players left before
/// level 10): 60% of the EXP at level 1, rising to all of it at 15.
double earlyExpEase(int l) => l >= 15 ? 1 : 0.6 + 0.4 * (l - 1) / 14;
double mobHpAt(int l) => 150 + 50.0 * l + 2.0 * l * l;
double mobAtkAt(int l) => 8 + 5.0 * l;
double mobDefAt(int l) => 5 + 2.5 * l;

/// Share of damage a defender with [def] shrugs off from an attacker of
/// [attackerLevel].
double mitigation(double def, int attackerLevel) =>
    def / (def + 40 + 12 * attackerLevel);

/// Killing far weaker monsters pays little, so heroes move on.
double expLevelFactor(int heroLevel, int mobLevel) {
  final d = mobLevel - heroLevel;
  if (d >= 0) return 1 + math.min(d, 5) * 0.05;
  if (d >= -4) return 1;
  if (d >= -8) return 0.6;
  return 0.25;
}

/// Derived numbers the fight uses.
class Stats {
  double maxHp = 0, maxMp = 0, atk = 0, def = 0;
  double crit = 0, critDmg = 0, dodge = 0, aspd = 1, move = 0;

  /// What chí mạng, né tránh and tốc đánh have past their caps (shown on
  /// the character sheet; already turned into crit damage, HP and attack).
  double overCrit = 0, overDodge = 0, overAspd = 0;
  double hpRegen = 0, mpRegen = 0, skillDmg = 0, cdr = 0, dotPct = 0;
  List<int> attrs = [0, 0, 0, 0];
}

class DailyQuest {
  DailyQuest({
    required this.type,
    required this.target,
    required this.count,
    required this.exp,
    required this.gold,
    this.progress = 0,
    this.done = false,
  });

  final QuestType type;

  /// Monster id, '*' for any monster, or '' for any dungeon.
  final String target;
  final int count;
  final int exp;
  final int gold;
  int progress;
  bool done;

  String get goal => switch (type) {
        QuestType.kill => target == '*'
            ? tr('Hạ {count} quái bất kỳ', {'count': count})
            : tr('Hạ {count} {p0}'
                ' ({p1})', {'count': count, 'p0': tr(mobById[target]!.name), 'p1': mapOfMob(target)?.name ?? ''}),
        QuestType.boss => tr('Đánh bại {p0}', {'p0': tr(mobById[target]!.name)}),
        QuestType.dungeon => tr('Vượt ải bất kỳ {count} lần', {'count': count}),
        QuestType.level || QuestType.elite => '',
      };

  Map<String, dynamic> toJson() => {
        't': type.index,
        'g': target,
        'c': count,
        'e': exp,
        'o': gold,
        'p': progress,
        'd': done,
      };

  static DailyQuest fromJson(Map<String, dynamic> m) => DailyQuest(
        type: QuestType.values[m['t'] as int],
        target: m['g'] as String,
        count: m['c'] as int,
        exp: m['e'] as int,
        gold: m['o'] as int,
        progress: m['p'] as int,
        done: m['d'] as bool,
      );
}

/// What happened to the hero that the UI should announce.
class Notice {
  Notice(this.text, {this.color = 0xFFFFF3C4, this.big = false, this.cue});
  final String text;
  final int color;
  final bool big;

  /// Sound to play with it ('levelup', 'quest'), so the UI never has to
  /// read the (translated) text to pick one.
  final String? cue;
}

/// Everything saved about one character.
class HeroData {
  HeroData({required this.name, required this.hanh, this.female = false}) {
    skillLv[0] = 1;
    recompute();
  }

  String name;

  /// Last rename (server ms, 0 = never) and the names worn before.
  int renamedAt = 0;
  List<String> oldNames = [];

  final Hanh hanh;
  bool female;
  int level = 1;
  int exp = 0;

  /// Lượng, with its ledger (sổ vàng, 1.24.1): every change goes through
  /// [gold]'s setter, which adds it to [goldIn] or [goldOut], so the
  /// balance always equals what came in less what went out. A save whose
  /// "gold" was edited by hand no longer does ([goldUnaccounted]). Saves
  /// from before the ledger open it with the gold they held.
  int _gold = 80;
  int goldIn = 80, goldOut = 0;

  /// Lượng bought with real money (Hòm/Rương/Kho Ngân Lượng), counted from
  /// 1.25 on; the hoard check lets a buyer spend that much more.
  int goldBought = 0;

  /// Lượng from sold herbs, counted from 1.34.0 on; the hoard check lets it
  /// be spent too, up to what play time can gather. Always saved, even at 0:
  /// a save without it has its earlier sales guessed ([guessHerbSold]).
  int herbSold = 0;

  /// What herbs sold on 1.33.0, which kept no count, may have brought: the
  /// top-tier ones [kills] usually drop, less those still held. 1.33.0 took
  /// top players off the boards for spending this gold (2026-12-12).
  int guessHerbSold() =>
      math.max(0, (kills * herbsPerKill).floor() - herbs.last) * herbGold(herbs.length - 1);

  /// Hộp Tinh Phách (1.27.0): the week of the last box, boxes bought that
  /// week, and every Tinh Phách ever bought (the ceilings allow them).
  int soulPackWeek = 0, soulPackN = 0, soulsBought = 0;

  /// Weekly wares of Tàng Kinh Các and Tiệm Uy danh (1.32.1): the week and
  /// buys by ware id ([SectOffer.wareId], [ArenaOffer.wareId]).
  int wareWeek = 0;
  final Map<String, int> wareBuys = {};

  /// Buys of [id] left this week at [perWeek] a week.
  int wareLeft(String id, int perWeek) {
    final w = huntWeekOf(vnDayKey());
    if (w != wareWeek) {
      wareWeek = w;
      wareBuys.clear();
    }
    return math.max(0, perWeek - (wareBuys[id] ?? 0));
  }

  /// Mộc nhân luyện công (1.27.0): best damage a second.
  int dummyBest = 0;

  /// Bộ trang bị (1.27.0): the last [Item.uid] given, and the saved sets.
  int itemUid = 0;
  final List<GearSet?> gearSets = List.filled(gearSetCount, null);

  /// Ngọc theo người (1.28.0, asked for by a top player): putting on a set
  /// fills the incoming pieces' empty sockets from the pieces taken off.
  bool gearSetGems = true;
  int get gold => _gold;
  set gold(int v) {
    final d = v - _gold;
    if (d > 0) {
      goldIn += d;
    } else {
      goldOut -= d;
    }
    _gold = v;
  }

  /// Lượng held beyond what the ledger accounts for (0 on an honest save).
  int get goldUnaccounted => _gold - (goldIn - goldOut);

  /// Points put in str, dex, vit, ene on top of the sect's base.
  final List<int> spent = [0, 0, 0, 0];
  int freePoints = 0;
  int skillPoints = 0;
  /// Levels of the sect's skills: six regular ones and the tuyệt kỹ.
  final List<int> skillLv = List.filled(7, 0);

  /// Points trained into each kinh mạch, by phase.
  final List<int> meridianPts = List.filled(5, 0);
  final Map<Slot, Item> equip = {};
  final List<Item> bag = [];
  int hpPots = 30;
  int mpPots = 10;
  int mainQuest = 0;
  int mainProgress = 0;
  String dailyDate = '';
  List<DailyQuest> daily = [];
  final Map<String, int> dungeonStars = {};
  int kills = 0;
  double playSeconds = 0;
  /// Tự bán: picked-up gear of this rarity (index) or lower is sold at
  /// once; -1 keeps everything.
  int autoSellUpTo = -1;

  /// Tinh Hoa (1.18.0, essence.dart): held, the exchange's week and buys,
  /// and Tự phân giải (rarity index broken down on pick-up, -1 none).
  int essence = 0;
  int essWeek = 0;
  final Map<String, int> essBought = {};
  int autoSalvageUpTo = -1;

  /// 1.18.1: with the bag full, sell new pick-ups for gold instead of
  /// breaking them down (Tự phân giải still applies on its own).
  bool fullBagSell = false;

  /// Tinh Hoa the last [addItem] broke its piece into (0 when kept or sold).
  int lastEssence = 0;

  /// 1.18.1, this run of the app only (not saved): Quý+ pieces sold or
  /// broken down on pick-up, newest first, for Mua lại; and the tally
  /// shown on the way back to town ([takeGoneTally]).
  final List<GoneItem> gone = [];
  int goneSold = 0, goneGold = 0, goneSalv = 0, goneEss = 0;

  void _gone(Item it, {int gold = 0, int essence = 0}) {
    if (gold > 0) {
      goneSold++;
      goneGold += gold;
    } else {
      goneSalv++;
      goneEss += essence;
    }
    if (it.rarity.index < Rarity.rare.index) return;
    gone.insert(0, GoneItem(it, gold, essence));
    if (gone.length > goneKeep) gone.removeLast();
  }

  /// "Đồ nhặt được: đã bán …" once, then the tally starts over; null if
  /// nothing went.
  String? takeGoneTally() {
    if (goneSold == 0 && goneSalv == 0) return null;
    final parts = [
      if (goneSold > 0) tr('bán {goneSold} món (+{p0} lượng)', {'goneSold': goneSold, 'p0': fmtThousands(goneGold)}),
      if (goneSalv > 0) tr('phân giải {goneSalv} món (+{goneEss} Tinh Hoa)', {'goneSalv': goneSalv, 'goneEss': goneEss}),
    ];
    goneSold = goneGold = goneSalv = goneEss = 0;
    return tr('Đồ nhặt được: đã {p0}. Lỡ tay? Hành trang → Mua lại.', {'p0': parts.join(', ')});
  }

  /// Takes [g] back into the bag for what it fetched; null when done, else
  /// why not.
  String? buyBack(GoneItem g) {
    if (!gone.contains(g)) return tr('Món này không còn.');
    if (bag.length >= bagSize) return tr('Hành trang đã đầy.');
    if (gold < g.gold) return tr('Không đủ lượng.');
    if (essence < g.essence) return tr('Không đủ Tinh Hoa.');
    gold -= g.gold;
    essence -= g.essence;
    gone.remove(g);
    bag.add(g.item);
    return null;
  }
  int seed = 0;

  /// When this save was last written (ms since epoch); cloud sync keeps
  /// whichever copy is newer.
  int savedAt = 0;

  /// The save number ([saveVersionOf]) this copy is known to be whole at:
  /// raised once the cloud copy has been compared, so a copy an older game
  /// has clipped still counts as older after the update. 0: before 1.30.1.
  int saveVer = 0;

  /// The last dungeon payout, so a rewarded ad can pay it again.
  // Retention: login gift cycle, records for achievements, worn title.
  String lastLoginDate = '';
  int loginDay = 0;
  int bossKills = 0;
  int bestPlus = 0;
  bool ownedLegend = false;
  final Set<String> achClaimed = {};
  String title = '';

  // Gems in the bag by Gem.key, pets owned with their level, the pet out,
  // and kills per boss (for the pet drop pity).
  final Map<String, int> gemBag = {};
  final Map<String, int> petLevels = {};
  String activePet = '';

  /// Evolutions by pet, and Linh Nguyên held (pet_evolve.dart, 1.30.0).
  final Map<String, int> petStages = {};
  int petSouls = 0;

  /// Luận Kiếm (luan_kiem.dart, 1.30.0): the week, its best time (tenths of
  /// a second, 0 none) and milestones paid, the day and its tries, the last
  /// finished week and time with whether its place is still to be paid, and
  /// weeks with every milestone.
  int lkWeek = 0, lkBest = 0, lkPaid = 0, lkTries = 0, lkLastWeek = 0, lkLastBest = 0, lkFull = 0;
  String lkDay = '';
  bool lkRankDue = false;
  final Map<String, int> bossKillsById = {};

  /// When each field's boss last fell (ms, by map id), so leaving and
  /// coming back does not bring it back before [fieldBossRespawnSec]
  /// (1.24.1: re-entering U Minh Huyết Hải every 20 s farmed its boss ~6x
  /// faster than standing there).
  final Map<String, int> fieldBossAt = {};

  /// Huyết Hải Cấm Địa (1.32.0, cam_dia.dart): ticket seconds left, which
  /// run only while inside, and the VN day and tickets bought that day.
  double bcLeft = 0;
  String bcDay = '';
  int bcBuys = 0;

  /// Times reborn (chuyển sinh), 0..[maxRebirths].
  int rebirths = 0;

  /// Highest Tháp Thử Luyện floor cleared.
  int towerBest = 0;

  // Boss Thế Giới, per Vietnam day: runs used (free and ad), the day's total
  // and best run, and which damage milestones were claimed (bit mask).
  String wbDay = '';
  int wbRuns = 0;
  int wbAdRuns = 0;
  int wbTotal = 0;
  int wbBest = 0;
  int wbClaimed = 0;

  /// Luân Hồi: quest index in this rebirth's chapter, and chapters finished.
  int rbQuest = 0;
  int rbDone = 0;

  // Bảng Truy Nã: the posted bounties, and per day the new ones still to
  // come and the ad refreshes used.
  final List<Bounty> bounties = [];
  String bountyDay = '';
  int bountyLeft = 0;
  int bountyAds = 0;

  // Ngoại trang: outfits owned, the one worn ('' shows the gear's own look),
  // and whether the hat is hidden.
  final Set<String> ownedCostumes = {};
  String costume = '';
  bool hideHat = false;

  // Kỳ Trân Các, per day: refreshes made and offers bought (indices).
  String shopDay = '';
  int shopRefresh = 0;
  final Set<int> shopBought = {};

  // Thú cưỡi: mounts owned with their level, the one ridden, and whether
  // the hero rides at all.
  final Map<String, int> mountLevels = {};
  String activeMount = '';

  /// Stars by mount and Mã Hồn held (mount_stars.dart, 1.32.2).
  final Map<String, int> mountStars = {};
  int mountSouls = 0;

  /// Mount looks bought, and the one each mount wears.
  final Set<String> ownedSkins = {};
  final Map<String, String> mountSkin = {};
  bool riding = true;

  // Luyện đan: herbs by tier, pills on hand, buff time left (play seconds)
  // and Tẩy Tủy Đan eaten.
  final List<int> herbs = List.filled(herbNames.length, 0);
  final Map<String, int> pills = {};
  final Map<String, double> buffs = {};
  int potentialPills = 0;

  // Lôi đài: points, Uy danh, per day fights and ad fights, the day the
  // salary was claimed, wins, and list refreshes (for invented rivals).
  int arenaPoints = arenaStartPoints;
  int arenaCoins = 0;
  String arenaDay = '';
  int arenaFights = 0;
  int arenaAds = 0;
  String arenaSalaryDay = '';
  int arenaWins = 0;
  int arenaRefresh = 0;

  // Mùa giải: the season the points belong to, fights in it, the best tier
  // ever ended a season in (-1 none), and the last settled season's
  // [season, tier, points] until the Lôi đài screen has shown it.
  int arenaSeason = 0;
  int arenaSeasonFights = 0;
  int arenaBestTier = -1;
  List<int> arenaSeasonResult = const [];

  /// Mảnh Hoàng Kim for forging Hoàng Kim pieces.
  int goldShards = 0;

  // Hiệp khách: companions met with their hảo cảm, and the one along.
  final Map<String, int> companionBonds = {};
  String activeCompanion = '';

  // Năng động: today's actions by source and chests claimed (bit mask),
  // then the week's points and chests.
  String actDay = '';
  final Map<ActSource, int> actCounts = {};
  int actClaimed = 0;
  String actWeek = '';
  int actWeekPoints = 0;
  int actWeekClaimed = 0;

  // Sư môn: chức vị, cống hiến earned in all and on hand, and per day the
  // duties handed in, plus the one under way.
  int sectRank = 0;
  int sectContrib = 0;
  int sectCoins = 0;
  String sectDay = '';
  int sectDone = 0;
  SectDuty? sectDuty;

  // Bí kíp: pages by manualKey, and the school each skill wears (by skill
  // id, ManualKind index).
  final Map<String, int> manualPages = {};
  final Map<String, int> manualOn = {};

  // Câu cá: per day the baits used and ad baits, catches by fish, and the
  // Ngư phổ pages paid (map ids).
  String fishDay = '';
  int fishUsed = 0;
  int fishAds = 0;
  final Map<String, int> fishCaught = {};
  final Set<String> fishBooks = {};

  // 1.26: heaviest catch by fish (tenths of a cân), Ngư tệ, Câu cá tuần
  // (week, points, the finished week's score waiting for its rank), Ngư
  // phủ buys this week by ware id, and bought baits (kept until used).
  final Map<String, int> fishBest = {};
  int fishCoins = 0;
  int fishWeek = 0;
  int fishPts = 0;
  int fishLastScore = 0;
  bool fishRankDue = false;
  final Map<String, int> fishBought = {};
  int fishBoughtWeek = 0;
  int fishExtraBait = 0;

  // 1.26.0: rod level, special baits in stock by id and the one chosen
  // ('' = plain).
  int fishRod = 0;
  final Map<String, int> fishLures = {};
  String fishLure = '';

  // Quét ải (1.32.2): regular dungeon sweeps used on [sweepDay].
  String sweepDay = '';
  int sweeps = 0;

  // Ải Ác Mộng: best stars by id, and per day the paid clears.
  final Map<String, int> nmStars = {};
  String nmDay = '';
  int nmAds = 0;
  int nmRuns = 0;

  // Tàng Bảo Đồ: maps held, the marked spot, maps dropped today, digs ever.
  int tbdMaps = 0;
  TbdSpot? tbdSpot;
  String tbdDay = '';
  int tbdDropped = 0;
  int tbdDug = 0;

  /// Cài đặt tự đánh.
  AutoConfig autoCfg = AutoConfig();

  /// Trang viên.
  Manor manor = Manor();

  /// Town features the player has opened since they unlocked (no MỚI tag).
  final Set<String> seenFeatures = {};

  bool featureIsOpen(String id) => featureOpen(id, level, rebirths);

  /// Unlocked but not yet visited: the town tags it MỚI.
  bool featureIsNew(String id) => featureIsOpen(id) && featureLevel(id) > 1 && !seenFeatures.contains(id);

  /// Thống kê: the latest battles, newest first, and personal records.
  final List<RunLog> runLog = [];
  HeroRecords records = HeroRecords();

  /// Giang Hồ Ký Sự pages found (loreKey).
  final Set<String> lorePages = {};

  /// Đồ giám Truyền thuyết (1.19.0, codex.dart): Thần binh phổ cells
  /// filled, monsters beaten (up to the page's goal) and pages taken.
  final Set<String> codexGear = {};
  final Map<String, int> mobKills = {};
  final Set<String> codexClaimed = {};

  /// Boss phổ (1.31.0, codex_more.dart): fights noted per boss, up to its
  /// page's goal.
  final Map<String, int> bossBook = {};

  /// Set by [addItem] when the piece filled a new Thần binh phổ cell.
  bool lastCodexNew = false;

  /// Sư đồ (1.19.0, mentor.dart). As đệ tử: the master (board row, name,
  /// element), the master asked and not yet answered, the next step's gift,
  /// the day Truyền công was last taken and whether one waits. As sư phụ:
  /// the đệ tử, Truyền công sent today, đệ tử who reached xuất sư, and
  /// whether this hero is listed as taking đệ tử.
  String sdMaster = '', sdMasterName = '';
  int sdMasterHanh = 0;
  String sdPending = '', sdPendingName = '';
  int sdPendingHanh = 0;
  int sdGiftNext = 0;
  String sdTcDay = '';
  bool sdTcReady = false;
  final List<Disciple> disciples = [];
  String sdTcSentDay = '';
  final Set<String> sdTcSent = {};
  int sdGraduates = 0;
  bool sdListing = false;

  /// Kỳ ngộ (1.20.0, ky_ngo.dart): the day and meetings in it, meetings
  /// ever and by kind, Kỳ ngộ phổ pages taken, Tiên nhân chỉ lộ seconds.
  String kyDay = '';
  int kyToday = 0, kyTotal = 0;
  final Map<String, int> kyCount = {};
  final Set<String> kyClaimed = {};
  double kyBless = 0;

  /// Kết duyên (1.20.0, bond.dart): the partner (board row, name, element)
  /// and the day bonded, Tình ý, the day and ways it was earned in it, the
  /// one asked and not yet answered, the day last parted, and whether the
  /// partner's Tương tư waits.
  String kdPartner = '', kdPartnerName = '', kdSince = '';
  int kdPartnerHanh = 0, kdLove = 0;
  String kdDay = '';
  final Set<int> kdWays = {};
  String kdPending = '', kdPendingName = '', kdPendingDay = '';
  int kdPendingHanh = 0;
  String kdPartedDay = '';
  bool kdTtWaiting = false;

  // Bí cảnh: best stars by id, and per day the runs taken and ad runs added.
  final Map<String, int> realmStars = {};
  String realmDay = '';
  int realmRuns = 0;
  int realmAds = 0;

  // Thần binh: the weapon's awakening level and Thần Thiết on hand.
  int divine = 0;
  int divineIron = 0;

  /// Ưu đãi (premium.dart): Nguyệt thẻ's last day and the day last
  /// claimed, the starter pack, and the day's ad rewards.
  String cardUntil = '';
  String cardClaimDay = '';
  bool starterBought = false;
  String adDay = '';
  int adChestN = 0, manorAdN = 0, bodyAdN = 0;
  bool bodyBoost = false;
  String trialSkin = '';
  int trialUntil = 0;

  /// Luyện thể: level of each of the five [bodyParts].
  final List<int> bodyLv = List.filled(5, 0);

  /// Tâm Ma Ảo Cảnh (tam_ma.dart): best floor, and the day's lost tries and
  /// ad tries.
  int tmBest = 0;
  String tmDay = '';
  int tmTries = 0, tmAds = 0;

  /// Ma Vực (ma_vuc.dart): the week counted and the floor reached in it;
  /// the week before's best, for Quét nhanh (1.8.1).
  int mvWeek = 0, mvBest = 0, mvLast = 0;

  /// Thượng Cổ Hung Thú (hung_thu.dart): the week, the difficulties slain
  /// in it (bits), its board score; the day's tries.
  int htWeek = 0, htKilled = 0, htScore = 0;
  String htDay = '';
  int htTries = 0;

  /// Thăng Tinh (star_up.dart) materials: Tinh Thạch and Hung Thú Tinh Phách.
  int starStones = 0, beastSouls = 0;

  /// Luyện hóa ngọc (gem_extras.dart): the week and Tinh Thạch made in it.
  int gsWeek = 0, gsMade = 0;

  /// The week this hero last bought Gói Thăng Tinh (premium.dart, 1.9.0).
  int stPackWeek = 0;

  /// Hoàng Kim Các (gold_extras.dart, 1.9.0): the week and what was bought.
  int hkWeek = 0;
  final Map<String, int> hkBought = {};

  /// Lệnh Bài (pass_extras.dart, 1.10.0): the season, its Năng động points,
  /// the tiers taken on each track (bit t-1), and the season the paid track
  /// was bought for.
  int passSeason = 0, passXp = 0, passFree = 0, passPaidTaken = 0, passPaidSeason = 0;

  /// Lễ hội (festival.dart, 1.11.0): the festival, its coins, what the shop
  /// sold, the pack; and today's coins from kills, kills, bosses, tasks taken.
  String festId = '', festDay = '';
  int festCoins = 0, festEarned = 0, festKills = 0, festBoss = 0, festTasks = 0;
  bool festPack = false;

  /// Điểm danh lễ hội (1.32.0): the last day signed and days signed this
  /// festival (save key fsg; kept apart so older apps still read fest).
  String festSignDay = '';
  int festSignN = 0;

  /// Bảng hạ boss lễ hội (1.32.0): festival bosses beaten this festival, and
  /// the festival whose board place was paid (both in fsg).
  int festBossAll = 0;
  String festRankPaid = '';
  final Map<String, int> festBought = {};

  /// Ghép chữ (1.31.0, word_event.dart): the run (console event id) the
  /// trade counts belong to, the day and letters from kills in it, the
  /// letters held and the trades made this run.
  String wordRun = '', wordDay = '';
  int wordToday = 0;
  final Map<String, int> wordLetters = {};
  final Map<String, int> wordTraded = {};

  /// Lưu phái (branches.dart, 1.11.0): the school (0/1 of the sect's two,
  /// -1 none yet) and its Tu vi.
  int branch = -1, branchLv = 1;

  bool get branchOpen => rebirths >= branchOpenRebirths;

  BranchDef? get branchDef =>
      branchOpen && branch >= 0 && branch < branchesOf(hanh).length ? branchesOf(hanh)[branch] : null;

  /// Takes school [i]: free the first time, then [branchSwitchCost]. Tu vi stays.
  bool pickBranch(int i) {
    if (!branchOpen || i < 0 || i >= branchesOf(hanh).length || i == branch) return false;
    final cost = branch < 0 ? 0 : branchSwitchCost(rebirths);
    if (gold < cost) return false;
    gold -= cost;
    branch = i;
    recompute();
    return true;
  }

  bool get canRaiseBranch =>
      branchDef != null && branchLv < maxBranchLevel &&
      gold >= branchGoldCost(branchLv) && divineIron >= branchIronCost(branchLv);

  bool raiseBranch() {
    if (!canRaiseBranch) return false;
    gold -= branchGoldCost(branchLv);
    divineIron -= branchIronCost(branchLv);
    branchLv++;
    recompute();
    return true;
  }

  /// Nhiệm vụ Lệnh Bài: the week, the quests done (bit per kind), counts
  /// toward them; Rương thêm taken past tier 30.
  int passQWeek = 0, passQDone = 0, passExtraTaken = 0;
  final Map<String, int> passQCounts = {};

  /// Linh Phách Đơn: EXP earned past the last rebirth's full bar, condensed
  /// into pills ([soulExp] toward the next) and kept for a later rebirth.
  int soulPills = 0;
  int soulExp = 0;

  /// Ngộ Đạo (1.12.0): tầng reached (0 before the first), Đạo hạnh toward
  /// the next, and whether the full-bar-at-a-gate notice was given.
  int daoLv = 0;

  /// Boss Hoàng Kim (1.12.0): the day, runs in each session, the day's
  /// damage and best run, sessions paid for joining (bits), the session of
  /// the run under way; the last day's total awaiting its board place.
  String gbDay = '';
  int gbRuns0 = 0, gbRuns1 = 0, gbTotal = 0, gbBest = 0, gbPaid = 0, gbSession = 0;
  String gbLastDay = '';
  int gbLastTotal = 0;
  bool gbRankDue = false;

  /// Bang hội (1.13.0): the bang (Firestore id, '' for none), its name,
  /// this hero's role and the bang's level as last read; cống hiến given
  /// to it and the xu Bang to spend; bangs applied to, waiting.
  String guildId = '', guildName = '';
  int guildRole = 0, guildLv = 0, guildContrib = 0, guildCoins = 0;
  final List<String> guildApplied = [];

  /// The day's Điểm danh, Quyên góp and Boss Bang runs; the week's Boss
  /// Bang damage and chests taken (bits); the week's shop buys.
  String gDay = '';
  bool gSigned = false;
  int gDonated = 0, gBossRuns = 0, gBossWeek = 0, gBossDmg = 0, gBossClaimed = 0, gShopWeek = 0;
  final Map<String, int> gShopBought = {};

  /// Hảo hữu (1.13.0): friends; the day, friends sent a gift in it, and
  /// gifts taken in it.
  final List<Friend> friends = [];
  String friendDay = '';
  final Set<String> friendSent = {};
  int friendTaken = 0;

  /// Trợ chiến (1.14.0): the day, rows called in it to help, and the
  /// Hiệp nghĩa this hero earned ever by being called by others.
  String helpDay = '';
  final List<String> helpUsed = [];
  int hnTotal = 0;

  /// Truyền thừa (1.14.0): the gift from a stronger hero of the same
  /// account was taken; the bonus itself is worked out on opening the town
  /// from the other slots ([legacyExp], not saved) and who it comes from.
  bool legacyTaken = false;

  /// Quà hồi quy (1.17.0, comeback.dart): the day the gift was last taken
  /// and the last day of its EXP/gold boost.
  String comebackDay = '', comebackUntil = '';

  /// Bang chiến (1.16.0, guild_war.dart): the day, Chiến lệnh used and rows
  /// fought in it; the week, its Chiến công and the bang they count for;
  /// last week's, waiting to be paid by the bang's place; wins ever.
  String gwDay = '';
  int gwCount = 0;
  final Set<String> gwHit = {};
  int gwWeek = 0, gwPts = 0;
  String gwGid = '';
  int gwLastWeek = 0, gwLastPts = 0;
  String gwLastGid = '';
  bool gwRankDue = false;
  int gwWins = 0;

  /// Quà nạp đầu (1.16.0, premium.dart): anything bought for this hero, and
  /// the gift for it taken.
  bool paidFlag = false;
  bool firstPayTaken = false;
  double legacyExp = 0;
  String legacyFrom = '';

  /// Tiên Ngọc (1.13.0): what Tiên khí is forged with.
  int tienJade = 0;

  /// The Tiên Ngọc owed for Ngộ Đạo reached before 1.13.0 was paid
  /// ([backfillDaoJade], 1.13.3).
  bool tienBackfilled = false;

  /// Tỉ thí (1.13.0): the day, duels in it, and duels won ever.
  String sparDay = '';
  int sparCount = 0, sparWins = 0;
  int daoExp = 0;
  bool daoNotified = false;

  /// Hòm thư gifts this hero has taken (mail ids).
  final Set<String> mailClaimed = {};

  /// Mails whose Tiên Ngọc this hero got (1.13.2). A 1.13.0/1.13.1 app
  /// took a Tiên Ngọc mail as read without it; [mailJadeOwed] pays it.
  final Set<String> mailJade = {};

  // Mệt mỏi: the Vietnam day and seconds fought in it.
  String fatigueDay = '';
  double fatigueSec = 0;

  // New-player funnel (analytics): the Vietnam day the hero was made, times
  // knocked out, and the steps already sent (see funnel.dart).
  String bornDay = '';

  /// The language the hero was made in (1.24.0, '' before): newcomer.dart.
  String bornLang = '';
  int deaths = 0;
  final Set<String> funnel = {funnelVersion};

  // Tân thủ thất nhật: gifts taken and the Vietnam day of the last one.
  int newbieClaimed = 0;
  String newbieDay = '';

  // Điểm danh tháng: the month, and check-in days counted in it.
  String monthKey = '';
  int monthDays = 0;

  // Mục tiêu 7 ngày: goals taken, and whether the chest for all is.
  final Set<String> weekClaimed = {};
  bool weekChest = false;

  // Lôi đài rank reward: the last settled season's score, kept on the
  // leaderboard row (`arenaLast`) so players settling later can still be
  // ranked against it; whether its rank is still to be looked up and paid;
  // titles won that way.
  int arenaLastScore = 0;
  bool arenaRankDue = false;
  final Set<String> seasonTitles = {};

  // Săn quái tuần: the week and its kills; the last finished week's score
  // (kept on the leaderboard row as `wkLast`, as arenaLastScore is) and
  // whether its rank is still to be paid.
  int huntWeek = 0;
  int huntKills = 0;
  int huntLastScore = 0;
  bool huntRankDue = false;

  int lastDungeonGold = 0;
  double lastDungeonExp = 0;

  final Stats stats = Stats();

  SectDef get sect => sectOf(hanh);

  /// The story quest under way: the main story, then after a rebirth that
  /// rebirth's Luân Hồi chapter.
  QuestDef? get currentMain {
    if (mainQuest < mainQuests.length) return mainQuests[mainQuest];
    if (rebirths == 0) return null;
    final qs = luanHoi[chapter].quests;
    return rbQuest < qs.length ? qs[rbQuest] : null;
  }

  /// Luân Hồi chapter for this rebirth (0-based).
  int get chapter => (rebirths.clamp(1, luanHoi.length)) - 1;

  bool get inLuanHoi => mainQuest >= mainQuests.length && rebirths > 0;

  /// "Chính tuyến 12/56" or "Luân Hồi II · 3/12".
  String get questLabel => inLuanHoi
      ? '${chapterLabel(chapter)} · ${rbQuest + 1}/${luanHoi[chapter].quests.length}'
      : tr('Chính tuyến {p0}/{mainQuestsLength}', {'p0': mainQuest + 1, 'mainQuestsLength': mainQuests.length});

  bool get mainLocked => (currentMain?.minLv ?? 0) > level;

  /// Pending messages for the UI (level up, quest done…).
  final List<Notice> notices = [];

  // ------------------------------------------------------------- stats

  Map<Bonus, double> passiveBonuses() {
    final out = <Bonus, double>{};
    for (var i = 0; i < sect.skills.length; i++) {
      final s = sect.skills[i];
      if (!s.isPassive || skillLv[i] == 0) continue;
      s.passive.forEach((k, v) => out[k] = (out[k] ?? 0) + v * skillLv[i]);
    }
    return out;
  }

  /// Distinct phases among gems socketed in worn gear.
  int get gemPhases => {
        for (final it in equip.values)
          for (final g in it.gems)
            if (g != null) g.hanh,
      }.length;

  /// Vòng Ngũ Hành of the worn gems.
  (int, double) get gemRing => ngoRing([for (final it in equip.values) ...it.gems]);

  /// Passives plus socketed gems, the gem set bonus and the pet's bonus.
  Map<Bonus, double> allBonuses() {
    final out = passiveBonuses();
    void add(Map<Bonus, double> m, [double mul = 1]) =>
        m.forEach((k, v) => out[k] = (out[k] ?? 0) + v * mul);
    for (final it in equip.values) {
      for (final g in it.gems) {
        if (g != null) add(gemGives(g, banMenh: g.hanh == hanh));
      }
    }
    add(setBonus(gemPhases));
    add(rebirthBonuses(rebirths));
    for (var i = 0; i < meridians.length; i++) {
      final n = meridianPts[i];
      if (n > 0) add({meridians[i].bonus: meridians[i].valueAt(n)});
    }
    final pet = petById[activePet];
    if (pet != null) add({pet.bonus: pet.bonusAt(petLevels[pet.id] ?? 1)});
    final mount = ridingMount;
    if (mount != null) add(mount.bonusesAt(mountLevels[mount.id] ?? 1, mountStar(mount.id)));
    add(stableBonuses);
    buffs.forEach((id, left) {
      final p = pillById[id];
      if (p != null && left > 0) add(p.bonus);
    });
    add(goldSetBonuses(goldPieces(equip.values), hanh));
    final comp = companionById[activeCompanion];
    if (comp != null) add({comp.bonus: comp.bonusAt(companionBonds[comp.id] ?? 1)});
    add(sectRankBonus(hanh, sectRank));
    add(divineBonuses(divine));
    add(bodyBonuses(bodyLv));
    add(daoBonuses(daoLv));
    add(starBonuses(equip.values));
    add(loreBonuses());
    add(codexBonuses());
    add(bondBonuses());
    add(manor.bonuses());
    final br = branchDef;
    if (br != null) add(branchBonus(br, branchLv));
    return out;
  }

  // ------------------------------------------------------------- gems

  int gemCount(Gem g) => gemBag[g.key] ?? 0;

  void addGem(Gem g, [int n = 1]) => gemBag[g.key] = gemCount(g) + n;

  /// Takes [n] of [g] from the bag; false (and nothing taken) when short.
  bool takeGem(Gem g, [int n = 1]) => _takeGem(g, n);

  bool _takeGem(Gem g, [int n = 1]) {
    final c = gemCount(g);
    if (c < n) return false;
    if (c == n) {
      gemBag.remove(g.key);
    } else {
      gemBag[g.key] = c - n;
    }
    return true;
  }

  /// Puts a gem from the bag into socket [i] of [it] (returning any gem
  /// already there).
  bool socketGem(Item it, int i, Gem g) {
    if (i < 0 || i >= it.gems.length || !_takeGem(g)) return false;
    final old = it.gems[i];
    if (old != null) addGem(old);
    it.gems[i] = g;
    recompute();
    return true;
  }

  void unsocketGem(Item it, int i) {
    final g = it.gems[i];
    if (g == null) return;
    addGem(g);
    it.gems[i] = null;
    recompute();
  }

  /// Three gems of a tier become one of the next tier, for gold.
  /// A Thánh into a Thiên (1.9.0) also takes a Hung Thú Tinh Phách.
  bool fuseGem(Gem g) {
    if (g.tier >= maxGemTier || gold < fuseCost(g.tier) || gemCount(g) < 3) return false;
    if (beastSouls < fuseSouls(g.tier)) return false;
    beastSouls -= fuseSouls(g.tier);
    gold -= fuseCost(g.tier);
    _takeGem(g, 3);
    addGem(Gem(g.hanh, g.tier + 1));
    return true;
  }

  // ------------------------------------------------------------- pets

  bool ownsPet(String id) => petLevels.containsKey(id);

  bool buyPet(PetDef p) {
    if (p.price <= 0 || ownsPet(p.id) || gold < p.price) return false;
    gold -= p.price;
    petLevels[p.id] = 1;
    if (activePet.isEmpty) activePet = p.id;
    recompute();
    return true;
  }

  bool levelPet(PetDef p) {
    final lv = petLevels[p.id];
    if (lv == null || lv >= petCap(p.id) || gold < petLevelCost(lv)) return false;
    gold -= petLevelCost(lv);
    petLevels[p.id] = lv + 1;
    recompute();
    return true;
  }

  void setActivePet(String id) {
    activePet = activePet == id ? '' : id;
    recompute();
  }

  /// Rolls the boss's pet drop after a kill; returns it when tamed.
  PetDef? rollPet(String bossId, math.Random rng) {
    final p = petFromBoss(bossId);
    if (p == null || ownsPet(p.id)) return null;
    final kills = bossKillsById[bossId] ?? 0;
    if (kills < petPity && rng.nextDouble() >= petDropChance) return null;
    petLevels[p.id] = 1;
    if (activePet.isEmpty) activePet = p.id;
    recompute();
    return p;
  }

  void recompute() {
    final gear = <Stat, double>{};
    for (final it in equip.values) {
      it.totals.forEach((k, v) => gear[k] = (gear[k] ?? 0) + v);
    }
    double g(Stat s) => gear[s] ?? 0;
    final p = allBonuses();
    double b(Bonus k) => p[k] ?? 0;
    final a = [
      for (var i = 0; i < 4; i++)
        sect.base[i] + spent[i] + g(Stat.values[i]).round(),
    ];
    // Nội công +% (Hoàng Kim Bích Hải): the hệ nội công sects gain most.
    a[3] = (a[3] * (1 + b(Bonus.enePct))).round();
    final st = stats;
    st.attrs = a;
    final l = level;
    st.maxHp = (150 + 15 * l + a[2] * 12 + g(Stat.hp)) *
        sect.hpMul *
        (1 + b(Bonus.hpPct));
    st.maxMp = (40 + 4 * l + a[3] * 6 + g(Stat.mp)) * (1 + b(Bonus.mpPct));
    var raw = 8.0 + 2 * l + g(Stat.atk);
    for (var i = 0; i < 4; i++) {
      raw += a[i] * sect.atkWeights[i];
    }
    // Chí mạng, né tránh and tốc đánh past their caps turn into crit
    // damage, HP and attack (1.13.4, see [overCritToCritDmg]).
    final critRaw = 0.05 + a[1] * 0.0025 + g(Stat.crit) + b(Bonus.crit);
    final dodgeRaw = a[1] * 0.0015 + g(Stat.dodge) + b(Bonus.dodge);
    final aspdRaw = 1 + a[1] * 0.004 + g(Stat.aspd) + b(Bonus.aspd);
    st.overCrit = math.max(0, critRaw - critCap);
    st.overDodge = math.max(0, dodgeRaw - dodgeCap);
    st.overAspd = math.max(0, aspdRaw - aspdCap);
    st.maxHp *= 1 + overDodgeHp(st.overDodge);
    // Huyền Thổ Quán's Hậu Thổ: its HP bonus counts toward attack too.
    final hauTho = hanh == Hanh.tho ? b(Bonus.hpPct) * hauThoAtk : 0.0;
    st.atk = raw * (1 + b(Bonus.atkPct) + st.overAspd * overAspdToAtk + hauTho);
    final ring = 1 + gemRing.$2;
    st.atk *= ring;
    st.maxHp *= ring;
    st.def = (2 + 1.5 * l + a[2] * 0.5 + g(Stat.def)) * (1 + b(Bonus.defPct));
    st.crit = math.min(critCap, critRaw);
    st.critDmg = 1.5 + critDmgSoftCap(g(Stat.critDmg) + b(Bonus.critDmg) + st.overCrit * overCritToCritDmg);
    st.dodge = math.min(dodgeCap, dodgeRaw);
    st.aspd = math.min(aspdCap, aspdRaw);
    st.move = math.min(320, (165 + g(Stat.move)) * (1 + b(Bonus.move)));
    st.hpRegen = st.maxHp * (0.004 + b(Bonus.regen));
    st.mpRegen = st.maxMp * mpRegenRate + a[3] * 0.05;
    st.skillDmg = b(Bonus.skillDmg);
    st.cdr = math.min(0.3, b(Bonus.cdr));
    st.dotPct = b(Bonus.dotPct);
  }

  // ------------------------------------------------------------- growth

  int get expNeeded => expNeedAt(level);

  /// EXP from level [l] to the next in this life (lục chuyển needs more).
  int expNeedAt(int l) => rebirths >= lucChuyen ? (expToNext(l) * lucChuyenExpNeed).round() : expToNext(l);

  /// Potential points a level brings in this life.
  int get levelPoints => pointsPerLevel + (rebirths >= lucChuyen ? lucChuyenPoints : 0);

  /// Nội lực skill [s] at level [lv] costs this hero ([mpCostMul]).
  double skillMp(SkillDef s, int lv) => s.mpAt(lv) * mpCostMul(level);

  /// Level 99 with the EXP bar filled: nothing more to gain.
  bool get expFull => level >= maxLevel && exp >= expNeedAt(maxLevel);

  bool get canRebirth => expFull && rebirths < maxRebirths && soulPills >= nextRebirthPills;

  /// Linh Phách Đơn the next rebirth needs (0 when none, or none left).
  int get nextRebirthPills => rebirths < maxRebirths ? rebirthPillCost(rebirths + 1) : 0;

  /// Whether EXP past a full level-99 bar condenses into Linh Phách Đơn:
  /// after the last rebirth, or while the next one asks for pills.
  bool get condensesSoul => rebirths >= maxRebirths || nextRebirthPills > 0;

  /// Adds EXP and handles level-ups. Returns levels gained. At level 99 the
  /// bar still fills up, which is the requirement for a rebirth.
  int gainExp(double amount) {
    amount *= 1 + rebirthExp * rebirths;
    if (level >= maxLevel) {
      final cap = expNeedAt(maxLevel);
      if (exp >= cap) {
        if (condensesSoul) _condenseSoul(amount);
        gainDao(amount);
        return 0;
      }
      exp = math.min(cap, exp + amount.round());
      if (exp >= cap && rebirths < maxRebirths) {
        notices.add(Notice(
            nextRebirthPills > soulPills
                ? tr('Kinh nghiệm đã đầy! Tích đủ {nextRebirthPills} Linh Phách Đơn để chuyển sinh.', {'nextRebirthPills': nextRebirthPills})
                : tr('Kinh nghiệm đã đầy! Về thành để chuyển sinh.'),
            color: 0xFFFFD34A,
            big: true));
      }
      return 0;
    }
    exp += amount.round();
    var gained = 0;
    while (level < maxLevel && exp >= expNeedAt(level)) {
      exp -= expNeedAt(level);
      level++;
      gained++;
      freePoints += levelPoints;
      skillPoints++;
    }
    if (level >= maxLevel) exp = math.min(exp, expNeedAt(maxLevel));
    if (gained > 0) {
      if (autoCfg.points) {
        autoSpend();
        autoLearn();
      }
      recompute();
      notices.add(Notice(tr('THĂNG CẤP {level}!', {'level': level}), color: 0xFFFFD34A, big: true, cue: 'levelup'));
      _levelGifts(level - gained, level);
      if (rebirths == 0) {
        for (final f in featuresOpened(level - gained, level)) {
          notices.add(Notice(tr('Mở khóa: {fLabel}', {'fLabel': tr(f.label)}), color: 0xFF8CE07A, big: true));
        }
      }
      _checkLevelQuests();
      unlockCostumes();
    }
    return gained;
  }

  void _condenseSoul(double amount) {
    soulExp += amount.round();
    final per = soulPillExp;
    while (soulExp >= per) {
      soulExp -= per;
      soulPills++;
      notices.add(Notice(tr('+1 Linh Phách Đơn ({soulPills})', {'soulPills': soulPills}), color: 0xFF9FE8FF));
    }
  }

  /// EXP in one Linh Phách Đơn.
  int get soulPillExp => soulPillExpCost;

  /// Linh Phách Đơn → Thần Thiết, [soulPillsPerIron] for one.
  bool soulToIron() {
    if (soulPills < soulPillsPerIron) return false;
    soulPills -= soulPillsPerIron;
    divineIron++;
    return true;
  }

  bool spendPoint(int attr, [int n = 1]) {
    n = math.min(n, freePoints);
    if (n <= 0) return false;
    spent[attr] += n;
    freePoints -= n;
    recompute();
    return true;
  }

  /// Spreads every free point following the sect's suggested build.
  void autoSpend() {
    final w = sect.autoBuild;
    final total = w.reduce((x, y) => x + y);
    var i = 0;
    while (freePoints > 0) {
      // Round-robin weighted by the build: attr k gets w[k] of each total.
      final slot = i % total;
      var acc = 0;
      for (var k = 0; k < 4; k++) {
        acc += w[k];
        if (slot < acc) {
          spent[k]++;
          break;
        }
      }
      freePoints--;
      i++;
    }
    recompute();
  }

  int get resetCost => level * 60;

  bool resetPoints() {
    if (gold < resetCost) return false;
    gold -= resetCost;
    for (var i = 0; i < 4; i++) {
      freePoints += spent[i];
      spent[i] = 0;
    }
    recompute();
    return true;
  }

  /// Whether skill [i] is open to points: its unlock level was reached in
  /// this life or any earlier one.
  bool skillOpen(int i) => level >= sect.skills[i].unlock || rebirths > 0;

  /// Đột phá lets the regular skills go past 10.
  bool get breakthrough => level >= breakthroughLevel || rebirths > 0;

  int skillCap(int i) => !sect.skills[i].ultimate && breakthrough ? maxBreakLevel : maxSkillLevel;

  bool canLearn(int i) => skillPoints > 0 && skillLv[i] < skillCap(i) && skillOpen(i);

  bool get meridiansOpen => level >= meridianLevel || rebirths > 0;

  bool canTrainMeridian() => skillPoints > 0 && meridiansOpen;

  /// Tẩy kinh mạch (1.13.3): every kinh mạch point back as a skill point,
  /// for gold. A new player who put points where a cap already stood had
  /// no way back but a new hero.
  int get meridianResetCost => (level + rebirths * 100) * 500;

  bool resetMeridians() {
    final n = meridianPts.fold<int>(0, (a, b) => a + b);
    if (n <= 0 || gold < meridianResetCost) return false;
    gold -= meridianResetCost;
    skillPoints += n;
    for (var i = 0; i < meridianPts.length; i++) {
      meridianPts[i] = 0;
    }
    recompute();
    return true;
  }

  bool trainMeridian(int i, [int n = 1]) {
    n = math.min(n, skillPoints);
    if (n <= 0 || !meridiansOpen) return false;
    meridianPts[i] += n;
    skillPoints -= n;
    recompute();
    return true;
  }

  bool learn(int i) {
    if (!canLearn(i)) return false;
    skillLv[i]++;
    skillPoints--;
    recompute();
    return true;
  }

  /// Spends skill points: unlock new skills first, then the tuyệt kỹ and the
  /// first active, then whatever is lowest; once every skill is full after
  /// the breakthrough, the rest goes into the kinh mạch, evening them out
  /// (own phase first).
  void autoLearn() {
    final n = sect.skills.length;
    while (skillPoints > 0) {
      int? pick;
      for (var i = 0; i < n; i++) {
        if (canLearn(i) && skillLv[i] == 0) {
          pick = i;
          break;
        }
      }
      if (pick == null) {
        var best = 99;
        for (var i = 0; i < n; i++) {
          if (!canLearn(i)) continue;
          // Bias toward the bread-and-butter first skill and the tuyệt kỹ.
          final v = skillLv[i] * 2 - (i == 0 ? 3 : 0) - (sect.skills[i].ultimate ? 6 : 0);
          if (v < best) {
            best = v;
            pick = i;
          }
        }
      }
      if (pick == null) break;
      learn(pick);
    }
    // Before the breakthrough, spare points wait for the skills to open up.
    while (breakthrough && canTrainMeridian()) {
      var m = hanh.index;
      for (var i = 0; i < meridians.length; i++) {
        if (meridianPts[i] < meridianPts[m]) m = i;
      }
      trainMeridian(m);
    }
  }

  // ------------------------------------------------------------- items

  /// Puts [it] in the bag, or sells it if the bag is full or auto-sell
  /// covers its rarity (never a Hoàng Kim set piece). Returns false if sold.
  bool addItem(Item it) {
    lastEssence = 0;
    if (it.rarity == Rarity.legend) ownedLegend = true;
    // 1.19.0: Đồ giám keeps it even if it is sold or broken down below.
    lastCodexNew = codexNote(it);
    // 1.26.0: Truyền thuyết phổ, by the name the piece bears.
    if (codexNoteLegend(it)) {
      notices.add(Notice(
          tr('Truyền thuyết phổ: ghi nhận {name} · {slot} ({n}/{all})', {
            'name': tr(legendNames[legendNameOf(it)]),
            'slot': tr(it.slot.label),
            'n': codexLegendCount(legendNameOf(it)),
            'all': Slot.values.length,
          }),
          color: 0xFFFF8A3D));
    }
    if (lastCodexNew) {
      notices.add(Notice(tr('Đồ giám: ghi nhận {rarityLabel} {p0} · {slotLabel}', {'rarityLabel': it.rarityLabel, 'p0': codexTierName(codexTierOf(it.level)), 'slotLabel': tr(it.slot.label)}),
          color: 0xFFFF8A3D));
    }
    // 1.18.0: Tự phân giải, and a full bag breaks down what it can.
    if (autoSalvages(it) || (bag.length >= bagSize && !fullBagSell && essenceOf(it) > 0 && !it.locked)) {
      essence += lastEssence = essenceOf(it);
      _gone(it, essence: lastEssence);
      return false;
    }
    if (autoSells(it) || bag.length >= bagSize) {
      gold += it.sellPrice;
      _gone(it, gold: it.sellPrice);
      return false;
    }
    bag.add(it);
    return true;
  }

  void equipItem(Item it) {
    bag.remove(it);
    final old = equip[it.slot];
    equip[it.slot] = it;
    if (old != null) bag.add(old);
    recompute();
  }

  void unequip(Slot s) {
    final old = equip.remove(s);
    if (old != null) bag.add(old);
    recompute();
  }

  /// Selling never loses gems: they go back to the gem bag.
  void sell(Item it) {
    if (it.locked || !bag.remove(it)) return;
    gold += it.sellPrice;
    for (final g in it.gems) {
      if (g != null) addGem(g);
    }
  }

  /// [it] from the bag is wearable now and beats what is worn in its slot.
  /// Should a piece just picked up be sold at once? Up to [autoSellUpTo];
  /// never Hoàng Kim, and from Hiếm up (1.32: Tự bán reaches Truyền
  /// thuyết, like Tự phân giải) never one that beats what is worn.
  bool autoSells(Item it) =>
      it.rarity.index <= autoSellUpTo &&
      !it.golden &&
      !it.locked &&
      (it.rarity.index <= Rarity.rare.index || !betterThanWorn(it));

  bool betterThanWorn(Item it) {
    final worn = equip[it.slot];
    return it.level <= level && (worn == null || it.score > worn.score);
  }

  /// Equips every bag item that scores higher than what is worn.
  /// Pieces in the bag, wearable now, better than what is worn there.
  int get betterGearCount {
    var n = 0;
    for (final slot in Slot.values) {
      final worn = equip[slot];
      if (bag.any((it) => it.slot == slot && it.level <= level && (worn == null || it.score > worn.score))) n++;
    }
    return n;
  }

  int autoEquip() {
    var n = 0;
    for (final slot in Slot.values) {
      Item? best = equip[slot];
      for (final it in bag) {
        if (it.slot != slot || it.level > level) continue;
        if (best == null || it.score > best.score) best = it;
      }
      if (best != null && best != equip[slot]) {
        equipItem(best);
        n++;
      }
    }
    return n;
  }

  // ------------------------------------------------------------- rebirth

  /// Back to [rebirthLevel] with every potential point refunded (minus the
  /// ones earned above that level) plus [rebirthPoints] more.
  bool rebirth() {
    if (!canRebirth) return false;
    final perLevel = levelPoints;
    soulPills -= nextRebirthPills;
    rebirths++;
    if (rebirths == branchOpenRebirths) {
      notices.add(Notice(tr('Mở Lưu phái: chọn một trong hai phái hệ ở Kỹ năng'), color: 0xFFFFD34A, big: true));
    }
    // A new Luân Hồi chapter starts (after the main story, if unfinished).
    rbQuest = 0;
    if (mainQuest >= mainQuests.length) mainProgress = 0;
    var total = freePoints;
    for (var i = 0; i < 4; i++) {
      total += spent[i];
      spent[i] = 0;
    }
    total -= (level - rebirthLevel) * perLevel;
    freePoints = math.max(0, total) + rebirthPoints;
    level = rebirthLevel;
    exp = 0;
    recompute();
    notices.add(Notice(tr('CHUYỂN SINH LẦN {rebirths}!', {'rebirths': rebirths}), color: 0xFFFFD34A, big: true));
    unlockCostumes();
    // Bounties were rolled for level 99 maps: post new ones for level 10.
    bounties.clear();
    _fillBounties(math.Random(seed ^ rebirths), free: true);
    if (sectDuty != null) sectDuty = _rollSectDuty(math.Random(seed ^ rebirths));
    return true;
  }

  // ------------------------------------------------------------- truy nã

  bool get bountyOpen => level >= bountyMinLevel || rebirths > 0;

  /// A new day: fresh quota and ad refreshes, then fill the board.
  void rollBountyDay(String today) {
    if (bountyDay == today) return;
    bountyDay = today;
    bountyLeft = bountiesPerDay;
    bountyAds = 0;
    _fillBounties(math.Random(seed ^ today.hashCode));
  }

  /// Tops the board up to [bountySlots]; [free] ones do not use the day's quota.
  void _fillBounties(math.Random rng, {bool free = false}) {
    if (!bountyOpen) return;
    while (bounties.length < bountySlots && (free || bountyLeft > 0)) {
      bounties.add(rollBounty(level, expToNext(level), rng));
      if (!free) bountyLeft--;
    }
  }

  /// Hands in finished bounty [i]: its gold and EXP, a Quý item at 4 stars,
  /// a Hiếm item and a gem at 5. Returns the reward lines, or null.
  List<String>? claimBounty(int i, math.Random rng) {
    if (i < 0 || i >= bounties.length || !bounties[i].done) return null;
    final b = bounties.removeAt(i);
    gold += b.gold;
    addActivity(ActSource.bounty);
    final lines = [tr('+{p0} kinh nghiệm', {'p0': _thousands(b.exp)}), tr('+{p0} lượng', {'p0': _thousands(b.gold)})];
    if (b.stars >= 4) {
      final it = makeItem(
          slot: Slot.values[rng.nextInt(Slot.values.length)],
          level: level,
          rarity: b.stars >= 5 ? Rarity.epic : Rarity.rare,
          sect: sect,
          rng: rng);
      addItem(it);
      lines.add('${tr(it.name)} [${tr(it.rarity.label)}]');
    }
    if (b.stars >= 5) {
      final g = Gem(Hanh.values[rng.nextInt(5)], dropTier(level, boss: true));
      addGem(g);
      lines.add(g.name);
    }
    gainExp(b.exp.toDouble());
    _fillBounties(rng);
    return lines;
  }

  /// Bounties a refresh would reroll.
  int get bountiesToReroll => bounties.where((b) => !b.done).length;

  /// Rerolls every unfinished bounty, one for one (it never adds to the
  /// board, so the day's quota holds); [ad] uses one of the day's free
  /// refreshes, otherwise it costs [bountyRefreshCost] gold.
  bool rerollBounties(math.Random rng, {bool ad = false}) {
    final n = bountiesToReroll;
    if (n == 0) return false;
    if (ad) {
      if (bountyAds >= bountyAdRefreshes) return false;
      bountyAds++;
    } else {
      final cost = bountyRefreshCost(level);
      if (gold < cost) return false;
      gold -= cost;
    }
    bounties.removeWhere((b) => !b.done);
    for (var i = 0; i < n; i++) {
      bounties.add(rollBounty(level, expToNext(level), rng));
    }
    return true;
  }

  void _progressBounties(bool Function(Bounty b) matches, int by) {
    for (final b in bounties) {
      if (b.done || !matches(b)) continue;
      b.progress = math.min(b.count, b.progress + by);
      if (b.done) {
        notices.add(Notice(tr('Truy nã xong: {goal} · về thành nhận thưởng', {'goal': tr(b.goal)}), color: 0xFF8CE07A, big: true));
      }
    }
  }

  /// Elites the world should put on map [mapId]: the Luân Hồi quest's and
  /// the bounties'.
  List<WantedElite> wantedElites(String mapId) {
    final out = <WantedElite>[];
    final q = currentMain;
    if (q != null && q.type == QuestType.elite && !mainLocked) {
      final e = eliteById[q.target]!;
      if (e.map == mapId) {
        out.add(WantedElite(e.id, e.name, e.mob, math.min(maxLevel, q.minLv + 3), e.hpMul, e.atkMul));
      }
    }
    final m = mapById[mapId];
    for (final b in bounties) {
      if (b.kind != BountyKind.elite || b.done || b.map != mapId || m == null) continue;
      out.add(WantedElite(b.eliteKey, b.eliteName, b.target,
          (level + 2).clamp(m.minLv, math.min(maxLevel, m.maxLv + 2)), b.eliteHp, b.eliteAtk));
    }
    final d = sectDuty;
    if (d != null && d.kind == DutyKind.traitor && !d.done && d.map == mapId && m != null) {
      out.add(WantedElite(d.eliteKey, d.traitorName, d.target,
          (level + 1).clamp(m.minLv, math.min(maxLevel, m.maxLv + 2)), 5, 1.15));
    }
    return out;
  }

  /// Monster ids worth hunting on this map: the story quest's and the
  /// kill and boss bounties'.
  Set<String> wantedMobs() => {
        if (currentMain case final q? when !mainLocked && (q.type == QuestType.kill || q.type == QuestType.boss))
          q.target,
        for (final b in bounties)
          if (!b.done && b.kind != BountyKind.elite) b.target,
        if (sectDuty case final d? when !d.done && (d.kind == DutyKind.kill || d.kind == DutyKind.boss)) d.target,
      };

  void onEliteKill(String key, math.Random rng) {
    final q = currentMain;
    if (q != null && !mainLocked && q.type == QuestType.elite && q.target == key) {
      _rewardMain(q, rng);
    }
    _progressBounties((b) => b.kind == BountyKind.elite && b.eliteKey == key, 1);
    _progressDuty((d) => d.kind == DutyKind.traitor && d.eliteKey == key);
  }

  // ------------------------------------------------------------- ngoại trang

  /// Whether [c]'s tower, rebirth or level goal is met. Boss Thế Giới and
  /// gold outfits are granted when claimed or bought instead.
  bool costumeGoalMet(CostumeDef c) => switch (c.source) {
        CostumeSource.tower => towerBest >= c.need,
        CostumeSource.rebirth => rebirths >= c.need,
        // A rebirth means level 99 was reached.
        CostumeSource.level => level >= c.need || rebirths > 0,
        CostumeSource.arena => arenaBestTier >= c.need,
        CostumeSource.sect => sectRank >= c.need,
        CostumeSource.abyss => abyssBossKills >= c.need,
        CostumeSource.week => weekChest,
        CostumeSource.bloodSea => bloodSeaBossKills >= c.need,
        CostumeSource.fish => c.need == 1 && fishAllLegends,
        CostumeSource.luanKiem => lkFull >= c.need,
        CostumeSource.worldBoss || CostumeSource.gold || CostumeSource.pass || CostumeSource.fest || CostumeSource.firstPay => false,
      };

  /// Grants every outfit whose goal is met; [quiet] skips the notices (when
  /// loading a save made before outfits existed).
  void unlockCostumes({bool quiet = false}) {
    for (final c in costumes) {
      if (costumeGoalMet(c)) _grantCostume(c, quiet: quiet);
    }
    unlockMounts(quiet: quiet);
  }

  void _grantCostume(CostumeDef c, {bool quiet = false}) {
    if (!ownedCostumes.add(c.id) || quiet) return;
    notices.add(Notice(tr('Mở khóa ngoại trang: {cName}', {'cName': tr(c.name)}), color: 0xFFFFD34A, big: true));
  }

  /// Buys a gold outfit; false when not for sale, owned or too dear.
  bool buyCostume(String id) {
    final c = costumeById[id];
    if (c == null || c.source != CostumeSource.gold || ownedCostumes.contains(id) || gold < c.need) {
      return false;
    }
    gold -= c.need;
    ownedCostumes.add(id);
    return true;
  }

  /// Wears an owned outfit, or '' for the gear's own look.
  bool wearCostume(String id) {
    if (id.isNotEmpty && !ownedCostumes.contains(id)) return false;
    costume = id;
    return true;
  }

  // ------------------------------------------------------------- quests

  void _rewardMain(QuestDef q, math.Random rng) {
    final xp = expToNext(q.minLv) * q.expFactor;
    gold += q.gold;
    notices.add(Notice(tr('Hoàn thành: {qTitle}', {'qTitle': tr(q.title)}), color: 0xFF8CE07A,
        big: true, cue: 'quest'));
    notices.add(Notice(tr('+{p0} kinh nghiệm · +{gold} lượng', {'p0': xp.round(), 'gold': q.gold})));
    if (q.item) {
      final slot = Slot.values[rng.nextInt(Slot.values.length)];
      final it = makeItem(
          slot: slot, level: level, rarity: Rarity.rare, sect: sect, rng: rng);
      addItem(it);
      notices.add(Notice(tr('Nhận {itName}', {'itName': tr(it.name)}), color: Rarity.rare.color));
    }
    if (mainQuest < mainQuests.length) {
      mainQuest++;
    } else {
      rbQuest++;
      final ch = luanHoi[chapter];
      if (rbQuest >= ch.quests.length) {
        rbDone = math.max(rbDone, chapter + 1);
        notices.add(Notice(tr('Hoàn thành {p0}: {chTitle}!', {'p0': chapterLabel(chapter), 'chTitle': tr(ch.title)}), color: 0xFFFFD34A, big: true, cue: 'quest'));
      }
    }
    mainProgress = 0;
    gainExp(xp);
    _checkLevelQuests();
  }

  void _checkLevelQuests() {
    final q = currentMain;
    if (q != null && q.type == QuestType.level && level >= q.count) {
      _rewardMain(q, math.Random(seed + mainQuest));
    }
  }

  void _progressDaily(bool Function(DailyQuest d) matches) {
    for (final d in daily) {
      if (d.done || !matches(d)) continue;
      d.progress++;
      if (d.progress >= d.count) {
        d.done = true;
        gold += d.gold;
        notices.add(Notice(tr('Hằng ngày xong: {goal}', {'goal': tr(d.goal)}), color: 0xFF8CE07A,
            big: true, cue: 'quest'));
        addActivity(ActSource.daily);
        notices.add(Notice(tr('+{exp} kinh nghiệm · +{gold} lượng', {'exp': d.exp, 'gold': d.gold})));
        gainExp(d.exp.toDouble());
      }
    }
  }

  void onKill(MobDef m, math.Random rng) {
    kills++;
    huntRollDay(vnDayKey());
    huntKills = math.min(huntWeekMax, huntKills + 1);
    addActivity(ActSource.kills);
    if (m.boss) {
      bossKills++;
      bossKillsById[m.id] = (bossKillsById[m.id] ?? 0) + 1;
    }
    codexKill(m);
    final q = currentMain;
    if (q != null && !mainLocked && q.target == m.id &&
        (q.type == QuestType.kill || q.type == QuestType.boss)) {
      mainProgress++;
      if (mainProgress >= q.count) _rewardMain(q, rng);
    }
    _progressDaily((d) =>
        (d.type == QuestType.kill && (d.target == '*' || d.target == m.id)) ||
        (d.type == QuestType.boss && d.target == m.id));
    _progressBounties((b) => b.kind != BountyKind.elite && b.target == m.id, 1);
    _progressDuty((d) => (d.kind == DutyKind.kill || d.kind == DutyKind.boss) && d.target == m.id);
  }

  /// Pays for a cleared dungeon; the first clear pays most and adds an
  /// item. Returns the lines to show on the result board.
  List<String> dungeonReward(DungeonDef d, int stars, math.Random rng) {
    final first = (dungeonStars[d.id] ?? 0) == 0;
    final xp = expToNext(level) * (first ? 0.15 : 0.05) * (0.8 + stars * 0.1);
    final g = ((150 + d.level * 30) * (first ? 1 : 0.4) * (0.7 + stars * 0.1))
        .round();
    final lines = <String>[tr('+{p0} kinh nghiệm', {'p0': xp.round()}), tr('+{g} lượng', {'g': g})];
    lastDungeonGold = g;
    lastDungeonExp = xp;
    gold += g;
    if (first) {
      final it = makeItem(
        slot: Slot.values[rng.nextInt(Slot.values.length)],
        level: math.min(maxLevel, d.level + 1),
        rarity: stars >= 3 ? Rarity.epic : Rarity.rare,
        sect: sect,
        rng: rng,
      );
      addItem(it);
      lines.add('${tr(it.name)} [${tr(it.rarity.label)}]');
    }
    gainExp(xp);
    return lines;
  }

  /// Pays for a tower floor. Only the first clear of a floor pays (the climb
  /// always starts above the best floor); boss floors add a gem whose tier
  /// grows with height, up to Thánh.
  List<String> towerReward(int floor, math.Random rng) {
    if (floor <= towerBest) {
      lastDungeonGold = 0;
      lastDungeonExp = 0;
      return const ['Tầng đã vượt trước đây'];
    }
    towerBest = floor;
    unlockCostumes();
    final g = towerGold(floor);
    final xp = level >= maxLevel ? 0.0 : expToNext(level) * 0.03;
    lastDungeonGold = g;
    lastDungeonExp = xp;
    gold += g;
    final lines = <String>[tr('+{g} lượng', {'g': g}), if (xp > 0) tr('+{p0} kinh nghiệm', {'p0': xp.round()})];
    if (towerBossFloor(floor)) {
      final gem = Gem(Hanh.values[rng.nextInt(5)], towerGemTier(floor));
      addGem(gem);
      lines.add(gem.name);
    }
    final shards = towerGoldShards(floor);
    if (shards > 0) {
      goldShards += shards;
      lines.add(tr('+{shards} Mảnh Hoàng Kim', {'shards': shards}));
    }
    final iron = towerIron(floor);
    if (iron > 0) {
      divineIron += iron;
      lines.add(tr('+{iron} Thần Thiết', {'iron': iron}));
    }
    if (xp > 0) gainExp(xp);
    _progressDaily((d) => d.type == QuestType.dungeon);
    _progressDuty((d) => d.kind == DutyKind.dungeon);
    addActivity(ActSource.dungeon);
    return lines;
  }

  /// Starts a new Boss Thế Giới day when the date changed.
  void wbRollDay(String day) {
    if (wbDay == day) return;
    wbDay = day;
    wbRuns = 0;
    wbAdRuns = 0;
    wbTotal = 0;
    wbBest = 0;
    wbClaimed = 0;
  }

  /// Free runs today, with any extra from an event.
  int get wbFreeRuns =>
      worldBossFreeTries + EventBoost(vnDayKey()).wbRuns + (cardActive(vnDayKey()) ? monthCardExtraRuns : 0);

  int get wbRunsLeft => wbFreeRuns + wbAdRuns - wbRuns;

  /// Uses one run; false when none are left.
  bool wbStartRun(String day) {
    wbRollDay(day);
    if (wbRunsLeft <= 0) return false;
    wbRuns++;
    return true;
  }

  /// A rewarded ad adds a run (at most [worldBossAdTries] a day).
  bool wbAddAdRun(String day) {
    wbRollDay(day);
    if (wbAdRuns >= worldBossAdTries) return false;
    wbAdRuns++;
    return true;
  }

  /// Pays one Boss Thế Giới run and adds it to the day's total.
  List<String> worldBossReward(int damage, math.Random rng) {
    wbTotal += damage;
    wbBest = math.max(wbBest, damage);
    final g = worldBossGold(damage);
    gold += g;
    lastDungeonGold = g;
    lastDungeonExp = 0;
    _progressDaily((d) => d.type == QuestType.dungeon);
    addActivity(ActSource.worldBoss);
    return [tr('Sát thương: {p0}', {'p0': _thousands(damage)}), tr('+{p0} lượng', {'p0': _thousands(g)})];
  }

  bool wbCanClaim(int i) => wbTotal >= worldBossMilestones[i] && wbClaimed & (1 << i) == 0;

  /// Claims damage milestone [i]: gold and a gem of a random phase.
  Gem? wbClaim(int i, math.Random rng) {
    if (!wbCanClaim(i)) return null;
    wbClaimed |= 1 << i;
    gold += worldBossMilestoneGold(i);
    goldShards += worldBossGoldShards[i];
    divineIron += worldBossIron[i];
    final g = Gem(Hanh.values[rng.nextInt(5)], worldBossMilestoneGem[i]);
    addGem(g);
    for (final c in costumes) {
      if (c.source == CostumeSource.worldBoss && c.need == i) _grantCostume(c);
    }
    recompute();
    return g;
  }

  // ------------------------------------------------------------- refine

  /// Tẩy luyện [it], keeping the lines in [locked] (at most all but one).
  bool refine(Item it, Set<Stat> locked, math.Random rng) {
    if (it.bonus.isEmpty || locked.length >= it.bonus.length) return false;
    final cost = refineCost(it, locked.length);
    if (gold < cost) return false;
    gold -= cost;
    rerollAffixes(it, locked, rng);
    recompute();
    return true;
  }

  // ------------------------------------------------------------- treasure

  void shopRollDay(String day) {
    if (shopDay == day) return;
    shopDay = day;
    shopRefresh = 0;
    shopBought.clear();
  }

  List<TreasureOffer> treasureOffers(String day) {
    shopRollDay(day);
    return treasureStock(level: level, hanh: hanh, sect: sect, day: day, refresh: shopRefresh, seed: seed);
  }

  /// New stock; [free] for the rewarded-ad refresh.
  bool treasureRefresh(String day, {bool free = false}) {
    shopRollDay(day);
    final cost = treasureRefreshCost(shopRefresh);
    if (!free && gold < cost) return false;
    if (!free) gold -= cost;
    shopRefresh++;
    shopBought.clear();
    return true;
  }

  bool treasureBuy(String day, int i) {
    final offers = treasureOffers(day);
    if (i < 0 || i >= offers.length || shopBought.contains(i)) return false;
    final o = offers[i];
    if (gold < o.price) return false;
    if (o.item != null && bag.length >= bagSize) return false;
    gold -= o.price;
    shopBought.add(i);
    if (o.gem != null) addGem(o.gem!);
    if (o.item != null) bag.add(o.item!);
    recompute();
    return true;
  }

  // ------------------------------------------------------------- mounts

  bool ownsMount(String id) => mountLevels.containsKey(id);

  /// Cửu U Ma Tôn beaten, for its outfit and mount.
  int get abyssBossKills => bossKillsById[abyssMap.boss] ?? 0;

  /// Huyết Hải Ma Đế beaten, for its outfit.
  int get bloodSeaBossKills => bossKillsById[huyetHaiMap.boss] ?? 0;

  /// Đông Hải Long Vương beaten, for Long Mã.
  int get seaBossKills => bossKillsById[dongHaiMap.boss] ?? 0;

  /// Xích Sa Pháp Vương beaten (1.11.0), for Bạch Đà.
  int get westBossKills => bossKillsById[tayVucMap.boss] ?? 0;

  /// Vạn Độc Cổ Vương and Băng Ngọc Kỳ Lân beaten (1.19.0).
  int get southBossKills => bossKillsById[mieuCuongMap.boss] ?? 0;
  int get kunlunBossKills => bossKillsById[conLonMap.boss] ?? 0;

  /// The mount under the hero, if any.
  MountDef? get ridingMount {
    final m = riding ? mountById[activeMount] : null;
    return m == null ? null : dressed(m);
  }

  bool mountGoalMet(MountDef m) => switch (m.source) {
        MountSource.tower => towerBest >= m.need,
        MountSource.rebirth => rebirths >= m.need,
        MountSource.abyss => abyssBossKills >= m.need,
        MountSource.sea => seaBossKills >= m.need,
        MountSource.west => westBossKills >= m.need,
        MountSource.south => southBossKills >= m.need,
        MountSource.kunlun => kunlunBossKills >= m.need,
        MountSource.gold || MountSource.arena => false,
      };

  void unlockMounts({bool quiet = false}) {
    for (final m in mounts) {
      if (mountGoalMet(m) && !ownsMount(m.id)) _grantMount(m, quiet: quiet);
    }
  }

  void _grantMount(MountDef m, {bool quiet = false}) {
    mountLevels[m.id] = 1;
    if (activeMount.isEmpty) activeMount = m.id;
    recompute();
    if (!quiet) notices.add(Notice(tr('Nhận thú cưỡi: {mName}', {'mName': tr(m.name)}), color: 0xFFFFD34A, big: true));
  }

  bool get mountsOpen => level >= mountOpenLevel || rebirths > 0;

  bool buyMount(MountDef m) {
    if (m.source != MountSource.gold || ownsMount(m.id) || gold < m.need || !mountsOpen) return false;
    gold -= m.need;
    _grantMount(m, quiet: true);
    return true;
  }

  bool feedMount(MountDef m) {
    final lv = mountLevels[m.id];
    if (lv == null || lv >= maxMountLevel || gold < mountLevelCost(lv)) return false;
    gold -= mountLevelCost(lv);
    mountLevels[m.id] = lv + 1;
    recompute();
    return true;
  }

  /// Rides [id], or gets off it when it is already ridden.
  void rideMount(String id) {
    if (!ownsMount(id)) return;
    if (activeMount == id) {
      riding = !riding;
    } else {
      activeMount = id;
      riding = true;
    }
    recompute();
  }

  // ------------------------------------------------------------- alchemy

  bool get alchemyOpen => level >= alchemyOpenLevel || rebirths > 0;

  /// Herb tier of the region the hero's level belongs to.
  int get herbTier {
    var i = 0;
    for (var k = 0; k < maps.length; k++) {
      if (maps[k].minLv <= level) i = k;
    }
    return herbTierOfMap(i);
  }

  void addHerb(int tier, [int n = 1]) => herbs[tier.clamp(0, herbs.length - 1)] += n;

  /// Whether [p]'s recipe is open at this level.
  bool pillOpen(PillDef p) => level >= p.minLevel || rebirths > 0;

  bool canCraft(PillDef p) {
    if (!pillOpen(p) || gold < p.gold) return false;
    for (var i = 0; i < p.herbs.length; i++) {
      if (herbs[i] < p.herbs[i]) return false;
    }
    return true;
  }

  bool craft(PillDef p) {
    if (!alchemyOpen || !canCraft(p)) return false;
    gold -= p.gold;
    for (var i = 0; i < p.herbs.length; i++) {
      herbs[i] -= p.herbs[i];
    }
    pills[p.id] = (pills[p.id] ?? 0) + 1;
    addActivity(ActSource.alchemy);
    return true;
  }

  /// Splits [n] herbs of [tier] into [herbSplitYield] each of the tier
  /// below. There is no way back up, so nothing can be looped.
  bool splitHerb(int tier, int n) {
    if (tier < 1 || tier >= herbs.length || n <= 0 || herbs[tier] < n) return false;
    herbs[tier] -= n;
    herbs[tier - 1] += n * herbSplitYield;
    return true;
  }

  /// Gold for one herb of [tier] at this hero's level and rebirths.
  int herbGold(int tier) => (herbPrice(tier, level) * (1 + rebirthGold * rebirths)).round();

  /// Sells [n] herbs of [tier]; the gold made (0 when there are too few).
  int sellHerb(int tier, int n) {
    if (tier < 0 || tier >= herbs.length || n <= 0 || herbs[tier] < n) return 0;
    herbs[tier] -= n;
    final g = n * herbGold(tier);
    gold += g;
    herbSold += g;
    return g;
  }

  /// Seconds of [id]'s buff left.
  double buffLeft(String id) => buffs[id] ?? 0;

  bool canUsePill(PillDef p) {
    if ((pills[p.id] ?? 0) <= 0) return false;
    return switch (p.kind) {
      PillKind.buff => buffLeft(p.buff) + p.minutes * 60 <= maxBuffMinutes * 60 + 1,
      PillKind.potions => true,
      PillKind.potential => potentialPills < maxPotentialPills,
    };
  }

  /// Takes buff pill [p] until its time is full or none are left; how many.
  int fillPill(PillDef p) {
    var n = 0;
    while (p.kind == PillKind.buff && usePill(p)) {
      n++;
    }
    return n;
  }

  bool usePill(PillDef p) {
    if (!canUsePill(p)) return false;
    pills[p.id] = pills[p.id]! - 1;
    if (pills[p.id] == 0) pills.remove(p.id);
    switch (p.kind) {
      case PillKind.buff:
        buffs[p.buff] = buffLeft(p.buff) + p.minutes * 60;
      case PillKind.potions:
        hpPots += 10;
        mpPots += 10;
      case PillKind.potential:
        potentialPills++;
        freePoints += potentialPerPill;
    }
    recompute();
    return true;
  }

  /// Monster EXP: Song Bội Đan and today's event add up (1.27.0: x2 + x2
  /// = x3; players found a weekend x2 no better than a pill any day). They
  /// once multiplied, and took a new hero to the fifth rebirth in one
  /// weekend. Times the day's [fatigueMul].
  double get expMul =>
      expBoostMul(buffLeft('songboi') > 0, EventBoost(vnDayKey()).exp) *
      fatigueMul(fatigueSec) *
      (1 + guildPerk) *
      (1 + legacyExp) *
      (1 + discipleExp) *
      kyBlessMul *
      (comebackUntil.compareTo(vnDayKey()) >= 0 ? 1 + comebackExp : 1.0) *
      (newcomerOn(this, vnDayKey()) ? 1 + newcomerExp : 1.0);

  /// Song Bội Đan and an EXP event added, not multiplied.
  static double expBoostMul(bool pill, double event) => 1 + (pill ? expPillMul - 1 : 0) + math.max(0, event - 1);

  /// Starts a new Mệt mỏi day when the date changed.
  void fatigueRoll(String day) {
    if (fatigueDay == day) return;
    fatigueDay = day;
    fatigueSec = 0;
  }

  /// Adds fighting time, with a notice as monster EXP drops a step.
  void tickFatigue(double dt) {
    final before = fatigueMul(fatigueSec);
    fatigueSec += dt;
    final after = fatigueMul(fatigueSec);
    if (after < before) {
      notices.add(Notice(
        tr('Đã luyện công {p0} giờ hôm nay: EXP từ quái còn {p1}%', {'p0': fatigueSec ~/ 3600, 'p1': (after * 100).round()}),
        color: 0xFFF0C060,
        big: true,
      ));
    }
  }
  /// Monster gold: Tụ Bảo Đan and today's event.
  /// Monster gold: the better of Tụ Bảo Đan and today's event, as for EXP.
  double get goldMul => math.max(buffLeft('tubao') > 0 ? goldPillMul : 1.0, EventBoost(vnDayKey()).gold) * (1 + guildPerk) *
      (1 + legacyExp * legacyGoldShare) *
      kyBlessMul *
      (comebackUntil.compareTo(vnDayKey()) >= 0 ? 1 + comebackGold : 1.0) *
      (newcomerOn(this, vnDayKey()) ? 1 + newcomerGold : 1.0);

  /// Counts buff time down while playing; true when one ran out.
  bool tickBuffs(double dt) {
    if (buffs.isEmpty) return false;
    var ended = false;
    for (final id in buffs.keys.toList()) {
      final left = buffs[id]! - dt;
      if (left > 0) {
        buffs[id] = left;
      } else {
        buffs.remove(id);
        ended = true;
        final p = pillById[id];
        if (p != null) notices.add(Notice(tr('{pName} đã hết tác dụng', {'pName': tr(p.name)}), color: 0xFFB8A890));
      }
    }
    if (ended) recompute();
    return ended;
  }

  // ------------------------------------------------------------- arena

  bool get arenaOpen => level >= arenaOpenLevel || rebirths > 0;

  void arenaRollDay(String day) {
    arenaRollSeason(day);
    if (arenaDay == day) return;
    arenaDay = day;
    arenaFights = 0;
    arenaAds = 0;
  }

  /// Settles the season the points belong to once [day] is in a later one:
  /// a hero who fought in it is paid by the tier held at its end, and the
  /// points fall halfway back. True when a reward was paid.
  bool arenaRollSeason(String day) {
    final s = arenaSeasonOf(day);
    if (arenaSeason == s) return false;
    final old = arenaSeason;
    arenaSeason = s;
    final fought = arenaSeasonFights > 0;
    arenaSeasonFights = 0;
    if (old == 0 || !fought) {
      arenaPoints = math.max(arenaPoints, arenaStartPoints);
      return false;
    }
    final tier = arenaTier;
    final r = arenaSeasonReward(tier, level);
    arenaCoins += r.coins;
    gold += r.gold;
    goldShards += r.shards;
    if (r.gemTier > 0) addGem(Gem(Hanh.values[math.Random(seed ^ old).nextInt(5)], r.gemTier));
    arenaBestTier = math.max(arenaBestTier, tier);
    arenaSeasonResult = [old, tier, arenaPoints, r.coins, r.gold, r.shards, r.gemTier];
    arenaLastScore = arenaSeasonScore(old, arenaPoints);
    arenaRankDue = true;
    arenaPoints = arenaSeasonReset(arenaPoints);
    unlockCostumes();
    return true;
  }

  /// The settled season's reward as lines, for the screen that shows it.
  List<String> arenaSeasonLines() {
    final r = arenaSeasonResult;
    if (r.length < 7) return const [];
    return [
      tr('+{p0} Uy danh', {'p0': _thousands(r[3])}),
      tr('+{p0} lượng', {'p0': _thousands(r[4])}),
      if (r[5] > 0) tr('+{p0} Mảnh Hoàng Kim', {'p0': r[5]}),
      if (r[6] > 0) tr('Ngọc cấp {p0} (hành ngẫu nhiên)', {'p0': r[6]}),
    ];
  }

  int get arenaFightsLeft => arenaFreeFights + arenaAds - arenaFights;

  /// Uses one of today's duels; false when none are left.
  bool arenaStart(String day) {
    arenaRollDay(day);
    if (arenaFightsLeft <= 0) return false;
    arenaFights++;
    return true;
  }

  bool arenaAddAdFight(String day) {
    arenaRollDay(day);
    if (arenaAds >= arenaAdFights) return false;
    arenaAds++;
    return true;
  }

  int get arenaTier => arenaTierIndex(arenaPoints);

  /// Settles a duel against [rival]; returns the result lines.
  List<String> arenaResult(bool won, ArenaRival rival) {
    final ratio = rival.power / math.max(1, power);
    final pts = won ? arenaWinPoints(ratio) : -arenaLossPoints(ratio);
    final before = arenaTier;
    arenaPoints = math.max(0, arenaPoints + pts);
    final coins = won ? arenaWinCoins : arenaLossCoins;
    arenaCoins += coins;
    arenaSeasonFights++;
    if (won) arenaWins++;
    addActivity(ActSource.arena);
    final lines = [tr('{p0}{pts} điểm Lôi đài ({arenaPoints})', {'p0': pts >= 0 ? '+' : '', 'pts': pts, 'arenaPoints': arenaPoints}), tr('+{coins} Uy danh', {'coins': coins})];
    if (arenaTier > before) lines.add(tr('Thăng hạng: {p0}!', {'p0': tr(arenaTiers[arenaTier].name)}));
    return lines;
  }

  bool arenaSalaryReady(String day) => arenaSalaryDay != day;

  /// Today's salary for the current tier: Uy danh and gold.
  bool arenaClaimSalary(String day) {
    if (!arenaSalaryReady(day)) return false;
    arenaSalaryDay = day;
    arenaCoins += arenaDailyCoins(arenaTier);
    gold += arenaDailyGold(arenaTier, level);
    return true;
  }

  bool arenaBuy(ArenaOffer o, math.Random rng) {
    if (arenaCoins < o.price) return false;
    if (o.kind == ArenaWare.mount && ownsMount(o.id)) return false;
    if (o.perWeek > 0 && wareLeft(o.wareId, o.perWeek) <= 0) return false;
    arenaCoins -= o.price;
    if (o.perWeek > 0) wareBuys[o.wareId] = (wareBuys[o.wareId] ?? 0) + 1;
    switch (o.kind) {
      case ArenaWare.souls:
        beastSouls += o.count;
      case ArenaWare.jade:
        tienJade += o.count;
      case ArenaWare.stones:
        starStones += o.count;
      case ArenaWare.mount:
        _grantMount(mountById[o.id]!, quiet: true);
      case ArenaWare.gem:
        addGem(Gem(Hanh.values[rng.nextInt(5)], o.tier));
      case ArenaWare.herbs:
        addHerb(o.tier, o.count);
      case ArenaWare.pill:
        pills[o.id] = (pills[o.id] ?? 0) + o.count;
    }
    return true;
  }

  // ------------------------------------------------------------- hiệp khách

  bool get companionsOpen => level >= companions.first.unlock || rebirths > 0;

  bool hasCompanion(String id) => companionBonds.containsKey(id);

  bool canMeetCompanion(CompanionDef c) => level >= c.unlock || rebirths > 0;

  /// Has [c] join for their price; the first one comes along at once.
  bool hireCompanion(CompanionDef c) {
    if (hasCompanion(c.id) || !canMeetCompanion(c) || gold < c.price) return false;
    gold -= c.price;
    companionBonds[c.id] = 1;
    if (activeCompanion.isEmpty) activeCompanion = c.id;
    recompute();
    return true;
  }

  /// A gift that raises [c]'s hảo cảm by one.
  bool giftCompanion(CompanionDef c) {
    final b = companionBonds[c.id];
    if (b == null || b >= maxBond || gold < bondCost(b)) return false;
    gold -= bondCost(b);
    companionBonds[c.id] = b + 1;
    recompute();
    return true;
  }

  /// Takes [id] along, or sends them off when already along.
  void setActiveCompanion(String id) {
    if (!hasCompanion(id)) return;
    activeCompanion = activeCompanion == id ? '' : id;
    recompute();
  }

  // ------------------------------------------------------------- hoàng kim

  bool get goldOpen => level >= goldOpenLevel || rebirths > 0;

  /// Forges a Hoàng Kim [slot] piece of [set] at the hero's level into the
  /// bag; null when short of shards or bag space.
  Item? forgeGold(GoldSetDef set, Slot slot, math.Random rng) {
    final cost = goldPieceCost(slot);
    if (!goldOpen || goldShards < cost || bag.length >= bagSize) return null;
    goldShards -= cost;
    final it = makeGoldItem(set: set, slot: slot, level: level, sect: sect, rng: rng);
    bag.add(it);
    ownedLegend = true;
    return it;
  }

  bool canBreakGold(Item it) => it.golden && !it.locked && bag.contains(it) && gold >= goldBreakFee;

  /// Rã đồ: breaks [it] (in the bag) into its shards; the shards, 0 if not.
  int breakGold(Item it) {
    if (!canBreakGold(it)) return 0;
    final n = goldBreakShards(it);
    bag.remove(it);
    for (final g in it.gems) {
      if (g != null) addGem(g);
    }
    gold -= goldBreakFee;
    goldShards += n;
    return n;
  }

  bool canReforgeGold(Item it) => it.golden && it.level < level && goldShards >= goldReforgeCost(it.slot);

  /// Forges [it] again at the hero's level, worn or in the bag.
  Item? reforgeGold(Item it) {
    if (!canReforgeGold(it)) return null;
    final out = reforgedGold(it, level);
    out.locked = it.locked;
    if (equip[it.slot] == it) {
      equip[it.slot] = out;
    } else {
      final i = bag.indexOf(it);
      if (i < 0) return null;
      bag[i] = out;
    }
    goldShards -= goldReforgeCost(it.slot);
    recompute();
    return out;
  }

  // ------------------------------------------------------------- năng động

  void actRollDay(String day) {
    if (actDay != day) {
      actDay = day;
      actCounts.clear();
      actClaimed = 0;
    }
    final week = weekKeyOf(day);
    if (actWeek != week) {
      actWeek = week;
      actWeekPoints = 0;
      actWeekClaimed = 0;
    }
  }

  int actPointsOf(ActSource s) {
    final d = actSources[s]!;
    return math.min(d.cap, (actCounts[s] ?? 0) ~/ d.per * d.points);
  }

  int get actPoints => ActSource.values.fold(0, (a, s) => a + actPointsOf(s));

  /// Records [n] actions of [s] toward today's and the week's points.
  void addActivity(ActSource s, [int n = 1]) {
    final day = vnDayKey();
    actRollDay(day);
    final before = actPoints;
    actCounts[s] = (actCounts[s] ?? 0) + n;
    actWeekPoints += actPoints - before;
    // The same points climb the Lệnh Bài (1.10.0).
    if (actPoints > before) addPassXp(day, actPoints - before);
    // Counted in full (not capped) toward Nhiệm vụ Lệnh Bài.
    passCount(day, s.name, n);
  }

  bool actCanClaim(int i, {bool weekly = false}) => weekly
      ? actWeekPoints >= actWeeklyMarks[i] && actWeekClaimed & (1 << i) == 0
      : actPoints >= actDailyMarks[i] && actClaimed & (1 << i) == 0;

  /// Opens chest [i]; returns its contents as lines, or null.
  List<String>? actClaim(int i, math.Random rng, {bool weekly = false}) {
    actRollDay(vnDayKey());
    if (!actCanClaim(i, weekly: weekly)) return null;
    if (weekly) {
      actWeekClaimed |= 1 << i;
    } else {
      actClaimed |= 1 << i;
    }
    final c = actChest(i, level, weekly: weekly);
    final lines = <String>[];
    if (c.gold > 0) {
      gold += c.gold;
      lines.add(tr('+{p0} lượng', {'p0': _thousands(c.gold)}));
    }
    if (c.potions > 0) {
      hpPots += c.potions;
      mpPots += c.potions;
      lines.add(tr('+{potions} Kim Sang Dược, +{potions} Ngưng Thần Đan', {'potions': c.potions}));
    }
    if (c.herbs > 0) {
      final t = herbTier;
      addHerb(t, c.herbs);
      lines.add('+${c.herbs} ${tr(herbNames[t])}');
    }
    if (c.gemTier > 0) {
      final g = Gem(Hanh.values[rng.nextInt(5)], c.gemTier);
      addGem(g);
      lines.add(g.name);
    }
    if (c.coins > 0) {
      arenaCoins += c.coins;
      lines.add(tr('+{coins} Uy danh', {'coins': c.coins}));
    }
    if (c.pill.isNotEmpty) {
      pills[c.pill] = (pills[c.pill] ?? 0) + 1;
      lines.add(pillById[c.pill]!.name);
    }
    if (c.shards > 0) {
      goldShards += c.shards;
      lines.add(tr('+{shards} Mảnh Hoàng Kim', {'shards': c.shards}));
    }
    return lines;
  }

  /// Lực chiến: one number for leaderboards, from effective attack,
  /// toughness and trained skills.
  int get power {
    final s = stats;
    // 1.13.4: uy lực độc/thiêu counts a little too (Bách Độc Môn's own
    // stat was left out entirely).
    final atkEff = s.atk * (1 + s.crit * (s.critDmg - 1)) * s.aspd * (1 + s.skillDmg * 0.6) * (1 + s.dotPct * powerDotWeight);
    final tough = s.maxHp * (1 + s.dodge) * 0.4 + s.def * 3;
    final skills = skillLv.fold<int>(0, (a, b) => a + b);
    return (atkEff * 4 + tough + skills * 20).round();
  }

  void onDungeonClear(String id, int stars, math.Random rng) {
    dungeonStars[id] = math.max(dungeonStars[id] ?? 0, stars);
    final q = currentMain;
    if (q != null && !mainLocked && q.type == QuestType.dungeon &&
        q.target == id) {
      _rewardMain(q, rng);
    }
    _progressDaily((d) => d.type == QuestType.dungeon);
    _progressDuty((d) => d.kind == DutyKind.dungeon);
    addActivity(ActSource.dungeon);
  }

  /// Rolls today's three daily quests if the date changed.
  void refreshDaily(String today) {
    // Also settles a level quest already met, e.g. after an update re-ordered
    // the story.
    _checkLevelQuests();
    rollBountyDay(today);
    if (dailyDate == today && daily.isNotEmpty) return;
    dailyDate = today;
    final rng = math.Random(today.hashCode ^ hanh.index ^ name.hashCode);
    var map = maps.first;
    for (final m in maps) {
      if (m.minLv <= level) map = m;
    }
    final xp = (expToNext(level) * 0.22).round();
    final gp = 60 + level * 25;
    daily = [
      DailyQuest(
          type: QuestType.kill,
          target: map.mobs[rng.nextInt(map.mobs.length)],
          count: 30,
          exp: xp,
          gold: gp),
      DailyQuest(
          type: QuestType.dungeon, target: '', count: 2, exp: xp, gold: gp),
      level >= map.minLv + 2
          ? DailyQuest(
              type: QuestType.boss,
              target: map.boss,
              count: 1,
              exp: xp,
              gold: gp)
          : DailyQuest(
              type: QuestType.kill, target: '*', count: 60, exp: xp, gold: gp),
    ];
  }

  // ------------------------------------------------------------- sư môn

  bool get sectOpen => level >= sectOpenLevel || rebirths > 0;

  SectDuty _rollSectDuty(math.Random rng) =>
      rollDuty(level, sectDone, rng, herbs: alchemyOpen, fish: fishOpen);

  /// A new day resets the count of duties handed in; the chain goes on.
  void sectRollDay(String day, math.Random rng) {
    if (!sectOpen) return;
    if (sectDay != day) {
      sectDay = day;
      sectDone = 0;
    }
    if (sectDuty == null && sectDone < sectDutiesPerDay) sectDuty = _rollSectDuty(rng);
  }

  void _progressDuty(bool Function(SectDuty d) matches, [int by = 1]) {
    final d = sectDuty;
    if (d == null || d.done || !matches(d)) return;
    d.progress = math.min(d.count, d.progress + by);
    if (d.done) notices.add(Notice(tr('Sư môn xong: {goal} · về thành phục mệnh', {'goal': tr(d.goal)}), color: 0xFF8CE07A, big: true));
  }

  void onHerbPicked() => _progressDuty((d) => d.kind == DutyKind.herb);

  /// Hands in the finished duty: cống hiến, EXP and gold, then the next one
  /// while the day's chain lasts.
  List<String>? sectClaim(math.Random rng) {
    final d = sectDuty;
    if (d == null || !d.done) return null;
    final c = dutyContribution(sectDone);
    sectContrib += c;
    sectCoins += c;
    final xp = level >= maxLevel ? 0.0 : expToNext(level) * dutyExpShare * (c > 25 ? 2 : 1);
    final g = dutyGold(level) * (c > 25 ? 2 : 1);
    gold += g;
    if (xp > 0) gainExp(xp);
    sectDone++;
    sectDuty = sectDone < sectDutiesPerDay ? _rollSectDuty(rng) : null;
    addActivity(ActSource.daily);
    return [tr('+{c} cống hiến', {'c': c}), tr('+{p0} lượng', {'p0': _thousands(g)}), if (xp > 0) tr('+{p0} kinh nghiệm', {'p0': xp.round()})];
  }

  /// Swaps an unfinished duty for another, for gold.
  bool sectReroll(math.Random rng) {
    final d = sectDuty;
    final cost = dutyRerollCost(level);
    if (d == null || d.done || gold < cost) return false;
    gold -= cost;
    SectDuty next;
    var tries = 0;
    do {
      next = _rollSectDuty(rng);
    } while (++tries < 8 && next.kind == d.kind && next.target == d.target);
    sectDuty = next;
    return true;
  }

  SectRank? get nextSectRank => sectRank < maxSectRank ? sectRanks[sectRank + 1] : null;

  /// Enough cống hiến and level for the next chức vị's khảo hạch.
  bool get sectCanTrial {
    final n = nextSectRank;
    return n != null && sectContrib >= n.need && (level >= n.level || rebirths > 0);
  }

  ArenaRival sectExaminerNow() => sectExaminerRival(hanh, sectRank + 1, level, rebirths, power);

  // ------------------------------------------------------------- đại hội

  /// Võ Lâm Đại Hội this week: the seven others (empty before sign-up),
  /// the hero's power at sign-up, matches won, whether knocked out, the
  /// ad rematch used, and the prize still to collect after a loss.
  int dhWeek = 0;
  final List<ArenaRival> dhFoes = [];
  int dhPower = 0;
  int dhWins = 0;
  bool dhOut = false;
  bool dhRetried = false;
  bool dhUnpaid = false;

  /// Titles won, ever.
  int dhChamps = 0;

  bool get daiHoiOpen => level >= daiHoiOpenLevel || rebirths > 0;
  bool get dhEntered => dhFoes.length == 7;
  bool get dhDone => dhOut || dhWins >= 3;

  /// A new week: a prize left uncollected is paid, the bracket cleared.
  List<String> daiHoiRoll(int week) {
    if (dhWeek == week) return const [];
    final paid = dhUnpaid ? _payDaiHoi() : const <String>[];
    dhWeek = week;
    dhFoes.clear();
    dhPower = 0;
    dhWins = 0;
    dhOut = false;
    dhRetried = false;
    dhUnpaid = false;
    return paid;
  }

  void daiHoiEnter(int week, List<ArenaRival> foes) {
    daiHoiRoll(week);
    if (dhEntered || foes.length != 7) return;
    dhFoes.addAll(foes);
    dhPower = power;
  }

  /// Lực chiến by bracket slot, the hero's as at sign-up.
  List<int> get dhPowers => [dhPower, for (final f in dhFoes) f.power];

  int get _dhSeed => seed ^ (dhWeek * 104729);

  /// Slot (1..7) of the next opponent, or of the one who knocked the hero out.
  int get dhFoeSlot => daiHoiOpponent(dhPowers, math.min(dhWins, 2), _dhSeed);

  ArenaRival? get dhNextFoe => dhEntered && !dhDone ? dhFoes[dhFoeSlot - 1] : null;

  /// Whether the other matches of [round] up to now went to slot [a] over [b].
  bool dhJudge(int a, int b) => daiHoiFirstWins(dhPowers[a], dhPowers[b], _dhSeed ^ (a * 31 + b * 977));

  /// A bracket match fought; on the title or a loss with the rematch spent,
  /// the prize.
  List<String> daiHoiResult(bool won) {
    if (!dhEntered || dhDone) return const [];
    addActivity(ActSource.arena);
    if (won) {
      dhWins++;
      arenaCoins += 20;
      if (dhWins < 3) return [tr('Vào {p0}!', {'p0': daiHoiRounds[dhWins]}), tr('+20 Uy danh')];
      dhChamps++;
      seasonTitles.add(daiHoiTitle);
      notices.add(Notice(tr('Vô địch Võ Lâm Đại Hội! Danh hiệu « {daiHoiTitle} »', {'daiHoiTitle': daiHoiTitle}), color: 0xFFFFD34A, big: true));
      return [tr('Vô địch Võ Lâm Đại Hội!'), ..._payDaiHoi()];
    }
    dhOut = true;
    if (!dhRetried) {
      dhUnpaid = true;
      return [tr('Dừng bước ở {p0}.', {'p0': daiHoiRounds[dhWins]}), tr('Có thể đấu lại một lần, hoặc nhận thưởng ở Đại Hội.')];
    }
    return [tr('Dừng bước ở {p0}.', {'p0': daiHoiRounds[dhWins]}), ..._payDaiHoi()];
  }

  /// After a loss: fight that match again (the ad was watched).
  bool daiHoiRematch() {
    if (!dhOut || dhRetried || dhWins >= 3) return false;
    dhOut = false;
    dhRetried = true;
    dhUnpaid = false;
    return true;
  }

  /// After a loss: take the prize and stop.
  List<String> daiHoiCollect() => dhUnpaid ? _payDaiHoi() : const [];

  List<String> _payDaiHoi() {
    dhUnpaid = false;
    dhRetried = true;
    final p = daiHoiPrize(dhWins, level);
    arenaCoins += p.coins;
    gold += p.gold;
    goldShards += p.shards;
    divineIron += p.iron;
    final lines = [tr('+{coins} Uy danh', {'coins': p.coins}), tr('+{p0} lượng', {'p0': _thousands(p.gold)})];
    if (p.gemTier > 0) {
      final gem = Gem(Hanh.values[math.Random().nextInt(5)], p.gemTier);
      addGem(gem);
      lines.add(gem.name);
    }
    if (p.shards > 0) lines.add(tr('+{shards} Mảnh Hoàng Kim', {'shards': p.shards}));
    if (p.iron > 0) lines.add(tr('+{iron} Thần Thiết', {'iron': p.iron}));
    return lines;
  }

  /// Pays a khảo hạch: a win raises the chức vị.
  List<String> sectTrialResult(bool won) {
    if (!won || !sectCanTrial) return won ? const [] : const ['Khảo hạch chưa đạt, hãy luyện thêm.'];
    sectRank++;
    final g = 2000 * sectRank * sectRank;
    gold += g;
    notices.add(Notice(tr('Thăng chức: {p0}!', {'p0': tr(sectRanks[sectRank].name)}), color: 0xFFFFD34A, big: true));
    unlockCostumes();
    recompute();
    return [tr('Chức vị mới: {p0}', {'p0': tr(sectRanks[sectRank].name)}), tr('+{p0} lượng', {'p0': _thousands(g)})];
  }

  /// Buys from Tàng Kinh Các; [page] names the page for a page offer.
  bool sectBuy(SectOffer o, math.Random rng, {String? page, Hanh? hanh}) {
    if (sectCoins < o.price || sectRank < o.rank) return false;
    if (o.kind == SectWare.page && page == null) return false;
    if (o.perWeek > 0 && wareLeft(o.wareId, o.perWeek) <= 0) return false;
    sectCoins -= o.price;
    if (o.perWeek > 0) wareBuys[o.wareId] = (wareBuys[o.wareId] ?? 0) + 1;
    switch (o.kind) {
      case SectWare.stones:
        starStones += o.count;
      case SectWare.iron:
        divineIron += o.count;
      case SectWare.gem7:
        addGem(Gem(hanh ?? Hanh.values[rng.nextInt(5)], maxRewardGemTier));
      case SectWare.potions:
        hpPots += 10;
        mpPots += 10;
      case SectWare.gem:
        addGem(Gem(Hanh.values[rng.nextInt(5)], sectGemTier(sectRank)));
      case SectWare.page:
        addManualPage(page!);
      case SectWare.shards:
        goldShards += 3;
    }
    return true;
  }

  // ------------------------------------------------------------- bí kíp

  bool get manualOpen => level >= manualOpenLevel || rebirths > 0;

  int manualPagesOf(String key) => manualPages[key] ?? 0;

  int manualLevel(String key) => manualLevelOf(manualPagesOf(key));

  /// Adds [n] pages to school [key]; those past [manualFullPages] turn into
  /// [sparePageCoins] cống hiến each (1.32.1).
  void addManualPage(String key, [int n = 1]) {
    final keep = math.min(n, math.max(0, manualFullPages - manualPagesOf(key)));
    if (keep > 0) manualPages[key] = manualPagesOf(key) + keep;
    sectCoins += (n - keep) * sparePageCoins;
  }

  /// A random page for one of the hero's skills, to a school not yet full
  /// while there is one; returns its name, and what a spare one became.
  String gainManualPage(math.Random rng) {
    final key = rollManualPage(sect, rng, manualPagesOf);
    final spare = manualPagesOf(key) >= manualFullPages;
    addManualPage(key);
    final name = manualPageName(sect, key);
    return spare ? tr('{name} (đã đủ): +{coins} cống hiến', {'name': name, 'coins': sparePageCoins}) : name;
  }

  ManualKind? manualOf(String skillId) {
    final k = manualOn[skillId];
    return k == null ? null : ManualKind.values[k];
  }

  /// Wears school [k] on [skillId] (null takes it off); only learned ones.
  bool setManual(String skillId, ManualKind? k) {
    if (k == null) {
      manualOn.remove(skillId);
      return true;
    }
    if (manualLevel(manualKey(skillId, k)) <= 0) return false;
    manualOn[skillId] = k.index;
    return true;
  }

  /// Skill [i] as the hero casts it, with its bí kíp.
  SkillDef castSkill(int i) {
    final s = applyBranch(sect.skills[i], branchDef);
    final k = manualOf(s.id);
    if (k == null) return s;
    return applyManual(s, k, manualLevel(manualKey(s.id, k)), hanh);
  }

  // ------------------------------------------------------------- câu cá

  bool get fishOpen => level >= fishOpenLevel || rebirths > 0;

  void fishRollDay(String day) {
    if (fishDay == day) return;
    fishDay = day;
    fishUsed = 0;
    fishAds = 0;
  }

  /// Today's baits left plus the ones bought at the Ngư phủ.
  int get fishBaitLeft => math.max(0, fishBaitPerDay + fishAds * fishAdBait - fishUsed) + fishExtraBait;

  /// Uses a bait for a cast (today's first, then bought ones); false when
  /// none are left.
  bool fishCast(String day) {
    fishRollDay(day);
    if (fishBaitPerDay + fishAds * fishAdBait - fishUsed > 0) {
      fishUsed++;
      return true;
    }
    if (fishExtraBait <= 0) return false;
    fishExtraBait--;
    return true;
  }

  /// Moves Câu cá tuần to [day]'s week; a finished week with points waits
  /// for its rank. Ngư phủ limits start over each week too.
  void fishRollWeek(String day) {
    final w = huntWeekOf(day);
    if (w != fishBoughtWeek) {
      fishBoughtWeek = w;
      fishBought.clear();
    }
    if (w == fishWeek) return;
    if (fishWeek > 0 && fishPts > 0 && w > fishWeek) {
      fishLastScore = fishScore(fishWeek, fishPts);
      fishRankDue = true;
    }
    fishWeek = w;
    fishPts = 0;
  }

  /// This week's Câu cá board value: 0 until the first catch.
  int get fishBoardValue => fishWeek > 0 && fishPts > 0 ? fishScore(fishWeek, fishPts) : 0;

  /// Pays the finished week's reward once its [place] is known.
  List<String> payFishRank(int place) {
    if (!fishRankDue) return const [];
    fishRankDue = false;
    final r = fishWeekReward(place);
    if (r == null) return const [];
    divineIron += r.iron;
    fishCoins += r.coins;
    final lines = [
      tr('Hạng {place} Câu cá tuần trước:', {'place': place}),
      tr('+{iron} Thần Thiết', {'iron': r.iron}),
      tr('+{coins} Ngư tệ', {'coins': r.coins}),
    ];
    if (r.title.isNotEmpty && seasonTitles.add(r.title)) lines.add(tr('Danh hiệu « {rTitle} »', {'rTitle': tr(r.title)}));
    return lines;
  }

  /// Ngư phủ buys of [o] left this week.
  int fishOfferLeft(FishOffer o, String day) {
    fishRollWeek(day);
    return math.max(0, o.perWeek - (fishBought[o.id] ?? 0));
  }

  /// Buys [o] with Ngư tệ; the line says what came in, null when it cannot.
  String? fishBuy(FishOffer o, String day, math.Random rng) {
    if (fishOfferLeft(o, day) <= 0 || fishCoins < o.price) return null;
    if (o.kind == FishWare.page && !manualOpen) return null;
    fishCoins -= o.price;
    fishBought[o.id] = (fishBought[o.id] ?? 0) + 1;
    switch (o.kind) {
      case FishWare.bait:
        fishExtraBait += o.count;
        return tr('+{count} mồi câu', {'count': o.count});
      case FishWare.iron:
        divineIron += o.count;
        return tr('+{iron} Thần Thiết', {'iron': o.count});
      case FishWare.shards:
        goldShards += o.count;
        return tr('+{p0} Mảnh Hoàng Kim', {'p0': o.count});
      case FishWare.gem:
        final gem = Gem(Hanh.values[rng.nextInt(5)], o.tier);
        addGem(gem);
        return tr(gem.name);
      case FishWare.pill:
        pills[o.pill] = (pills[o.pill] ?? 0) + o.count;
        return tr(o.name);
      case FishWare.page:
        return gainManualPage(rng);
      case FishWare.lure:
        fishLures[o.pill] = (fishLures[o.pill] ?? 0) + o.count;
        return tr(o.name);
    }
  }

  // ---------------------------------------------- câu cá phần 2 (1.26.0)

  FishRod? get fishRodNext => fishRod < fishRodMax ? fishRods[fishRod + 1] : null;

  /// Why the next rod cannot be had now, null when it can.
  String? fishRodBlock() {
    final r = fishRodNext;
    if (r == null) return tr('Đã là cần tốt nhất');
    if (level < r.level && rebirths == 0) return tr('Cần cấp {lv}', {'lv': r.level});
    if (gold < r.gold) return tr('Thiếu lượng');
    if (fishCoins < r.coins) return tr('Thiếu Ngư tệ');
    return null;
  }

  bool fishRodUp() {
    if (fishRodBlock() != null) return false;
    final r = fishRodNext!;
    gold -= r.gold;
    fishCoins -= r.coins;
    fishRod++;
    return true;
  }

  /// Buys [fishShrimpPack] Mồi Tôm for gold.
  bool fishBuyShrimp() {
    final p = fishShrimpPrice(level);
    if (gold < p) return false;
    gold -= p;
    fishLures['tom'] = (fishLures['tom'] ?? 0) + fishShrimpPack;
    return true;
  }

  /// Chooses the special bait for the next casts ('' = plain).
  void fishChooseLure(String id) => fishLure = (id.isEmpty || (fishLures[id] ?? 0) > 0) ? id : '';

  /// After a cast: spends one of the chosen special bait and says which,
  /// '' when none (running out goes back to plain).
  String fishSpendLure() {
    final id = fishLure;
    final n = fishLures[id] ?? 0;
    if (id.isEmpty || n <= 0) {
      fishLure = '';
      return '';
    }
    if (n <= 1) {
      fishLures.remove(id);
    } else {
      fishLures[id] = n - 1;
    }
    return id;
  }

  int get fishTotal => fishCaught.values.fold(0, (s, v) => s + v);
  bool get fishAllLegends => fishLegends.every((f) => (fishCaught[f.id] ?? 0) > 0);
  bool get fishAllBooks => pondMaps.every((m) => fishBooks.contains(m.id));

  /// Grants the fishing titles (and the legend outfit) whose goal is met.
  List<String> fishTitles() {
    final lines = <String>[];
    void title(bool ok, String t) {
      if (ok && seasonTitles.add(t)) lines.add(tr('Danh hiệu « {t} »', {'t': tr(t)}));
    }

    title(fishTotal >= fishTitleCatches, fishTitleCatch);
    title(fishAllBooks, fishTitleBook);
    title(fishAllLegends, fishTitleLegend);
    final c = costumeById[fishCostumeLegend];
    if (fishAllLegends && c != null && ownedCostumes.add(c.id)) {
      lines.add(tr('Ngoại trang « {c} »', {'c': tr(c.name)}));
    }
    return lines;
  }

  /// Buys the Ngư phủ outfit with Ngư tệ.
  bool fishBuyCostume() {
    if (ownedCostumes.contains(fishCostumeShop) || fishCoins < fishCostumePrice) return false;
    fishCoins -= fishCostumePrice;
    ownedCostumes.add(fishCostumeShop);
    return true;
  }

  /// A rewarded ad adds [fishAdBait] baits, once a day.
  bool fishAddAd(String day) {
    fishRollDay(day);
    if (fishAds >= 1) return false;
    fishAds++;
    return true;
  }

  /// The last catch's weight (tenths of a cân), whether it beat that fish's
  /// record, and the Câu cá tuần points it brought.
  int lastFishWeight = 0, lastFishPts = 0;
  bool lastFishRecord = false;

  /// Sells catch [f] and logs it; rare ones may hold a gem, legendary ones
  /// a bí kíp page and Hoàng Kim shards. 1.26: it has a weight (kept as the
  /// fish's record when heaviest), brings Câu cá tuần points and Ngư tệ.
  List<String> catchFish(FishDef f, math.Random rng, {String? day, bool feed = false}) {
    final first = (fishCaught[f.id] ?? 0) == 0;
    fishCaught[f.id] = (fishCaught[f.id] ?? 0) + 1;
    final g = f.price * (first ? 1 + fishFirstBonus : 1);
    gold += g;
    // 1.26.0: a better rod and the feeding hours bring heavier fish.
    final w = math.max(1, (rollFishWeight(f, rng) * rodWeightMul(fishRod) * (feed ? fishFeedWeightMul : 1)).round());
    lastFishWeight = w;
    lastFishRecord = w > (fishBest[f.id] ?? 0);
    if (lastFishRecord) fishBest[f.id] = w;
    fishRollWeek(day ?? vnDayKey());
    lastFishPts = fishPoints(f, w);
    fishPts = math.min(fishWeekMax, fishPts + lastFishPts);
    final coins = fishCoinsOf[f.rarity.index] * (feed ? fishFeedCoinMul : 1);
    fishCoins += coins;
    final lines = [
      tr('+{p0} lượng{p1}', {'p0': _thousands(g), 'p1': first ? tr(' (lần đầu)') : ''}),
      tr('+{coins} Ngư tệ · +{pts} điểm tuần', {'coins': coins, 'pts': lastFishPts}),
    ];
    if (f.rarity == FishRarity.rare && rng.nextDouble() < 0.3) {
      final gem = Gem(Hanh.values[rng.nextInt(5)], math.min(maxDropTier, 1 + f.tier ~/ 2));
      addGem(gem);
      lines.add(tr('Trong bụng cá có {gemName}', {'gemName': tr(gem.name)}));
    }
    if (f.rarity == FishRarity.legend) {
      goldShards += 2;
      lines.add(tr('+2 Mảnh Hoàng Kim'));
      if (manualOpen) lines.add(gainManualPage(rng));
    }
    _progressDuty((d) => d.kind == DutyKind.fish);
    lines.addAll(fishTitles());
    return lines;
  }

  bool fishBookDone(String mapId) => fishOfMap(mapId).every((f) => (fishCaught[f.id] ?? 0) > 0);

  /// Pays a finished page of the Ngư phổ once.
  int fishBookClaim(String mapId) {
    if (fishBooks.contains(mapId) || !fishBookDone(mapId)) return 0;
    fishBooks.add(mapId);
    final g = fishBookGold(pondTier(mapId));
    gold += g;
    fishCoins += fishBookCoins;
    for (final t in fishTitles()) {
      notices.add(Notice(t, color: 0xFFFFD34A, big: true));
    }
    return g;
  }

  // ------------------------------------------------------------- ác mộng

  bool get nightmareOpen => level >= nightmareOpenLevel || rebirths > 0;

  /// Nightmare [i] (0-based) opens once the one before is cleared.
  bool nightmareUnlocked(int i) => nightmareOpen && (i == 0 || (nmStars['nm$i'] ?? 0) > 0);

  void nmRollDay(String day) {
    if (nmDay == day) return;
    nmDay = day;
    nmRuns = 0;
    nmAds = 0;
  }

  int get nmPaidToday => nightmarePaidRuns + nmAds;

  int get nmRunsLeft => math.max(0, nmPaidToday - nmRuns);

  /// A rewarded ad adds a paid clear (at most [nightmareAdRuns] a day).
  bool nmAddAdRun(String day) {
    nmRollDay(day);
    if (nmAds >= nightmareAdRuns) return false;
    nmAds++;
    return true;
  }

  /// Pays a nightmare clear: the first ever pays big; after that the day's
  /// first [nightmarePaidRuns] clears pay.
  List<String> nightmareReward(DungeonDef d, int stars, math.Random rng, {String? day}) {
    nmRollDay(day ?? vnDayKey());
    final i = d.nightmare - 1;
    final first = (nmStars[d.id] ?? 0) == 0;
    nmStars[d.id] = math.max(nmStars[d.id] ?? 0, stars);
    _progressDaily((q) => q.type == QuestType.dungeon);
    _progressDuty((q) => q.kind == DutyKind.dungeon);
    addActivity(ActSource.dungeon);
    if (!first && nmRuns >= nmPaidToday) {
      lastDungeonGold = 0;
      lastDungeonExp = 0;
      return const ['Hết lượt thưởng Ác Mộng hôm nay'];
    }
    if (!first) nmRuns++;
    final g = nightmareGold(i, stars);
    final xp = level >= maxLevel ? 0.0 : expToNext(level) * nightmareExpShare(i);
    gold += g;
    lastDungeonGold = g;
    lastDungeonExp = xp;
    final shards = nightmareShards(i, stars) + (first ? nightmareFirstShards(i) : 0);
    goldShards += shards;
    final baseIron = nightmareIron(i) + (first ? nightmareFirstIron(i) : 0);
    final iron = (baseIron * EventBoost(day ?? vnDayKey()).iron).ceil();
    divineIron += iron;
    final lines = [
      tr('+{p0} lượng', {'p0': _thousands(g)}),
      if (xp > 0) tr('+{p0} kinh nghiệm', {'p0': xp.round()}),
      tr('+{shards} Mảnh Hoàng Kim', {'shards': shards}),
      if (iron > 0) tr('+{iron} Thần Thiết', {'iron': iron}),
    ];
    if (first || rng.nextDouble() < nightmareGemChance(i)) {
      final gem = Gem(Hanh.values[rng.nextInt(5)], nightmareGemTier(i));
      addGem(gem);
      lines.add(gem.name);
    }
    if (manualOpen && (first || rng.nextDouble() < nightmarePageChance(i))) lines.add(gainManualPage(rng));
    if (manualOpen && rng.nextDouble() < nightmareExtraPageChance(i)) lines.add(gainManualPage(rng));
    if (xp > 0) gainExp(xp);
    return lines;
  }

  // ------------------------------------------------------------- ký sự

  int lorePagesOf(String realm) =>
      [for (var i = 0; i < lorePagesPer; i++) if (lorePages.contains(loreKey(realm, i))) i].length;

  bool loreDone(String realm) => lorePagesOf(realm) >= lorePagesPer;

  bool get loreAllDone => loreChapters.every((c) => loreDone(c.realm));

  Map<Bonus, double> loreBonuses() {
    final out = <Bonus, double>{};
    for (final c in loreChapters) {
      if (loreDone(c.realm)) out[c.bonus] = (out[c.bonus] ?? 0) + c.value;
    }
    // A hero who had the whole set before Đông Hải added a chapter keeps
    // its bonus along with the title.
    if (loreAllDone || seasonTitles.contains(loreTitle)) {
      loreAllBonus.forEach((k, v) => out[k] = (out[k] ?? 0) + v);
    }
    return out;
  }

  /// A page of [realm]'s chapter not found yet, at random; null when the
  /// chapter is whole. Finishing it (or all nine) is told as notices.
  String? gainLorePage(String realm, math.Random rng) {
    final c = loreByRealm[realm];
    if (c == null) return null;
    final missing = [for (var i = 0; i < lorePagesPer; i++) if (!lorePages.contains(loreKey(realm, i))) i];
    if (missing.isEmpty) return null;
    final i = missing[rng.nextInt(missing.length)];
    lorePages.add(loreKey(realm, i));
    final n = lorePagesOf(realm);
    if (n >= lorePagesPer) {
      recompute();
      notices.add(Notice(tr('Ký sự trọn chương "{cTitle}": {p0}', {'cTitle': tr(c.title), 'p0': loreBonusLabel(c.bonus, c.value)}),
          color: 0xFFB8F0E0, big: true));
      if (loreAllDone && seasonTitles.add(loreTitle)) {
        notices.add(Notice(tr('Giang Hồ Ký Sự trọn bộ! Danh hiệu « {loreTitle} »', {'loreTitle': loreTitle}), color: 0xFFFFD34A, big: true));
      }
    }
    return tr('Trang Ký sự: {cTitle} ({n}/{lorePagesPer})', {'cTitle': tr(c.title), 'n': n, 'lorePagesPer': lorePagesPer});
  }

  // ------------------------------------------------------------- trang viên

  bool get manorOpen => level >= manorOpenLevel || rebirths > 0;

  bool cropOpen(Crop c) => level >= c.openLv || rebirths > 0;

  /// First look at the estate: the silkworms start spinning.
  void manorVisit(int nowMs) {
    if (manor.silkSince <= 0) manor.silkSince = nowMs;
  }

  /// Sows [c] in field [i]; false when it cannot be done.
  bool manorSow(int i, Crop c, int nowMs) {
    if (!manorOpen || !cropOpen(c) || i < 0 || i >= manor.openPlots || !manor.plots[i].empty || gold < c.seedGold) {
      return false;
    }
    gold -= c.seedGold;
    final p = manor.plots[i];
    p.tier = c.tier;
    p.sownAt = nowMs;
    p.readyAt = nowMs + cropMinutes(c, manor.level) * 60000;
    return true;
  }

  /// Gathers every ripe field; the lines say what came in.
  List<String> manorHarvest(int nowMs) {
    final got = List.filled(herbNames.length, 0);
    for (final p in manor.plots.take(manor.openPlots)) {
      if (!p.ready(nowMs)) continue;
      got[p.tier] += cropYield(manor.level);
      p.tier = -1;
      p.sownAt = 0;
      p.readyAt = 0;
      manor.harvests++;
    }
    final lines = <String>[];
    for (var t = 0; t < got.length; t++) {
      if (got[t] == 0) continue;
      addHerb(t, got[t]);
      lines.add('+${got[t]} ${tr(herbNames[t])}');
    }
    return lines;
  }

  /// Takes the Tơ waiting in the silkworm house.
  int manorCollectSilk(int nowMs) {
    final n = manor.silkWaiting(nowMs);
    manor.silk += n;
    manor.silkSince = nowMs;
    return n;
  }

  /// Sells [n] Tơ for gold; the gold made.
  int manorSellSilk(int n) {
    n = math.min(n, manor.silk);
    if (n <= 0) return 0;
    manor.silk -= n;
    final g = n * silkPrice(level, rebirths);
    gold += g;
    return g;
  }

  bool get manorCanUpgrade =>
      manor.level < manorMaxLevel && gold >= manorUpGold(manor.level) && manor.silk >= manorUpSilk(manor.level);

  bool manorUpgrade(int nowMs) {
    if (!manorCanUpgrade) return false;
    // What was spun so far counts at the old rate.
    manorCollectSilk(nowMs);
    gold -= manorUpGold(manor.level);
    manor.silk -= manorUpSilk(manor.level);
    manor.level++;
    return true;
  }

  bool manorBuy(Keepsake k) {
    if (manor.keepsakesOwned.contains(k.id) || manor.level < k.openLv || manor.silk < k.silk) return false;
    manor.silk -= k.silk;
    manor.keepsakesOwned.add(k.id);
    recompute();
    return true;
  }

  // ------------------------------------------------------------- thống kê

  /// Files a finished battle; [combat] is the seconds spent actually
  /// fighting. Returns the records it broke, to be told.
  List<String> logRun(RunLog r, double combat) {
    if (r.sec < runLogMinSec && r.result == RunResult.left) return const [];
    runLog.insert(0, r);
    if (runLog.length > runLogSize) runLog.removeRange(runLogSize, runLog.length);
    final rec = records;
    rec.runs++;
    if (r.result == RunResult.won) rec.wins++;
    rec.totalDmg += r.dmg;
    final broke = <String>[];
    if (combat >= dpsRecordMinCombat && r.dps > rec.bestDps) {
      if (rec.bestDps > 0) broke.add(tr('Kỷ lục sát thương/giây mới: {p0}', {'p0': r.dps.round()}));
      rec.bestDps = r.dps;
      rec.bestDpsWhere = r.name;
    }
    if (r.bestHit > rec.bestHit) {
      if (rec.bestHit > 0) broke.add(tr('Kỷ lục đòn mạnh nhất mới: {p0}', {'p0': r.bestHit.round()}));
      rec.bestHit = r.bestHit;
    }
    if (r.kills > rec.bestRunKills) {
      if (rec.bestRunKills > 0 && r.kills >= 20) broke.add(tr('Kỷ lục hạ quái một chuyến mới: {kills}', {'kills': r.kills}));
      rec.bestRunKills = r.kills;
    }
    return broke;
  }

  // ------------------------------------------------------------- tàng bảo đồ

  /// Rolls a treasure map off a field kill; true if one dropped.
  bool rollTreasureMap(String day, bool big, math.Random rng) {
    if (tbdDay != day) {
      tbdDay = day;
      tbdDropped = 0;
    }
    if (tbdDropped >= tbdDailyDrops || tbdMaps >= tbdMaxHeld) return false;
    if (rng.nextDouble() >= (big ? tbdBigChance : tbdDropChance)) return false;
    tbdDropped++;
    tbdMaps++;
    return true;
  }

  /// A dug-up chest at [level]: gold now; the rest the world drops.
  int tbdChestGold(int level) {
    final g = (realmChestGold(level) * 2 * goldMul).round();
    gold += g;
    tbdDug++;
    return g;
  }

  /// The dig opened a way into a bí cảnh: one more run today.
  void tbdPortal(String day) {
    realmRollDay(day);
    realmRuns--;
  }

  // ------------------------------------------------------------- bí cảnh

  bool realmOpen(int i) => level >= realms[i].openLv || rebirths > 0;

  void realmRollDay(String day) {
    if (realmDay == day) return;
    realmDay = day;
    realmRuns = 0;
    realmAds = 0;
  }

  int get realmRunsLeft =>
      math.max(0, realmFreeRuns + (cardActive(vnDayKey()) ? monthCardExtraRuns : 0) + realmAds - realmRuns);

  /// Takes one of the day's runs on the way in.
  bool realmStartRun(String day) {
    realmRollDay(day);
    if (realmRunsLeft <= 0) return false;
    realmRuns++;
    return true;
  }

  /// A rewarded ad adds a run (at most [realmAdRuns] a day).
  bool realmAddAdRun(String day) {
    realmRollDay(day);
    if (realmAds >= realmAdRuns) return false;
    realmAds++;
    return true;
  }

  /// Opens a chest: its gold now, the rest is dropped on the ground.
  int realmChestOpened(int level) {
    final g = (realmChestGold(level) * goldMul).round();
    gold += g;
    return g;
  }

  /// The thương nhân bí ẩn's wares for a realm of [level].
  List<MerchantOffer> merchantWares(int level) =>
      merchantOffers(level, math.min(maxDropTier, dropTier(level, boss: true) + 1), potionPrice(this.level));

  /// Buys [o]; returns what was got, or null without the gold.
  String? buyMerchant(MerchantOffer o, int level, math.Random rng) {
    if (gold < o.price) return null;
    gold -= o.price;
    switch (o.ware) {
      case MerchantWare.epicItem:
        final it = makeItem(
          slot: Slot.values[rng.nextInt(Slot.values.length)],
          level: math.min(maxLevel, level),
          rarity: Rarity.epic,
          sect: sect,
          rng: rng,
        );
        addItem(it);
        return '${tr(it.name)} [${tr(it.rarity.label)}]';
      case MerchantWare.gem:
        final gem = Gem(Hanh.values[rng.nextInt(5)], math.min(maxDropTier, dropTier(level, boss: true) + 1));
        addGem(gem);
        return gem.name;
      case MerchantWare.potions:
        hpPots += 20;
        return tr('20 Kim Sang Dược');
    }
  }

  /// A freed captive's thanks: some EXP and gold.
  List<String> realmCaptiveFreed(int level) {
    final g = (realmChestGold(level) * 0.6 * goldMul).round();
    final xp = expToNext(this.level) * realmCaptiveExp;
    gold += g;
    gainExp(xp);
    return [tr('+{p0} kinh nghiệm', {'p0': xp.round()}), tr('+{p0} lượng', {'p0': _thousands(g)})];
  }

  /// Pays a finished run; the first clear of a realm adds an Epic item (a
  /// Legend one with all three stars).
  List<String> realmReward(DungeonDef d, int stars, math.Random rng) {
    final first = (realmStars[d.id] ?? 0) == 0;
    realmStars[d.id] = math.max(realmStars[d.id] ?? 0, stars);
    _progressDaily((q) => q.type == QuestType.dungeon);
    _progressDuty((q) => q.kind == DutyKind.dungeon);
    addActivity(ActSource.dungeon);
    final xp = expToNext(level) * (first ? 0.25 : 0.1) * (0.7 + stars * 0.1);
    final g = ((300 + d.level * 50) * (first ? 1.5 : 1) * (0.7 + stars * 0.1)).round();
    gold += g;
    lastDungeonGold = g;
    lastDungeonExp = xp;
    final lines = [tr('+{p0} kinh nghiệm', {'p0': xp.round()}), tr('+{p0} lượng', {'p0': _thousands(g)})];
    final gem = Gem(Hanh.values[rng.nextInt(5)], math.min(maxDropTier, dropTier(d.level, boss: true) + (stars >= 3 ? 1 : 0)));
    addGem(gem);
    lines.add(gem.name);
    if (first) {
      final it = makeItem(
        slot: Slot.values[rng.nextInt(Slot.values.length)],
        level: math.min(maxLevel, d.level + 1),
        rarity: stars >= 3 ? Rarity.legend : Rarity.epic,
        sect: sect,
        rng: rng,
      );
      addItem(it);
      lines.add('${tr(it.name)} [${tr(it.rarity.label)}]');
    }
    if (manualOpen && rng.nextDouble() < 0.5) lines.add(gainManualPage(rng));
    if (d.level >= petSoulMobLevel) {
      petSouls += petSoulRealm;
      lines.add(tr('+{n} Linh Nguyên', {'n': petSoulRealm}));
    }
    if (d.level >= mountSoulMobLevel) {
      mountSouls += mountSoulRealm;
      lines.add(tr('+{n} Mã Hồn', {'n': mountSoulRealm}));
    }
    gainExp(xp);
    return lines;
  }

  // ------------------------------------------------------------- thần binh

  bool get divineOpen => rebirths >= divineOpenRebirths;

  /// At the end of the first ten levels before the fourth rebirth.
  bool get divineTier2Locked => divine >= divineTier2From && rebirths < divineTier2Rebirths;

  /// At the end of Thần binh before the sixth rebirth (Tiên binh, 1.13.3).
  bool get divineTienLocked => divine >= divineMax && rebirths < divineTienRebirths;

  bool get canDivine =>
      divineOpen &&
      divine < divineTop &&
      !divineTier2Locked &&
      !divineTienLocked &&
      divineIron >= divineIronAt(divine) &&
      gold >= divineGoldCost(divine);

  /// Awakens the weapon one level; it always succeeds.
  bool upgradeDivine() {
    if (!canDivine) return false;
    divineIron -= divineIronAt(divine);
    gold -= divineGoldCost(divine);
    divine++;
    recompute();
    notices.add(Notice(tr('{p0} TẦNG {divine}!', {'p0': divineStage(divine).toUpperCase(), 'divine': divine}), color: divineColor(divine), big: true));
    return true;
  }

  // ------------------------------------------------------------- tân thủ

  /// Gifts left: for heroes made since they exist, or still low level.
  bool get newbieOpen =>
      newbieClaimed < newbieDays && (bornDay.isNotEmpty || (rebirths == 0 && level <= newbieLegacyLevel));

  /// Today's gift is waiting.
  bool newbieReady(String day) => newbieOpen && newbieDay != day;

  /// Takes today's gift; the lines say what came in.
  List<String> claimNewbie(String day, math.Random rng) {
    if (!newbieReady(day)) return const [];
    final g = newbieGifts[newbieClaimed];
    newbieClaimed++;
    newbieDay = day;
    return _grantGift(g, rng);
  }

  /// Quà mốc cấp: a gift at each of [levelGifts]' levels the first time
  /// up (never again after a rebirth), told as notices.
  void _levelGifts(int from, int to) {
    if (rebirths > 0) return;
    for (final e in levelGifts.entries) {
      if (e.key <= from || e.key > to) continue;
      final lines = _grantGift(e.value, math.Random());
      notices.add(Notice(tr('Quà mốc cấp {key}: {p0}', {'key': e.key, 'p0': lines.join(', ')}), color: 0xFF8CE07A, big: true));
    }
  }

  List<String> grantGift(NewbieGift g, math.Random rng) => _grantGift(g, rng);

  List<String> _grantGift(NewbieGift g, math.Random rng) {
    var gold = g.gold;
    final lines = <String>[];
    if (g.costume.isNotEmpty) {
      final c = costumeById[g.costume];
      if (c != null && ownedCostumes.add(c.id)) {
        lines.add(tr('Ngoại trang {cName}', {'cName': tr(c.name)}));
      } else {
        gold += newbieOwnedGold;
      }
    }
    if (g.mount.isNotEmpty) {
      final mt = mountById[g.mount];
      if (mt != null && !ownsMount(mt.id)) {
        _grantMount(mt, quiet: true);
        lines.add(tr('Thú cưỡi {mtName}', {'mtName': tr(mt.name)}));
      } else {
        gold += newbieOwnedGold;
      }
    }
    if (gold > 0) {
      this.gold += gold;
      lines.insert(0, tr('+{p0} lượng', {'p0': _thousands(gold)}));
    }
    if (g.hpPots > 0) {
      hpPots += g.hpPots;
      lines.add(tr('+{hpPots} Kim Sang Dược', {'hpPots': g.hpPots}));
    }
    if (g.mpPots > 0) {
      mpPots += g.mpPots;
      lines.add(tr('+{mpPots} Ngưng Thần Đan', {'mpPots': g.mpPots}));
    }
    for (var i = 0; i < g.gems; i++) {
      final gem = Gem(Hanh.values[rng.nextInt(5)], g.gemTier);
      addGem(gem);
      lines.add(gem.name);
    }
    if (g.item != null) {
      final it = makeItem(
        slot: Slot.values[rng.nextInt(Slot.values.length)],
        level: level,
        rarity: g.item!,
        sect: sect,
        rng: rng,
      );
      addItem(it);
      lines.add('${tr(it.name)} [${tr(it.rarity.label)}]');
    }
    recompute();
    return lines;
  }

  // ------------------------------------------------------------- 7 ngày

  /// Goals shown: a hero made since they exist, until the chest is taken.
  bool weekGoalsOpen(String today) => !weekChest && weekGoalDay(this, today) > 0;

  bool canClaimWeekGoal(WeekGoal g, String today) =>
      weekGoalsOpen(today) &&
      weekGoalDay(this, today) >= g.day &&
      !weekClaimed.contains(g.id) &&
      g.progress(this) >= g.goal;

  bool canClaimWeekChest(String today) =>
      weekGoalsOpen(today) && weekClaimed.length >= weekGoals.length;

  /// Goals and the chest waiting to be taken (town badge).
  int weekGoalsReady(String today) =>
      weekGoals.where((g) => canClaimWeekGoal(g, today)).length + (canClaimWeekChest(today) ? 1 : 0);

  /// Takes [g]'s reward; the lines say what came in.
  List<String> claimWeekGoal(WeekGoal g, String today, math.Random rng) {
    if (!canClaimWeekGoal(g, today)) return const [];
    weekClaimed.add(g.id);
    gold += g.gold;
    final lines = [tr('+{p0} lượng', {'p0': _thousands(g.gold)})];
    if (g.pots > 0) {
      hpPots += g.pots;
      mpPots += g.pots;
      lines.add(tr('+{pots} Kim Sang Dược, +{pots} Ngưng Thần Đan', {'pots': g.pots}));
    }
    for (var i = 0; i < g.gems; i++) {
      final gem = Gem(Hanh.values[rng.nextInt(5)], g.gemTier);
      addGem(gem);
      lines.add(gem.name);
    }
    return lines;
  }

  List<String> claimWeekChest(String today, math.Random rng) {
    if (!canClaimWeekChest(today)) return const [];
    weekChest = true;
    gold += weekChestGold;
    divineIron += weekChestIron;
    pills['taytuy'] = (pills['taytuy'] ?? 0) + weekChestPills;
    final look = costumeById[weekChestCostume]!;
    _grantCostume(look);
    final lines = [
      tr('Ngoại trang {lookName}', {'lookName': tr(look.name)}),
      tr('+{p0} lượng', {'p0': _thousands(weekChestGold)}),
      tr('+{weekChestIron} Thần Thiết', {'weekChestIron': weekChestIron}),
      tr('+{weekChestPills} Tẩy Tủy Đan', {'weekChestPills': weekChestPills}),
    ];
    for (var i = 0; i < weekChestGems; i++) {
      final gem = Gem(Hanh.values[rng.nextInt(5)], weekChestGemTier);
      addGem(gem);
      lines.add(gem.name);
    }
    return lines;
  }

  // ------------------------------------------------------------- hạng mùa

  /// Pays the Lôi đài rank reward for the settled season once its [place]
  /// is known; the lines say what came in (empty outside the top).
  List<String> payArenaRank(int place) {
    if (!arenaRankDue) return const [];
    arenaRankDue = false;
    final r = arenaRankReward(place);
    if (r == null) return const [];
    arenaCoins += r.coins;
    divineIron += r.iron;
    final lines = [tr('Hạng {place} mùa trước:', {'place': place}), tr('+{p0} Uy danh', {'p0': _thousands(r.coins)}), tr('+{iron} Thần Thiết', {'iron': r.iron})];
    if (r.title.isNotEmpty && seasonTitles.add(r.title)) lines.add(tr('Danh hiệu « {rTitle} »', {'rTitle': tr(r.title)}));
    return lines;
  }

  // ------------------------------------------------------------- săn tuần

  /// Moves to [day]'s week; a finished week with kills waits for its rank.
  void huntRollDay(String day) {
    final w = huntWeekOf(day);
    if (w == huntWeek) return;
    if (huntWeek > 0 && huntKills > 0 && w > huntWeek) {
      huntLastScore = huntScore(huntWeek, huntKills);
      huntRankDue = true;
    }
    huntWeek = w;
    huntKills = 0;
  }

  /// This week's leaderboard value: 0 until the first kill.
  int get huntBoardValue => huntWeek > 0 && huntKills > 0 ? huntScore(huntWeek, huntKills) : 0;

  /// Pays the finished week's reward once its [place] is known.
  List<String> payHuntRank(int place, math.Random rng) {
    if (!huntRankDue) return const [];
    huntRankDue = false;
    final r = huntReward(place);
    if (r == null) return const [];
    divineIron += r.iron;
    final lines = [tr('Hạng {place} Săn quái tuần trước:', {'place': place}), tr('+{iron} Thần Thiết', {'iron': r.iron})];
    for (var i = 0; i < r.gems; i++) {
      final gem = Gem(Hanh.values[rng.nextInt(5)], r.gemTier);
      addGem(gem);
      lines.add(gem.name);
    }
    if (r.title.isNotEmpty && seasonTitles.add(r.title)) lines.add(tr('Danh hiệu « {rTitle} »', {'rTitle': tr(r.title)}));
    return lines;
  }

  // ------------------------------------------------------------- điểm danh

  /// Check-in days so far in [day]'s month.
  int monthDaysOn(String day) => monthKey == monthOf(day) ? monthDays : 0;

  /// Counts [day] (taken once a day with the login gift) toward its month
  /// and pays a mark reached; the lines say what came in.
  List<String> monthCheckIn(String day, math.Random rng) {
    final key = monthOf(day);
    if (key != monthKey) {
      monthKey = key;
      monthDays = 0;
    }
    monthDays++;
    final lines = <String>[];
    for (final mk in monthlyMarks) {
      if (mk.days != monthDays) continue;
      lines.add(tr('Điểm danh {days} ngày:', {'days': mk.days}));
      final g = mk.gold(level);
      if (g > 0) {
        gold += g;
        lines.add(tr('+{p0} lượng', {'p0': _thousands(g)}));
      }
      for (var i = 0; i < mk.gems; i++) {
        final gem = Gem(Hanh.values[rng.nextInt(5)], mk.gemTier);
        addGem(gem);
        lines.add(gem.name);
      }
      if (mk.iron > 0) {
        divineIron += mk.iron;
        lines.add(tr('+{iron} Thần Thiết', {'iron': mk.iron}));
      }
      if (mk.shards > 0) {
        goldShards += mk.shards;
        lines.add(tr('+{shards} Mảnh Hoàng Kim', {'shards': mk.shards}));
      }
      if (mk.pots > 0) {
        hpPots += mk.pots;
        mpPots += mk.pots;
        lines.add(tr('+{pots} Kim Sang Dược, +{pots} Ngưng Thần Đan', {'pots': mk.pots}));
      }
      if (mk.pills > 0) {
        pills['taytuy'] = (pills['taytuy'] ?? 0) + mk.pills;
        lines.add(tr('+{pills} Tẩy Tủy Đan', {'pills': mk.pills}));
      }
      if (mk.item != null) {
        final it = makeItem(
          slot: Slot.values[rng.nextInt(Slot.values.length)],
          level: level,
          rarity: mk.item!,
          sect: sect,
          rng: rng,
        );
        addItem(it);
        lines.add('${tr(it.name)} [${tr(it.rarity.label)}]');
      }
    }
    return lines;
  }

  // ------------------------------------------------------------- hòm thư

  bool canClaimMail(MailDef m, String day) =>
      !mailClaimed.contains(m.id) && m.openOn(day) && (rebirths > 0 || level >= m.minLevel);

  /// Tiên Ngọc of [mails] taken before this app knew of it, paid now once;
  /// the lines say what came in.
  List<String> mailJadeOwed(Iterable<MailDef> mails) {
    final out = <String>[];
    for (final m in mails) {
      if (m.jade > 0 && mailClaimed.contains(m.id) && mailJade.add(m.id)) {
        tienJade += m.jade;
        out.add(tr('+{jade} Tiên Ngọc ({mTitle})', {'jade': m.jade, 'mTitle': tr(m.title)}));
      }
    }
    return out;
  }

  /// Takes [m]'s gifts; the lines say what came in.
  List<String> claimMail(MailDef m, String day, math.Random rng) {
    if (!canClaimMail(m, day)) return const [];
    mailClaimed.add(m.id);
    gold += m.gold;
    goldShards += m.shards;
    divineIron += m.iron;
    hpPots += m.hpPots;
    mpPots += m.mpPots;
    tienJade += m.jade;
    beastSouls += m.souls;
    if (m.jade > 0) mailJade.add(m.id);
    if (m.card > 0) addCardDays(day, m.card);
    final lines = [
      if (m.card > 0) tr('+{card} ngày Nguyệt thẻ', {'card': m.card}),
      if (m.gold > 0) tr('+{p0} lượng', {'p0': _thousands(m.gold)}),
      if (m.shards > 0) tr('+{shards} Mảnh Hoàng Kim', {'shards': m.shards}),
      if (m.iron > 0) tr('+{iron} Thần Thiết', {'iron': m.iron}),
      if (m.hpPots > 0) tr('+{hpPots} bình máu', {'hpPots': m.hpPots}),
      if (m.mpPots > 0) tr('+{mpPots} bình nội lực', {'mpPots': m.mpPots}),
      if (m.jade > 0) tr('+{jade} Tiên Ngọc', {'jade': m.jade}),
      if (m.souls > 0) tr('+{souls} Hung Thú Tinh Phách', {'souls': m.souls}),
    ];
    for (var i = 0; i < m.gems; i++) {
      final g = Gem(Hanh.values[rng.nextInt(5)], m.gemTier);
      addGem(g);
      lines.add(g.name);
    }
    if (manualOpen) {
      for (var i = 0; i < m.pages; i++) {
        lines.add(gainManualPage(rng));
      }
    }
    return lines;
  }

  // ------------------------------------------------------------- save

  Map<String, dynamic> toJson() => {
        'v': 1,
        if (saveVer > 0) 'av': saveVer,
        'name': name,
        'hanh': hanh.index,
        'female': female,
        'level': level,
        'exp': exp,
        'gold': gold,
        'gl': [goldIn, goldOut],
        if (goldBought > 0) 'gbo': goldBought,
        'hbs': herbSold,
        if (soulsBought > 0) 'spk': [soulPackWeek, soulPackN, soulsBought],
        if (wareBuys.isNotEmpty) 'ptw': [wareWeek, wareBuys],
        if (dummyBest > 0) 'dmy': dummyBest,
        if (itemUid > 0) 'iuid': itemUid,
        if (gearSets.any((s) => s != null)) 'gsets': [for (final s in gearSets) s?.toJson()],
        if (!gearSetGems) 'gsg': 0,
        'spent': spent,
        'free': freePoints,
        'sp': skillPoints,
        'skills': skillLv,
        'equip': {for (final e in equip.entries) '${e.key.index}': e.value.toJson()},
        'bag': [for (final it in bag) it.toJson()],
        'hpPots': hpPots,
        'mpPots': mpPots,
        'main': mainQuest,
        'mainP': mainProgress,
        'dailyDate': dailyDate,
        'daily': [for (final d in daily) d.toJson()],
        'stars': dungeonStars,
        'kills': kills,
        'time': playSeconds,
        // The old switch too, for an older app on another device.
        'autoSell': autoSellUpTo >= 0,
        'autoSellR': autoSellUpTo,
        if (essence > 0 || essWeek > 0 || autoSalvageUpTo >= 0 || fullBagSell)
          'th': [essence, essWeek, essBought, autoSalvageUpTo, if (fullBagSell) 1],
        'seed': seed,
        'savedAt': savedAt,
        'loginDate': lastLoginDate,
        'loginDay': loginDay,
        'bossKills': bossKills,
        'bestPlus': bestPlus,
        'legend': ownedLegend,
        'ach': achClaimed.toList(),
        'title': title,
        'gemBag': gemBag,
        'pets': petLevels,
        'pet': activePet,
        if (petSouls > 0 || petStages.isNotEmpty) 'pe': [petSouls, petStages],
        if (lkWeek > 0) 'lk': [lkWeek, lkBest, lkPaid, lkDay, lkTries, lkLastWeek, lkLastBest, lkRankDue, lkFull],
        'bossKillsById': bossKillsById,
        'rebirths': rebirths,
        'meridians': meridianPts,
        'tower': towerBest,
        'wb': [wbDay, wbRuns, wbAdRuns, wbTotal, wbBest, wbClaimed],
        'shop': [shopDay, shopRefresh, shopBought.toList()],
        'look': [costume, hideHat, ownedCostumes.toList()],
        'lh': [rbQuest, rbDone],
        'bounty': [bountyDay, bountyLeft, bountyAds, [for (final b in bounties) b.toJson()]],
        'mount': [activeMount, riding, mountLevels],
        if (mountSouls > 0 || mountStars.isNotEmpty) 'mst': [mountSouls, mountStars],
        'mskin': [ownedSkins.toList(), mountSkin],
        'alch': [herbs, pills, buffs, potentialPills],
        'arena': [arenaPoints, arenaCoins, arenaDay, arenaFights, arenaAds, arenaSalaryDay, arenaWins, arenaRefresh],
        'season': [arenaSeason, arenaSeasonFights, arenaBestTier, arenaSeasonResult],
        'shards': goldShards,
        'comp': [activeCompanion, companionBonds],
        'sect': [sectRank, sectContrib, sectCoins, sectDay, sectDone, sectDuty?.toJson()],
        'manual': [manualPages, manualOn],
        'fish': [fishDay, fishUsed, fishAds, fishCaught, fishBooks.toList()],
        'fish2': {
          'b': fishBest,
          'c': fishCoins,
          'w': fishWeek,
          'p': fishPts,
          'l': fishLastScore,
          'd': fishRankDue,
          's': fishBought,
          'sw': fishBoughtWeek,
          'x': fishExtraBait,
          if (fishRod > 0) 'r': fishRod,
          if (fishLures.isNotEmpty) 'm': fishLures,
          if (fishLure.isNotEmpty) 'ms': fishLure,
        },
        'nm': [nmStars, nmDay, nmRuns, nmAds],
        'swp': [sweepDay, sweeps],
        'realm': [realmStars, realmDay, realmRuns, realmAds],
        'tbd': [tbdMaps, tbdSpot?.mapId ?? '', tbdSpot?.x ?? 0, tbdSpot?.y ?? 0, tbdDay, tbdDropped, tbdDug],
        'lore': lorePages.toList(),
        if (codexGear.isNotEmpty || mobKills.isNotEmpty || codexClaimed.isNotEmpty || bossBook.isNotEmpty) 'cx': codexToJson(),
        if (sdMaster.isNotEmpty || sdPending.isNotEmpty || disciples.isNotEmpty || sdGraduates > 0 || sdListing || sdGiftNext > 0)
          'sd': mentorToJson(),
        if (kyTotal > 0 || kyBless > 0) 'ky': kyToJson(),
        if (kdPartner.isNotEmpty || kdPending.isNotEmpty || kdPartedDay.isNotEmpty) 'kd': bondToJson(),
        'auto': autoCfg.toJson(),
        'seen': seenFeatures.toList(),
        'manor': manor.toJson(),
        'dh': [dhWeek, [for (final f in dhFoes) rivalToJson(f)], dhPower, dhWins, dhOut, dhRetried, dhUnpaid, dhChamps],
        'runs': [for (final r in runLog) r.toJson()],
        'rec': records.toJson(),
        'tb': [divine, divineIron],
        'lt': bodyLv,
        'eg': [tmBest, tmDay, tmTries, tmAds, mvWeek, mvBest, htWeek, htKilled, htScore, htDay, htTries, starStones, beastSouls, gsWeek, gsMade, mvLast, stPackWeek],
        'hk': [hkWeek, hkBought],
        'lb': [passSeason, passXp, passFree, passPaidTaken, passPaidSeason, passQWeek, passQDone, passQCounts, passExtraTaken],
        'lp': [branch, branchLv],
        if (wordRun.isNotEmpty || wordLetters.isNotEmpty) 'chu': wordToJson(),
        'fest': [festId, festDay, festCoins, festEarned, festKills, festBoss, festTasks, festPack, festBought],
        if (festSignN > 0 || festBossAll > 0 || festRankPaid.isNotEmpty) 'fsg': [festSignDay, festSignN, festBossAll, festRankPaid],
        'pay': [cardUntil, cardClaimDay, starterBought, adDay, adChestN, manorAdN, bodyAdN, bodyBoost, trialSkin, trialUntil],
        'lpd': [soulPills, soulExp],
        if (daoLv > 0 || daoExp > 0) 'dao': [daoLv, daoExp, daoNotified],
        if (gbDay.isNotEmpty) 'gb': [gbDay, gbRuns0, gbRuns1, gbTotal, gbBest, gbPaid, gbLastDay, gbLastTotal, gbRankDue],
        if (sparDay.isNotEmpty) 'tt': [sparDay, sparCount, sparWins],
        if (tienJade > 0 || (tienBackfilled && daoLv > 0)) 'tk': [tienJade, if (tienBackfilled) 1],
        if (guildId.isNotEmpty || guildCoins > 0 || gDay.isNotEmpty || guildApplied.isNotEmpty)
          'gd': [guildId, guildName, guildRole, guildLv, guildContrib, guildCoins, guildApplied, gDay, gSigned, gDonated,
              gBossRuns, gBossWeek, gBossDmg, gBossClaimed, gShopWeek, gShopBought],
        if (friends.isNotEmpty || friendDay.isNotEmpty)
          'fr': [[for (final f in friends) f.toJson()], friendDay, friendSent.toList(), friendTaken],
        if (helpDay.isNotEmpty || hnTotal > 0) 'hn': [helpDay, helpUsed, hnTotal],
        if (legacyTaken) 'lg': 1,
        if (comebackDay.isNotEmpty) 'cb': [comebackDay, comebackUntil],
        if (gwDay.isNotEmpty || gwRankDue) 'gw': warToJson(),
        if (paidFlag || firstPayTaken) 'fp': [paidFlag ? 1 : 0, firstPayTaken ? 1 : 0],
        'mail': mailClaimed.toList(),
        if (mailJade.isNotEmpty) 'mj': mailJade.toList(),
        if (fieldBossAt.isNotEmpty) 'fba': fieldBossAt,
        if (bcDay.isNotEmpty || bcLeft > 0) 'bc': [bcLeft.round(), bcDay, bcBuys],
        'fat': [fatigueDay, fatigueSec.round()],
        'fun': [bornDay, deaths, funnel.toList()],
        if (bornLang.isNotEmpty) 'bl': bornLang,
        'ren': [renamedAt, oldNames],
        'newbie': [newbieClaimed, newbieDay],
        'month': [monthKey, monthDays],
        'week': [weekClaimed.toList(), weekChest],
        'arenaRk': [arenaLastScore, arenaRankDue, seasonTitles.toList()],
        'hunt': [huntWeek, huntKills, huntLastScore, huntRankDue],
        'act': [
          actDay,
          {for (final e in actCounts.entries) '${e.key.index}': e.value},
          actClaimed,
          actWeek,
          actWeekPoints,
          actWeekClaimed,
        ],
      };

  static HeroData fromJson(Map<String, dynamic> m) {
    final h = HeroData(
      name: m['name'] as String,
      hanh: Hanh.values[m['hanh'] as int],
      female: m['female'] as bool? ?? false,
    );
    h.level = (m['level'] as int).clamp(1, maxLevel);
    h.exp = m['exp'] as int;
    h.gold = m['gold'] as int;
    // The ledger, read before anything below pays or charges gold.
    final gl = m['gl'];
    if (gl is List && gl.length == 2 && gl[0] is int && gl[1] is int) {
      h.goldIn = gl[0] as int;
      h.goldOut = gl[1] as int;
    }
    final gbo = m['gbo'];
    if (gbo is int && gbo > 0) h.goldBought = gbo;
    final hbs = m['hbs'];
    if (hbs is int && hbs > 0) h.herbSold = hbs;
    final dmy = m['dmy'];
    if (dmy is num && dmy > 0) h.dummyBest = dmy.toInt();
    final iuid = m['iuid'];
    if (iuid is num && iuid > 0) h.itemUid = iuid.toInt();
    if (m['gsg'] == 0) h.gearSetGems = false;
    final gsets = m['gsets'];
    if (gsets is List) {
      for (var i = 0; i < gsets.length && i < gearSetCount; i++) {
        h.gearSets[i] = GearSet.fromJson(gsets[i]);
      }
    }
    final ptw = m['ptw'];
    if (ptw is List && ptw.length == 2 && ptw[0] is num && ptw[1] is Map) {
      h.wareWeek = (ptw[0] as num).toInt();
      (ptw[1] as Map).forEach((k, v) {
        if (v is num && v > 0) h.wareBuys['$k'] = v.toInt();
      });
    }
    final spk = m['spk'];
    if (spk is List && spk.length >= 3) {
      h.soulPackWeek = (spk[0] as num).toInt();
      h.soulPackN = (spk[1] as num).toInt().clamp(0, soulPackPerWeek * 10);
      h.soulsBought = math.max(0, (spk[2] as num).toInt());
    }
    final sp = m['spent'] as List;
    for (var i = 0; i < 4; i++) {
      h.spent[i] = sp[i] as int;
    }
    h.freePoints = m['free'] as int;
    h.skillPoints = m['sp'] as int;
    final sk = m['skills'] as List;
    for (var i = 0; i < sk.length && i < h.skillLv.length; i++) {
      h.skillLv[i] = sk[i] as int;
    }
    final mer = m['meridians'] as List? ?? const [];
    for (var i = 0; i < mer.length && i < h.meridianPts.length; i++) {
      h.meridianPts[i] = math.max(0, mer[i] as int);
    }
    (m['equip'] as Map).forEach((k, v) {
      final it = Item.fromJson((v as Map).cast<String, dynamic>());
      h.equip[it.slot] = it;
    });
    for (final v in m['bag'] as List) {
      h.bag.add(Item.fromJson((v as Map).cast<String, dynamic>()));
    }
    h.hpPots = m['hpPots'] as int;
    h.mpPots = m['mpPots'] as int;
    h.mainQuest = m['main'] as int;
    h.mainProgress = m['mainP'] as int;
    h.dailyDate = m['dailyDate'] as String;
    h.daily = [
      for (final v in m['daily'] as List)
        DailyQuest.fromJson((v as Map).cast<String, dynamic>()),
    ];
    (m['stars'] as Map).forEach((k, v) => h.dungeonStars['$k'] = v as int);
    h.kills = m['kills'] as int;
    h.playSeconds = (m['time'] as num).toDouble();
    h.autoSellUpTo = ((m['autoSellR'] as int?) ?? ((m['autoSell'] as bool? ?? false) ? 0 : -1))
        .clamp(-1, Rarity.legend.index);
    final th = m['th'];
    if (th is List && th.length >= 4) {
      try {
        h.essence = math.max(0, (th[0] as num).toInt());
        h.essWeek = (th[1] as num).toInt();
        (th[2] as Map).forEach((k, v) => h.essBought['$k'] = (v as num).toInt());
        h.autoSalvageUpTo = (th[3] as num).toInt().clamp(-1, Rarity.legend.index);
        h.fullBagSell = th.length >= 5 && th[4] == 1;
      } catch (_) {}
    }
    h.seed = m['seed'] as int? ?? 0;
    h.savedAt = m['savedAt'] as int? ?? 0;
    h.saveVer = math.min((m['av'] as num?)?.toInt() ?? 0, saveVersionOf(appVersion));
    h.lastLoginDate = m['loginDate'] as String? ?? '';
    h.loginDay = (m['loginDay'] as int? ?? 0) % 7;
    h.bossKills = m['bossKills'] as int? ?? 0;
    h.bestPlus = m['bestPlus'] as int? ??
        [...h.bag, ...h.equip.values].fold<int>(0, (b, i) => math.max(b, i.plus));
    h.ownedLegend = m['legend'] as bool? ?? false;
    h.achClaimed.addAll([for (final a in m['ach'] as List? ?? const []) '$a']);
    h.title = m['title'] as String? ?? '';
    (m['gemBag'] as Map? ?? const {}).forEach((k, v) {
      if (Gem.parse(k) != null && v is int && v > 0) h.gemBag['$k'] = v;
    });
    final pe = m['pe'];
    if (pe is List && pe.length >= 2 && pe[0] is int && pe[1] is Map) {
      h.petSouls = math.max(0, pe[0] as int);
      (pe[1] as Map).forEach((k, v) {
        if (petById.containsKey(k) && v is int && v > 0) h.petStages['$k'] = v.clamp(0, maxPetStage);
      });
    }
    final lk = m['lk'];
    if (lk is List && lk.length >= 9 && lk[3] is String) {
      int n(int i) => lk[i] is int ? math.max(0, lk[i] as int) : 0;
      h.lkWeek = n(0);
      h.lkBest = n(1);
      h.lkPaid = n(2);
      h.lkDay = lk[3] as String;
      h.lkTries = n(4);
      h.lkLastWeek = n(5);
      h.lkLastBest = n(6);
      h.lkRankDue = lk[7] == true;
      h.lkFull = n(8);
    }
    (m['pets'] as Map? ?? const {}).forEach((k, v) {
      if (petById.containsKey(k) && v is int) h.petLevels['$k'] = v.clamp(1, petLevelCap(h.petStages['$k'] ?? 0));
    });
    final pet = m['pet'] as String? ?? '';
    h.activePet = h.petLevels.containsKey(pet) ? pet : '';
    (m['bossKillsById'] as Map? ?? const {}).forEach((k, v) {
      if (v is int) h.bossKillsById['$k'] = v;
    });
    h.rebirths = ((m['rebirths'] as int?) ?? 0).clamp(0, maxRebirths);
    h.towerBest = math.max(0, (m['tower'] as int?) ?? 0);
    final wb = m['wb'];
    if (wb is List && wb.length == 6) {
      h.wbDay = wb[0] as String;
      h.wbRuns = wb[1] as int;
      h.wbAdRuns = wb[2] as int;
      h.wbTotal = wb[3] as int;
      h.wbBest = wb[4] as int;
      h.wbClaimed = wb[5] as int;
    }
    final shop = m['shop'];
    if (shop is List && shop.length == 3) {
      h.shopDay = shop[0] as String;
      h.shopRefresh = shop[1] as int;
      h.shopBought.addAll([for (final v in shop[2] as List) v as int]);
    }
    final look = m['look'];
    if (look is List && look.length == 3) {
      h.ownedCostumes.addAll([
        for (final v in look[2] as List)
          if (costumeById.containsKey(v)) v as String,
      ]);
      h.hideHat = look[1] as bool;
      h.costume = h.ownedCostumes.contains(look[0]) ? look[0] as String : '';
    }
    final season = m['season'];
    if (season is List && season.length == 4) {
      h.arenaSeason = math.max(0, season[0] as int);
      h.arenaSeasonFights = math.max(0, season[1] as int);
      h.arenaBestTier = (season[2] as int).clamp(-1, arenaTiers.length - 1);
      h.arenaSeasonResult = [for (final v in season[3] as List) v as int];
    }
    h.goldShards = math.max(0, m['shards'] as int? ?? 0);
    final comp = m['comp'];
    if (comp is List && comp.length == 2) {
      (comp[1] as Map).forEach((k, v) {
        if (companionById.containsKey(k) && v is int) h.companionBonds['$k'] = v.clamp(1, maxBond);
      });
      h.activeCompanion = h.companionBonds.containsKey(comp[0]) ? comp[0] as String : '';
    }
    final sect = m['sect'];
    if (sect is List && sect.length == 6) {
      h.sectRank = (sect[0] as int).clamp(0, maxSectRank);
      h.sectContrib = math.max(0, sect[1] as int);
      h.sectCoins = math.max(0, sect[2] as int);
      h.sectDay = sect[3] as String;
      h.sectDone = math.max(0, sect[4] as int);
      final d = sect[5];
      h.sectDuty = d is Map ? SectDuty.fromJson(d.cast<String, dynamic>()) : null;
    }
    final manual = m['manual'];
    if (manual is List && manual.length == 2) {
      (manual[0] as Map).forEach((k, v) {
        if (v is int && v > 0) h.manualPages['$k'] = v;
      });
      (manual[1] as Map).forEach((k, v) {
        if (v is int && v >= 0 && v < ManualKind.values.length) h.manualOn['$k'] = v;
      });
      // 1.32.1: pages saved past a full school turn into cống hiến once.
      var spare = 0;
      h.manualPages.updateAll((k, v) {
        if (v <= manualFullPages) return v;
        spare += v - manualFullPages;
        return manualFullPages;
      });
      if (spare > 0) {
        h.sectCoins += spare * sparePageCoins;
        h.notices.add(Notice(
            tr('{n} trang bí kíp thừa đổi thành {coins} cống hiến', {'n': spare, 'coins': spare * sparePageCoins}),
            color: 0xFFC88CFF));
      }
    }
    final fish = m['fish'];
    if (fish is List && fish.length == 5) {
      h.fishDay = fish[0] as String;
      h.fishUsed = math.max(0, fish[1] as int);
      h.fishAds = math.max(0, fish[2] as int);
      (fish[3] as Map).forEach((k, v) {
        if (fishById.containsKey(k) && v is int && v > 0) h.fishCaught['$k'] = v;
      });
      h.fishBooks.addAll([for (final v in fish[4] as List) '$v']);
    }
    final fish2 = m['fish2'];
    if (fish2 is Map) {
      int n(String k) => fish2[k] is num ? math.max(0, (fish2[k] as num).toInt()) : 0;
      final best = fish2['b'];
      if (best is Map) {
        best.forEach((k, v) {
          if (fishById.containsKey(k) && v is num && v > 0) h.fishBest['$k'] = v.toInt();
        });
      }
      h.fishCoins = n('c');
      h.fishWeek = n('w');
      h.fishPts = math.min(fishWeekMax, n('p'));
      h.fishLastScore = n('l');
      h.fishRankDue = fish2['d'] == true;
      final bought = fish2['s'];
      if (bought is Map) {
        bought.forEach((k, v) {
          if (v is num && v > 0) h.fishBought['$k'] = v.toInt();
        });
      }
      h.fishBoughtWeek = n('sw');
      h.fishExtraBait = n('x');
      h.fishRod = math.min(fishRodMax, n('r'));
      final lures = fish2['m'];
      if (lures is Map) {
        lures.forEach((k, v) {
          if (fishBaitById.containsKey(k) && v is num && v > 0) h.fishLures['$k'] = v.toInt();
        });
      }
      h.fishChooseLure(fish2['ms'] is String ? fish2['ms'] as String : '');
    }
    final nm = m['nm'];
    if (nm is List && nm.length >= 3) {
      (nm[0] as Map).forEach((k, v) {
        if (v is int) h.nmStars['$k'] = v.clamp(0, 3);
      });
      h.nmDay = nm[1] as String;
      h.nmRuns = math.max(0, nm[2] as int);
      if (nm.length > 3) h.nmAds = (nm[3] as int).clamp(0, nightmareAdRuns);
    }
    final swp = m['swp'];
    if (swp is List && swp.length == 2 && swp[0] is String && swp[1] is int) {
      h.sweepDay = swp[0] as String;
      h.sweeps = math.max(0, swp[1] as int);
    }
    final rl = m['realm'];
    if (rl is List && rl.length == 4) {
      (rl[0] as Map).forEach((k, v) {
        if (v is int) h.realmStars['$k'] = v.clamp(0, 3);
      });
      h.realmDay = rl[1] as String;
      h.realmRuns = math.max(0, rl[2] as int);
      h.realmAds = (rl[3] as int).clamp(0, realmAdRuns);
    }
    final tbd = m['tbd'];
    if (tbd is List && tbd.length == 7) {
      h.tbdMaps = (tbd[0] as int).clamp(0, tbdMaxHeld);
      final id = tbd[1] as String;
      if (mapById.containsKey(id)) h.tbdSpot = TbdSpot(id, (tbd[2] as num).toDouble(), (tbd[3] as num).toDouble());
      h.tbdDay = tbd[4] as String;
      h.tbdDropped = math.max(0, tbd[5] as int);
      h.tbdDug = math.max(0, tbd[6] as int);
    }
    for (final v in m['lore'] as List? ?? const []) {
      final k = '$v';
      final parts = k.split(':');
      final c = loreByRealm[parts.first];
      final i = parts.length == 2 ? int.tryParse(parts[1]) : null;
      if (c != null && i != null && i >= 0 && i < lorePagesPer) h.lorePages.add(k);
    }
    h.autoCfg = AutoConfig.fromJson(m['auto']);
    h.manor = Manor.fromJson(m['manor']);
    final seen = m['seen'];
    if (seen is List) {
      h.seenFeatures.addAll(seen.whereType<String>());
    } else {
      // Saved before 1.5.0: whatever is open was already found.
      h.seenFeatures.addAll([for (final f in townFeatures) if (h.featureIsOpen(f.id)) f.id]);
    }
    final dh = m['dh'];
    if (dh is List && dh.length >= 8) {
      try {
        h.dhWeek = dh[0] as int;
        final foes = [for (final raw in dh[1] as List) ?rivalFromJson(raw)];
        if (foes.length == 7) h.dhFoes.addAll(foes);
        h.dhPower = dh[2] as int;
        h.dhWins = (dh[3] as int).clamp(0, 3);
        h.dhOut = dh[4] as bool;
        h.dhRetried = dh[5] as bool;
        h.dhUnpaid = dh[6] as bool;
        h.dhChamps = math.max(0, dh[7] as int);
      } catch (_) {}
    }
    for (final raw in m['runs'] as List? ?? const []) {
      final r = RunLog.fromJson(raw);
      if (r != null && h.runLog.length < runLogSize) h.runLog.add(r);
    }
    h.records = HeroRecords.fromJson(m['rec']);
    final tb = m['tb'];
    if (tb is List && tb.length == 2) {
      h.divine = (tb[0] as int).clamp(0, divineTop);
      h.divineIron = math.max(0, tb[1] as int);
    }
    final pay = m['pay'];
    if (pay is List && pay.length >= 10) {
      h.cardUntil = pay[0] as String;
      h.cardClaimDay = pay[1] as String;
      h.starterBought = pay[2] as bool;
      h.adDay = pay[3] as String;
      h.adChestN = (pay[4] as int).clamp(0, adChestMax);
      h.manorAdN = (pay[5] as int).clamp(0, manorAdMax);
      h.bodyAdN = (pay[6] as int).clamp(0, bodyAdMax);
      h.bodyBoost = pay[7] as bool;
      h.trialSkin = pay[8] as String;
      h.trialUntil = pay[9] as int;
    }
    final lt = m['lt'];
    if (lt is List) {
      for (var i = 0; i < lt.length && i < h.bodyLv.length; i++) {
        h.bodyLv[i] = (lt[i] as int).clamp(0, bodyMax);
      }
    }
    final eg = m['eg'];
    if (eg is List && eg.length >= 13) {
      h.tmBest = math.max(0, eg[0] as int);
      h.tmDay = eg[1] as String;
      h.tmTries = math.max(0, eg[2] as int);
      h.tmAds = math.max(0, eg[3] as int);
      h.mvWeek = eg[4] as int;
      h.mvBest = math.max(0, eg[5] as int);
      h.htWeek = eg[6] as int;
      h.htKilled = eg[7] as int;
      h.htScore = math.max(0, eg[8] as int);
      h.htDay = eg[9] as String;
      h.htTries = math.max(0, eg[10] as int);
      h.starStones = math.max(0, eg[11] as int);
      h.beastSouls = math.max(0, eg[12] as int);
      if (eg.length >= 15) {
        h.gsWeek = eg[13] as int;
        h.gsMade = math.max(0, eg[14] as int);
      }
      if (eg.length >= 16) h.mvLast = math.max(0, eg[15] as int);
      if (eg.length >= 17) h.stPackWeek = eg[16] as int;
    }
    final hk = m['hk'];
    if (hk is List && hk.length == 2) {
      h.hkWeek = hk[0] as int;
      (hk[1] as Map).forEach((k, v) => h.hkBought['$k'] = v as int);
    }
    final lb = m['lb'];
    if (lb is List && lb.length >= 5 && lb.take(5).every((v) => v is int)) {
      h.passSeason = lb[0] as int;
      h.passXp = math.max(0, lb[1] as int);
      h.passFree = lb[2] as int;
      h.passPaidTaken = lb[3] as int;
      h.passPaidSeason = lb[4] as int;
      if (lb.length >= 9 && lb[5] is int && lb[6] is int && lb[7] is Map && lb[8] is int) {
        h.passQWeek = lb[5] as int;
        h.passQDone = lb[6] as int;
        (lb[7] as Map).forEach((k, v) {
          if (v is int) h.passQCounts['$k'] = v;
        });
        h.passExtraTaken = math.max(0, lb[8] as int);
      }
    }
    final fsg = m['fsg'];
    if (fsg is List && fsg.length >= 2 && fsg[0] is String && fsg[1] is int) {
      h.festSignDay = fsg[0] as String;
      h.festSignN = (fsg[1] as int).clamp(0, 60);
      if (fsg.length >= 4 && fsg[2] is int && fsg[3] is String) {
        h.festBossAll = (fsg[2] as int).clamp(0, 30000); // festBossCap
        h.festRankPaid = fsg[3] as String;
      }
    }
    final fest = m['fest'];
    if (fest is List && fest.length == 9 && fest[0] is String && fest[1] is String && fest[8] is Map) {
      try {
        h.festId = fest[0] as String;
        h.festDay = fest[1] as String;
        h.festCoins = math.max(0, fest[2] as int);
        h.festEarned = math.max(0, fest[3] as int);
        h.festKills = math.max(0, fest[4] as int);
        h.festBoss = math.max(0, fest[5] as int);
        h.festTasks = fest[6] as int;
        h.festPack = fest[7] == true;
        (fest[8] as Map).forEach((k, v) {
          if (v is int) h.festBought['$k'] = v;
        });
      } catch (_) {
        // A damaged festival entry only loses the festival.
      }
    }
    final lp = m['lp'];
    if (lp is List && lp.length >= 2 && lp[0] is int && lp[1] is int) {
      h.branch = (lp[0] as int).clamp(-1, 1);
      h.branchLv = (lp[1] as int).clamp(1, maxBranchLevel);
    }
    final lpd = m['lpd'];
    if (lpd is List && lpd.length == 2) {
      h.soulPills = math.max(0, lpd[0] as int);
      h.soulExp = math.max(0, lpd[1] as int);
    }
    final dao = m['dao'];
    if (dao is List && dao.length >= 2) {
      h.daoLv = math.max(0, (dao[0] as num).toInt());
      h.daoExp = math.max(0, (dao[1] as num).toInt());
      h.daoNotified = dao.length > 2 && dao[2] == true;
    }
    final gb = m['gb'];
    if (gb is List && gb.length >= 9) {
      h.gbDay = gb[0] as String;
      h.gbRuns0 = math.max(0, (gb[1] as num).toInt());
      h.gbRuns1 = math.max(0, (gb[2] as num).toInt());
      h.gbTotal = math.max(0, (gb[3] as num).toInt());
      h.gbBest = math.max(0, (gb[4] as num).toInt());
      h.gbPaid = (gb[5] as num).toInt();
      h.gbLastDay = gb[6] as String;
      h.gbLastTotal = math.max(0, (gb[7] as num).toInt());
      h.gbRankDue = gb[8] == true;
    }
    final gd = m['gd'];
    if (gd is List && gd.length >= 16) {
      try {
        h.guildId = gd[0] as String;
        h.guildName = gd[1] as String;
        h.guildRole = (gd[2] as num).toInt().clamp(0, 2);
        h.guildLv = (gd[3] as num).toInt().clamp(0, 99);
        h.guildContrib = math.max(0, (gd[4] as num).toInt());
        h.guildCoins = math.max(0, (gd[5] as num).toInt());
        h.guildApplied.addAll([for (final v in gd[6] as List) '$v']);
        h.gDay = gd[7] as String;
        h.gSigned = gd[8] == true;
        h.gDonated = (gd[9] as num).toInt();
        h.gBossRuns = (gd[10] as num).toInt();
        h.gBossWeek = (gd[11] as num).toInt();
        h.gBossDmg = math.max(0, (gd[12] as num).toInt());
        h.gBossClaimed = (gd[13] as num).toInt();
        h.gShopWeek = (gd[14] as num).toInt();
        (gd[15] as Map).forEach((k, v) => h.gShopBought['$k'] = (v as num).toInt());
      } catch (_) {}
    }
    final fr = m['fr'];
    if (fr is List && fr.length >= 4) {
      try {
        h.friends.addAll([for (final o in fr[0] as List) ?Friend.fromJson(o)]);
        h.friendDay = fr[1] as String;
        h.friendSent.addAll([for (final v in fr[2] as List) '$v']);
        h.friendTaken = (fr[3] as num).toInt();
      } catch (_) {}
    }
    final hn = m['hn'];
    if (hn is List && hn.length >= 3) {
      try {
        h.helpDay = hn[0] as String;
        h.helpUsed.addAll([for (final v in hn[1] as List) '$v']);
        h.hnTotal = math.max(0, (hn[2] as num).toInt());
      } catch (_) {}
    }
    h.legacyTaken = m['lg'] == 1;
    final cb = m['cb'];
    if (cb is List && cb.length >= 2 && cb[0] is String && cb[1] is String) {
      h.comebackDay = cb[0] as String;
      h.comebackUntil = cb[1] as String;
    }
    h.warFromJson(m['gw']);
    h.codexFromJson(m['cx']);
    h.wordFromJson(m['chu']);
    h.mentorFromJson(m['sd']);
    h.kyFromJson(m['ky']);
    h.bondFromJson(m['kd']);
    h.codexScanOwned();
    final fp = m['fp'];
    if (fp is List && fp.length >= 2) {
      h.paidFlag = fp[0] == 1;
      h.firstPayTaken = fp[1] == 1;
    }
    final tk = m['tk'];
    if (tk is List && tk.isNotEmpty && tk[0] is num) h.tienJade = math.max(0, (tk[0] as num).toInt());
    h.tienBackfilled = tk is List && tk.length > 1 && tk[1] == 1;
    final tt = m['tt'];
    if (tt is List && tt.length >= 3) {
      try {
        h.sparDay = tt[0] as String;
        h.sparCount = math.max(0, (tt[1] as num).toInt());
        h.sparWins = math.max(0, (tt[2] as num).toInt());
      } catch (_) {}
    }
    h.mailClaimed.addAll([for (final v in m['mail'] as List? ?? const []) '$v']);
    h.mailJade.addAll([for (final v in m['mj'] as List? ?? const []) '$v']);
    (m['fba'] as Map? ?? const {}).forEach((k, v) {
      if (v is int) h.fieldBossAt['$k'] = v;
    });
    final bc = m['bc'];
    if (bc is List && bc.length >= 3) {
      try {
        h.bcLeft = (bc[0] as num).toDouble().clamp(0, 3600.0 * 24);
        h.bcDay = bc[1] as String;
        h.bcBuys = math.max(0, (bc[2] as num).toInt());
      } catch (_) {}
    }
    final fat = m['fat'];
    if (fat is List && fat.length == 2) {
      h.fatigueDay = fat[0] as String;
      h.fatigueSec = math.max(0, (fat[1] as num).toDouble());
    }
    final ren = m['ren'];
    if (ren is List && ren.length == 2) {
      try {
        h.renamedAt = ren[0] as int;
        h.oldNames = [for (final v in ren[1] as List) '$v'];
      } catch (_) {}
    }
    if (m['bl'] is String) h.bornLang = m['bl'] as String;
    final fun = m['fun'];
    if (fun is List && fun.length == 3) {
      h.bornDay = fun[0] as String;
      h.deaths = math.max(0, fun[1] as int);
      final sent = [for (final v in fun[2] as List) '$v'];
      h.funnel
        ..clear()
        ..addAll(sent);
      if (!sent.contains(funnelVersion)) h.funnel.addAll(funnelDue(h, ''));
    } else {
      // A hero from before the funnel: count what it already did as sent,
      // so it does not flood the steps of new players.
      h.funnel.addAll(funnelDue(h, ''));
    }
    h.funnel.add(funnelVersion);
    final newbie = m['newbie'];
    if (newbie is List && newbie.length == 2) {
      h.newbieClaimed = (newbie[0] as int).clamp(0, newbieDays);
      h.newbieDay = newbie[1] as String;
    }
    final month = m['month'];
    if (month is List && month.length == 2) {
      h.monthKey = month[0] as String;
      h.monthDays = (month[1] as int).clamp(0, 31);
    }
    final week = m['week'];
    if (week is List && week.length == 2) {
      h.weekClaimed.addAll([for (final v in week[0] as List) '$v']);
      h.weekChest = week[1] as bool;
    }
    final rk = m['arenaRk'];
    if (rk is List && rk.length == 3) {
      h.arenaLastScore = math.max(0, rk[0] as int);
      h.arenaRankDue = rk[1] as bool;
      h.seasonTitles.addAll([for (final v in rk[2] as List) '$v']);
    }
    final hunt = m['hunt'];
    if (hunt is List && hunt.length == 4) {
      h.huntWeek = math.max(0, hunt[0] as int);
      h.huntKills = (hunt[1] as int).clamp(0, huntWeekMax);
      h.huntLastScore = math.max(0, hunt[2] as int);
      h.huntRankDue = hunt[3] as bool;
    }
    h.unlockCostumes(quiet: true);
    final lh = m['lh'];
    if (lh is List && lh.length == 2) {
      h.rbQuest = math.max(0, lh[0] as int);
      h.rbDone = (lh[1] as int).clamp(0, luanHoi.length);
    } else if (h.inLuanHoi) {
      // Reborn before Luân Hồi existed: start at the first quest near the
      // hero's level rather than back at level 10.
      final qs = luanHoi[h.chapter].quests;
      final i = qs.indexWhere((q) => q.minLv >= h.level - 3);
      h.rbQuest = i < 0 ? qs.length - 1 : i;
      h.mainProgress = 0;
    }
    final bounty = m['bounty'];
    if (bounty is List && bounty.length == 4) {
      h.bountyDay = bounty[0] as String;
      h.bountyLeft = bounty[1] as int;
      h.bountyAds = bounty[2] as int;
      for (final v in bounty[3] as List) {
        final b = Bounty.fromJson((v as Map).cast<String, dynamic>());
        if (b != null && h.bounties.length < bountySlots) h.bounties.add(b);
      }
    }
    final mount = m['mount'];
    if (mount is List && mount.length == 3) {
      (mount[2] as Map).forEach((k, v) {
        if (mountById.containsKey(k) && v is int) h.mountLevels['$k'] = v.clamp(1, maxMountLevel);
      });
      h.riding = mount[1] as bool;
      h.activeMount = h.mountLevels.containsKey(mount[0]) ? mount[0] as String : '';
    }
    final mst = m['mst'];
    if (mst is List && mst.length == 2) {
      if (mst[0] is int) h.mountSouls = math.max(0, mst[0] as int);
      (mst[1] as Map? ?? const {}).forEach((k, v) {
        if (mountById.containsKey(k) && v is int && v > 0) h.mountStars['$k'] = v.clamp(0, maxMountStar);
      });
    }
    h.unlockMounts(quiet: true);
    final ms = m['mskin'];
    if (ms is List && ms.length == 2) {
      for (final v in ms[0] as List) {
        if (skinById.containsKey(v)) h.ownedSkins.add('$v');
      }
      (ms[1] as Map).forEach((k, v) {
        if (h.ownedSkins.contains(v) && skinById[v]?.mount == k) h.mountSkin['$k'] = '$v';
      });
    }
    final alch = m['alch'];
    if (alch is List && alch.length == 4) {
      final hb = alch[0] as List;
      for (var i = 0; i < hb.length && i < h.herbs.length; i++) {
        h.herbs[i] = math.max(0, hb[i] as int);
      }
      (alch[1] as Map).forEach((k, v) {
        if (pillById.containsKey(k) && v is int && v > 0) h.pills['$k'] = v;
      });
      (alch[2] as Map).forEach((k, v) {
        if (pillById.containsKey(k) && v is num && v > 0) {
          h.buffs['$k'] = math.min(v.toDouble(), maxBuffMinutes * 60.0);
        }
      });
      h.potentialPills = (alch[3] as int).clamp(0, maxPotentialPills);
    }
    final ar = m['arena'];
    if (ar is List && ar.length == 8) {
      h.arenaPoints = math.max(0, ar[0] as int);
      h.arenaCoins = math.max(0, ar[1] as int);
      h.arenaDay = ar[2] as String;
      h.arenaFights = ar[3] as int;
      h.arenaAds = ar[4] as int;
      h.arenaSalaryDay = ar[5] as String;
      h.arenaWins = ar[6] as int;
      h.arenaRefresh = ar[7] as int;
    }
    final act = m['act'];
    if (act is List && act.length == 6) {
      h.actDay = act[0] as String;
      (act[1] as Map).forEach((k, v) {
        final i = int.tryParse('$k');
        if (i != null && i >= 0 && i < ActSource.values.length && v is int) h.actCounts[ActSource.values[i]] = v;
      });
      h.actClaimed = act[2] as int;
      h.actWeek = act[3] as String;
      h.actWeekPoints = act[4] as int;
      h.actWeekClaimed = act[5] as int;
    }
    // An edited save (a billion potential points seen at level 31) gets every
    // point back and only what the hero could really have earned.
    if (h.potentialTotal > h.maxPotential || h.freePoints < 0 || h.spent.any((p) => p < 0)) {
      h.spent.fillRange(0, 4, 0);
      h.freePoints = h.maxPotential;
    }
    if (hbs is! int) h.herbSold = h.guessHerbSold();
    h.backfillDaoJade();
    h.clampEdited();
    h.recompute();
    return h;
  }

  /// Endgame currencies past what the game could have paid by now (an
  /// edited save, 1.13.3) are cut down to the ceiling; gear already raised
  /// with them stays.
  void clampEdited([String? day]) {
    final wk = huntWeekOf(day ?? vnDayKey());
    starStones = math.min(starStones, stoneCeiling(wk, tmBest));
    beastSouls = math.min(beastSouls, soulCeiling(wk) + soulsBoughtFor(soulsBought, wk));
    tienJade = math.min(tienJade, jadeCeiling(wk, daoLv));
  }

  /// Potential points spent and unspent; sent with leaderboard rows so the
  /// Firestore rules can refuse a hero edited while the game runs.
  int get potentialTotal => freePoints + spent.fold<int>(0, (a, b) => a + b);

  /// Every potential point a hero can have: [pointsPerLevel] a level,
  /// [rebirthPoints] a rebirth, every Tẩy Tủy Đan, and some slack. The
  /// leaderboard rules repeat this sum.
  int get maxPotential =>
      (level - 1) * pointsPerLevel +
      (rebirths >= lucChuyen ? level * lucChuyenPoints : 0) +
      rebirths * rebirthPoints +
      maxPotentialPills * potentialPerPill +
      100;
}

/// How many sold or broken-down pieces Mua lại remembers.
const int goneKeep = 12;

/// A piece picked up and sold (gold) or broken down (essence) at once.
class GoneItem {
  GoneItem(this.item, this.gold, this.essence);
  final Item item;
  final int gold;
  final int essence;
}
