@Tags(['sim'])
library;

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/arena.dart';
import 'package:kiem_hiep/core/content.dart';
import 'package:kiem_hiep/core/dummy.dart';
import 'package:kiem_hiep/core/gems.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/items.dart';
import 'package:kiem_hiep/core/world.dart';
import 'package:kiem_hiep/core/world_boss.dart';

/// The five sects side by side: same level, same gear, same autopilot.
/// Run: flutter test test/sect_compare_sim_test.dart --run-skipped -t sim
///
/// Gear tiers: 'rare' (rare gear, no gems) and 'end' (legend gear, every
/// socket a bản mệnh gem of tier 6) and 'rb6' (rare gear after six
/// rebirths, 240 more potential points, level 99 only).
///
/// State 2026-11-29 (rare gear, lv99): dummy DPS Hỏa 29.8k, Kim 23.3k, Mộc
/// 23.2k, Thổ 19.0k, Thủy 15.9k; Lôi đài at even power Thủy/Thổ 100%, Kim
/// 90%, Mộc 30%, Hỏa 10%.

const _dt = 1 / 30;

HeroData _hero(Hanh hanh, int level, String tier, int seed) {
  final rb = tier == 'rb6' ? 6 : 0;
  final h = HeroData(name: 'Sim', hanh: hanh);
  final rng = math.Random(level * 7 + seed);
  while (h.level < level) {
    h.gainExp(h.expNeeded.toDouble());
  }
  final rarity = tier == 'end' ? Rarity.legend : Rarity.rare;
  for (final s in Slot.values) {
    final it = makeItem(slot: s, level: level, rarity: rarity, sect: h.sect, rng: rng);
    if (tier == 'end') {
      for (var i = 0; i < it.gems.length; i++) {
        it.gems[i] = Gem(hanh, 6);
      }
    }
    h.addItem(it);
  }
  if (rb > 0) {
    h.rebirths = rb;
    h.freePoints += rb * rebirthPoints;
  }
  h.autoSpend();
  h.autoLearn();
  h.autoEquip();
  h.hpPots = 200;
  h.mpPots = 200;
  h.recompute();
  return h;
}

void _run(World w, double secs, {void Function(GameEvent e)? on}) {
  while (!w.finished && w.time < secs) {
    w.update(_dt);
    for (final e in w.events) {
      on?.call(e);
    }
    w.events.clear();
  }
}

double _dummy(HeroData h) {
  final w = World.dungeon(h, dummyDef(), seed: 3)..auto = true;
  _run(w, dummyTime + 1);
  return w.dummyReport.dps(dummyTime);
}

/// (damage, died) in one Boss Thế Giới run.
(double, bool) _worldBoss(HeroData h, int seed) {
  final w = World.dungeon(h, worldBossDef(DateTime.utc(2026, 11, 30 + seed)), seed: seed)..auto = true;
  var died = false;
  _run(w, worldBossTime + 1, on: (e) {
    if (e.kind == EvKind.heroDied) died = true;
  });
  return (w.bossDamage, died);
}

/// (kills per minute, HP potions per minute, deaths) on the level's map.
(double, double, int) _farm(HeroData h, int seed) {
  var map = maps.first;
  for (final m in maps) {
    if (m.minLv <= h.level && m.minLv < 99) map = m;
  }
  final w = World.field(h, map, seed: seed)..auto = true;
  final k0 = h.kills, p0 = h.hpPots;
  var deaths = 0;
  const secs = 240.0;
  while (w.time < secs) {
    w.update(_dt);
    for (final e in w.events) {
      if (e.kind == EvKind.heroDied) {
        deaths++;
        w.revive();
      }
    }
    w.events.clear();
    if (h.bag.length > 50) {
      h.bag.clear();
    }
    if (h.hpPots < 20) h.hpPots = 200;
  }
  final min = secs / 60;
  final pots = p0 - h.hpPots;
  return ((h.kills - k0) / min, math.max(0, pots) / min, deaths);
}

bool _duel(HeroData h, Hanh rivalHanh, int seed) {
  final rival = ArenaRival(name: 'Đối thủ', hanh: rivalHanh, level: h.level, rebirths: 0, power: h.power);
  final w = World.dungeon(h, arenaDef(rival), seed: seed)..auto = true;
  var won = false;
  while (!w.finished) {
    w.update(_dt);
    for (final e in w.events) {
      if (e.kind == EvKind.cleared) won = true;
    }
    w.events.clear();
  }
  return won;
}

String _pad(Object v, int n) => v.toString().padLeft(n);

void main() {
  test('Five sects compared', () {
    final out = StringBuffer();
    for (final tier in const ['rare', 'end', 'rb6']) {
      for (final lv in tier == 'rb6' ? const [99] : const [50, 75, 99]) {
        out.writeln('\n=== lv$lv · gear $tier ===');
        out.writeln('sect   power   HP     def   atk    crit  dodge |'
            ' dummyDPS  WB dmg  WBdie | kill/m pot/m die | duel%');
        for (final hanh in Hanh.values) {
          final h = _hero(hanh, lv, tier, 1);
          final st = h.stats;
          final power = h.power;
          final dps = _dummy(_hero(hanh, lv, tier, 1));
          var wb = 0.0, wbDie = 0;
          for (var s = 0; s < 3; s++) {
            final (d, died) = _worldBoss(_hero(hanh, lv, tier, 1), s);
            wb += d / 3;
            if (died) wbDie++;
          }
          var kills = 0.0, pots = 0.0, deaths = 0;
          for (var s = 0; s < 2; s++) {
            final (k, p, d) = _farm(_hero(hanh, lv, tier, 1), 11 + s);
            kills += k / 2;
            pots += p / 2;
            deaths += d;
          }
          var wins = 0, n = 0;
          for (final rh in Hanh.values) {
            for (var s = 0; s < 4; s++) {
              if (_duel(_hero(hanh, lv, tier, 1), rh, s * 17 + rh.index)) wins++;
              n++;
            }
          }
          out.writeln('${hanh.label.padRight(5)} ${_pad(power, 7)} ${_pad(st.maxHp.round(), 6)} '
              '${_pad(st.def.round(), 5)} ${_pad(st.atk.round(), 5)} ${_pad((st.crit * 100).round(), 5)}% '
              '${_pad((st.dodge * 100).round(), 4)}% | ${_pad(dps.round(), 8)} ${_pad((wb / 1000).round(), 6)}k '
              '${_pad('$wbDie/3', 5)} | ${_pad(kills.toStringAsFixed(1), 6)} ${_pad(pots.toStringAsFixed(1), 5)} '
              '${_pad(deaths, 3)} | ${_pad((wins * 100 / n).round(), 4)}%');
        }
      }
    }
    // ignore: avoid_print
    print(out);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
