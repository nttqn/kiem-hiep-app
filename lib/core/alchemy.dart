import 'sects.dart';

/// Hái thuốc & luyện đan: herbs grow on the field maps and drop from
/// monsters, one tier per two regions; the alchemy furnace turns them into
/// pills that buff for a while, refill potions or raise potential for good.
const herbNames = ['Cam Thảo', 'Hà Thủ Ô', 'Linh Chi', 'Tuyết Liên', 'Huyết Sâm'];
const herbColors = [0xFF8CC84A, 0xFFB07A3A, 0xFFC8402E, 0xFFE8F4FF, 0xFFE83A5A];

/// Hero level that opens the furnace.
const int alchemyOpenLevel = 15;

/// Herb tier of map [mapIndex] (0-based, 9 maps).
int herbTierOfMap(int mapIndex) => (mapIndex ~/ 2).clamp(0, herbNames.length - 1);

/// Chance a regular monster drops a herb (bosses and elites always do).
const double herbDropChance = 0.03;

/// Top-tier herbs an endgame hero gathers for each monster killed, plants,
/// manor and chests included: real saves of 2026-11/12 ran 0.05 to 0.08.
const double herbsPerKill = 0.06;

/// Herb plants per field map, and seconds before a picked one regrows.
const int herbNodes = 7;
const double herbRegrow = 90;

enum PillKind { buff, potions, potential }

class PillDef {
  const PillDef({
    required this.id,
    required this.name,
    required this.desc,
    required this.kind,
    required this.herbs,
    required this.gold,
    required this.color,
    this.bonus = const {},
    this.minutes = 0,
    this.minLevel = 0,
    this.buffId,
  });

  final String id, name, desc;
  final PillKind kind;

  /// Herb counts by tier.
  final List<int> herbs;
  final int gold;
  final int color;

  /// What a buff pill adds while it lasts, and for how long (play time).
  final Map<Bonus, double> bonus;
  final int minutes;

  /// Hero level that opens the recipe (any rebirth opens it too).
  final int minLevel;

  /// The buff a pill feeds when it shares one with another pill (Đại Song
  /// Bội Đan adds to Song Bội Đan's time); its own id otherwise.
  final String? buffId;
  String get buff => buffId ?? id;
}

/// Herbs from splitting one herb into the tier below (Huyết Sâm piled up
/// once the 30 Tẩy Tủy Đan were eaten; players had nothing to make).
const int herbSplitYield = 3;

/// Gold one herb of [tier] sells for at hero [heroLevel] (1.33.0: players
/// split Huyết Sâm into millions of Cam Thảo that had no use, and the
/// manor fields went idle). Each tier is worth four of the one below, so
/// splitting before selling always loses; rebirths add on in HeroData.
int herbPrice(int tier, int heroLevel) => (2 + heroLevel ~/ 10) * const [1, 4, 16, 64, 256][tier.clamp(0, 4)];

/// Buff pills stack their time up to this many minutes.
/// 1.13.3: 6 hours (was 2); then 12 (a night on auto, Mệt mỏi still applies), so
/// players left on auto do not run dry (players' requests).
const int maxBuffMinutes = 720;

/// Tẩy Tủy Đan: potential points each, and how many a hero may ever eat.
const int potentialPerPill = 3;
const int maxPotentialPills = 30;

/// Song Bội Đan's EXP and Tụ Bảo Đan's gold multipliers (on monsters).
const double expPillMul = 2;
const double goldPillMul = 1.5;

const pills = <PillDef>[
  PillDef(
      id: 'hoixuan', name: 'Hồi Xuân Đan', kind: PillKind.potions, color: 0xFFFF7A7A,
      desc: 'Luyện ra 10 Kim Sang Dược và 10 Ngưng Thần Đan.',
      herbs: [4, 0, 0, 0, 0], gold: 100),
  PillDef(
      id: 'songboi', name: 'Song Bội Đan', kind: PillKind.buff, color: 0xFF8AD8FF, minutes: 20,
      desc: 'Kinh nghiệm từ quái x2 trong 20 phút. Cộng thêm với sự kiện nhân kinh nghiệm: sự kiện x2 + đan = x3.',
      herbs: [6, 2, 0, 0, 0], gold: 500),
  PillDef(
      id: 'tubao', name: 'Tụ Bảo Đan', kind: PillKind.buff, color: 0xFFFFD34A, minutes: 20,
      desc: 'Lượng rơi từ quái +50% trong 20 phút (không cộng dồn với sự kiện nhân lượng).',
      herbs: [6, 0, 2, 0, 0], gold: 500),
  PillDef(
      id: 'cuongluc', name: 'Cuồng Lực Đan', kind: PillKind.buff, color: 0xFFFF8A3D, minutes: 20,
      desc: 'Công lực +15%, chí mạng +5% trong 20 phút.',
      herbs: [0, 4, 2, 0, 0], gold: 1500, bonus: {Bonus.atkPct: 0.15, Bonus.crit: 0.05}),
  PillDef(
      id: 'kimcang', name: 'Kim Cang Đan', kind: PillKind.buff, color: 0xFFE8C547, minutes: 20,
      desc: 'Phòng thủ +20%, sinh lực +10% trong 20 phút.',
      herbs: [0, 4, 0, 2, 0], gold: 1500, bonus: {Bonus.defPct: 0.2, Bonus.hpPct: 0.1}),
  PillDef(
      id: 'taytuy', name: 'Tẩy Tủy Đan', kind: PillKind.potential, color: 0xFFC8A0FF,
      desc: 'Tẩy kinh phạt tủy: vĩnh viễn +3 điểm tiềm năng (tối đa 30 viên).',
      herbs: [0, 0, 0, 3, 2], gold: 8000),
  // Huyết Sâm recipes, for heroes past the 30 Tẩy Tủy Đan.
  PillDef(
      id: 'daisongboi', name: 'Đại Song Bội Đan', kind: PillKind.buff, color: 0xFF7A90FF, minutes: 60,
      buffId: 'songboi', minLevel: 70,
      desc: 'Như Song Bội Đan (kinh nghiệm từ quái x2) nhưng kéo dài 60 phút, cộng chung thời gian với Song Bội Đan.',
      herbs: [0, 0, 0, 0, 3], gold: 2000),
  PillDef(
      id: 'daihoan', name: 'Đại Hoàn Đan', kind: PillKind.buff, color: 0xFFE83A5A, minutes: 30, minLevel: 70,
      desc: 'Sinh lực +15%, công lực +8%, phòng thủ +8% trong 30 phút. Cộng thêm với Cuồng Lực Đan và Kim Cang Đan.',
      herbs: [0, 0, 0, 2, 4], gold: 6000, bonus: {Bonus.hpPct: 0.15, Bonus.atkPct: 0.08, Bonus.defPct: 0.08}),
];

final Map<String, PillDef> pillById = {for (final p in pills) p.id: p};
