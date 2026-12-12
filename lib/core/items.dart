import 'dart:math' as math;

import 'gems.dart';
import 'sects.dart';
import 'i18n.dart';

enum Slot { weapon, hat, armor, belt, boots, amulet, ring }

extension SlotInfo on Slot {
  String get label => const [
        'Vũ khí',
        'Nón',
        'Áo',
        'Đai lưng',
        'Hài',
        'Ngọc bội',
        'Nhẫn',
      ][index];
}

enum Rarity { common, fine, rare, epic, legend }

extension RarityInfo on Rarity {
  String get label =>
      const ['Thường', 'Tinh xảo', 'Quý', 'Hiếm', 'Truyền thuyết'][index];

  int get color => const [
        0xFFE8E2D4,
        0xFF5AA9F0,
        0xFFF0C24B,
        0xFFB57BF0,
        0xFFFF8A3D,
      ][index];

  double get baseMul => const [1.0, 1.15, 1.3, 1.5, 1.8][index];
  int get affixes => index;
}

/// Everything an item can carry.
enum Stat { str, dex, vit, ene, hp, mp, atk, def, crit, critDmg, dodge, aspd, move }

extension StatInfo on Stat {
  String get label => const [
        'Sức mạnh',
        'Thân pháp',
        'Sinh khí',
        'Nội công',
        'Sinh lực',
        'Nội lực',
        'Công lực',
        'Phòng thủ',
        'Chí mạng',
        'ST chí mạng',
        'Né tránh',
        'Tốc đánh',
        'Tốc chạy',
      ][index];

  bool get isPercent =>
      this == Stat.crit ||
      this == Stat.critDmg ||
      this == Stat.dodge ||
      this == Stat.aspd;

  String format(double v) => isPercent
      ? '+${(v * 100).toStringAsFixed(1)}%'
      : '+${v.round()}';
}

class Item {
  Item({
    required this.slot,
    required this.level,
    required this.rarity,
    required this.base,
    required this.bonus,
    required this.name,
    this.plus = 0,
    this.set = '',
    this.star = 0,
    this.extraSockets = 0,
    this.glow = 0,
    this.tien = 0,
    this.locked = false,
    this.uid = 0,
    List<Gem?>? gems,
  }) : gems = List<Gem?>.generate(socketsFor(rarity) + extraSockets,
            (i) => gems != null && i < gems.length ? gems[i] : null);

  final Slot slot;
  final int level;
  final Rarity rarity;
  final Map<Stat, double> base;
  final Map<Stat, double> bonus;
  final String name;

  /// Cường hóa level, 0..[maxPlus].
  int plus;

  /// Socketed ngũ hành gems; length is the item's socket count.
  final List<Gem?> gems;

  /// Hoàng Kim set id, '' for an ordinary item.
  final String set;

  /// Thăng Tinh stars (1.8.0), 0..[maxStar], for a +[maxPlus] item.
  int star;

  /// Sockets drilled past the rarity's own (1.8.0): one at ★3, one at ★5.
  int extraSockets;

  /// Khai Quang level of a Hoàng Kim piece (1.9.0), 0..[maxGlow].
  int glow;

  /// Tiên khí phẩm (1.13.0), 0..[maxTien]: forged by a hero in Ngộ Đạo.
  int tien;

  /// Khóa (1.15.0): never sold, by hand, in bulk or by a full bag.
  bool locked;

  /// Bộ trang bị (1.27.0): the hero's own number for this piece, given the
  /// first time it goes into a saved set (0: none yet).
  int uid;

  bool get golden => set.isNotEmpty;

  /// What enhancement, stars and Khai Quang multiply the base stats by.
  double get baseMul =>
      (1 + 0.1 * plus) * starMul(star) * (1 + glowPct(glow)) * (1 + tienBasePct * tien);
  int get color => golden ? goldItemColor : rarity.color;
  String get rarityLabel => golden ? tr('Hoàng Kim') : tr(rarity.label);

  String get title =>
      '${plus > 0 ? '${tr(name)} +$plus' : tr(name)}${star > 0 ? ' ${'★' * star}' : ''}${tien > 0 ? tr(' · Tiên {tien}', {'tien': tien}) : ''}';

  /// Every stat this item gives right now, base scaled by enhancement and
  /// stars.
  Map<Stat, double> get totals {
    final out = <Stat, double>{};
    final mul = baseMul;
    base.forEach((k, v) => out[k] = (out[k] ?? 0) + v * mul);
    bonus.forEach((k, v) => out[k] = (out[k] ?? 0) + v);
    return out;
  }

