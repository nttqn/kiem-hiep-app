import 'dart:math' as math;

import 'content.dart';
import 'costumes.dart';
import 'gold_boss.dart' show goldBossCycle;
import 'hero.dart';
import 'hung_thu.dart' show beasts;
import 'i18n.dart';
import 'lore.dart' show loreBonusLabel;
import 'mounts.dart';
import 'pet_evolve.dart';
import 'pets.dart';
import 'sects.dart';
import 'tam_ma.dart' show fmtThousands;
import 'world_boss.dart' show worldBossRotation;

/// Đồ giám, the books added in 1.31.0 (codex.dart has the first four).
///
/// * Boss phổ: every Boss Thế Giới, Boss Hoàng Kim and Thượng Cổ Hung Thú,
///   each fought [BossEntry.goal] times (a Boss Thế Giới or Hoàng Kim run
///   with any damage counts, a Hung Thú only when slain). The counts live in
///   [HeroData.bossBook] under `wb:<mob>`, `gb:<mob>`, `ht:<beast name>`.
/// * Sưu tập phổ: the linh thú with every form they evolve into, the thú
///   cưỡi and the ngoại trang in groups, filled by what the hero owns.
///   Outfits sold for money (Quà nạp đầu, Lệnh Bài) are left out so the
///   book can be finished without paying.
///
/// Each page is taken once for gold, Tinh Hoa and a small lasting bonus;
/// a whole book adds a title and a bigger one, kept like the others' titles.

// ------------------------------------------------------------------ Boss phổ

enum BossKind { world, golden, beast }

class BossEntry {
  const BossEntry(this.kind, this.id, this.goal, this.bonus, this.value);
  final BossKind kind;

  /// The mob id (world, golden) or the beast's name (beast).
  final String id;
  final int goal;
  final Bonus bonus;
  final double value;

  String get key => '${switch (kind) { BossKind.world => 'wb', BossKind.golden => 'gb', BossKind.beast => 'ht' }}:$id';
  String get page => 'b:$key';

  String get name => kind == BossKind.beast ? id : (mobById[id]?.name ?? id);

  String get kindLabel => switch (kind) {
        BossKind.world => 'Boss Thế Giới',
        BossKind.golden => 'Boss Hoàng Kim',
        BossKind.beast => 'Hung Thú',
      };
}

/// Runs a Boss Thế Giới or Boss Hoàng Kim page needs, kills a Hung Thú.
const int bossBookWorldGoal = 15;
const int bossBookGoldGoal = 20;
const int bossBookBeastGoal = 3;

const List<(Bonus, double)> _wbBonus = [
  (Bonus.atkPct, 0.006),
  (Bonus.hpPct, 0.006),
  (Bonus.critDmg, 0.012),
  (Bonus.defPct, 0.008),
  (Bonus.atkPct, 0.006),
  (Bonus.hpPct, 0.006),
  (Bonus.skillDmg, 0.006),
  (Bonus.critDmg, 0.012),
];
const List<(Bonus, double)> _gbBonus = [
  (Bonus.atkPct, 0.008),
  (Bonus.hpPct, 0.008),
  (Bonus.skillDmg, 0.008),
  (Bonus.critDmg, 0.015),
  (Bonus.defPct, 0.01),
];
const List<(Bonus, double)> _htBonus = [
  (Bonus.atkPct, 0.012),
  (Bonus.hpPct, 0.012),
  (Bonus.critDmg, 0.025),
  (Bonus.skillDmg, 0.012),
  (Bonus.defPct, 0.015),
  (Bonus.atkPct, 0.012),
];

final List<BossEntry> bossBookList = [
  for (var i = 0; i < worldBossRotation.length; i++)
    BossEntry(BossKind.world, worldBossRotation[i], bossBookWorldGoal, _wbBonus[i % _wbBonus.length].$1,
        _wbBonus[i % _wbBonus.length].$2),
  for (var i = 0; i < goldBossCycle.length; i++)
    BossEntry(BossKind.golden, goldBossCycle[i], bossBookGoldGoal, _gbBonus[i % _gbBonus.length].$1,
        _gbBonus[i % _gbBonus.length].$2),
  for (var i = 0; i < beasts.length; i++)
    BossEntry(BossKind.beast, beasts[i].name, bossBookBeastGoal, _htBonus[i % _htBonus.length].$1,
        _htBonus[i % _htBonus.length].$2),
];

/// Gold and Tinh Hoa for taking a Boss phổ page.
int bossPageGold(BossEntry e) => switch (e.kind) { BossKind.world => 400000, BossKind.golden => 800000, BossKind.beast => 1500000 };
int bossPageEssence(BossEntry e) => switch (e.kind) { BossKind.world => 5, BossKind.golden => 10, BossKind.beast => 15 };

const String bossBookTitle = 'Trảm Yêu Trừ Ma';
const Map<Bonus, double> bossBookAllBonus = {Bonus.atkPct: 0.03, Bonus.critDmg: 0.05};

