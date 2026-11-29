@Tags(['sim'])
library;

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/arena.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/items.dart';
import 'package:kiem_hiep/core/world.dart';

/// Lôi đài by sect: the hero's sect (rows) against the challenger's
/// (columns), at even lực chiến, on autopilot.
/// Run: flutter test test/arena_matrix_sim_test.dart --run-skipped -t sim

HeroData _hero(Hanh hanh, int level) {
  final h = HeroData(name: 'Sim', hanh: hanh);
  final rng = math.Random(level * 7 + 1);
  while (h.level < level) {
    h.gainExp(h.expNeeded.toDouble());
  }
  for (final s in Slot.values) {
    h.addItem(makeItem(slot: s, level: level, rarity: Rarity.rare, sect: h.sect, rng: rng));
  }
  h.autoSpend();
  h.autoLearn();
  h.autoEquip();
  h.hpPots = 50;
  h.mpPots = 50;
  h.recompute();
  return h;
}

/// (won, seconds, the loser's HP share left for the winner's side).
(bool, double, double) _duel(HeroData h, Hanh rh, int seed) {
  final rival = ArenaRival(name: 'Đối thủ', hanh: rh, level: h.level, rebirths: 0, power: h.power);
  final w = World.dungeon(h, arenaDef(rival), seed: seed)..auto = true;
  var won = false;
  while (!w.finished) {
    w.update(1 / 30);
    for (final e in w.events) {
      if (e.kind == EvKind.cleared) won = true;
    }
    w.events.clear();
  }
  final left = won ? w.player.hp / w.player.maxHp : (w.boss == null ? 0.0 : w.boss!.hp / w.boss!.maxHp);
  return (won, w.finishTime, left);
}

void main() {
  test('Lôi đài sect matrix', () {
    final out = StringBuffer();
    for (final lv in const [50, 75, 99]) {
      out.writeln('\n=== lv$lv (win% vs Kim Mộc Thủy Hỏa Thổ | all | avg s | hp left when won / rival left when lost)');
      for (final hh in Hanh.values) {
        final row = StringBuffer(hh.label.padRight(5));
        var all = 0, n = 0;
        var secs = 0.0, wonLeft = 0.0, lostLeft = 0.0;
        var nw = 0, nl = 0;
        for (final rh in Hanh.values) {
          var w = 0;
          for (var s = 0; s < 6; s++) {
            final (won, t, left) = _duel(_hero(hh, lv), rh, s * 13 + rh.index * 3 + 1);
            if (won) {
              w++;
              nw++;
              wonLeft += left;
            } else {
              nl++;
              lostLeft += left;
            }
            secs += t;
            n++;
          }
          all += w;
          row.write(' ${(w * 100 / 6).round().toString().padLeft(4)}');
        }
        row.write(' | ${(all * 100 / n).round().toString().padLeft(3)}% | ${(secs / n).toStringAsFixed(0)}s'
            ' | ${nw == 0 ? '-' : (wonLeft / nw * 100).round()}% / ${nl == 0 ? '-' : (lostLeft / nl * 100).round()}%');
        out.writeln(row);
      }
    }
    // ignore: avoid_print
    print(out);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
