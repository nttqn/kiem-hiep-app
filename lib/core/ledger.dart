import 'dart:math' as math;

import 'gems.dart';
import 'items.dart';
import 'star_up.dart';
import 'tam_ma.dart';

/// Ceilings on endgame currencies (1.13.3), by Săn quái week ([huntWeekOf]:
/// week 1 began Mon 2026-10-26). A save edited while the game runs (seen:
/// 22,751 Tinh Thạch, 3,922 Tinh Phách, 1,467 Tiên Ngọc on a hero ten days
/// old, where the best real players had earned ~1,300 / ~20 / ~30) keeps at
/// most these. Each is about twice what every source together can give, so
/// an honest hero never meets one.
///
/// Tinh Phách: Hung Thú 7 a week (from 1.8.0, week 2), Gói Thăng Tinh 3,
/// Lệnh Bài and Lễ hội a few; Tiệm Uy danh 2 (1.32.1).
int soulCeiling(int week) => 15 + 14 * math.max<int>(1, week - 1) + 2 * pointShopWeeks(week);

/// Weekly wares of Tàng Kinh Các and Tiệm Uy danh (1.32.1, from week 7):
/// weeks they have been on sale by [week], each adding to the ceilings
/// below what a hero could buy that week.
const int pointShopFirstWeek = 7;
int pointShopWeeks(int week) => math.max<int>(0, week - pointShopFirstWeek + 1);

/// Hộp Tinh Phách (1.27.0): [soulPackSouls] a box, at most
/// [soulPackPerWeek] boxes a week a hero.
const int soulPackSouls = 5;
const int soulPackPerWeek = 2;

/// Bought Tinh Phách the ceilings allow on top: what a hero could have
/// bought if the box had been sold every week since week 1.
int soulBuyCap(int week) => soulPackSouls * soulPackPerWeek * math.max(1, week);

/// [bought] counted against [week]'s [soulBuyCap].
int soulsBoughtFor(int bought, int week) => math.min(bought, soulBuyCap(week));

/// Tinh Thạch: every Tâm Ma floor's first clear up to [tmBest], plus per
/// week Ma Vực (~250 at floor 100), Hung Thú 105, gem refining 50, Gói
/// Thăng Tinh 120, Lệnh Bài, bang and Hoàng Kim Các shops.
int stoneCeiling(int week, int tmBest) {
  var tm = 0;
  for (var f = 1; f <= tmBest; f++) {
    tm += tamMaStones(f);
  }
  // Tàng Kinh Các 50 and Tiệm Uy danh 30 a week (1.32.1).
  return 500 + tm + 900 * math.max<int>(1, week - 1) + 80 * pointShopWeeks(week);
}

/// Tiên Ngọc (from 1.13.0, week 3): a tầng of Ngộ Đạo each, Độ kiếp 5 a
/// stage, Boss Hoàng Kim top ten (up to 6 a day), bang chests and shop.
/// Tiệm Uy danh 10 a week (1.32.1).
int jadeCeiling(int week, int daoLv) =>
    150 + 2 * daoLv + 100 * math.max<int>(1, week - 2) + 10 * pointShopWeeks(week);

/// Tinh Phách locked in worn gear: ★4 and ★5 Thăng Tinh and every Thiên
/// gem (each fused with one).
int soulsInvested(Iterable<Item> worn) {
  var n = 0;
  for (final it in worn) {
    for (var s = 0; s < it.star && s < starSoulCost.length; s++) {
      n += starSoulCost[s];
    }
    n += it.gems.where((g) => g != null && g.tier >= maxGemTier).length;
  }
  return n;
}
