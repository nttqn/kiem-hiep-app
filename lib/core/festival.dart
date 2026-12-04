import 'dart:math' as math;

import 'alchemy.dart';
import 'content.dart';
import 'costumes.dart';
import 'gems.dart';
import 'hanh.dart';
import 'hero.dart';
import 'live_event.dart';
import 'mount_skins.dart';
import 'ngo_dao.dart';
import 'world_boss.dart' show vnDayKey;
import 'i18n.dart';

/// Lễ hội theo mùa (1.11.0): a festival runs for a few weeks with its own
/// land (monsters at the hero's level), a currency dropped there, three
/// daily tasks and an exchange shop that stays open [FestDef.shopDays] after
/// the land closes. The dates are in the app; a console event with
/// `fest: <id>` (live_event.dart) can open one on other days too.
/// Đông Chí first; Tết reuses all of it with its own [FestDef].
class FestDef {
  const FestDef({
    required this.id,
    required this.name,
    required this.desc,
    required this.from,
    required this.until,
    this.shopDays = 5,
    required this.coin,
    required this.landName,
    required this.landDesc,
    required this.theme,
    required this.mobs,
    required this.boss,
    required this.costume,
    required this.skin,
    required this.title,
    required this.shop,
  });

  final String id, name, desc;

  /// Vietnam days, both inclusive.
  final String from, until;
  final int shopDays;

  /// The currency's name ('Hoa Tuyết').
  final String coin;
  final String landName, landDesc;
  final MapTheme theme;
  final List<String> mobs;
  final String boss;

  /// Rewards kept for good: an outfit, a mount look, a title.
  final String costume, skin, title;
  final List<FestItem> shop;
}

/// [jade] Tiên Ngọc and [petSouls] Linh Nguyên (1.32.0): endgame wares, so a
/// reborn hero still has something to save Hoa Tuyết for.
enum FestReward { costume, skin, title, gold, gems, stones, shards, iron, soulPills, pill, souls, jade, petSouls }

class FestItem {
  const FestItem(this.id, this.reward, this.price, this.limit, {this.n = 1, this.pill = '', this.ref = ''});
  final String id;
  final FestReward reward;
  final int price;

  /// Times it can be bought this festival.
  final int limit;
  final int n;
  final String pill;

  /// A costume or mount look other than the festival's own (1.32.0).
  final String ref;

  String costumeOf(FestDef f) => ref.isEmpty ? f.costume : ref;
  String skinOf(FestDef f) => ref.isEmpty ? f.skin : ref;
}

/// Coins a kill drops (elites and bosses more), and the day's cap from kills.
const double festCoinChance = 0.4;
const int festEliteCoins = 6;
const int festBossCoins = 25;
const int festDayCap = 260;

/// A plain kill's coins: [festCoinChance] each, times the land's strength
/// for [rebirths] (1.17.0: tougher monsters die slower, so a reborn hero
/// took six times as long to reach the day's cap).
int festKillCoins(int rebirths, math.Random rng) {
  final want = festCoinChance * festMulByRebirth[rebirths.clamp(0, festMulByRebirth.length - 1)];
  final whole = want.floor();
  return whole + (rng.nextDouble() < want - whole ? 1 : 0);
}

/// Daily tasks: kills on the festival land (two steps) and its boss.
const int festKillsA = 60, festKillsB = 180;
const int festTaskCoins = 40, festBossTaskCoins = 60;

/// Điểm danh lễ hội (1.32.0): coins each day signed while the land is open,
/// and something more on the 7th, 14th and 21st day signed.
const int festSignCoins = 30;
const int festSign7Coins = 100;
const int festSign14Stones = 10;
const int festSign21Souls = 1;
const festSignMilestones = [7, 14, 21];

