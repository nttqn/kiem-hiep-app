import 'dart:math' as math;

import 'body_train.dart';
import 'branches.dart';
import 'divine.dart';
import 'gems.dart';
import 'gold_extras.dart';
import 'hanh.dart';
import 'hero.dart';
import 'i18n.dart';
import 'items.dart';
import 'mounts.dart';
import 'pet_evolve.dart';
import 'pets.dart';
import 'premium.dart';
import 'star_up.dart';
import 'tam_ma.dart' show fmtThousands;

/// Gợi ý mạnh hơn (1.30.0): what would raise lực chiến right now with what
/// the hero already holds. Each idea is tried on a copy of the hero, so the
/// number shown is what doing it gives.
enum StrongKind { equip, points, skills, enhance, star, gems, divine, body, pet, mount, branch, glow }

class StrongTip {
  const StrongTip(this.kind, this.title, this.text, this.gain, this.cost);
  final StrongKind kind;
  final String title, text;

  /// Lực chiến it adds, and the gold it takes.
  final int gain, cost;
}

/// The [limit] best ideas, one a kind, most lực chiến first (one that would
/// take nearly all the gold counts for less).
///
/// 1.30.1: every idea is tried on the same one copy and taken back. Each used
/// to get a copy of its own, read from JSON: hundreds an opening, and opening
/// the list three times crashed a phone.
List<StrongTip> strongTips(HeroData h, {int limit = 5}) {
  final json = h.toJson();
  // What the ideas touch is small; the bag, quests and logs are left out of
  // the copy but for the gear trial, which wants the bag.
  final c = HeroData.fromJson(Map<String, dynamic>.of(json)..['bag'] = const [])..recompute();
  final base = c.power;
  final best = <StrongKind, StrongTip>{};

  void offer(StrongKind kind, String title, String text, int power, int cost) {
    final gain = power - base;
    if (gain <= 0) return;
    final old = best[kind];
    if (old == null || gain > old.gain) best[kind] = StrongTip(kind, title, text, gain, cost);
  }

  /// [doIt] on the copy, then [undo].
  void attempt(StrongKind kind, String title, String text, void Function() doIt, void Function() undo, [int cost = 0]) {
    doIt();
    c.recompute();
    final p = c.power;
    undo();
    offer(kind, title, text, p, cost);
  }

  /// What cannot simply be taken back gets a copy of its own (at most three
  /// an opening).
  void attemptApart(StrongKind kind, String title, String text, bool Function(HeroData c) doIt, {bool bag = false}) {
    final o = HeroData.fromJson(bag ? json : (Map<String, dynamic>.of(json)..['bag'] = const []))..recompute();
    final before = o.gold;
    if (!doIt(o)) return;
    o.recompute();
    offer(kind, title, text, o.power, math.max(0, before - o.gold));
  }

  if (h.betterGearCount > 0) {
    attemptApart(StrongKind.equip, tr('Mặc đồ tốt hơn'), tr('{n} món trong hành trang tốt hơn đồ đang mặc', {'n': h.betterGearCount}),
        (o) => o.autoEquip() > 0,
        bag: true);
  }
  if (h.freePoints > 0) {
    attemptApart(StrongKind.points, tr('Cộng điểm tiềm năng'), tr('Còn {n} điểm', {'n': h.freePoints}), (o) {
      o.autoSpend();
      return true;
    });
  }
  if (h.skillPoints > 0) {
    attemptApart(StrongKind.skills, tr('Dùng điểm kỹ năng'), tr('Còn {n} điểm', {'n': h.skillPoints}), (o) {
      final n = o.skillPoints;
      o.autoLearn();
      return o.skillPoints < n;
    });
  }
  for (final e in h.equip.entries) {
    final it = e.value;
    final x = c.equip[e.key];
    if (x == null) continue;
    if (it.plus < maxPlus && h.gold >= enhanceCost(it)) {
      attempt(StrongKind.enhance, tr('Cường hóa {item}', {'item': tr(it.name)}),
          tr('+{a} lên +{b}, tỉ lệ {p}%', {'a': it.plus, 'b': it.plus + 1, 'p': (enhanceChance(it.plus) * 100).round()}),
          () => x.plus++, () => x.plus--, enhanceCost(it));
    }
    if (h.starBlock(it) == null) {
      attempt(StrongKind.star, tr('Thăng Tinh {item}', {'item': tr(it.name)}), tr('Lên {n} sao, đủ nguyên liệu', {'n': it.star + 1}),
          () => x.star++, () => x.star--, starGoldCost(it.star));
    }
    if (h.glowBlock(it) == null) {
      attempt(StrongKind.glow, tr('Khai Quang {item}', {'item': tr(it.name)}), tr('Lên bậc {n}, đủ Mảnh Hoàng Kim', {'n': it.glow + 1}),
          () => x.glow++, () => x.glow--);
    }
    // Gems: the best of the bag in an empty socket, or over a lower tier.
    // Sockets holding the same gem are alike: one of each is tried.
    final seen = <String>{};
    for (var i = 0; i < it.gems.length && i < x.gems.length; i++) {
      final old = it.gems[i];
      if (!seen.add(old?.key ?? '')) continue;
      for (final hn in Hanh.values) {
        for (var t = maxGemTier; t > (old?.tier ?? 0); t--) {
          final g = Gem(hn, t);
          if (h.gemCount(g) <= 0) continue;
          final was = x.gems[i];
          attempt(StrongKind.gems, old == null ? tr('Khảm {gem}', {'gem': g.name}) : tr('Thay bằng {gem}', {'gem': g.name}), tr(it.name),
              () => x.gems[i] = g, () => x.gems[i] = was);
          break; // the highest tier of the phase is the one to use
        }
      }
    }
  }
  if (h.canDivine) {
    attempt(StrongKind.divine, tr('Nâng Thần binh'), tr('Lên tầng {n}', {'n': h.divine + 1}), () => c.divine++, () => c.divine--,
        divineGoldCost(h.divine));
  }
  for (var i = 0; i < bodyParts.length; i++) {
    if (h.bodyBlock(i) != null) continue;
    attempt(StrongKind.body, tr('Luyện thể: {part}', {'part': tr(bodyParts[i].name)}), tr('Lên tầng {n}', {'n': h.bodyLv[i] + 1}),
        () => c.bodyLv[i]++, () => c.bodyLv[i]--, h.bodyCost(i).$2);
  }
  final pet = petById[h.activePet];
  if (pet != null) {
    final lv = c.petLevels[pet.id];
    if (lv != null && lv < c.petCap(pet.id) && h.gold >= petLevelCost(lv)) {
      attempt(StrongKind.pet, tr('Nâng linh thú {pet}', {'pet': tr(pet.nameAt(h.petStage(pet.id)))}), tr('Lên cấp {n}', {'n': lv + 1}),
          () => c.petLevels[pet.id] = lv + 1, () => c.petLevels[pet.id] = lv, petLevelCost(lv));
    }
  } else {
    final was = c.activePet;
    for (final id in h.petLevels.keys) {
      attempt(StrongKind.pet, tr('Cho linh thú xuất chiến'), tr(petById[id]!.nameAt(h.petStage(id))), () => c.activePet = id,
          () => c.activePet = was);
    }
  }
  final mount = h.ridingMount;
  if (mount != null) {
    final lv = c.mountLevels[mount.id];
    if (lv != null && lv < maxMountLevel && h.gold >= mountLevelCost(lv)) {
      attempt(StrongKind.mount, tr('Cho thú cưỡi ăn'), tr(mount.name), () => c.mountLevels[mount.id] = lv + 1,
          () => c.mountLevels[mount.id] = lv, mountLevelCost(lv));
    }
  }
  if (h.canRaiseBranch) {
    attempt(StrongKind.branch, tr('Nâng Tu vi Lưu phái'), tr('Lên tầng {n}', {'n': h.branchLv + 1}), () => c.branchLv++,
        () => c.branchLv--, branchGoldCost(c.branchLv));
  }

  double score(StrongTip t) => t.gain * (t.cost > h.gold * 0.8 ? 0.4 : 1);
  final out = best.values.toList()..sort((a, b) => score(b).compareTo(score(a)));
  return out.take(limit).toList();
}

/// What a tip costs, for the list; empty when it takes no gold.
String strongCost(StrongTip t) => t.cost > 0 ? tr('{p0} lượng', {'p0': fmtThousands(t.cost)}) : '';
