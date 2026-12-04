import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/arena.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/ma_vuc.dart';
import 'package:kiem_hiep/core/sects.dart';
import 'package:kiem_hiep/core/world.dart';

import 'mavuc_sect_sim_test.dart' show heroFor;

/// Damage the hero takes in the first [secs] of [w] on autopilot.
double _taken(World w, double secs) {
  w.auto = true;
  w.hero.hpPots = 999;
  while (!w.finished && w.time < secs && w.player.alive) {
    w.update(1 / 30);
    w.events.clear();
  }
  return w.hurtProbe.values.fold(0.0, (a, b) => a + b);
}

void main() {
  test('Hỏa Thần Hộ Thể: Liệt Hỏa Bang takes less in Ma Vực once learned', () {
    expect(sectOf(Hanh.hoa).skills[5].id, 'hoa6');
    final learned = heroFor(Hanh.hoa, 'mix');
    final without = heroFor(Hanh.hoa, 'mix')
      ..skillLv[5] = 0
      ..recompute();
    final a = _taken(World.dungeon(learned, maVucFloor(12, 3), seed: 4), 8);
    final b = _taken(World.dungeon(without, maVucFloor(12, 3), seed: 4), 8);
    // ignore: avoid_print
    print('taken in 8 s: learned ${a.round()}, without ${b.round()}');
    expect(a, lessThan(b * 0.85));
  });

  test('Độc Tâm Quyết: Bách Độc Môn takes less in Ma Vực once learned', () {
    expect(sectOf(Hanh.moc).skills[5].id, 'moc6');
    expect(sectOf(Hanh.moc).skills[0].status, Status.poison, reason: 'Phi Đao Thuật poisons');
    final learned = heroFor(Hanh.moc, 'mix');
    final without = heroFor(Hanh.moc, 'mix')
      ..skillLv[5] = 0
      ..recompute();
    final a = _taken(World.dungeon(learned, maVucFloor(14, 3), seed: 4), 20);
    final b = _taken(World.dungeon(without, maVucFloor(14, 3), seed: 4), 20);
    // ignore: avoid_print
    print('Mộc taken in 20 s: learned ${a.round()}, without ${b.round()}');
    expect(a, lessThan(b));
  });

  test('not in duels', () {
    final h = heroFor(Hanh.hoa, 'mix');
    final rival = ArenaRival(name: 'Đối thủ', hanh: Hanh.thuy, level: 99, rebirths: 6, power: h.power);
    final w = World.dungeon(h, arenaDef(rival), seed: 1);
    _taken(w, 3);
    expect(w.player.guardPct, 0, reason: 'Hỏa Long Xung leaves no guard in a duel');
  });
}
