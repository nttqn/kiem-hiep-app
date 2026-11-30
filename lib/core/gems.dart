import 'dart:math' as math;

import 'hanh.dart';
import 'items.dart';
import 'sects.dart';
import 'i18n.dart';

/// Ngũ hành gems: socketed into gear, one stat each. Monsters drop tiers up
/// to [maxDropTier]; Tiên and Thánh come only from fusing and the tower.
const int maxGemTier = 8;
const int maxDropTier = 5;

/// The best tier any reward pays (towers, bosses, mail…); Thiên (8, 1.9.0)
/// comes only from fusing three Thánh with a Hung Thú Tinh Phách.
const int maxRewardGemTier = 7;
const gemTierNames = ['Thô', 'Hoàn', 'Tinh', 'Bảo', 'Thần', 'Tiên', 'Thánh', 'Thiên'];

/// Tinh Phách a fuse into tier [tier] + 1 takes besides the three gems.
int fuseSouls(int tier) => tier + 1 >= 8 ? 1 : 0;

/// How strong a gem of [tier] is, in tier units: Thiên counts as 9.5.
double gemPower(int tier) => tier >= 8 ? 9.5 : tier.toDouble();

class Gem {
  const Gem(this.hanh, this.tier);
  final Hanh hanh;

  /// 1..[maxGemTier].
  final int tier;

  String get key => '${hanh.index}:$tier';
  String get name => tr('{hanhLabel} Ngọc {p0}', {'hanhLabel': tr(hanh.label), 'p0': tr(gemTierNames[tier - 1])});

  static Gem? parse(Object? key) {
    if (key is! String) return null;
    final p = key.split(':');
    if (p.length != 2) return null;
    final h = int.tryParse(p[0]), t = int.tryParse(p[1]);
    if (h == null || t == null || h < 0 || h > 4 || t < 1 || t > maxGemTier) return null;
    return Gem(Hanh.values[h], t);
  }

  @override
  bool operator ==(Object other) => other is Gem && other.hanh == hanh && other.tier == tier;

  @override
  int get hashCode => key.hashCode;
}

/// Gems of the hero's own phase (bản mệnh) are half again as strong.
const double banMenhBonus = 1.5;

/// Crit damage a Mộc gem adds per tier unit, beside its chí mạng (after
/// 1.28.1). Its chí mạng alone was spent once a hero reached the 60% cap
/// (past it each 1% is only 0.5% crit damage): fully socketed at level 99
/// a Bách Độc Môn hero dealt 2.0M on Boss Thế Giới against Kim's 7.3M,
/// Hỏa's 6.7M and Thổ's 5.1M. With it 5.1M. Uy lực độc was tried first
/// and did nothing: poison is about 6% of the sect's damage.
const double mocGemCritDmg = 0.03;

/// Uy lực kỹ năng a Thủy gem adds per tier unit (after 1.28.1; was 0.01).
/// Bích Thủy Am, whose damage is nearly all skills, fully socketed at
/// level 99 dealt 2.66M on Boss Thế Giới against Kim's and Hỏa's 7.35M and
/// Mộc's 4.9M (its gem reworked the same day). With 0.03, 4.94M.
///
/// That made it the best gem for every sect (a Bách Độc Môn lv99 hero with
/// 31 Thiên sockets: all Thủy 12.2M lực chiến against all Kim's 7.3M, twice
/// the damage), so 1.30.0 gives 0.018 and Bích Thủy Am alone keeps its 0.045
/// through [thuyGemOwn].
const double thuyGemSkillDmg = 0.018;

/// What a Bích Thủy Am hero multiplies the skill power of Thủy gems by, in
/// place of [banMenhBonus].
const double thuyGemOwn = 2.5;

/// What a gem gives a hero of its own phase ([banMenh]) or another.
Map<Bonus, double> gemGives(Gem g, {required bool banMenh}) {
  final e = gemEffect(g);
  if (!banMenh) return e;
  return {
    for (final k in e.keys) k: e[k]! * (g.hanh == Hanh.thuy && k == Bonus.skillDmg ? thuyGemOwn : banMenhBonus),
  };
}

