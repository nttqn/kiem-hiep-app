import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/content.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/world.dart';

import 'v130_realm_test.dart' show geared;

/// Phi Đao Thuật: the side knives pick their own targets instead of flying
/// past a lone far one.
void main() {
  (World, List<Mob>) start(List<(double, double)> at, {int count = 0}) {
    final h = geared(99, Hanh.moc);
    h.skillLv[0] = 5;
    h.recompute();
    final w = World.field(h, maps.last, seed: 3);
    for (var i = 0; i < 300 && w.mobs.length < at.length; i++) {
      w.update(1 / 30);
    }
    final ms = w.mobs.take(at.length).toList();
    w.mobs.removeWhere((m) => !ms.contains(m));
    w.projs.clear();
    w.player
      ..x = w.width / 2
      ..y = w.height / 2
      ..aimX = 1
      ..aimY = 0;
    for (var i = 0; i < ms.length; i++) {
      ms[i]
        ..maxHp = 1e12
        ..hp = 1e12
        ..x = w.player.x + at[i].$1
        ..y = w.player.y + at[i].$2;
    }
    w.target = ms.first;
    return (w, ms);
  }

  Map<Mob, int> hits(World w, List<Mob> ms) {
    final pos = [for (final m in ms) (m.x, m.y)];
    w.input.skills.add(0);
    w.update(1 / 60);
    final volley = w.projs.firstWhere((p) => p.fx == 'knife').volley!;
    expect([for (final p in w.projs) if (p.fx == 'knife') p].length, 3);
    for (var i = 0; i < 60; i++) {
      for (var k = 0; k < ms.length; k++) {
        ms[k]
          ..x = pos[k].$1
          ..y = pos[k].$2;
      }
      w.update(1 / 60);
    }
    return {for (final m in ms) m: volley[m.uid] ?? 0};
  }

  test('all three land on a lone target, near or far', () {
    for (final d in const [80.0, 200.0, 300.0]) {
      final (w, ms) = start([(d, 0)]);
      expect(hits(w, ms)[ms[0]], 3, reason: 'at $d');
    }
  });

  test('with others beside it, each knife takes its own', () {
    final (w, ms) = start(const [(280, 0), (260, 95), (260, -95)]);
    expect(hits(w, ms).values, everyElement(1));
  });

  test('a monster behind the hero draws no knife', () {
    final (w, ms) = start(const [(280, 0), (-200, 0)]);
    final h = hits(w, ms);
    expect(h[ms[0]], 3);
    expect(h[ms[1]], 0);
  });
}