// --------------------------------------------------------------- Sưu tập phổ

enum CollectKind { pet, mount, costume }

class CollectCell {
  const CollectCell(this.label, this.got);
  final String label;
  final bool got;
}

class CollectPage {
  const CollectPage(this.kind, this.id, this.name, this.bonus, this.value, this.gold, this.essence);
  final CollectKind kind;

  /// A pet id, or a group id of mounts / outfits.
  final String id;
  final String name;
  final Bonus bonus;
  final double value;
  final int gold, essence;

  String get page => 'c:${kind.name}:$id';
}

/// Mount groups by where they come from.
const Map<String, (String, Set<MountSource>)> mountGroups = {
  'giangho': ('Tuấn mã giang hồ', {MountSource.gold, MountSource.tower, MountSource.arena}),
  'vienxu': ('Thần thú viễn xứ', {MountSource.sea, MountSource.west, MountSource.south, MountSource.kunlun}),
  'chuyensinh': ('Linh thú chuyển sinh', {MountSource.rebirth, MountSource.abyss}),
};

/// Outfit groups by where they come from; paid ones belong to none.
const Map<String, (String, Set<CostumeSource>)> costumeGroups = {
  'giangho': ('Y phục giang hồ', {CostumeSource.week, CostumeSource.gold, CostumeSource.level, CostumeSource.tower}),
  'chuyensinh': ('Bào chuyển sinh', {CostumeSource.rebirth}),
  'thuthach': ('Chiến bào thử thách', {CostumeSource.worldBoss, CostumeSource.arena, CostumeSource.luanKiem}),
  'monphai': ('Môn phái và ma vực', {CostumeSource.sect, CostumeSource.abyss, CostumeSource.bloodSea}),
  'lehoi': ('Lễ hội và ngư phủ', {CostumeSource.fest, CostumeSource.fish}),
};

const List<(Bonus, double)> _petBonus = [
  (Bonus.hpPct, 0.01),
  (Bonus.atkPct, 0.01),
  (Bonus.defPct, 0.012),
  (Bonus.critDmg, 0.02),
  (Bonus.skillDmg, 0.01),
  (Bonus.atkPct, 0.01),
];
const Map<String, (Bonus, double)> _mountBonus = {
  'giangho': (Bonus.hpPct, 0.012),
  'vienxu': (Bonus.atkPct, 0.012),
  'chuyensinh': (Bonus.skillDmg, 0.015),
};
const Map<String, (Bonus, double)> _costumeBonus = {
  'giangho': (Bonus.hpPct, 0.01),
  'chuyensinh': (Bonus.atkPct, 0.012),
  'thuthach': (Bonus.critDmg, 0.025),
  'monphai': (Bonus.defPct, 0.015),
  'lehoi': (Bonus.atkPct, 0.01),
};

final List<CollectPage> collectPages = [
  for (var i = 0; i < pets.length; i++)
    CollectPage(CollectKind.pet, pets[i].id, pets[i].name, _petBonus[i % _petBonus.length].$1,
        _petBonus[i % _petBonus.length].$2, 300000 + 100000 * i, 5),
  for (final e in mountGroups.entries)
    CollectPage(CollectKind.mount, e.key, e.value.$1, _mountBonus[e.key]!.$1, _mountBonus[e.key]!.$2, 800000, 10),
  for (final e in costumeGroups.entries)
    CollectPage(CollectKind.costume, e.key, e.value.$1, _costumeBonus[e.key]!.$1, _costumeBonus[e.key]!.$2, 800000, 10),
];

final Map<String, CollectPage> collectByPage = {for (final p in collectPages) p.page: p};

const String collectPetTitle = 'Ngự Thú Danh Gia';
const String collectLookTitle = 'Y Quan Thiên Hạ';
const Map<Bonus, double> collectPetAllBonus = {Bonus.hpPct: 0.03, Bonus.atkPct: 0.02};
const Map<Bonus, double> collectLookAllBonus = {Bonus.atkPct: 0.02, Bonus.defPct: 0.03};

/// The form names a pet's cells show: the pet, then each evolution.
const List<String> petFormLabels = ['Thu phục', 'Tiến hóa 1', 'Tiến hóa 2'];

extension CodexMore on HeroData {
  // ---------------------------------------------------------------- Boss phổ

  int bossBookCount(BossEntry e) => math.min(e.goal, bossBook[e.key] ?? 0);

  /// One fight of [kind] [id] noted (a run with damage, or a kill).
  void bossBookNote(BossKind kind, String id) {
    final e = bossBookEntry(kind, id);
    if (e == null) return;
    final n = bossBook[e.key] ?? 0;
    if (n < e.goal) bossBook[e.key] = n + 1;
  }

  bool get bossBookAll => bossBookEntries.every((e) => codexClaimed.contains(e.page));

