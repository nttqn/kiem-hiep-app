import 'dart:math' as math;

import 'content.dart';
import 'hero.dart';
import 'i18n.dart';
import 'tam_ma.dart';

/// Quét (1.32.2). A Play review: "every fight means going in and out again;
/// I've passed the stage and still can't sweep it… my power is far above
/// Tâm Ma's and fighting is a waste of time".
///
/// * A regular dungeon cleared with 3 stars pays a 3-star clear at once and
///   counts for the daily quest, Sư môn and Năng động, [dungeonSweepsPerDay]
///   times a day (its clears are otherwise unlimited, so a sweep needs a
///   cap or it would be an EXP button). Monsters' own drops are not given.
/// * An Ác Mộng cleared with 3 stars sweeps on the day's paid clears.
/// * Tâm Ma climbs at once through every floor whose shadow is at most
///   [tamMaSweepShare] of the hero's lực chiến, with each floor's first-clear
///   reward, and costs no try.
const int dungeonSweepsPerDay = 10;
const double tamMaSweepShare = 0.7;

extension Sweep on HeroData {
  void sweepRollDay(String day) {
    if (sweepDay == day) return;
    sweepDay = day;
    sweeps = 0;
  }

  int sweepsLeft(String day) {
    sweepRollDay(day);
    return math.max(0, dungeonSweepsPerDay - sweeps);
  }

  /// Whether regular dungeon [d] may be swept now.
  bool canSweepDungeon(DungeonDef d, String day) =>
      (dungeonStars[d.id] ?? 0) >= 3 && level >= d.level - 2 && sweepsLeft(day) > 0;

  /// A 3-star clear of [d] without the fight; the lines for the result.
  List<String> sweepDungeon(DungeonDef d, math.Random rng, String day) {
    if (!canSweepDungeon(d, day)) return const [];
    sweeps++;
    final lines = dungeonReward(d, 3, rng);
    onDungeonClear(d.id, 3, rng);
    return lines;
  }

  /// Whether Ác Mộng [d] may be swept: 3 stars and a paid clear left today.
  bool canSweepNightmare(DungeonDef d, String day) {
    nmRollDay(day);
    return (nmStars[d.id] ?? 0) >= 3 && nmRunsLeft > 0;
  }

  List<String> sweepNightmare(DungeonDef d, math.Random rng, String day) {
    if (!canSweepNightmare(d, day)) return const [];
    return nightmareReward(d, 3, rng, day: day);
  }

  /// The highest Tâm Ma floor a sweep reaches; 0 when the next shadow is
  /// already too strong.
  int get tamMaSweepTo {
    final cap = power * tamMaSweepShare;
    var f = tmBest;
    while (tamMaPower(f + 1) <= cap) {
      f++;
    }
    return f > tmBest ? f : 0;
  }

  /// Clears every floor up to [tamMaSweepTo] with their first-clear rewards,
  /// summed up in the lines returned.
  List<String> tamMaSweep(math.Random rng) {
    final to = tamMaSweepTo;
    if (to == 0) return const [];
    final from = tmBest + 1;
    final s0 = starStones, g0 = gold, b0 = beastSouls;
    // Each floor's lines are Tinh Thạch, lượng, then a gem every fifth
    // floor and a Tinh Phách every tenth: keep the gems, sum the rest.
    final soul = tr('+1 Hung Thú Tinh Phách');
    final gems = <String>[];
    for (var f = from; f <= to; f++) {
      gems.addAll(tamMaResult(true, f, rng).skip(2).where((l) => l != soul));
    }
    return [
      tr('Quét tầng {from}-{to}', {'from': from, 'to': to}),
      tr('+{stones} Tinh Thạch', {'stones': starStones - s0}),
      tr('+{p0} lượng', {'p0': fmtThousands(gold - g0)}),
      if (beastSouls > b0) tr('+{n} Hung Thú Tinh Phách', {'n': beastSouls - b0}),
      ...gems,
    ];
  }
}