/// Bảng hạ boss lễ hội (1.32.0): festival bosses beaten over the whole
/// festival, one board a festival. The boss comes back every
/// fieldBossRespawnSec (150 s), so no hero beats more than ~576 a day;
/// firestore.rules (festboss) holds rows to [festBossPerDay] a day since
/// the land opened.
const int festBossPerDay = 600;
const int festBossCap = 30000;

class FestRank {
  const FestRank(this.upTo, this.souls, this.title);
  final int upTo, souls;
  final String title;
}

const festRanks = [
  FestRank(1, 3, 'Đông Chí Bá Chủ'),
  FestRank(10, 2, 'Đông Chí Thập Kiệt'),
  FestRank(50, 1, ''),
];

/// The board of [f] (its id and first day, so a festival held again next
/// year starts a board of its own); firestore.rules names it too.
String festBoardId(FestDef f) => '${f.id}${f.from}';

FestRank? festRankOf(int place) {
  if (place < 1) return null;
  for (final r in festRanks) {
    if (place <= r.upTo) return r;
  }
  return null;
}

/// Gói lễ hội (store product, once a festival a hero).
const String skuFest = 'kh_goi_le_hoi';
const int festPackCoins = 800;
const int festPackStones = 30;

const festivals = <FestDef>[
  FestDef(
    id: 'dongchi',
    name: 'Lễ hội Đông Chí',
    desc: 'Đêm dài nhất năm, giang hồ treo đèn đón đông. Băng yêu từ Tuyết Lĩnh tràn xuống, '
        'hạ chúng nhặt Hoa Tuyết đổi ngoại trang, thú cưỡi và bảo vật.',
    from: '20261215',
    until: '20270104',
    coin: 'Hoa Tuyết',
    landName: 'Tuyết Lĩnh Đăng Hội',
    landDesc: 'Đèn lồng đỏ trên núi tuyết, băng yêu kéo về phá hội. Quái mạnh theo cấp của bạn.',
    theme: MapTheme.snow,
    mobs: ['fdSnowman', 'fdBoar', 'fdLantern'],
    boss: 'fdDragon',
    costume: 'fest_hanmai',
    skin: 'nau_tuyet',
    title: 'Đông Chí Hiệp Khách',
    shop: [
      FestItem('costume', FestReward.costume, 1500, 1),
      FestItem('skin', FestReward.skin, 900, 1),
      FestItem('costume2', FestReward.costume, 2400, 1, ref: 'fest_hannguyet'),
      FestItem('skin2', FestReward.skin, 1600, 1, ref: 'thanloc_tuyet'),
      FestItem('title', FestReward.title, 500, 1),
      FestItem('stones', FestReward.stones, 90, 15, n: 5),
      FestItem('shards', FestReward.shards, 110, 12, n: 3),
      FestItem('iron', FestReward.iron, 70, 15, n: 5),
      FestItem('gems', FestReward.gems, 50, 20, n: 1),
      FestItem('souls', FestReward.souls, 160, 5, n: 1),
      FestItem('lpd', FestReward.soulPills, 180, 5, n: 1),
      FestItem('jade', FestReward.jade, 120, 10, n: 1),
      FestItem('linhnguyen', FestReward.petSouls, 120, 6, n: 10),
      FestItem('songboi', FestReward.pill, 45, 10, pill: 'songboi'),
      FestItem('gold', FestReward.gold, 30, 30, n: 1),
    ],
  ),
];

final Map<String, FestDef> festById = {for (final f in festivals) f.id: f};

/// The festival whose land is open on [day] (in-app dates or a console
/// event), or null.
FestDef? festOn(String day) {
  for (final f in festivals) {
    if (f.from.compareTo(day) <= 0 && f.until.compareTo(day) >= 0) return f;
  }
  for (final e in eventsOn(day)) {
    final f = festById[e.fest];
    if (f != null) return f;
  }
  return null;
}

