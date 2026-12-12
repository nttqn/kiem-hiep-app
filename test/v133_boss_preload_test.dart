import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/content.dart';
import 'package:kiem_hiep/core/gold_boss.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hung_thu.dart';
import 'package:kiem_hiep/core/ma_vuc.dart';
import 'package:kiem_hiep/core/world.dart';
import 'package:kiem_hiep/core/world_boss.dart';

import 'v130_realm_test.dart' show geared;

/// The sheets read before a fight are those of the bosses it brings.
void main() {
  final day = DateTime.utc(2026, 12, 14, 5);
  for (final d in [
    dungeons.first,
    worldBossDef(day),
    goldBossDef(day),
    beastDungeon(2, 8),
    maVucFloor(5, 8),
  ]) {
    test('${d.id} ${d.name}', () {
      final w = World.dungeon(geared(99, Hanh.kim), d, seed: 3)..auto = true;
      final ids = [for (final b in w.bossesToCome) b.id];
      for (var i = 0; i < 30 * 240 && w.boss == null; i++) {
        w.player.hp = w.player.maxHp;
        w.update(1 / 30);
        w.events.clear();
      }
      expect(w.boss, isNotNull);
      expect(ids, contains(w.boss!.def.id));
    });
  }

  test('a floor with no boss asks for none', () {
    expect(World.dungeon(geared(99, Hanh.kim), maVucFloor(4, 8), seed: 3).bossesToCome, isEmpty);
  });
}