  int get sellPrice =>
      ((3 + level * 1.2) * (1 + rarity.index * 1.2) * (1 + plus * 0.3) * (golden ? 3 : 1)).round();

  /// A rough single number for "is this better", used by auto-equip.
  double get score {
    var s = 0.0;
    totals.forEach((k, v) => s += v * statWeight(k));
    return s;
  }

  Map<String, dynamic> toJson() => {
        's': slot.index,
        'l': level,
        'r': rarity.index,
        'p': plus,
        if (star > 0) 'a': star,
        if (extraSockets > 0) 'e': extraSockets,
        if (glow > 0) 'o': glow,
        if (tien > 0) 'q': tien,
        if (locked) 'z': 1,
        if (uid > 0) 'u': uid,
        'n': name,
        if (golden) 'k': set,
        if (gems.any((g) => g != null)) 'g': [for (final g in gems) g?.key],
        'b': {for (final e in base.entries) '${e.key.index}': e.value},
        'x': {for (final e in bonus.entries) '${e.key.index}': e.value},
      };

  static Item fromJson(Map<String, dynamic> m) {
    Map<Stat, double> stats(Object? o) {
      final out = <Stat, double>{};
      if (o is Map) {
        o.forEach((k, v) {
          final i = int.tryParse('$k') ?? -1;
          if (i >= 0 && i < Stat.values.length && v is num) {
            out[Stat.values[i]] = v.toDouble();
          }
        });
      }
      return out;
    }

    final slot = Slot.values[(m['s'] as int).clamp(0, Slot.values.length - 1)];
    final level = (m['l'] as int).clamp(1, 99);
    // An edited save (1.8.3: a level-2 sword carrying 999,999,999 attack)
    // keeps its item, but no line above what the game can roll for it.
    final base = stats(m['b'])
      ..updateAll((s, v) => math.min(v, maxBaseStat(slot, s, level)));
    final bonus = stats(m['x'])
      ..updateAll((s, v) => math.min(v, maxAffixStat(s, level)));
    return Item(
      slot: slot,
      level: level,
      rarity:
          Rarity.values[(m['r'] as int).clamp(0, Rarity.values.length - 1)],
      plus: (m['p'] as int? ?? 0).clamp(0, maxPlus),
      star: (m['a'] as int? ?? 0).clamp(0, maxStar),
      extraSockets: (m['e'] as int? ?? 0).clamp(0, 2),
      glow: (m['k'] is String ? (m['o'] as int? ?? 0) : 0).clamp(0, maxGlow),
      tien: (m['q'] as int? ?? 0).clamp(0, maxTien),
      locked: m['z'] == 1,
      uid: (m['u'] as num?)?.toInt() ?? 0,
      gems: [for (final g in (m['g'] as List? ?? const [])) Gem.parse(g)],
      name: m['n'] as String,
      set: m['k'] as String? ?? '',
      base: base,
      bonus: bonus,
    );
  }
}

const int maxPlus = 10;

/// Tiên khí (1.13.0): phẩm a worn piece can be forged to, and the base-stat
/// gain of each (+45% at the ninth).
const int maxTien = 9;
const double tienBasePct = 0.05;

/// Thăng Tinh (1.8.0): stars a +[maxPlus] item can rise, and the base-stat
/// gain of each. Tinh Hồn (1.24.0) adds ★6-★10 for the top players, each
/// worth [starHighPct] (★10: +50% base, was +30% at ★5).
const int maxStar = 10;
const int starLowMax = 5;
const double starBasePct = 0.06;
const double starHighPct = 0.04;

/// The colour of ★6-★10.
const int starHighColor = 0xFFFF5A4A;

/// What [star] stars multiply an item's base stats by.
double starMul(int star) =>
    1 + starBasePct * math.min(star, starLowMax) + starHighPct * math.max(0, star - starLowMax);

/// The base-stat gain of the star after [star].
double nextStarPct(int star) => star < starLowMax ? starBasePct : starHighPct;

/// Khai Quang (1.9.0): a Hoàng Kim piece's base stats rise by these shares
/// at levels 1-5, so its 2.1x over a common piece reaches 2.6x. Levels 6-10
/// add 4% each, for heroes of the [glowHighRebirths]th rebirth: top players
/// had a whole set at 5 and nothing left to raise with their shards.
const int maxGlow = 10;
const int glowLowMax = 5;
const int glowHighRebirths = 4;
const _glowPct = [0.0, 0.04, 0.08, 0.13, 0.18, 0.24, 0.28, 0.32, 0.36, 0.40, 0.44];
double glowPct(int glow) => _glowPct[glow.clamp(0, maxGlow)];

