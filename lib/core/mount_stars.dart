import 'hero.dart';
import 'i18n.dart';
import 'mounts.dart';
import 'sects.dart';

/// Thú cưỡi thăng sao + Chuồng thú (1.32.2).
///
/// A mount at [maxMountLevel] climbs five stars for Mã Hồn and gold. Each
/// star lifts its own bonus by [mountStarMul] and its running speed by
/// [mountStarMove]; ★3 opens a second stat ([mountSecond]) that doubles at
/// ★5.
///
/// Chuồng thú: every mount owned counts, ridden or not. Each one at
/// [maxMountLevel] gives [stableHpPerMount] Sinh lực, each star across them
/// all [stableAtkPerStar] Công lực and [stableDefPerStar] Phòng thủ.
///
/// Mã Hồn drop from field bosses of [mountSoulMobLevel] and up and from
/// cleared bí cảnh of that level.
const int maxMountStar = 5;
const mountStarSouls = [40, 80, 140, 220, 320];
const mountStarGold = [1000000, 2000000, 4000000, 6000000, 10000000];
const double mountStarMul = 0.12;
const double mountStarMove = 0.02;

/// Star from which the second stat shows, and the star that doubles it.
const int mountSecondStar = 3;

const double stableHpPerMount = 0.004;
const double stableAtkPerStar = 0.001;
const double stableDefPerStar = 0.001;

const int mountSoulMobLevel = 60;
const int mountSoulRealm = 3;

/// The second stat a mount's main bonus brings at ★3 (doubled at ★5).
(Bonus, double) mountSecond(Bonus main) => switch (main) {
      Bonus.hpPct => (Bonus.defPct, 0.03),
      Bonus.defPct => (Bonus.hpPct, 0.03),
      Bonus.atkPct => (Bonus.critDmg, 0.06),
      Bonus.crit => (Bonus.atkPct, 0.03),
      Bonus.skillDmg => (Bonus.critDmg, 0.06),
      _ => (Bonus.hpPct, 0.03),
    };

String mountBonusName(Bonus b) => switch (b) {
      Bonus.hpPct => tr('Sinh lực'),
      Bonus.defPct => tr('Phòng thủ'),
      Bonus.atkPct => tr('Công lực'),
      Bonus.crit => tr('Chí mạng'),
      Bonus.critDmg => tr('ST chí mạng'),
      Bonus.skillDmg => tr('Uy lực kỹ năng'),
      _ => b.name,
    };

String _pct(double v) => '${(v * 100).toStringAsFixed(1)}%';

extension MountStarDef on MountDef {
  double moveAtStar(int lv, int star) => moveAt(lv) + mountStarMove * star;
  double bonusAtStar(int lv, int star) => bonusAt(lv) * (1 + mountStarMul * star);

  /// The second stat at [star], or null below ★3.
  (Bonus, double)? secondAt(int star) {
    if (star < mountSecondStar) return null;
    final (b, v) = mountSecond(bonus);
    return (b, star >= maxMountStar ? v * 2 : v);
  }

  Map<Bonus, double> bonusesAt(int lv, int star) {
    final out = <Bonus, double>{Bonus.move: moveAtStar(lv, star)};
    out[bonus] = (out[bonus] ?? 0) + bonusAtStar(lv, star);
    final s = secondAt(star);
    if (s != null) out[s.$1] = (out[s.$1] ?? 0) + s.$2;
    return out;
  }

  /// [short]: "Tốc" for the cards, which have two lines for all of it.
  String starText(int lv, int star, {bool short = false}) {
    final s = secondAt(star);
    final mv = (moveAtStar(lv, star) * 100).round();
    return [
      short ? tr('Tốc +{p0}%', {'p0': mv}) : tr('Tốc chạy +{p0}%', {'p0': mv}),
      '${mountBonusName(bonus)} +${_pct(bonusAtStar(lv, star))}',
      if (s != null) '${mountBonusName(s.$1)} +${_pct(s.$2)}',
    ].join(' · ');
  }
}

enum MountStarBlock { notOwned, maxed, level, souls, gold }

extension MountStars on HeroData {
  int mountStar(String id) => (mountStars[id] ?? 0).clamp(0, maxMountStar);

  MountStarBlock? mountStarBlock(MountDef m) {
    final lv = mountLevels[m.id];
    if (lv == null) return MountStarBlock.notOwned;
    final s = mountStar(m.id);
    if (s >= maxMountStar) return MountStarBlock.maxed;
    if (lv < maxMountLevel) return MountStarBlock.level;
    if (mountSouls < mountStarSouls[s]) return MountStarBlock.souls;
    if (gold < mountStarGold[s]) return MountStarBlock.gold;
    return null;
  }

  bool starMount(MountDef m) {
    if (mountStarBlock(m) != null) return false;
    final s = mountStar(m.id);
    mountSouls -= mountStarSouls[s];
    gold -= mountStarGold[s];
    mountStars[m.id] = s + 1;
    recompute();
    return true;
  }

  /// Mounts owned at [maxMountLevel], and stars over all of them.
  (int, int) get stableCounts {
    var full = 0, stars = 0;
    mountLevels.forEach((id, lv) {
      if (lv >= maxMountLevel) full++;
      stars += mountStar(id);
    });
    return (full, stars);
  }

  Map<Bonus, double> get stableBonuses {
    final (full, stars) = stableCounts;
    return {
      if (full > 0) Bonus.hpPct: stableHpPerMount * full,
      if (stars > 0) Bonus.atkPct: stableAtkPerStar * stars,
      if (stars > 0) Bonus.defPct: stableDefPerStar * stars,
    };
  }

  /// Mã Hồn off a felled field boss; how many.
  int rollMountSoul(int mobLevel, bool boss) {
    if (!boss || mobLevel < mountSoulMobLevel) return 0;
    mountSouls += 1;
    return 1;
  }
}
