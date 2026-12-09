import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/arena.dart';
import '../core/hanh.dart';
import '../core/hero.dart';
import '../core/hero_look.dart';
import '../core/hoard_check.dart';
import '../core/gold_boss.dart';
import '../core/hung_thu.dart';
import '../core/ledger.dart';
import '../core/luan_kiem.dart';
import '../core/ma_vuc.dart';
import '../core/star_up.dart' show starSoulCost;
import '../core/tam_ma.dart';
import '../core/fishing.dart';
import '../core/weekly_hunt.dart';
import '../core/world_boss.dart';
import 'cloud.dart';
import 'save.dart' show slotCount;
import '../core/i18n.dart';

export '../core/hero_look.dart' show heroTag, lookRow, statRow;

/// One row of the public leaderboard: a hero of a signed-in player.
class LbEntry {
  const LbEntry({
    required this.id,
    required this.name,
    required this.hanh,
    required this.level,
    required this.rebirths,
    required this.power,
    required this.tower,
    this.title = '',
    this.arenaS = 0,
    this.wk = 0,
    this.dhC = 0,
    this.tm = 0,
    this.mv = 0,
    this.ht = 0,
    this.fw = 0,
    this.mount,
    this.mountLv = 1,
    this.skin = '',
    this.dao = 0,
    int? rk,
    this.look,
    this.st,
    this.ts = 0,
    this.play = 0,
    this.hs = 0,
    this.lang = Lang.vi,
  }) : rk = rk ?? (rebirths * 100 + level) * 1000;

  /// The language the player plays in (1.22); Vietnamese on older rows.
  final Lang lang;

  /// Hung Thú Tinh Phách locked in worn gear ([soulsInvested], 1.13.3);
  /// from the worn stars alone on rows of older apps.
  final int ts;

  /// Seconds played; with the name, what gives away one save copied onto
  /// several accounts ([Leaderboard.dedupe], 1.13.6).
  final int play;

  /// The hero's own mark ([heroTag] of [HeroData.seed], set when the hero
  /// was made): a copied save keeps it under any account and any name
  /// (1.13.6). 0 on rows of older apps.
  final int hs;

  /// `{uid}_{slot}`.
  final String id;
  final String name;
  final int hanh;
  final int level;
  final int rebirths;
  final int power;
  final int tower;
  final String title;

  /// Lôi đài season and points as one number ([arenaSeasonScore]); 0 when
  /// they have not fought this season.
  final int arenaS;

  /// Săn quái tuần: week and kills as one number ([huntScore]).
  final int wk;

  /// Võ Lâm Đại Hội titles won.
  final int dhC;

  /// Tâm Ma Ảo Cảnh best floor; Ma Vực week and floor ([maVucScore]);
  /// Hung Thú week, difficulty and speed ([beastScore]) (1.8.0+).
  final int tm, mv, ht;

  /// Câu cá tuần: week and points as one number ([fishScore], 1.26).
  final int fw;

  /// The mount ridden, for Lôi đài copies; '' on foot, null when the row
  /// was written by an app older than 1.4.0, which did not send it.
  final String? mount;
  final int mountLv;

  /// Mount look (1.7.0+).
  final String skin;

  /// Ngộ Đạo tầng (1.12.0+), and the Cấp độ board's value ([rankScore]);
  /// rows from older apps have no `rk` and are left off that board.
  final int dao;
  final int rk;

  /// Looks and worn gear ([lookRow]) and stats ([statRow]) for "Xem thông
  /// tin" (1.12.0+); null on rows from older apps.
  final Map<String, dynamic>? look;
  final List<int>? st;

  /// This hero as a duel challenger (Lôi đài, Tỉ thí), wearing what they
  /// wear when the row has their looks.
  ArenaRival toRival() => ArenaRival(
        name: name,
        hanh: Hanh.values[hanh],
        level: level,
        rebirths: rebirths,
        power: power,
        title: title,
        female: look?['f'] as bool? ?? id.hashCode.isOdd,
        // Until they update, a mount that fits their level (looks and
        // speed only: its stat is already in their lực chiến).
        mount: mount ?? botMount(level, rebirths, math.Random(id.hashCode)).$1,
        mountLv: mount != null ? mountLv : 1 + level ~/ 6,
        skin: skin,
        look: look,
      );

  /// The worn gear as one string (1.14.0): every piece's slot, name, level,
  /// rarity, +, star, khai quang, set and gems, with the hệ, Minh Chủ titles
  /// and souls invested. A copied save played on beside its original
  /// ("Băng Tuyết" next to MrTuan, 2026-11-14) soon differs in seconds
  /// played but not in this. Null with fewer than six pieces shown.
  String? get gearMark {
    final eq = look?['eq'];
    if (eq is! List) return null;
    final parts = [
      for (final e in eq)
        if (e is Map) [for (final k in const ['s', 'n', 'l', 'r', 'p', 't', 'g', 'set', 'gm']) '${e[k]}'].join(','),
    ]..sort();
    if (parts.length < 6) return null;
    return 'g$hanh|$dhC|$ts|${parts.join(';')}';
  }

  /// Tinh Phách behind the ★4 and ★5 of the worn gear in a row's looks.
  static int _starSouls(Object? look) {
    final eq = look is Map ? look['eq'] : null;
    if (eq is! List) return 0;
    var n = 0;
    for (final e in eq) {
      final t = e is Map ? (e['t'] as num?)?.toInt() ?? 0 : 0;
      for (var s = 0; s < t && s < starSoulCost.length; s++) {
        n += starSoulCost[s];
      }
    }
    return n;
  }

  /// Rebirths outrank levels: 1 rebirth at level 10 beats level 99.
  int get rank => rebirths * 100 + level;