/// The best an extra line of [s] can roll on a level-[l] item (1.2x the
/// base); Tinh Luyện (1.9.0) raises a Hoàng Kim line to it.
double maxRollStat(Stat s, int l) => _roundStat(s, _affixBase(s, l) * 1.2);

/// Hoàng Kim items' colour, above Truyền thuyết.
const int goldItemColor = 0xFFFFD34A;

/// How much one unit of each stat is worth, roughly in attack points.
double statWeight(Stat s) => switch (s) {
      Stat.str || Stat.dex || Stat.vit || Stat.ene => 1.6,
      Stat.hp => 0.12,
      Stat.mp => 0.1,
      Stat.atk => 1.0,
      Stat.def => 0.8,
      Stat.crit => 120,
      Stat.critDmg => 60,
      Stat.dodge => 120,
      Stat.aspd => 120,
      Stat.move => 0.6,
    };

/// Base stats of a [slot] item at item level [l], before rarity.
Map<Stat, double> slotBase(Slot slot, int l) => switch (slot) {
      Slot.weapon => {Stat.atk: 6 + 3.2 * l},
      Slot.hat => {Stat.def: 2 + 0.9 * l, Stat.hp: 10 + 5.0 * l},
      Slot.armor => {Stat.def: 4 + 1.6 * l, Stat.hp: 20 + 8.0 * l},
      Slot.belt => {Stat.hp: 18 + 10.0 * l},
      Slot.boots => {Stat.def: 2 + 0.7 * l, Stat.move: 6 + 0.25 * l},
      Slot.amulet => {Stat.mp: 10 + 4.0 * l, Stat.atk: 3 + 1.2 * l},
      Slot.ring => {Stat.atk: 3 + 1.4 * l, Stat.crit: 0.01 + 0.0004 * l},
    };

/// An average extra line of [s] at item level [l].
double _affixBase(Stat s, int l) => switch (s) {
      Stat.str || Stat.dex || Stat.vit || Stat.ene => 2 + 0.35 * l,
      Stat.hp => 12 + 6.0 * l,
      Stat.mp => 6 + 3.0 * l,
      Stat.atk => 2 + 1.1 * l,
      Stat.def => 2 + 0.9 * l,
      Stat.crit => 0.015 + 0.0005 * l,
      Stat.critDmg => 0.05 + 0.002 * l,
      Stat.dodge => 0.01 + 0.0004 * l,
      Stat.aspd => 0.02 + 0.0006 * l,
      Stat.move => 5 + 0.15 * l,
    };

/// The most an extra line of [s] can be on a level-[l] item: rolls reach
/// 1.2x [_affixBase] (refining and reforging keep that), with slack.
double maxAffixStat(Stat s, int l) => _affixBase(s, l) * 1.25 + (s.isPercent ? 0.002 : 1);

/// The most a base stat of [s] can be on a level-[l] [slot] item: the
/// slot's base times the best multiplier (Hoàng Kim's 2.1), with slack.
/// A stat the slot has no base for may not appear at all.
double maxBaseStat(Slot slot, Stat s, int l) {
  final b = slotBase(slot, l)[s];
  if (b == null) return 0;
  return b * 2.2 + (s.isPercent ? 0.002 : 1);
}

double _roundStat(Stat s, double v) => s.isPercent ? (v * 1000).round() / 1000 : v.roundToDouble();

double _affixValue(Stat s, int l, math.Random r) =>
    _roundStat(s, _affixBase(s, l) * (0.6 + r.nextDouble() * 0.6));

/// Extra lines rolled at level [from], kept as good relative to level [to].
Map<Stat, double> rescaleAffixes(Map<Stat, double> lines, int from, int to) =>
    lines.map((k, v) => MapEntry(k, _roundStat(k, v * _affixBase(k, to) / _affixBase(k, from))));

/// Material names by level band, used as the first word of an item name.
const _tiers = [
  'Thiết',
  'Thanh Đồng',
  'Tinh Cương',
  'Hàn Ngọc',
  'Huyền Thiết',
  'Long Văn',
  'Thiên Tinh',
  'Hỗn Nguyên',
  'Thái Cực',
  'Tiên Thiên',
];

