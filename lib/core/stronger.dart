import 'body_train.dart';
import 'gems.dart';
import 'gold_extras.dart';
import 'hanh.dart';
import 'hero.dart';
import 'i18n.dart';
import 'items.dart';
import 'mounts.dart';
import 'pet_evolve.dart';
import 'pets.dart';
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
List<StrongTip> strongTips(HeroData h, {int limit = 5}) {
  final json = h.toJson();
  // What the ideas touch is small; the bag, quests and logs are left out of
  // the copies but for the gear trial, which wants the bag.
  final lean = Map<String, dynamic>.of(json)..['bag'] = const [];
  HeroData copy([bool bag = false]) => HeroData.fromJson(bag ? json : lean)..recompute();
  final base = copy().power;
  final best = <StrongKind, StrongTip>{};

  void attempt(StrongKind kind, String title, String text, bool Function(HeroData c) doIt, {bool bag = false}) {
    final c = copy(bag);
    final before = c.gold;
    if (!doIt(c)) return;
    c.recompute();
    final gain = c.power - base;
    if (gain <= 0) return;
    final old = best[kind];
    if (old == null || gain > old.gain) {
      best[kind] = StrongTip(kind, title, text, gain, before > c.gold ? before - c.gold : 0);
    }
  }

  if (h.betterGearCount > 0) {
    attempt(StrongKind.equip, tr('Mặc đồ tốt hơn'), tr('{n} món trong hành trang tốt hơn đồ đang mặc', {'n': h.betterGearCount}),
        (c) => c.autoEquip() > 0,
        bag: true);
  }
  if (h.freePoints > 0) {
    attempt(StrongKind.points, tr('Cộng điểm tiềm năng'), tr('Còn {n} điểm', {'n': h.freePoints}), (c) {
      c.autoSpend();
      return true;
    });
  }
  if (h.skillPoints > 0) {
    attempt(StrongKind.skills, tr('Dùng điểm kỹ năng'), tr('Còn {n} điểm', {'n': h.skillPoints}), (c) {
      final n = c.skillPoints;
      c.autoLearn();
      return c.skillPoints < n;
    });
  }
  for (final e in h.equip.entries) {
    final it = e.value;
    if (it.plus < maxPlus && h.gold >= enhanceCost(it)) {
      attempt(StrongKind.enhance, tr('Cường hóa {item}', {'item': tr(it.name)}),
          tr('+{a} lên +{b}, tỉ lệ {p}%', {'a': it.plus, 'b': it.plus + 1, 'p': (enhanceChance(it.plus) * 100).round()}), (c) {
        final x = c.equip[e.key]!;
        c.gold -= enhanceCost(x);
        x.plus++;
        return true;
      });
    }
    if (h.starBlock(it) == null) {
      attempt(StrongKind.star, tr('Thăng Tinh {item}', {'item': tr(it.name)}), tr('Lên {n} sao, đủ nguyên liệu', {'n': it.star + 1}),
          (c) => c.starUp(c.equip[e.key]!));
    }
    if (h.glowBlock(it) == null) {
      attempt(StrongKind.glow, tr('Khai Quang {item}', {'item': tr(it.name)}), tr('Lên bậc {n}, đủ Mảnh Hoàng Kim', {'n': it.glow + 1}),
          (c) => c.glowUp(c.equip[e.key]!));
    }
    // Gems: the best of the bag in an empty socket, or over a lower tier.
    // Sockets holding the same gem are alike: one of each is tried.
    final seen = <String>{};
    for (var i = 0; i < it.gems.length; i++) {
      final old = it.gems[i];
      if (!seen.add(old?.key ?? '')) continue;
      for (final hn in Hanh.values) {
        for (var t = maxGemTier; t > (old?.tier ?? 0); t--) {
          final g = Gem(hn, t);
          if (h.gemCount(g) <= 0) continue;
          attempt(StrongKind.gems, old == null ? tr('Khảm {gem}', {'gem': g.name}) : tr('Thay bằng {gem}', {'gem': g.name}), tr(it.name), (c) {
            final x = c.equip[e.key]!;
            if (x.gems[i] != null) c.unsocketGem(x, i);
            return c.socketGem(x, i, g);
          });
          break; // the highest tier of the phase is the one to use
        }
      }
    }
  }
  if (h.canDivine) {
    attempt(StrongKind.divine, tr('Nâng Thần binh'), tr('Lên tầng {n}', {'n': h.divine + 1}), (c) => c.upgradeDivine());
  }
  for (var i = 0; i < bodyParts.length; i++) {
    if (h.bodyBlock(i) != null) continue;
    attempt(StrongKind.body, tr('Luyện thể: {part}', {'part': tr(bodyParts[i].name)}), tr('Lên tầng {n}', {'n': h.bodyLv[i] + 1}),
        (c) => c.trainBody(i));
  }
  final pet = petById[h.activePet];
  if (pet != null) {
    attempt(StrongKind.pet, tr('Nâng linh thú {pet}', {'pet': tr(pet.nameAt(h.petStage(pet.id)))}),
        tr('Lên cấp {n}', {'n': (h.petLevels[pet.id] ?? 1) + 1}), (c) => c.levelPet(pet));
  } else {
    for (final id in h.petLevels.keys) {
      attempt(StrongKind.pet, tr('Cho linh thú xuất chiến'), tr(petById[id]!.nameAt(h.petStage(id))), (c) {
        c.setActivePet(id);
        return true;
      });
    }
  }
  final mount = h.ridingMount;
  if (mount != null) {
    attempt(StrongKind.mount, tr('Cho thú cưỡi ăn'), tr(mount.name), (c) => c.feedMount(mountById[mount.id]!));
  }
  if (h.canRaiseBranch) {
    attempt(StrongKind.branch, tr('Nâng Tu vi Lưu phái'), tr('Lên tầng {n}', {'n': h.branchLv + 1}), (c) => c.raiseBranch());
  }

  double score(StrongTip t) => t.gain * (t.cost > h.gold * 0.8 ? 0.4 : 1);
  final out = best.values.toList()..sort((a, b) => score(b).compareTo(score(a)));
  return out.take(limit).toList();
}

/// What a tip costs, for the list; empty when it takes no gold.
String strongCost(StrongTip t) => t.cost > 0 ? tr('{p0} lượng', {'p0': fmtThousands(t.cost)}) : '';