/// The festival whose shop is open on [day] (its days plus [FestDef.shopDays]).
FestDef? festShopOn(String day) {
  final open = festOn(day);
  if (open != null) return open;
  for (final f in festivals) {
    if (f.from.compareTo(day) <= 0 && dayAfter(f.until, f.shopDays).compareTo(day) >= 0) return f;
  }
  return null;
}

String dayAfter(String day, int n) {
  final d = DateTime.utc(int.parse(day.substring(0, 4)), int.parse(day.substring(4, 6)), int.parse(day.substring(6, 8)))
      .add(Duration(days: n));
  return '${d.year.toString().padLeft(4, '0')}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';
}

/// "15/12" for a day key.
String dayLabel(String day) => '${int.parse(day.substring(6, 8))}/${int.parse(day.substring(4, 6))}';

const String festMapPrefix = 'fest_';
bool isFestMap(MapDef m) => m.id.startsWith(festMapPrefix);

/// Monster strength by rebirths, so a reborn hero meets a fair fight there
/// (Cửu U is 8 at five, Huyết Hải 16 at six): a little easier than those,
/// a festival is for everyone.
const festMulByRebirth = [1.0, 1.4, 2.0, 2.8, 3.8, 5.0, 8.0];

/// The festival land for [h]: monsters at the hero's level.
MapDef festMap(FestDef f, HeroData h) {
  final lv = h.level.clamp(5, maxLevel);
  return MapDef(
    id: '$festMapPrefix${f.id}',
    name: f.landName,
    desc: f.landDesc,
    minLv: lv,
    maxLv: lv,
    theme: f.theme,
    mobs: f.mobs,
    boss: f.boss,
    mul: festMulByRebirth[h.rebirths.clamp(0, festMulByRebirth.length - 1)],
  );
}

/// Hero level to take part.
const int festOpenLevel = 10;


/// Short labels of a shop item for [h].
String festItemLabel(FestDef f, FestItem it, HeroData h) => switch (it.reward) {
      FestReward.costume => tr('Ngoại trang {p0}', {'p0': tr(costumeById[it.costumeOf(f)]?.name ?? '')}),
      FestReward.skin => tr('Ngoại hình thú cưỡi {p0}', {'p0': tr(skinById[it.skinOf(f)]?.name ?? '')}),
      FestReward.title => tr('Danh hiệu « {fTitle} »', {'fTitle': tr(f.title)}),
      FestReward.gold => tr('{p0} lượng', {'p0': _dots(festGold(h))}),
      FestReward.gems => tr('{n} Ngọc {p0}', {'n': it.n, 'p0': tr(gemTierNames[festGemTier(h) - 1])}),
      FestReward.stones => tr('{n} Tinh Thạch', {'n': it.n}),
      FestReward.shards => tr('{n} Mảnh Hoàng Kim', {'n': it.n}),
      FestReward.iron => tr('{n} Thần Thiết', {'n': it.n}),
      FestReward.souls => tr('{n} Hung Thú Tinh Phách', {'n': it.n}),
      FestReward.soulPills => tr('{n} Linh Phách Đơn', {'n': it.n}),
      FestReward.pill => pillById[it.pill]?.name ?? it.pill,
      FestReward.jade => tr('{n} Tiên Ngọc', {'n': it.n}),
      FestReward.petSouls => tr('{n} Linh Nguyên', {'n': it.n}),
    };

int festGold(HeroData h) => 2000 * (h.level + 10) * (1 + h.rebirths);
int festGemTier(HeroData h) => math.min(maxRewardGemTier, 1 + (h.level + 20 * h.rebirths) ~/ 20);

String _dots(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => thouSep);

extension FestExtras on HeroData {
  bool get festOpenFor => level >= festOpenLevel || rebirths > 0;

