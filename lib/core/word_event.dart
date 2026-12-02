import 'dart:math' as math;

import 'alchemy.dart';
import 'festival.dart' show dayAfter, festGemTier, festGold;
import 'gems.dart';
import 'hanh.dart';
import 'hero.dart';
import 'i18n.dart';
import 'live_event.dart';
import 'world_boss.dart' show vnDayKey;

/// Sự kiện Ghép chữ (1.31.0): while a console event with `chu: <id>` runs
/// (live_event.dart), field monsters drop letters; whole phrases are
/// traded for rewards, each a limited number of times per run. A run is
/// one console document, so the next document (say, Tết after Noel)
/// starts the limits over. Letters themselves are kept between runs.
///
/// The exchange stays open [wordShopDays] after the event's `until`.
class WordSet {
  const WordSet({required this.id, required this.name, required this.desc, required this.letters, required this.phrases});
  final String id, name, desc;

  /// Letter -> drop weight; rarer letters weigh less.
  final Map<String, int> letters;
  final List<WordPhrase> phrases;
}

enum WordReward { gold, gems, stones, shards, iron, essence, pill, soulPills, title }

class WordPhrase {
  const WordPhrase(this.id, this.letters, this.limit, this.rewards, {this.title = ''});
  final String id;
  final List<String> letters;

  /// Trades per run.
  final int limit;
  final List<(WordReward, int)> rewards;

  /// For [WordReward.title].
  final String title;

  String get text => letters.join(' ');
}

const wordSets = <WordSet>[
  WordSet(
    id: 'thienha',
    name: 'Ghép chữ Thiên Hạ Đệ Nhất',
    desc: 'Quái ngoài bản đồ rơi chữ. Ghép đủ câu để đổi quà; chữ ĐỆ và NHẤT hiếm nhất.',
    letters: {'VÕ': 18, 'LÂM': 18, 'KIẾM': 16, 'HIỆP': 16, 'THIÊN': 10, 'HẠ': 10, 'ĐỆ': 6, 'NHẤT': 6},
    phrases: [
      WordPhrase('volam', ['VÕ', 'LÂM'], 30, [(WordReward.gold, 1)]),
      WordPhrase('kiemhiep', ['KIẾM', 'HIỆP'], 30, [(WordReward.gems, 2)]),
      WordPhrase('thienha', ['THIÊN', 'HẠ'], 20, [(WordReward.stones, 3), (WordReward.shards, 1)]),
      WordPhrase('volamkiemhiep', ['VÕ', 'LÂM', 'KIẾM', 'HIỆP'], 15,
          [(WordReward.pill, 1), (WordReward.iron, 5), (WordReward.gold, 2)]),
      WordPhrase('thienhadenhat', ['THIÊN', 'HẠ', 'ĐỆ', 'NHẤT'], 10,
          [(WordReward.soulPills, 1), (WordReward.essence, 10), (WordReward.shards, 2)]),
      WordPhrase('dainhat', ['THIÊN', 'HẠ', 'ĐỆ', 'NHẤT', 'KIẾM', 'HIỆP'], 5,
          [(WordReward.title, 1), (WordReward.stones, 8), (WordReward.shards, 3), (WordReward.gems, 3)],
          title: 'Thiên Hạ Đệ Nhất Hiệp'),
    ],
  ),
];

final Map<String, WordSet> wordSetById = {for (final w in wordSets) w.id: w};

/// The pill [WordReward.pill] gives.
const String wordPill = 'songboi';

/// Drop chances a field kill (elites and bosses far more), the letters a
/// field boss drops, the day's cap from kills, and the level to take part.
const double wordChance = 0.025;
const double wordBigChance = 0.3;
const int wordBossLetters = 2;
const int wordDayCap = 100;
const int wordOpenLevel = 10;
const int wordShopDays = 3;

/// Letters of one kind melted in Luyện chữ for one letter at random.
const int wordMeltCost = 5;

/// The run on [day]: the event document and its letter set, or null.
(LiveEvent, WordSet)? wordRunOn(String day) {
  for (final e in eventsOn(day)) {
    final w = wordSetById[e.chu];
    if (w != null) return (e, w);
  }
  return null;
}

/// The run whose exchange is open on [day] (its days plus [wordShopDays]).
(LiveEvent, WordSet)? wordShopOn(String day) {
  final open = wordRunOn(day);
  if (open != null) return open;
  for (final e in liveEvents) {
    final w = wordSetById[e.chu];
    if (w == null || e.until.isEmpty) continue;
    if ((e.from.isEmpty || e.from.compareTo(day) <= 0) && dayAfter(e.until, wordShopDays).compareTo(day) >= 0) {
      return (e, w);
    }
  }
  return null;
}

String _dots(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => thouSep);

/// One reward line for [h].
String wordRewardLabel(WordPhrase p, (WordReward, int) r, HeroData h) {
  final (k, n) = r;
  return switch (k) {
    WordReward.gold => tr('{p0} lượng', {'p0': _dots(festGold(h) * n)}),
    WordReward.gems => tr('{n} Ngọc {p0}', {'n': n, 'p0': tr(gemTierNames[festGemTier(h) - 1])}),
    WordReward.stones => tr('{n} Tinh Thạch', {'n': n}),
    WordReward.shards => tr('{n} Mảnh Hoàng Kim', {'n': n}),
    WordReward.iron => tr('{n} Thần Thiết', {'n': n}),
    WordReward.essence => tr('{e} Tinh Hoa', {'e': n}),
    WordReward.pill => '${tr(pillById[wordPill]?.name ?? wordPill)} x$n',
    WordReward.soulPills => tr('{n} Linh Phách Đơn', {'n': n}),
    WordReward.title => tr('Danh hiệu « {fTitle} »', {'fTitle': tr(p.title)}),
  };
}