  static LbEntry? fromDoc(String id, Map<String, dynamic> m) {
    try {
      return LbEntry(
        id: id,
        name: m['name'] as String,
        hanh: (m['hanh'] as num).toInt().clamp(0, 4),
        level: (m['level'] as num).toInt(),
        rebirths: (m['rebirths'] as num?)?.toInt() ?? 0,
        power: (m['power'] as num).toInt(),
        tower: (m['tower'] as num?)?.toInt() ?? 0,
        title: m['title'] as String? ?? '',
        lang: Lang.ofRow(m['lang']),
        arenaS: (m['arenaS'] as num?)?.toInt() ?? 0,
        wk: (m['wk'] as num?)?.toInt() ?? 0,
        dhC: (m['dhC'] as num?)?.toInt() ?? 0,
        tm: (m['tm'] as num?)?.toInt() ?? 0,
        mv: (m['mv'] as num?)?.toInt() ?? 0,
        ht: (m['ht'] as num?)?.toInt() ?? 0,
        fw: (m['fw'] as num?)?.toInt() ?? 0,
        mount: m['mount'] as String?,
        mountLv: (m['mountLv'] as num?)?.toInt() ?? 1,
        skin: m['skin'] as String? ?? '',
        dao: (m['dao'] as num?)?.toInt() ?? 0,
        rk: (m['rk'] as num?)?.toInt(),
        look: m['look'] is Map ? Map<String, dynamic>.from(m['look'] as Map) : null,
        st: m['st'] is List ? [for (final v in m['st'] as List) (v as num).toInt()] : null,
        ts: (m['ts'] as num?)?.toInt() ?? _starSouls(m['look']),
        play: (m['play'] as num?)?.toInt() ?? 0,
        hs: (m['hs'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }
}

/// A page of a board, and where the next one starts (null at the end).
class LbPage {
  const LbPage(this.rows, this.next);
  final List<LbEntry> rows;
  final Object? next;
}

enum LbBoard { power, tower, rank, arena, hunt, daiHoi, tamMa, maVuc, beast, fish }

extension LbBoardField on LbBoard {
  String get field => switch (this) {
        LbBoard.power => 'power',
        LbBoard.tower => 'tower',
        LbBoard.rank => 'rk',
        LbBoard.arena => 'arenaS',
        LbBoard.hunt => 'wk',
        LbBoard.daiHoi => 'dhC',
        LbBoard.tamMa => 'tm',
        LbBoard.maVuc => 'mv',
        LbBoard.beast => 'ht',
        LbBoard.fish => 'fw',
      };

  int valueOf(LbEntry e) => switch (this) {
        LbBoard.power => e.power,
        LbBoard.tower => e.tower,
        LbBoard.rank => e.rk,
        LbBoard.arena => e.arenaS,
        LbBoard.hunt => e.wk,
        LbBoard.daiHoi => e.dhC,
        LbBoard.tamMa => e.tm,
        LbBoard.maVuc => e.mv,
        LbBoard.beast => e.ht,
        LbBoard.fish => e.fw,
      };
}

/// The Cấp độ board's value (1.12.0): rebirths, then level, then Ngộ Đạo
/// tầng, which only a sixth-rebirth level-99 hero has.
int rankScore(int rebirths, int level, int dao) => (rebirths * 100 + level) * 1000 + dao.clamp(0, 999);

/// This hero's Lôi đài board value: 0 until they fight this season.
int arenaBoardValue(HeroData h) =>
    h.arenaSeason > 0 && h.arenaSeasonFights > 0 ? arenaSeasonScore(h.arenaSeason, h.arenaPoints) : 0;

/// Public leaderboard in Firestore (`leaderboard/{uid}_{slot}`), fed by the
/// cloud uploads of signed-in players who have not hidden themselves.
class Leaderboard extends ChangeNotifier {
  Leaderboard._();
  static final Leaderboard instance = Leaderboard._();

  bool hidden = false;

  /// Why this hero's row could not be written last time, for the board to
  /// say (1.13.0: a failed write used to go unseen and players found their
  /// name gone with no reason). Null once a write goes through.
  String? submitError;

  /// Rows to show instead of Firestore (dev build screenshots).
  List<LbEntry>? debugEntries;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      hidden = prefs.getBool('lb_hidden') ?? false;
    } catch (_) {}
  }

  CloudSave get _cloud => CloudSave.instance;
  bool get available => debugEntries != null || (_cloud.available && _cloud.user != null);
  String? get myUid => _cloud.user?.uid;

  CollectionReference<Map<String, dynamic>> get _col => FirebaseFirestore.instance.collection('leaderboard');

  /// Accounts banned by hand (`lbBans/{uid}` in the console): their rows
  /// are left out of every board and of Lôi đài (1.9.1), so a ban no longer
  /// needs their rows deleted too. Read at most every half hour.
  Set<String> _banned = const {};
  DateTime? _bannedAt;

  /// The banned accounts, for other lists of heroes (Bang chiến, 1.16.3).
  Future<Set<String>> bans() => _bans();

  Future<Set<String>> _bans() async {
    final at = _bannedAt;
    if (at != null && DateTime.now().difference(at) < const Duration(minutes: 30)) return _banned;
    _bannedAt = DateTime.now();
    try {
      final snap = await FirebaseFirestore.instance.collection('lbBans').limit(500).get().timeout(
            const Duration(seconds: 8),
          );
      _banned = {for (final d in snap.docs) d.id};
    } catch (e) {
      debugPrint('lbBans read failed: $e');
    }
    return _banned;
  }

  /// Whether row [id] (`{uid}_{slot}`) belongs to a banned account, or is
  /// banned alone: `lbBans/{uid}_{slot}` hides one copied hero and leaves
  /// the account's other heroes be (Chiến Thần, 2026-11-25).
  static bool bannedRow(Set<String> bans, String id) {
    if (bans.isEmpty) return false;
    if (bans.contains(id)) return true;
    final i = id.lastIndexOf('_');
    return i > 0 && bans.contains(id.substring(0, i));
  }

  /// A hero banned wherever it goes: `lbBans/hs_{tag}` ([heroTag], the
  /// `hs` field of its rows) follows a save copied onto a new account and
  /// renamed (TranQuanKyy came back as CôTấm, 2026-11-26).
  static bool bannedHero(Set<String> bans, Object? hs) =>
      hs is num && hs != 0 && bans.isNotEmpty && bans.contains('hs_${hs.toInt()}');

  /// [bannedRow] or [bannedHero] for a board document.
  static bool bannedDoc(Set<String> bans, String id, Map<String, dynamic> m) =>
      bannedRow(bans, id) || bannedHero(bans, m['hs']);

  /// Day boards of Boss Thế Giới read lately (1.9.1), cleared on this
  /// player's own write.
  final Map<String, (DateTime, List<LbEntry>)> _bossCache = {};
  static const Duration _bossFresh = Duration(minutes: 3);

  /// What was last written per row, so unchanged heroes cost no writes.
  final Map<String, String> _sent = {};
  final Map<String, int> _sentPower = {};
  final Map<String, int> _sentHunt = {};
  final Map<String, int> _sentFish = {};
  final Map<String, DateTime> _sentAt = {};

  /// Rows already taken down this session for [hoardReason].
  final Set<String> _hoardPulled = {};
  static const Duration _powerQuiet = Duration(minutes: 30);

  /// Writes [h] (in [slot]) to the board. Called with every cloud upload;
  /// skips the write when nothing on the row changed, unless [force]d (the
  /// player opening the board wants to see their latest numbers).
  Future<void> submit(int slot, HeroData h, {bool force = false}) async {
    final uid = myUid;
    if (hidden || uid == null || debugEntries != null) return;
    h.huntRollDay(vnDayKey());
    h.fishRollWeek(vnDayKey());
    final id = '${uid}_$slot';
    // An edited save (more Thần Thiết or Mảnh Hoàng Kim than its play time
    // could earn) stays off the boards, and its old row comes down.
    final why = hoardReason(h) ?? (bannedHero(await _bans(), heroTag(h.seed)) ? 'banned hero' : null);
    if (why != null) {
      if (_hoardPulled.add(id)) {
        debugPrint('leaderboard: $id kept off ($why)');
        await withdraw(slot: slot);
      }
      submitError = tr('Máy chủ không nhận số liệu của nhân vật này nên chưa lên bảng. '
          'Nếu bạn chơi bình thường mà vẫn gặp, hãy báo cho nhà phát triển.');
      notifyListeners();
      return;
    }
    final row = <String, Object>{
      'uid': uid,
      'name': h.name.length > 24 ? h.name.substring(0, 24) : h.name,
      'hanh': h.hanh.index,
      'level': h.level,
      'rebirths': h.rebirths,
      'rank': h.rebirths * 100 + h.level,
      'rk': rankScore(h.rebirths, h.level, h.daoLv),
      if (h.daoLv > 0) 'dao': h.daoLv,
      'power': h.power,
      'tower': h.towerBest,
      'title': h.title.length > 40 ? h.title.substring(0, 40) : h.title,
      'arenaS': arenaBoardValue(h),
      if (h.arenaLastScore > 0) 'arenaLast': h.arenaLastScore,
      'wk': h.huntBoardValue,
      if (h.huntLastScore > 0) 'wkLast': h.huntLastScore,
      if (h.dhChamps > 0) 'dhC': h.dhChamps,
      // A floor out of reach of this lực chiến is not sent (see
      // tamMaPlausible); the board hides such rows from older apps.
      if (h.tmBest > 0 && tamMaPlausible(h.tmBest, h.power)) 'tm': h.tmBest,
      // Bought Tinh Phách (Hộp Tinh Phách) are left out, so boards on any
      // app version keep the row under [soulCeiling].
      'ts': math.max(0, soulsInvested(h.equip.values) - soulsBoughtFor(h.soulsBought, huntWeekOf(vnDayKey()))),
      if (h.maVucBoardValue > 0) 'mv': h.maVucBoardValue,
      if (h.beastBoardValue > 0) 'ht': h.beastBoardValue,
      if (h.fishBoardValue > 0) 'fw': h.fishBoardValue,
      if (h.fishLastScore > 0) 'fwLast': h.fishLastScore,
      'mount': h.ridingMount?.id ?? '',
      'mountLv': h.mountLevels[h.activeMount] ?? 1,
      'skin': h.ridingMount == null ? '' : h.mountSkin[h.activeMount] ?? '',
      'look': lookRow(h),
      // The player's language (1.22), shown as a tag on the boards.
      'lang': currentLang.code,
    };
    // Play time goes along for the rules' sanity check, but on its own
    // does not call for a write; nor do lực chiến creeping up by a little
    // (a new gem, a pet level) or this week's kills, more than every
    // [_powerQuiet].
    final key = (Map.of(row)
          ..remove('power')
          ..remove('wk')
          ..remove('fw'))
        .toString();
    final last = _sentPower[id];
    final now = DateTime.now();
    final at = _sentAt[id];
    final quiet = at != null && now.difference(at) < _powerQuiet;
    final same = _sent[id] == key && last == h.power && _sentHunt[id] == h.huntBoardValue && _sentFish[id] == h.fishBoardValue;
    // Forced or not, a row identical to the one sent is not sent again
    // (1.9.1: opening the board used to write every time).
    if (same ||
        (!force &&
            _sent[id] == key &&
            last != null &&
            ((h.power - last).abs() < last * 0.03 && quiet) &&
            (_sentHunt[id] == h.huntBoardValue || quiet) &&
            (_sentFish[id] == h.fishBoardValue || quiet))) {
      return;
    }
    try {
      // A write only completes once the server takes it, which can be never
      // when offline or over quota; don't hold the caller that long.
      await _col
          .doc(id)
          .set({
            ...row,
            'play': h.playSeconds.round(),
            'hs': heroTag(h.seed),
            'pts': h.potentialTotal,
            'st': statRow(h),
            'updated': FieldValue.serverTimestamp(),
          }).timeout(
            const Duration(seconds: 8),
          );
      _sent[id] = key;
      _sentPower[id] = h.power;
      _sentHunt[id] = h.huntBoardValue;
      _sentFish[id] = h.fishBoardValue;
      _sentAt[id] = now;
      _topCache.clear(); // show this player's new numbers next time
      if (submitError != null) {
        submitError = null;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('leaderboard submit failed: $e');
      submitError = submitErrorText(e);
      notifyListeners();
    }
  }

  /// What a player is told when their row was not written.
  static String submitErrorText(Object e) {
    if (e is FirebaseException) {
      switch (e.code) {
        case 'permission-denied':
          return tr('Máy chủ không nhận số liệu của nhân vật này nên chưa lên bảng. '
              'Nếu bạn chơi bình thường mà vẫn gặp, hãy báo cho nhà phát triển.');
        case 'unauthenticated':
          return tr('Phiên đăng nhập đã hết hạn. Hãy đăng nhập lại để lên bảng.');
        case 'unavailable':
        case 'deadline-exceeded':
          return tr('Mạng yếu, chưa gửi được lên bảng. Thử lại sau.');
      }
      return tr('Chưa gửi được lên bảng ({code}). Thử lại sau.', {'code': e.code});
    }
    return tr('Mạng yếu, chưa gửi được lên bảng. Thử lại sau.');
  }

  /// Row [id] (`{uid}_{slot}`) of the main board read fresh, for "Xem
  /// thông tin" from a board that does not carry looks (the boss boards).
  /// Null when it is gone or can't be read.
  Future<LbEntry?> profile(String id) async {
    final dbg = debugEntries;
    if (dbg != null) {
      for (final e in dbg) {
        if (e.id == id) return e;
      }
      return null;
    }
    try {
      final d = await _col.doc(id).get().timeout(const Duration(seconds: 10));
      final m = d.data();
      return m == null ? null : LbEntry.fromDoc(d.id, m);
    } catch (e) {
      debugPrint('leaderboard profile failed: $e');
      return null;
    }
  }

  /// Reports [e] as cheating (`lbReports/{row}_{uid}`, read in the
  /// console). Once per row and player.
  Future<bool> report(LbEntry e) async {
    final uid = myUid;
    if (uid == null || debugEntries != null) return debugEntries != null;
    try {
      await FirebaseFirestore.instance.collection('lbReports').doc('${e.id}_$uid').set({
        'row': e.id,
        'uid': uid,
        'name': e.name,
        'at': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 8));
      return true;
    } catch (err) {
      debugPrint('leaderboard report failed: $err');
      return false;
    }
  }

  // ------------------------------------------------------------ boss

  /// The day's Boss Thế Giới board: `worldboss/{yyyymmdd}/hits/{uid}_{slot}`.
  /// Boss Hoàng Kim's ([golden], 1.12.0): `goldboss/{yyyymmdd}/hits/...`.
  CollectionReference<Map<String, dynamic>> _boss(String day, {bool golden = false}) =>
      FirebaseFirestore.instance.collection(golden ? 'goldboss' : 'worldboss').doc(day).collection('hits');

  int _bossCap(int rebirths, int level, bool golden) =>
      golden ? goldBossDayCap(rebirths, level) : worldBossDayCap(rebirths, level);

  /// Rows to show for the boss board in the dev build.
  List<LbEntry>? debugBoss;

  /// Writes [h]'s damage total for its Boss Thế Giới day, or its Boss
  /// Hoàng Kim day when [golden].
  Future<void> submitBoss(int slot, HeroData h, {bool golden = false}) async {
    final uid = myUid;
    final day = golden ? h.gbDay : h.wbDay;
    final total = golden ? h.gbTotal : h.wbTotal;
    if (hidden || uid == null || debugBoss != null || day.isEmpty) return;
    if (hoardReason(h) != null) return;
    final sentKey = '${golden ? 'g' : ''}$day/${uid}_$slot';
    if (_bossSent[sentKey] == total) return; // nothing new to write
    try {
      await _boss(day, golden: golden).doc('${uid}_$slot').set({
        'uid': uid,
        'name': h.name.length > 24 ? h.name.substring(0, 24) : h.name,
        'hanh': h.hanh.index,
        'level': h.level,
        'rebirths': h.rebirths,
        'dmg': total,
        'pts': h.potentialTotal,
        'updated': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 8));
      _bossSent[sentKey] = total;
      _bossCache.removeWhere((k, _) => k.startsWith('${golden ? 'g' : ''}$day/'));
    } catch (e) {
      debugPrint('boss submit failed: $e');
    }
  }

  final Map<String, int> _bossSent = {};

  /// The day's top [limit] damage totals (damage carried in [LbEntry.power]).
  Future<List<LbEntry>> topBoss(String day, {int limit = 30, bool golden = false}) async {
    final dbg = debugBoss;
    if (dbg != null) {
      return (List<LbEntry>.of(dbg)..sort((a, b) => b.power.compareTo(a.power))).take(limit).toList();
    }
    final key = '${golden ? 'g' : ''}$day/$limit';
    final cached = _bossCache[key];
    if (cached != null && DateTime.now().difference(cached.$1) < _bossFresh) return cached.$2;
    final bans = await _bans();
    // Rows past what anyone could deal in a day are left out (1.8.2: an
    // edited client posted 838 billion before the rules capped it).
    final snap = await _boss(day, golden: golden)
        .where('dmg', isLessThanOrEqualTo: _bossCap(maxRebirths, 99, golden))
        .orderBy('dmg', descending: true)
        .limit(limit)
        .get()
        .timeout(const Duration(seconds: 15));
    final rows = [
      for (final d in snap.docs)
        if (_plausibleBoss(d.data(), golden) && !bannedDoc(bans, d.id, d.data()))
          ?LbEntry.fromDoc(d.id, {...d.data(), 'power': d.data()['dmg']}),
    ];
    _bossCache[key] = (DateTime.now(), rows);
    return rows;
  }

  static bool _plausibleBoss(Map<String, dynamic> m, [bool golden = false]) {
    final dmg = m['dmg'], cs = m['rebirths'], lv = m['level'], pts = m['pts'];
    return dmg is num &&
        cs is num &&
        lv is num &&
        dmg <= (golden ? goldBossDayCap(cs.toInt(), lv.toInt()) : worldBossDayCap(cs.toInt(), lv.toInt())) &&
        (pts is! num || pts <= bossPtsCap(cs.toInt(), lv.toInt()));
  }

  /// Potential points a boss row may carry, as firestore.rules allow
  /// (2026-12-08: a Hoàng Kim row with 66,686 where 880 is the most).
  static int bossPtsCap(int rebirths, int level) =>
      (level - 1) * 5 + rebirths * 40 + 190 + (rebirths >= 6 ? level * 5 : 0);

  Future<int?> placeBoss(String day, int dmg, {bool golden = false}) async {
    final dbg = debugBoss;
    if (dbg != null) return dbg.where((e) => e.power > dmg).length + 1;
    try {
      final agg = await _boss(day, golden: golden)
          .where('dmg', isGreaterThan: dmg)
          .where('dmg', isLessThanOrEqualTo: _bossCap(maxRebirths, 99, golden))
          .count()
          .get()
          .timeout(const Duration(seconds: 10));
      return (agg.count ?? 0) + 1;
    } catch (_) {
      return null;
    }
  }

  /// Place of this hero's finished Boss Hoàng Kim day [day] (total [dmg]):
  /// 0 when its row is not on that day's board (not signed in then, hidden,
  /// or a different total), null when it can't be read now.
  Future<int?> placeGoldDay(int slot, String day, int dmg) async {
    final uid = myUid;
    if (debugBoss != null) return 2;
    if (uid == null) return null;
    try {
      final mine = await _boss(day, golden: true).doc('${uid}_$slot').get().timeout(const Duration(seconds: 10));
      if (!mine.exists || (mine.data()?['dmg'] as num?)?.toInt() != dmg) return 0;
    } catch (_) {
      return null;
    }
    return placeBoss(day, dmg, golden: true);
  }

  /// Removes this player's rows (hiding, deleting a slot or the account).
  Future<void> withdraw({int? slot}) async {
    final uid = myUid;
    if (uid == null) return;
    for (var i = 0; i < slotCount; i++) {
      if (slot != null && i != slot) continue;
      final id = '${uid}_$i';
      // Forget what was sent, so the row goes up again in full once the
      // player is back (1.13.0: after un-hiding, an unchanged hero was taken
      // for already on the board and never written again).
      _sent.remove(id);
      _sentPower.remove(id);
      _sentHunt.remove(id);
      _sentAt.remove(id);
      _bossSent.removeWhere((k, _) => k.endsWith('/$id'));
      _lkSent.removeWhere((k, _) => k.endsWith('/$id'));
      // Each on its own: a row that is not there must not keep the next
      // one from going.
      final week = huntWeekOf(vnDayKey());
      for (final doc in [
        _col.doc(id),
        _boss(vnDayKey()).doc(id),
        _boss(vnDayKey(), golden: true).doc(id),
        for (final hn in Hanh.values) _lk(week, hn.index).doc(id),
      ]) {
        try {
          await doc.delete();
        } catch (_) {}
      }
    }
    _topCache.clear();
  }

  // ------------------------------------------------------- Luận Kiếm

  /// The week's Luận Kiếm board of a sect: `luankiem/{week}/h{hanh}/{row}`
  /// (1.30.0), times in tenths, fastest first. A board of its own, so the
  /// main rows' rules stay under their expression limit.
  CollectionReference<Map<String, dynamic>> _lk(int week, int hanh) =>
      FirebaseFirestore.instance.collection('luankiem').doc('$week').collection('h$hanh');

  final Map<String, int> _lkSent = {};
  final Map<String, (DateTime, List<LbEntry>)> _lkCache = {};

  /// Rows to show for the Luận Kiếm board in the dev build.
  List<LbEntry>? debugLk;

  /// Writes [h]'s best time of its Luận Kiếm week.
  Future<void> submitLk(int slot, HeroData h) async {
    final uid = myUid;
    if (hidden || uid == null || debugLk != null || h.lkBest < lkMinTenths || h.lkWeek <= 0) return;
    if (hoardReason(h) != null || bannedHero(await _bans(), heroTag(h.seed))) return;
    final key = '${h.lkWeek}/${uid}_$slot';
    if (_lkSent[key] == h.lkBest) return;
    try {
      await _lk(h.lkWeek, h.hanh.index).doc('${uid}_$slot').set({
        'uid': uid,
        'name': h.name.length > 24 ? h.name.substring(0, 24) : h.name,
        'hanh': h.hanh.index,
        'level': h.level,
        'rebirths': h.rebirths,
        'ds': h.lkBest,
        'hs': heroTag(h.seed),
        'updated': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 8));
      _lkSent[key] = h.lkBest;
      _lkCache.clear();
    } catch (e) {
      debugPrint('luan kiem submit failed: $e');
    }
  }

  /// The fastest [limit] of a week and sect (the time carried in
  /// [LbEntry.power]).
  Future<List<LbEntry>> topLk(int week, int hanh, {int limit = 50}) async {
    final dbg = debugLk;
    if (dbg != null) return (dbg.where((e) => e.hanh == hanh).toList()..sort((a, b) => a.power.compareTo(b.power))).take(limit).toList();
    final key = '$week/$hanh';
    final cached = _lkCache[key];
    if (cached != null && DateTime.now().difference(cached.$1) < _bossFresh) return cached.$2;
    final bans = await _bans();
    final snap = await _lk(week, hanh)
        .where('ds', isGreaterThanOrEqualTo: lkMinTenths)
        .orderBy('ds')
        .limit(limit)
        .get()
        .timeout(const Duration(seconds: 15));
    final seen = <int>{};
    final rows = [
      for (final d in snap.docs)
        if (!bannedDoc(bans, d.id, d.data()) && _firstOf(seen, d.data()['hs'])) ?LbEntry.fromDoc(d.id, {...d.data(), 'power': d.data()['ds']}),
    ];
    _lkCache[key] = (DateTime.now(), rows);
    return rows;
  }

  /// One row a hero: a save copied onto several accounts shows once.
  static bool _firstOf(Set<int> seen, Object? hs) => hs is! num || hs == 0 || seen.add(hs.toInt());

  Future<int?> placeLk(int week, int hanh, int ds) async {
    final dbg = debugLk;
    if (dbg != null) return dbg.where((e) => e.hanh == hanh && e.power < ds).length + 1;
    try {
      final agg = await _lk(week, hanh)
          .where('ds', isGreaterThanOrEqualTo: lkMinTenths)
          .where('ds', isLessThan: ds)
          .count()
          .get()
          .timeout(const Duration(seconds: 10));
      return (agg.count ?? 0) + 1;
    } catch (_) {
      return null;
    }
  }

  /// Place of [h]'s finished week, 0 when its row is not on that board (not
  /// signed in then, hidden, another time), null when it can't be read now.
  Future<int?> placeLkWeek(int slot, HeroData h) async {
    final uid = myUid;
    if (debugLk != null) return 2;
    if (uid == null) return null;
    try {
      final mine = await _lk(h.lkLastWeek, h.hanh.index).doc('${uid}_$slot').get().timeout(const Duration(seconds: 10));
      if (!mine.exists || (mine.data()?['ds'] as num?)?.toInt() != h.lkLastBest) return 0;
    } catch (_) {
      return null;
    }
    return placeLk(h.lkLastWeek, h.hanh.index, h.lkLastBest);
  }

  // ------------------------------------------------ Bảng hạ boss lễ hội

  /// A festival's boss board: `festboss/{festId}/rows/{uid}_{slot}` (1.32.0),
  /// bosses beaten in [LbEntry.power], most first.
  CollectionReference<Map<String, dynamic>> _fb(String fest) =>
      FirebaseFirestore.instance.collection('festboss').doc(fest).collection('rows');

  final Map<String, int> _fbSent = {};
  final Map<String, (DateTime, List<LbEntry>)> _fbCache = {};

  /// Rows to show for the boss board in the dev build.
  List<LbEntry>? debugFb;

  /// Writes [h]'s festival bosses while the land of [fest] is open.
  Future<void> submitFest(int slot, HeroData h, String fest) async {
    final uid = myUid;
    if (hidden || uid == null || debugFb != null || h.festBossAll <= 0 || h.festId != fest) return;
    if (hoardReason(h) != null || bannedHero(await _bans(), heroTag(h.seed))) return;
    final key = '$fest/${uid}_$slot';
    if (_fbSent[key] == h.festBossAll) return;
    try {
      await _fb(fest).doc('${uid}_$slot').set({
        'uid': uid,
        'name': h.name.length > 24 ? h.name.substring(0, 24) : h.name,
        'hanh': h.hanh.index,
        'level': h.level,
        'rebirths': h.rebirths,
        'n': h.festBossAll,
        'hs': heroTag(h.seed),
        'updated': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 8));
      _fbSent[key] = h.festBossAll;
      _fbCache.clear();
    } catch (e) {
      debugPrint('fest board submit failed: $e');
    }
  }

  /// The [limit] heroes with the most festival bosses.
  Future<List<LbEntry>> topFest(String fest, {int limit = 50}) async {
    final dbg = debugFb;
    if (dbg != null) return (List.of(dbg)..sort((a, b) => b.power.compareTo(a.power))).take(limit).toList();
    final cached = _fbCache[fest];
    if (cached != null && DateTime.now().difference(cached.$1) < _bossFresh) return cached.$2;
    final bans = await _bans();
    final snap = await _fb(fest).orderBy('n', descending: true).limit(limit).get().timeout(const Duration(seconds: 15));
    final seen = <int>{};
    final rows = [
      for (final d in snap.docs)
        if (!bannedDoc(bans, d.id, d.data()) && _firstOf(seen, d.data()['hs'])) ?LbEntry.fromDoc(d.id, {...d.data(), 'power': d.data()['n']}),
    ];
    _fbCache[fest] = (DateTime.now(), rows);
    return rows;
  }

  /// Place of [n] bosses on [fest]'s board, null when it can't be read now.
  Future<int?> placeFest(String fest, int n) async {
    final dbg = debugFb;
    if (dbg != null) return dbg.where((e) => e.power > n).length + 1;
    try {
      final agg = await _fb(fest).where('n', isGreaterThan: n).count().get().timeout(const Duration(seconds: 10));
      return (agg.count ?? 0) + 1;
    } catch (_) {
      return null;
    }
  }

  /// Place of [h]'s own row on [fest]'s board, 0 when it is not there (not
  /// signed in, hidden, another count), null when it can't be read now.
  Future<int?> placeFestMine(int slot, HeroData h, String fest) async {
    final uid = myUid;
    if (debugFb != null) return placeFest(fest, h.festBossAll);
    if (uid == null) return null;
    try {
      final mine = await _fb(fest).doc('${uid}_$slot').get().timeout(const Duration(seconds: 10));
      if (!mine.exists || (mine.data()?['n'] as num?)?.toInt() != h.festBossAll) return 0;
    } catch (_) {
      return null;
    }
    return placeFest(fest, h.festBossAll);
  }

  Future<void> setHidden(bool v) async {
    hidden = v;
    submitError = null;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('lb_hidden', v);
    } catch (_) {}
    if (v) await withdraw();
  }

  /// Rows per page of [top].
  static const int pageSize = 50;

  /// First pages of [top] read lately, so flipping between boards does not
  /// read the same rows again (1.9.1). Cleared when this player's row is
  /// written.
  final Map<String, (DateTime, LbPage)> _topCache = {};
  static const Duration _topFresh = Duration(minutes: 3);

  /// Lôi đài challengers read lately, reused while lực chiến stays close.
  (DateTime, int, List<ArenaRival>)? _poolCache;
  static const Duration _poolFresh = Duration(minutes: 15);

  /// The Lôi đài board lists this season only.
  int _floor(LbBoard board) => switch (board) {
        LbBoard.arena => arenaSeasonScore(arenaSeasonOf(vnDayKey()), 0),
        LbBoard.hunt => huntScore(huntWeekOf(vnDayKey()), 0),
        LbBoard.daiHoi => 1,
        LbBoard.tamMa => 1,
        LbBoard.maVuc => maVucScore(huntWeekOf(vnDayKey()), 1),
        LbBoard.beast => beastScore(huntWeekOf(vnDayKey()), 1, beastTime),
        LbBoard.fish => fishScore(huntWeekOf(vnDayKey()), 0),
        _ => 0,
      };

  /// ...and nothing from a later one: a phone whose clock runs ahead files
  /// its score under next week (or season), which would top this one.
  int _ceiling(LbBoard board) => switch (board) {
        LbBoard.arena => arenaSeasonScore(arenaSeasonOf(vnDayKey()) + 1, 0),
        LbBoard.hunt => huntScore(huntWeekOf(vnDayKey()) + 1, 0),
        LbBoard.maVuc => maVucScore(huntWeekOf(vnDayKey()) + 1, 0),
        LbBoard.beast => beastScore(huntWeekOf(vnDayKey()) + 1, 0, 999),
        LbBoard.fish => fishScore(huntWeekOf(vnDayKey()) + 1, 0),
        _ => 0,
      };

  List<LbEntry> _debugSorted(LbBoard board) {
    final floor = _floor(board);
    final ceiling = _ceiling(board);
    return debugEntries!
        .where((e) => board.valueOf(e) >= floor && (ceiling == 0 || board.valueOf(e) < ceiling))
        .toList()
      ..sort((a, b) => board.valueOf(b).compareTo(board.valueOf(a)));
  }

  /// One page of [board] from the top: the first [pageSize] rows, or the
  /// ones after [after] (the [LbPage.next] of the page before).
  Future<LbPage> top(LbBoard board, {Object? after, int limit = pageSize}) async {
    final floor = _floor(board);
    final dbg = debugEntries;
    if (dbg != null) {
      final all = _debugSorted(board);
      final from = after as int? ?? 0;
      final rows = all.skip(from).take(limit).toList();
      return LbPage(rows, from + rows.length < all.length ? from + rows.length : null);
    }
    final key = '${board.name}/$limit/$floor';
    final cached = after == null ? _topCache[key] : null;
    if (cached != null && DateTime.now().difference(cached.$1) < _topFresh) return cached.$2;
    final ceiling = _ceiling(board);
    Query<Map<String, dynamic>> q = _col;
    if (floor > 0) q = q.where(board.field, isGreaterThanOrEqualTo: floor);
    if (ceiling > 0) q = q.where(board.field, isLessThan: ceiling);
    q = q.orderBy(board.field, descending: true);
    if (after is DocumentSnapshot) q = q.startAfterDocument(after);
    final bans = await _bans();
    final snap = await q.limit(limit).get().timeout(const Duration(seconds: 15));
    final page = LbPage(
      _plausible(board, [for (final d in snap.docs) if (!bannedDoc(bans, d.id, d.data())) ?LbEntry.fromDoc(d.id, d.data())]),
      snap.docs.length == limit ? snap.docs.last : null,
    );
    if (after == null) _topCache[key] = (DateTime.now(), page);
    return page;
  }

  /// The rows around a value of [value] on [board]: up to [span] above it,
  /// then it and up to [span] below. The caller numbers them from its place.
  Future<(List<LbEntry> above, List<LbEntry> rest)> around(LbBoard board, int value, {int span = 10}) async {
    final floor = _floor(board);
    final dbg = debugEntries;
    if (dbg != null) {
      final all = _debugSorted(board);
      final above = all.where((e) => board.valueOf(e) > value).toList();
      final rest = all.where((e) => board.valueOf(e) <= value).take(span + 1).toList();
      return (above.sublist(math.max(0, above.length - span)), rest);
    }
    final ceiling = _ceiling(board);
    Query<Map<String, dynamic>> uq = _col.where(board.field, isGreaterThan: value);
    if (ceiling > 0) uq = uq.where(board.field, isLessThan: ceiling);
    final bans = await _bans();
    final up = await uq
        .orderBy(board.field)
        .limit(span)
        .get()
        .timeout(const Duration(seconds: 15));
    Query<Map<String, dynamic>> q = _col.where(board.field, isLessThanOrEqualTo: value);
    if (floor > 0) q = q.where(board.field, isGreaterThanOrEqualTo: floor);
    final down = await q.orderBy(board.field, descending: true).limit(span + 1).get().timeout(
          const Duration(seconds: 15),
        );
    return (
      _plausible(board, [for (final d in up.docs.reversed) if (!bannedDoc(bans, d.id, d.data())) ?LbEntry.fromDoc(d.id, d.data())]),
      _plausible(board, [for (final d in down.docs) if (!bannedDoc(bans, d.id, d.data())) ?LbEntry.fromDoc(d.id, d.data())]),
    );
  }

  /// Rows a hero could really have earned: on the Tâm Ma board, no floor
  /// whose shadow is far past the row's lực chiến (see [tamMaPlausible]).
  /// No row whose gear holds more Tinh Phách than the game has paid out
  /// (an edited save, 1.13.3, see [soulCeiling]).
  static List<LbEntry> _plausible(LbBoard board, List<LbEntry> rows) {
    final cap = soulCeiling(huntWeekOf(vnDayKey()));
    return dedupe([
      for (final e in rows)
        if (e.ts <= cap && (board != LbBoard.tamMa || tamMaPlausible(e.tm, e.power))) e,
    ]);
  }

  /// Play time from which two rows of one hệ with the same seconds played
  /// can only be one save.
  static const int dupePlaySeconds = 3600;

  /// What gives away one save on several rows ([dedupe]): a row registers
  /// these, and is one hero with an earlier row holding any of its
  /// [dupeLookups].
  ///
  /// The worn gear ([LbEntry.gearMark]) is only a clue when one of the two
  /// rows has no hero mark (an older app): two marked rows with different
  /// marks are two heroes, since a copied save keeps its mark. Maxed
  /// endgame heroes of one hệ can wear the very same pieces (CôTấm and
  /// PoPo, 2026-12-09: CôTấm vanished from every board under PoPo).
  static List<String> dupeKeys(LbEntry e) => [
        if (e.hs != 0) 'h${e.hs}',
        if (e.play >= dupePlaySeconds) 'p${e.hanh}|${e.play}',
        if (e.gearMark case final g?) '${e.hs != 0 ? 'Gh' : 'G0'}|$g',
      ];

  /// The keys of earlier rows that make [e] one hero with them.
  static List<String> dupeLookups(LbEntry e) => [
        if (e.hs != 0) 'h${e.hs}',
        if (e.play >= dupePlaySeconds) 'p${e.hanh}|${e.play}',
        if (e.gearMark case final g?) ...['G0|$g', if (e.hs == 0) 'Gh|$g'],
      ];

  /// Row → the first row of its save among [rows]: rows that are one hero
  /// by [dupeKeys] share it, a row alone maps to itself.
  static Map<String, String> heroGroups(List<LbEntry> rows) {
    final byKey = <String, String>{};
    final out = <String, String>{};
    for (final e in rows) {
      final keys = dupeKeys(e);
      final g = [for (final k in dupeLookups(e)) ?byKey[k]].firstOrNull ?? e.id;
      out[e.id] = g;
      for (final k in keys) {
        byKey.putIfAbsent(k, () => g);
      }
    }
    return out;
  }

  /// One hero per save (1.13.6): "Chuyển sang tài khoản này" copies the
  /// heroes into the new account while the old one keeps its rows, so one
  /// save stood on the boards three times (MrTuan, 2026-11-14), the last
  /// copy renamed and left unplayed while the first played on. Rows are
  /// one save when they carry the same hero mark ([LbEntry.hs]), or, from
  /// older apps, the same hệ and seconds played past an hour (any name);
  /// the first (the board's best) stays.
  static List<LbEntry> dedupe(List<LbEntry> rows) {
    final seen = <String>{};
    final out = <LbEntry>[];
    for (final e in rows) {
      if (dupeLookups(e).any(seen.contains)) continue;
      seen.addAll(dupeKeys(e));
      out.add(e);
    }
    return out;
  }

  /// Other players' heroes with power near [power], as Lôi đài challengers.
  /// Needs Firebase but not a sign-in (the board is public).
  Future<List<ArenaRival>> arenaPool(int power) async {
    final dbg = debugEntries;
    final me = myUid;
    List<LbEntry> rows;
    if (dbg != null) {
      rows = dbg;
    } else {
      if (!_cloud.available) return const [];
      final c = _poolCache;
      if (c != null && DateTime.now().difference(c.$1) < _poolFresh && (power - c.$2).abs() <= c.$2 * 0.1) {
        return c.$3;
      }
      final bans = await _bans();
      final snap = await _col
          .where('power', isGreaterThanOrEqualTo: (power * 0.6).round())
          .where('power', isLessThanOrEqualTo: (power * 1.5).round())
          .orderBy('power')
          .limit(40)
          .get()
          .timeout(const Duration(seconds: 10));
      rows = _plausible(LbBoard.power, [for (final d in snap.docs) if (!bannedDoc(bans, d.id, d.data())) ?LbEntry.fromDoc(d.id, d.data())]);
    }
    final out = [
      for (final e in rows)
        if (me == null || !e.id.startsWith('${me}_')) e.toRival(),
    ];
    if (dbg == null) _poolCache = (DateTime.now(), power, out);
    return out;
  }

  /// Trợ chiến (1.14.0): other players' heroes at least about as strong as
  /// [power] (up to four times), weakest first; wider when that is thin.
  /// Needs Firebase but not a sign-in.
  Future<List<LbEntry>> helperPool(int power) async {
    final dbg = debugEntries;
    final me = myUid;
    bool mine(LbEntry e) => me != null && e.id.startsWith('${me}_');
    if (dbg != null) return [for (final e in dbg) if (!mine(e) && e.power >= power * 0.9) e];
    if (!_cloud.available) return const [];
    final c = _helperCache;
    if (c != null && DateTime.now().difference(c.$1) < _poolFresh && (power - c.$2).abs() <= c.$2 * 0.1) return c.$3;
    final bans = await _bans();
    Future<List<LbEntry>> read(int? upper, int limit) async {
      Query<Map<String, dynamic>> q = _col.where('power', isGreaterThanOrEqualTo: (power * 0.9).round());
      if (upper != null) q = q.where('power', isLessThanOrEqualTo: upper);
      final snap = await q.orderBy('power').limit(limit).get().timeout(const Duration(seconds: 10));
      return _plausible(LbBoard.power, [
        for (final d in snap.docs)
          if (!bannedDoc(bans, d.id, d.data())) ?LbEntry.fromDoc(d.id, d.data()),
      ]).where((e) => !mine(e)).toList();
    }
    var rows = await read(power * 4, 30);
    if (rows.length < 3) rows = await read(null, 20);
    _helperCache = (DateTime.now(), power, rows);
    return rows;
  }

  (DateTime, int, List<LbEntry>)? _helperCache;

  /// 1-based place a value of [value] would hold on [board].
  Future<int?> placeOf(LbBoard board, int value) async {
    final dbg = debugEntries;
    if (dbg != null) return dbg.where((e) => board.valueOf(e) > value).length + 1;
    try {
      final ceiling = _ceiling(board);
      Query<Map<String, dynamic>> q = _col.where(board.field, isGreaterThan: value);
      if (ceiling > 0) q = q.where(board.field, isLessThan: ceiling);
      final agg = await q
          .count()
          .get()
          .timeout(const Duration(seconds: 10));
      return (agg.count ?? 0) + 1;
    } catch (_) {
      return null;
    }
  }

  /// 1-based place of [score] (an [arenaSeasonScore]) in its finished
  /// season. Players who have not opened the game since still carry it as
  /// `arenaS`; those who have, as `arenaLast`; each is counted once.
  Future<int?> placeLastSeason(int score) => _placeLast(score, 100000, 'arenaS', 'arenaLast');

  /// 1-based place of [score] (a [huntScore]) in its finished week, the
  /// same way.
  Future<int?> placeLastWeek(int score) => _placeLast(score, 1000000, 'wk', 'wkLast');

  /// 1-based place of [score] (a [fishScore]) in its finished Câu cá week.
  Future<int?> placeLastFishWeek(int score) => _placeLast(score, 1000000, 'fw', 'fwLast');

  Future<int?> _placeLast(int score, int unit, String current, String last) async {
    if (debugEntries != null) return 2;
    final top = (score ~/ unit + 1) * unit;
    Future<int> above(String field) async {
      final agg = await _col
          .where(field, isGreaterThan: score)
          .where(field, isLessThan: top)
          .count()
          .get()
          .timeout(const Duration(seconds: 10));
      return agg.count ?? 0;
    }

    try {
      final counts = await Future.wait([above(current), above(last)]);
      return counts[0] + counts[1] + 1;
    } catch (_) {
      return null;
    }
  }
}
