import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/world.dart';
import 'package:kiem_hiep/core/world_boss.dart';

import 'v130_realm_test.dart' show geared;

/// Bạo Vũ Lê Hoa (1.33.0) bursts at its target, not around the hero.
void main() {
  World start({required double away}) {
    final h = geared(99, Hanh.moc);
    h.skillLv[4] = 5;
    h.recompute();
    final w = World.dungeon(h, worldBossDef(DateTime.utc(2026, 11, 14)), seed: 3);
    for (var i = 0; i < 300 && w.boss == null; i++) {
      w.update(1 / 30);
    }
    w.player
      ..x = w.boss!.x - away
      ..y = w.boss!.y
      ..aimX = 1
      ..aimY = 0;
    return w;
  }

  test('the needles fly out of the target', () {
    final w = start(away: 300);
    final b = w.boss!;
    w.input.skills.add(4);
    w.update(1 / 60);
    final needles = [for (final p in w.projs) if (p.fx == 'needle') p];
    expect(needles.length, greaterThanOrEqualTo(16));
    for (final p in needles) {
      expect(math.sqrt(math.pow(p.x - b.x, 2) + math.pow(p.y + 26 - b.y, 2)), lessThan(60));
    }
  });

  test('with nobody in reach they fly out of the hero', () {
    final w = start(away: 300);
    // The arena's edges pull both back in; then they stand far apart.
    w.player.x = 0;
    w.boss!.x = w.map.width;
    w.update(1 / 60);
    expect((w.player.x - w.boss!.x).abs(), greaterThan(500));
    w.input.skills.add(4);
    w.update(1 / 60);
    final needles = [for (final p in w.projs) if (p.fx == 'needle') p];
    expect(needles, isNotEmpty);
    for (final p in needles) {
      expect(math.sqrt(math.pow(p.x - w.player.x, 2) + math.pow(p.y + 26 - w.player.y, 2)), lessThan(60));
    }
  });
}
