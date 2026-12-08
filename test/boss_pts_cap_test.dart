import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/services/leaderboard.dart';

/// Boss rows carry the hero's potential points; the cap must never refuse
/// a real hero (2026-12-08: a Hoàng Kim row had 66,686 where 880 is the most).
void main() {
  test('every honest potential total fits the boss row cap', () {
    for (var cs = 0; cs <= 6; cs++) {
      for (final lv in [1, 10, 50, 98, 99]) {
        final h = HeroData(name: 'T', hanh: Hanh.kim)
          ..level = lv
          ..rebirths = cs;
        expect(h.maxPotential, lessThanOrEqualTo(Leaderboard.bossPtsCap(cs, lv)), reason: 'cs$cs lv$lv');
      }
    }
    expect(Leaderboard.bossPtsCap(5, 99), lessThan(66686));
    expect(Leaderboard.bossPtsCap(6, 99), greaterThanOrEqualTo(1265));
  });
}
