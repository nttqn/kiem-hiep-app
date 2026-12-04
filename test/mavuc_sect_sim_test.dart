@Tags(['sim'])
library;

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/content.dart';
import 'package:kiem_hiep/core/dummy.dart';
import 'package:kiem_hiep/core/gems.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/items.dart';
import 'package:kiem_hiep/core/ma_vuc.dart';
import 'package:kiem_hiep/core/world.dart';
import 'package:kiem_hiep/core/world_boss.dart';

/// Endgame sects side by side on autopilot: lv99, six rebirths, legend gear
/// at +[maxPlus] ★5, gems tier 8 either all bản mệnh ('mono') or one of each
/// phase in turn ('mix', closer to real saves).
/// Run: flutter test test/mavuc_sect_sim_test.dart --run-skipped -t sim
/// SECT=hoa to run one sect, GEMS=mono|mix for one gem set.
///
/// 2026-11-30 (old sim, lost): Ma Vực floors Thổ 26.7, Thủy 12.3, Kim 9.3,
/// Mộc 8.7, Hỏa 3.3.

const _dt = 1 / 30;
const _sect = String.fromEnvironment('SECT');
const _gems = String.fromEnvironment('GEMS');
const _probe = String.fromEnvironment('PROBE') == '1';

HeroData heroFor(Hanh hanh, String gems) => _hero(hanh, gems);

HeroData _hero(Hanh hanh, String gems) {
  final h = HeroData(name: 'Sim', hanh: hanh);
  final rng = math.Random(99 + hanh.index);
  while (h.level < 99) {
    h.gainExp(h.expNeeded.toDouble());
  }
  var g = 0;
  for (final s in Slot.values) {
    final it = makeItem(slot: s, level: 99, rarity: Rarity.legend, sect: h.sect, rng: rng)
      ..plus = maxPlus
      ..star = 5;
    for (var i = 0; i < it.gems.length; i++) {
      it.gems[i] = Gem(gems == 'mono' ? hanh : Hanh.values[g++ % 5], maxGemTier);
    }
    h.addItem(it);
  }
  h.rebirths = maxRebirths;
  h.freePoints += maxRebirths * rebirthPoints;
  h.autoSpend();
  h.autoLearn();
  h.autoEquip();
  h.recompute();
  return h;
}

/// (won, why) of one autopilot run.
(bool, String) _run(HeroData h, DungeonDef d, int seed) {
  h.hpPots = 999;
  h.mpPots = 999;
  final w = World.dungeon(h, d, seed: seed)..auto = true;
  var won = false;
  var why = 'time';
  while (!w.finished && w.time < d.timeLimit + 5) {
    w.update(_dt);
    for (final e in List.of(w.events)) {
      if (e.kind == EvKind.cleared) {
        won = true;
        why = 'won';
      }
      if (e.kind == EvKind.heroDied) {
        why = 'died';
        w.giveUp();
      }
    }
    w.events.clear();
  }
  if (_probe) {
    // ignore: avoid_print
    print('  ${d.name} $why t${w.time.round()} hurt ${w.hurtProbe.map((k, v) => MapEntry(k, (v / h.stats.maxHp).toStringAsFixed(1)))}');
  }
  return (won, why);
}

/// Highest floor cleared in [week] (two tries a floor) and how the first
/// failed floor ended.
(int, String) _maVuc(Hanh hanh, String gems, int week) {
  var f = 1, best = 0;
  var why = '';
  while (f < 80) {
    final a = _run(_hero(hanh, gems), maVucFloor(f, week), f * 31 + week);
    final ok = a.$1 || _run(_hero(hanh, gems), maVucFloor(f, week), f * 37 + week).$1;
    if (!ok) {
      why = a.$2;
      break;
    }
    best = f;
    f += f < 15 ? 2 : 1;
  }
  return (best, why);
}

double _dummy(HeroData h) {
  final w = World.dungeon(h, dummyDef(), seed: 3)..auto = true;
  while (!w.finished && w.time < dummyTime + 1) {
    w.update(_dt);
    w.events.clear();
  }
  return w.dummyReport.dps(dummyTime);
}

(double, int) _worldBoss(HeroData h, int seed) {
  final w = World.dungeon(h, worldBossDef(DateTime.utc(2026, 11, 30 + seed)), seed: seed)..auto = true;
  var died = 0;
  while (!w.finished && w.time < worldBossTime + 1) {
    w.update(_dt);
    for (final e in w.events) {
      if (e.kind == EvKind.heroDied) died++;
    }
    w.events.clear();
  }
  return (w.bossDamage, died);
}

void main() {
  test('Ma Vực by sect', () {
    final out = StringBuffer();
    for (final gems in _gems.isEmpty ? const ['mix', 'mono'] : const [_gems]) {
      out.writeln('\n=== lv99 cs6 legend +$maxPlus ★5 gems $gems T$maxGemTier ===');
      out.writeln('sect   power      HP    atk  | dummyDPS  WB dmg | Ma Vực w3..w8 (why)');
      for (final hanh in Hanh.values) {
        if (_sect.isNotEmpty && hanh.name != _sect) continue;
        final h = _hero(hanh, gems);
        final dps = _dummy(_hero(hanh, gems));
        var wb = 0.0;
        var wbDie = 0;
        for (var s = 0; s < worldBossRotation.length; s++) {
          final (d, died) = _worldBoss(_hero(hanh, gems), s);
          wb += d / worldBossRotation.length;
          wbDie += died;
        }
        final floors = [for (final wk in const [3, 4, 5, 6, 7, 8]) _maVuc(hanh, gems, wk)];
        final avg = floors.fold(0, (a, b) => a + b.$1) / floors.length;
        out.writeln('${hanh.label.padRight(5)} ${h.power.toString().padLeft(8)} '
            '${h.stats.maxHp.round().toString().padLeft(7)} ${h.stats.atk.round().toString().padLeft(6)} | '
            '${dps.round().toString().padLeft(8)} ${(wb / 1e6).toStringAsFixed(2).padLeft(6)}M d$wbDie | '
            '${avg.toStringAsFixed(1).padLeft(5)}  ${floors.map((e) => '${e.$1}${e.$2.isEmpty ? '' : '/${e.$2}'}').join(' ')}');
      }
    }
    // ignore: avoid_print
    print(out);
  }, timeout: const Timeout(Duration(minutes: 60)));
}