  /// Moves to festival [f]: a new festival starts the coins and limits over.
  void festRoll(FestDef f, String day) {
    if (festId != f.id) {
      festId = f.id;
      festCoins = 0;
      festBought.clear();
      festPack = false;
      festSignDay = '';
      festSignN = 0;
      festBossAll = 0;
    }
    if (festDay != day) {
      festDay = day;
      festEarned = 0;
      festKills = 0;
      festBoss = 0;
      festTasks = 0;
    }
  }

  /// A kill on the festival land: coins (up to the day's cap) and task
  /// progress. What came in, or 0.
  int festKill(MobDef m, {bool elite = false, required math.Random rng}) {
    final day = vnDayKey();
    final f = festOn(day);
    if (f == null) return 0;
    festRoll(f, day);
    festKills++;
    if (m.boss) {
      festBoss++;
      festBossAll = math.min(festBossCap, festBossAll + 1);
    }
    var n = m.boss ? festBossCoins : (elite ? festEliteCoins : festKillCoins(rebirths, rng));
    n = math.min(n, math.max(0, festDayCap - festEarned));
    festEarned += n;
    festCoins += n;
    return n;
  }

  /// The day's tasks: (label, done, ready to claim, coins).
  List<(String, int, int, int)> festTaskList() => [
        (tr('Hạ {festKillsA} quái lễ hội', {'festKillsA': festKillsA}), math.min(festKills, festKillsA), festKillsA, festTaskCoins),
        (tr('Hạ {festKillsB} quái lễ hội', {'festKillsB': festKillsB}), math.min(festKills, festKillsB), festKillsB, festTaskCoins),
        (tr('Hạ boss lễ hội 1 lần'), math.min(festBoss, 1), 1, festBossTaskCoins),
      ];

  bool festTaskTaken(int i) => festTasks & (1 << i) != 0;

  int get festTasksReady {
    final day = vnDayKey();
    final f = festOn(day);
    if (f == null) return 0;
    festRoll(f, day);
    var n = 0;
    final t = festTaskList();
    for (var i = 0; i < t.length; i++) {
      if (!festTaskTaken(i) && t[i].$2 >= t[i].$3) n++;
    }
    if (festCanSign) n++;
    return n;
  }

  /// Today's Điểm danh lễ hội is waiting (the land open, the hero old enough).
  bool get festCanSign {
    final day = vnDayKey();
    final f = festOn(day);
    if (f == null || !festOpenFor) return false;
    festRoll(f, day);
    return festSignDay != day;
  }

  /// Signs today: [festSignCoins] and the milestone of the day, if any.
  /// The lines to show, or empty.
  List<String> festSign() {
    if (!festCanSign) return const [];
    final f = festOn(vnDayKey())!;
    festSignDay = vnDayKey();
    festSignN++;
    festCoins += festSignCoins;
    final out = ['+$festSignCoins ${tr(f.coin)}'];
    switch (festSignN) {
      case 7:
        festCoins += festSign7Coins;
        out.add('+$festSign7Coins ${tr(f.coin)}');
      case 14:
        starStones += festSign14Stones;
        out.add(tr('+{festSign14Stones} Tinh Thạch', {'festSign14Stones': festSign14Stones}));
      case 21:
        beastSouls += festSign21Souls;
        out.add(tr('+{n} Hung Thú Tinh Phách', {'n': festSign21Souls}));
    }
    return out;
  }

  /// Takes task [i]'s coins (not counted against the kill cap).
  int festClaimTask(int i) {
    final day = vnDayKey();
    final f = festOn(day);
    if (f == null) return 0;
    festRoll(f, day);
    final t = festTaskList();
    if (i < 0 || i >= t.length || festTaskTaken(i) || t[i].$2 < t[i].$3) return 0;
    festTasks |= 1 << i;
    festCoins += t[i].$4;
    return t[i].$4;
  }

  /// The wares [f] offers this hero: Tiên Ngọc only once Ngộ Đạo is open
  /// (nothing else spends it).
  List<FestItem> festShop(FestDef f) => [
        for (final it in f.shop)
          if (it.reward != FestReward.jade || daoOpen) it,
      ];

