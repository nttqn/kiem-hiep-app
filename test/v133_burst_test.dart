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
      expect(p.burst, isTrue);
    }
  });

  test('with nobody in reach they fly out of the hero', () {
    final w = start(away: 300);
    w.player.x = w.boss!.x > w.map.width / 2 ? 60 : w.map.width - 60;
    expect((w.player.x - w.boss!.x).abs(), greaterThan(450));
    w.input.skills.add(4);
    w.update(1 / 60);
    final needles = [for (final p in w.projs) if (p.fx == 'needle') p];
    expect(needles, isNotEmpty);
    expect(needles.every((p) => !p.burst), isTrue);
  });

  test('later needles on one target add little', () {
    expect(volleyShare(1, burst: true), 1);
    expect(volleyShare(2, burst: true), burstExtraShare);
    expect(volleyShare(2), volleyExtraShare);
  });
}