String tierName(int level) =>
    _tiers[(level ~/ 10).clamp(0, _tiers.length - 1)];

String slotNoun(Slot slot, SectDef sect) => switch (slot) {
      Slot.weapon => sect.weaponName,
      Slot.hat => 'Mão',
      Slot.armor => 'Chiến Bào',
      Slot.belt => 'Yêu Đái',
      Slot.boots => 'Hài',
      Slot.amulet => 'Ngọc Bội',
      Slot.ring => 'Giới Chỉ',
    };

/// The names a Truyền thuyết piece is forged under (Truyền thuyết phổ,
/// 1.26.0, collects each one in every slot).
const legendNames = [
  'Bá Vương',
  'Kinh Hồng',
  'Thiên Cơ',
  'Phong Vân',
  'Lăng Tiêu',
  'Vô Song',
];

Item makeItem({
  required Slot slot,
  required int level,
  required Rarity rarity,
  required SectDef sect,
  required math.Random rng,
}) {
  final base = slotBase(slot, level)
      .map((k, v) => MapEntry(k, k.isPercent
          ? (v * rarity.baseMul * 1000).round() / 1000
          : (v * rarity.baseMul).roundToDouble()));
  final pool = List<Stat>.of(Stat.values)..shuffle(rng);
  final bonus = <Stat, double>{};
  for (final s in pool.take(rarity.affixes)) {
    bonus[s] = _affixValue(s, level, rng);
  }
  var name = '${tierName(level)} ${slotNoun(slot, sect)}';
  if (rarity == Rarity.legend) {
    name = '${legendNames[rng.nextInt(legendNames.length)]} '
        '${slotNoun(slot, sect)}';
  }
  return Item(
    slot: slot,
    level: level,
    rarity: rarity,
    base: base,
    bonus: bonus,
    name: name,
  );
}

/// Which of [legendNames] a Truyền thuyết piece bears, -1 for any other
/// piece (Hoàng Kim ones included).
int legendNameOf(Item it) {
  if (it.rarity != Rarity.legend || it.golden) return -1;
  for (var i = 0; i < legendNames.length; i++) {
    if (it.name.startsWith('${legendNames[i]} ')) return i;
  }
  return -1;
}

/// Tẩy luyện: gold to reroll [it]'s extra lines keeping [locks] of them.
int refineCost(Item it, int locks) =>
    ((300 + it.level * 60) * (1 + it.rarity.index * 0.5) * (1 + locks * 1.5)).round();

/// Rerolls every extra line of [it] not in [locked]: new stats (never a
/// duplicate of a kept one) with fresh values for the item's level; with
/// [prefer] (Tẩy luyện định hướng, 1.18.0), stats from it come first.
void rerollAffixes(Item it, Set<Stat> locked, math.Random rng, {Set<Stat>? prefer}) {
  final n = it.bonus.length;
  it.bonus.removeWhere((k, _) => !locked.contains(k));
  final free = Stat.values.where((s) => !it.bonus.containsKey(s)).toList()..shuffle(rng);
  final pool = prefer == null
      ? free
      : [...free.where(prefer.contains), ...free.where((s) => !prefer.contains(s))];
  for (final s in pool.take(n - it.bonus.length)) {
    it.bonus[s] = _affixValue(s, it.level, rng);
  }
}

/// Rarity of a random drop. Bosses never drop below [Rarity.rare].
Rarity rollRarity(math.Random r, {bool boss = false}) {
  final x = r.nextDouble();
  if (boss) {
    if (x < 0.12) return Rarity.legend;
    if (x < 0.5) return Rarity.epic;
    return Rarity.rare;
  }
  if (x < 0.005) return Rarity.legend;
  if (x < 0.03) return Rarity.epic;
  if (x < 0.13) return Rarity.rare;
  if (x < 0.42) return Rarity.fine;
  return Rarity.common;
}

/// Gold and success chance of enhancing an item from [plus] to plus+1.
int enhanceCost(Item it) =>
    ((20 + it.level * 8) * (1 + it.plus * 0.6) * (1 + it.rarity.index * 0.3))
        .round();

double enhanceChance(int plus) =>
    const [1.0, 1.0, 0.95, 0.9, 0.8, 0.7, 0.6, 0.5, 0.4, 0.3][plus];

/// Heal potions restore a share of max HP/MP, so one kind works at every
/// level; the price follows the hero's level.
const double potionHeal = 0.35;
const double potionCooldown = 2.5;
int potionPrice(int heroLevel) => 8 + heroLevel * 2;
