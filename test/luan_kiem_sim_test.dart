@Tags(['sim'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/luan_kiem.dart';
import 'package:kiem_hiep/core/world.dart';

/// Luận Kiếm on autopilot, every sect, school and week.
/// Run: flutter test test/luan_kiem_sim_test.dart --run-skipped -t sim
void main() {
  test('Luận Kiếm times', () {
    final out = StringBuffer('sect school power hp | week: time (won/runs)\n');
    for (final hanh in Hanh.values) {
      for (var br = 0; br < 2; br++) {
        final of = HeroData(name: 'S', hanh: hanh)
          ..rebirths = 1
          ..branch = br;
        final f = fairHero(of);
        out.write('${hanh.name} $br ${f.power} ${f.stats.maxHp.round()} |');
        for (var week = 1; week <= 5; week++) {
          var won = 0;
          var t = 0.0, best = 999.0, left = 0.0;
          for (var seed = 0; seed < 4; seed++) {
            final w = World.dungeon(fairHero(of), lkDungeon(of, week), seed: seed)..auto = true;
            var end = false;
            while (!w.finished && !end && w.time < lkTime + 2) {
              w.update(1 / 30);
              for (final e in w.events) {
                if (e.kind == EvKind.heroDied) end = true;
                if (e.kind == EvKind.cleared) {
                  won++;
                  t += w.finishTime;
                  if (w.finishTime < best) best = w.finishTime;
                }
              }
              w.events.clear();
            }
            left += w.time;
          }
          out.write(won > 0 ? ' ${(t / won).round()}s/${best.round()} $won/4;' : ' die@${(left / 4).round()} 0/4;');
        }
        out.writeln();
      }
    }
    // ignore: avoid_print
    print(out);
  }, timeout: const Timeout(Duration(minutes: 20)));
}
