import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/hoard_check.dart';

HeroData hero({required int divine, required int iron, required int shards, required double play}) =>
    HeroData(name: 'T', hanh: Hanh.moc)
      ..divine = divine
      ..divineIron = iron
      ..goldShards = shards
      ..playSeconds = play;

void main() {
  test('divineIronTotal matches the cost table', () {
    expect(divineIronTotal(0), 0);
    expect(divineIronTotal(20), 2058);
    expect(divineIronTotal(100), 2058 + 99000);
  });

  // Real saves read on 2026-11-23.
  test('the edited save is caught', () {
    final h = hero(divine: 158, iron: 257164, shards: 491947, play: 223370);
    expect(hoardReason(h), 'iron');
    expect(hoardReason(h..divine = 0..divineIron = 0), 'shards');
  });

  test('top real farmers pass', () {
    // Nhân Long: farmed the re-entry boss bug (fixed in 1.24.1), 313k iron.
    expect(hoardReason(hero(divine: 76, iron: 258422, shards: 2544, play: 781578)), isNull);
    // PoPo-like: 70 after 360 h.
    expect(hoardReason(hero(divine: 70, iron: 5000, shards: 3000, play: 360 * 3600)), isNull);
    // A new hero.
    expect(hoardReason(hero(divine: 0, iron: 0, shards: 0, play: 0)), isNull);
  });

  // Leaderboard rows read on 2026-11-24.
  test('gold spent on Thần binh past what play time earns is caught', () {
    expect(divineGoldTotal(20), 8400000);
    // TranQuanKyy: Tiên binh 104 after 232 h, 1.08 billion lượng.
    expect(hoardReason(hero(divine: 104, iron: 3339, shards: 30, play: 835072)), 'divgold');
    // ...unless that much was bought.
    expect(hoardReason(hero(divine: 104, iron: 3339, shards: 30, play: 835072)..goldBought = 300000000), isNull);
    // PoPo: 77 after 372 h; Nhân Long: 76 after 225 h; RenCa: 70 after 378 h.
    expect(hoardReason(hero(divine: 77, iron: 5000, shards: 3000, play: 1338345)), isNull);
    expect(hoardReason(hero(divine: 76, iron: 5000, shards: 2544, play: 810622)), isNull);
    expect(hoardReason(hero(divine: 70, iron: 5000, shards: 3000, play: 1360084)), isNull);
    // Nhân Long's second hero: 67 after 183 h.
    expect(hoardReason(hero(divine: 67, iron: 5000, shards: 3000, play: 660600)), isNull);
  });

  // PoPo's cloud save read on 2026-12-09: Tiên binh 152 (2.64 billion) after
  // 661 h, 228.9M bought, a balanced ledger with 2.24 billion spent. Under the
  // old rule (everything against 3M an hour) the board took the hero down.
  test('Thần binh paid from ledgered gold passes; the part before the ledger is capped', () {
    HeroData popo() => hero(divine: 152, iron: 26621, shards: 31, play: 2378944.9)
      ..gold = 25812269
      ..goldIn = 2261888982
      ..goldOut = 2236076713
      ..goldBought = 228900000;
    expect(divineGoldTotal(152), 2641800000);
    expect(hoardReason(popo()), isNull);
    // Without the ledger's spending all of it counts as before the ledger.
    final noLedger = popo()
      ..goldIn = 25812269
      ..goldOut = 0;
    expect(hoardReason(noLedger), 'divgold');
    // An edited balance is still caught first.
    expect(hoardReason(popo()..goldIn = 1000), 'gold');
  });

  test('the rules formula agrees with divineIronTotal', () {
    for (var dv = 21; dv <= 300; dv++) {
      final n = dv - 20;
      expect(4116 + 500 * n + 25 * n * (n - 1), 2 * divineIronTotal(dv));
    }
  });
}