  int festBoughtOf(FestItem it) => festBought[it.id] ?? 0;

  bool festOwned(FestDef f, FestItem it) => switch (it.reward) {
        FestReward.costume => ownedCostumes.contains(it.costumeOf(f)),
        FestReward.skin => ownedSkins.contains(it.skinOf(f)),
        FestReward.title => seasonTitles.contains(f.title),
        _ => false,
      };

  bool festCanBuy(FestDef f, FestItem it) =>
      festId == f.id && (it.reward != FestReward.jade || daoOpen) && festCoins >= it.price && festBoughtOf(it) < it.limit && !festOwned(f, it);

  /// Buys [it]; the line to show, or null.
  String? festBuy(FestDef f, FestItem it, math.Random rng) {
    final day = vnDayKey();
    if (festShopOn(day)?.id != f.id) return null;
    if (festId != f.id) festRoll(f, day);
    if (!festCanBuy(f, it)) return null;
    festCoins -= it.price;
    festBought[it.id] = festBoughtOf(it) + 1;
    final label = festItemLabel(f, it, this);
    switch (it.reward) {
      case FestReward.costume:
        ownedCostumes.add(it.costumeOf(f));
      case FestReward.skin:
        ownedSkins.add(it.skinOf(f));
        final s = skinById[it.skinOf(f)];
        if (s != null && ownsMount(s.mount)) mountSkin[s.mount] = s.id;
      case FestReward.title:
        seasonTitles.add(f.title);
      case FestReward.gold:
        gold += festGold(this);
      case FestReward.gems:
        for (var i = 0; i < it.n; i++) {
          addGem(Gem(Hanh.values[rng.nextInt(5)], festGemTier(this)));
        }
      case FestReward.stones:
        starStones += it.n;
      case FestReward.shards:
        goldShards += it.n;
      case FestReward.iron:
        divineIron += it.n;
      case FestReward.souls:
        beastSouls += it.n;
      case FestReward.soulPills:
        soulPills += it.n;
      case FestReward.pill:
        this.pills[it.pill] = (this.pills[it.pill] ?? 0) + 1;
      case FestReward.jade:
        tienJade += it.n;
      case FestReward.petSouls:
        petSouls += it.n;
    }
    recompute();
    return label;
  }

  /// The board place of the festival [f] waits to be paid: its land has
  /// closed, its shop is still open, and this hero beat its boss.
  bool festRankDue(FestDef f, String day) =>
      festId == f.id && festOn(day) == null && festShopOn(day)?.id == f.id && festBossAll > 0 && festRankPaid != festBoardId(f);

  /// Pays [place] on [f]'s board once (0: not on it). The lines to show.
  List<String> payFestRank(FestDef f, int place) {
    if (festRankPaid == festBoardId(f)) return const [];
    festRankPaid = festBoardId(f);
    final r = festRankOf(place);
    if (r == null) return const [];
    beastSouls += r.souls;
    final lines = [
      tr('Hạng {place} Bảng hạ boss {p0}:', {'place': place, 'p0': tr(f.name)}),
      tr('+{n} Hung Thú Tinh Phách', {'n': r.souls}),
    ];
    if (r.title.isNotEmpty && seasonTitles.add(r.title)) lines.add(tr('Danh hiệu « {rTitle} »', {'rTitle': tr(r.title)}));
    return lines;
  }

  /// Gói lễ hội bought (always delivers, even after the land closed).
  List<String> grantFestPack() {
    final day = vnDayKey();
    final f = festShopOn(day) ?? festById[festId] ?? festivals.first;
    festRoll(f, day);
    festCoins += festPackCoins;
    starStones += festPackStones;
    festPack = true;
    return ['+$festPackCoins ${f.coin}', tr('+{festPackStones} Tinh Thạch', {'festPackStones': festPackStones})];
  }
}