  // ------------------------------------------------------------ Sưu tập phổ

  List<CollectCell> collectCells(CollectPage p) {
    switch (p.kind) {
      case CollectKind.pet:
        final own = ownsPet(p.id);
        final s = own ? petStage(p.id) : -1;
        return [for (var i = 0; i <= maxPetStage; i++) CollectCell(petFormLabels[i], s >= i)];
      case CollectKind.mount:
        final from = mountGroups[p.id]!.$2;
        return [for (final m in mounts) if (from.contains(m.source)) CollectCell(m.name, ownsMount(m.id))];
      case CollectKind.costume:
        final from = costumeGroups[p.id]!.$2;
        return [
          for (final c in costumes)
            if (from.contains(c.source)) CollectCell(c.name, ownedCostumes.contains(c.id)),
        ];
    }
  }

  (int, int) collectProgress(CollectPage p) {
    final c = collectCells(p);
    return (c.where((x) => x.got).length, c.length);
  }

  bool collectDone(CollectPage p) {
    final (a, b) = collectProgress(p);
    return b > 0 && a >= b;
  }

  bool get collectPetAll => collectPages
      .where((p) => p.kind != CollectKind.costume)
      .every((p) => codexClaimed.contains(p.page));
  bool get collectLookAll => collectPages
      .where((p) => p.kind == CollectKind.costume)
      .every((p) => codexClaimed.contains(p.page));

  // ------------------------------------------------------------ both books

  bool moreClaimable(String page) {
    if (codexClaimed.contains(page)) return false;
    if (page.startsWith('b:')) {
      final e = bossBookByPage[page];
      return e != null && bossBookCount(e) >= e.goal;
    }
    final p = collectByPage[page];
    return p != null && collectDone(p);
  }

  List<String> get morePages => [for (final e in bossBookEntries) e.page, for (final p in collectPages) p.page];

  /// Takes a Boss phổ or Sưu tập phổ page; the lines to show.
  List<String> moreClaim(String page) {
    if (!moreClaimable(page)) return const [];
    codexClaimed.add(page);
    final int g, ess;
    final Bonus b;
    final double v;
    final e = bossBookByPage[page];
    if (e != null) {
      (g, ess, b, v) = (bossPageGold(e), bossPageEssence(e), e.bonus, e.value);
    } else {
      final p = collectByPage[page]!;
      (g, ess, b, v) = (p.gold, p.essence, p.bonus, p.value);
    }
    gold += g;
    essence += ess;
    final lines = [
      tr('+{p0} lượng', {'p0': fmtThousands(g)}),
      if (ess > 0) tr('+{e} Tinh Hoa', {'e': ess}),
      loreBonusLabel(b, v),
    ];
    if (e != null && bossBookAll && seasonTitles.add(bossBookTitle)) {
      lines.add(tr('Boss phổ trọn bộ! Danh hiệu « {t} »', {'t': tr(bossBookTitle)}));
    }
    if (e == null && collectPetAll && seasonTitles.add(collectPetTitle)) {
      lines.add(tr('Trọn linh thú và thú cưỡi! Danh hiệu « {t} »', {'t': tr(collectPetTitle)}));
    }
    if (e == null && collectLookAll && seasonTitles.add(collectLookTitle)) {
      lines.add(tr('Trọn ngoại trang! Danh hiệu « {t} »', {'t': tr(collectLookTitle)}));
    }
    recompute();
    return lines;
  }

  /// What the pages of both books add.
  void moreBonuses(void Function(Bonus, double) add) {
    for (final e in bossBookEntries) {
      if (codexClaimed.contains(e.page)) add(e.bonus, e.value);
    }
    for (final p in collectPages) {
      if (codexClaimed.contains(p.page)) add(p.bonus, p.value);
    }
    if (bossBookAll || seasonTitles.contains(bossBookTitle)) bossBookAllBonus.forEach(add);
    if (collectPetAll || seasonTitles.contains(collectPetTitle)) collectPetAllBonus.forEach(add);
    if (collectLookAll || seasonTitles.contains(collectLookTitle)) collectLookAllBonus.forEach(add);
  }


  void bossBookFromJson(Object? o) {
    if (o is! Map) return;
    o.forEach((k, v) {
      final e = bossBookByKey['$k'];
      if (e != null && v is num) bossBook[e.key] = v.toInt().clamp(0, e.goal);
    });
  }
}

/// The pages in order, by key and page id.
List<BossEntry> get bossBookEntries => bossBookList;
final Map<String, BossEntry> bossBookByKey = {for (final e in bossBookList) e.key: e};
final Map<String, BossEntry> bossBookByPage = {for (final e in bossBookList) e.page: e};

BossEntry? bossBookEntry(BossKind kind, String id) {
  for (final e in bossBookList) {
    if (e.kind == kind && e.id == id) return e;
  }
  return null;
}