extension WordEvent on HeroData {
  bool get wordOpenFor => level >= wordOpenLevel || rebirths > 0;

  int wordHave(String letter) => wordLetters[letter] ?? 0;

  /// Moves to run [runId] and day [day]: a new run starts the trade limits
  /// over, a new day the cap from kills.
  void wordRoll(String runId, String day) {
    if (wordRun != runId) {
      wordRun = runId;
      wordTraded.clear();
    }
    if (wordDay != day) {
      wordDay = day;
      wordToday = 0;
    }
  }

  String _pick(WordSet w, math.Random rng) {
    final total = w.letters.values.fold(0, (a, b) => a + b);
    var r = rng.nextInt(total);
    for (final e in w.letters.entries) {
      r -= e.value;
      if (r < 0) return e.key;
    }
    return w.letters.keys.first;
  }

  /// A field kill while a run is on: the letters dropped (none mostly).
  List<String> wordKill({required bool big, required bool boss, required math.Random rng}) {
    if (!wordOpenFor) return const [];
    final day = vnDayKey();
    final run = wordRunOn(day);
    if (run == null) return const [];
    final (e, w) = run;
    wordRoll(e.id, day);
    var n = boss ? wordBossLetters : (rng.nextDouble() < (big ? wordBigChance : wordChance) ? 1 : 0);
    n = math.min(n, math.max(0, wordDayCap - wordToday));
    final got = <String>[];
    for (var i = 0; i < n; i++) {
      final l = _pick(w, rng);
      wordLetters[l] = wordHave(l) + 1;
      got.add(l);
    }
    wordToday += got.length;
    return got;
  }

  int wordTradedOf(WordPhrase p) => wordTraded[p.id] ?? 0;

  /// Letters [p] needs, by letter.
  Map<String, int> wordNeed(WordPhrase p) {
    final need = <String, int>{};
    for (final l in p.letters) {
      need[l] = (need[l] ?? 0) + 1;
    }
    return need;
  }

  bool wordCanTrade(String runId, WordPhrase p) =>
      wordRun == runId &&
      wordTradedOf(p) < p.limit &&
      wordNeed(p).entries.every((e) => wordHave(e.key) >= e.value);

  /// Trades phrase [p] of the open run; the reward lines, empty when not.
  List<String> wordTrade(WordPhrase p, math.Random rng) {
    final day = vnDayKey();
    final shop = wordShopOn(day);
    if (shop == null || !shop.$2.phrases.contains(p)) return const [];
    wordRoll(shop.$1.id, day);
    if (!wordCanTrade(shop.$1.id, p)) return const [];
    wordNeed(p).forEach((l, n) => wordLetters[l] = wordHave(l) - n);
    wordTraded[p.id] = wordTradedOf(p) + 1;
    final lines = <String>[];
    for (final r in p.rewards) {
      final (k, n) = r;
      switch (k) {
        case WordReward.gold:
          gold += festGold(this) * n;
        case WordReward.gems:
          for (var i = 0; i < n; i++) {
            addGem(Gem(Hanh.values[rng.nextInt(5)], festGemTier(this)));
          }
        case WordReward.stones:
          starStones += n;
        case WordReward.shards:
          goldShards += n;
        case WordReward.iron:
          divineIron += n;
        case WordReward.essence:
          essence += n;
        case WordReward.pill:
          this.pills[wordPill] = (this.pills[wordPill] ?? 0) + n;
        case WordReward.soulPills:
          soulPills += n;
        case WordReward.title:
          // Only the first time; later trades still pay the rest.
          if (!seasonTitles.add(p.title)) continue;
      }
      lines.add(wordRewardLabel(p, r, this));
    }
    recompute();
    return lines;
  }

  /// Luyện chữ: [wordMeltCost] of [letter] for one letter of the set at
  /// random (the same weights as drops). The letter got, or null.
  String? wordMelt(String letter, math.Random rng) {
    final shop = wordShopOn(vnDayKey());
    if (shop == null || !shop.$2.letters.containsKey(letter) || wordHave(letter) < wordMeltCost) return null;
    wordLetters[letter] = wordHave(letter) - wordMeltCost;
    final w = shop.$2;
    // Never the same letter back.
    String got;
    do {
      got = _pick(w, rng);
    } while (got == letter);
    wordLetters[got] = wordHave(got) + 1;
    return got;
  }

  List<Object> wordToJson() => [wordRun, wordDay, wordToday, wordLetters, wordTraded];

  void wordFromJson(Object? o) {
    if (o is! List || o.length < 5) return;
    try {
      wordRun = '${o[0]}';
      wordDay = '${o[1]}';
      wordToday = math.max(0, (o[2] as num).toInt());
      (o[3] as Map).forEach((k, v) {
        if (v is num && v > 0) wordLetters['$k'] = v.toInt();
      });
      (o[4] as Map).forEach((k, v) {
        if (v is num) wordTraded['$k'] = v.toInt();
      });
    } catch (_) {}
  }
}