/// Vòng Ngũ Hành (1.30.0): every full set of five gems, one of each phase,
/// multiplies attack and HP in the end, by this for Thiên gems and less for
/// a lower one (the set counts as its lowest gem). Makes all five phases
/// worth a socket; until then nothing but Kim, Thủy and Hỏa was.
const double ringBonus = 0.07;
const int ringMax = 6;

/// Full sets among [gems] and what they add.
(int, double) ngoRing(Iterable<Gem?> gems) {
  final by = [for (var i = 0; i < Hanh.values.length; i++) <int>[]];
  for (final g in gems) {
    if (g != null) by[g.hanh.index].add(g.tier);
  }
  for (final l in by) {
    l.sort((a, b) => b - a);
  }
  final n = by.fold(ringMax, (m, l) => l.length < m ? l.length : m);
  var sum = 0.0;
  for (var k = 0; k < n; k++) {
    sum += ringBonus * by.map((l) => gemPower(l[k])).reduce((a, b) => a < b ? a : b) / gemPower(maxGemTier);
  }
  return (n, sum);
}

String ringText((int, double) ring) => tr('Vòng Ngũ Hành {n}/{max}: +{p}%',
    {'n': ring.$1, 'max': ringMax, 'p': (ring.$2 * 100).toStringAsFixed(1)});

/// What one gem adds, before the bản mệnh multiplier.
Map<Bonus, double> gemEffect(Gem g) {
  final t = gemPower(g.tier);
  return switch (g.hanh) {
    Hanh.kim => {Bonus.atkPct: 0.025 * t},
    Hanh.moc => {Bonus.crit: 0.008 * t, Bonus.critDmg: mocGemCritDmg * t},
    Hanh.thuy => {Bonus.mpPct: 0.04 * t, Bonus.skillDmg: thuyGemSkillDmg * t},
    Hanh.hoa => {Bonus.critDmg: 0.05 * t},
    Hanh.tho => {Bonus.hpPct: 0.03 * t},
  };
}

/// Short description of a gem's effect for the UI.
String gemEffectText(Gem g, {bool banMenh = false}) {
  String pct(double v) => '+${(v * 100).toStringAsFixed(v * 100 < 10 ? 1 : 0)}%';
  final e = gemGives(g, banMenh: banMenh);
  return switch (g.hanh) {
    Hanh.kim => tr('Công lực {p0}', {'p0': pct(e[Bonus.atkPct]!)}),
    Hanh.moc => tr('Chí mạng {p0}, ST chí mạng {p1}', {'p0': pct(e[Bonus.crit]!), 'p1': pct(e[Bonus.critDmg]!)}),
    Hanh.thuy => tr('Nội lực {p0}, uy lực kỹ năng {p1}', {'p0': pct(e[Bonus.mpPct]!), 'p1': pct(e[Bonus.skillDmg]!)}),
    Hanh.hoa => tr('ST chí mạng {p0}', {'p0': pct(e[Bonus.critDmg]!)}),
    Hanh.tho => tr('Sinh lực {p0}', {'p0': pct(e[Bonus.hpPct]!)}),
  };
}

/// Sockets an item has, by rarity.
int socketsFor(Rarity r) => const [0, 1, 2, 2, 3][r.index];

/// Set bonus for the number of different phases socketed across worn gear.
Map<Bonus, double> setBonus(int distinct) {
  if (distinct >= 5) return {Bonus.atkPct: 0.08, Bonus.hpPct: 0.08};
  if (distinct >= 3) return {Bonus.atkPct: 0.03, Bonus.hpPct: 0.03};
  return const {};
}

String setBonusText(int distinct) {
  if (distinct >= 5) return tr('Ngũ Hành Viên Mãn: công lực +8%, sinh lực +8%');
  if (distinct >= 3) return tr('Tam Hành Hội Tụ: công lực +3%, sinh lực +3%');
  return tr('Khảm đủ 3 hệ khác nhau để kích hoạt Tam Hành Hội Tụ');
}

/// Gold to fuse three tier-[tier] gems into one of the next tier.
int fuseCost(int tier) => 300 * tier * tier;

/// Tier of a gem dropped by a monster of [level]; bosses one higher.
int dropTier(int level, {bool boss = false}) =>
    math.min(maxDropTier, 1 + level ~/ 20 + (boss ? 1 : 0));

/// Chance a normal monster drops a gem.
const double gemDropChance = 0.025;
