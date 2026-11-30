import 'dart:math' as math;

import 'content.dart';
import 'hanh.dart';
import 'sects.dart';
import 'i18n.dart';

/// Companion spirit beasts (linh thú): one follows the hero at a time,
/// spits a bolt of its phase at nearby monsters and raises one stat.
class PetDef {
  const PetDef({
    required this.id,
    required this.name,
    required this.hanh,
    required this.desc,
    required this.bonus,
    required this.base,
    required this.perLv,
    required this.look,
    this.price = 0,
    this.boss = '',
    required this.evolved,
    required this.power,
  });

  final String id;
  final String name;
  final Hanh hanh;
  final String desc;
  final Bonus bonus;
  final double base, perLv;

  /// Drawing style: crane, tiger, turtle, fox, kylin, dragon.
  final String look;

  /// Gold price in the shop, or 0 when it only drops from [boss].
  final int price;
  final String boss;

  /// Names after the first and second evolution (pet_evolve.dart, 1.30.0),
  /// and the thần thông evolving wakes.
  final List<String> evolved;
  final PetPower power;

  String nameAt(int stage) => stage <= 0 ? name : evolved[math.min(stage, evolved.length) - 1];

  double bonusAt(int lv) => base + perLv * petLevelUnits(lv);

  String get bonusName => switch (bonus) {
        Bonus.move => tr('Tốc chạy'),
        Bonus.crit => tr('Chí mạng'),
        Bonus.defPct => tr('Phòng thủ'),
        Bonus.skillDmg => tr('Uy lực kỹ năng'),
        Bonus.atkPct => tr('Công lực'),
        Bonus.aspd => tr('Tốc đánh'),
        _ => bonus.name,
      };

  String bonusText(int lv) => '$bonusName +${(bonusAt(lv) * 100).toStringAsFixed(1)}%';
}

const int maxPetLevel = 20;

/// Evolutions, each raising the level cap by [petStageLevels].
const int maxPetStage = 2;
const int petStageLevels = 10;
int petLevelCap(int stage) => maxPetLevel + petStageLevels * stage.clamp(0, maxPetStage);

/// What levels are worth: half past [maxPetLevel], so an evolved pet is a
/// step up and not a second hero.
double petLevelUnits(int lv) => math.min(lv, maxPetLevel) - 1 + 0.5 * math.max(0, lv - maxPetLevel);

/// Thần thông of an evolved pet: what it does by itself every
/// [petPowerEvery] seconds while foes are near.
enum PetPower { heal, shield, mana, strike }

const petPowerEvery = [0.0, 10.0, 8.0];
const petPowerValue = <PetPower, List<double>>{
  PetPower.heal: [0, 0.05, 0.08], // of max HP
  PetPower.shield: [0, 0.06, 0.10], // of max HP, for 5 seconds
  PetPower.mana: [0, 0.08, 0.12], // of max MP, and petManaCd off cooldowns
  PetPower.strike: [0, 2.0, 3.2], // of attack, on all foes round the target
};
const double petShieldTime = 5;
const double petStrikeRadius = 130;
double petManaCd(int stage) => 0.5 * stage;

String petPowerText(PetDef p, int stage) {
  final s = stage.clamp(1, maxPetStage);
  final sec = petPowerEvery[s].round();
  final pct = (petPowerValue[p.power]![s] * 100).round();
  return switch (p.power) {
    PetPower.heal => tr('Mỗi {s} giây hồi {pct}% sinh lực', {'s': sec, 'pct': pct}),
    PetPower.shield => tr('Mỗi {s} giây tạo khiên {pct}% sinh lực', {'s': sec, 'pct': pct}),
    PetPower.mana => tr('Mỗi {s} giây hồi {pct}% nội lực, giảm hồi chiêu {cd} giây', {'s': sec, 'pct': pct, 'cd': petManaCd(s)}),
    PetPower.strike => tr('Mỗi {s} giây đánh lan {pct}% công lực', {'s': sec, 'pct': pct}),
  };
}

const pets = <PetDef>[
  PetDef(
      id: 'crane', name: 'Bạch Hạc', hanh: Hanh.kim, look: 'crane',
      desc: 'Hạc trắng tiên cảnh, cõng chủ nhân lướt nhanh như gió.',
      bonus: Bonus.move, base: 0.06, perLv: 0.004, price: 6000,
      evolved: ['Vân Hạc', 'Cửu Tiêu Vân Hạc'], power: PetPower.heal),
  PetDef(
      id: 'tiger', name: 'Hắc Hổ', hanh: Hanh.moc, look: 'tiger',
      desc: 'Mãnh hổ rừng sâu, vồ mồi không bao giờ trượt.',
      bonus: Bonus.crit, base: 0.03, perLv: 0.0025, boss: 'banditBoss',
      evolved: ['Hắc Vân Hổ', 'U Minh Hổ Vương'], power: PetPower.strike),
  PetDef(
      id: 'turtle', name: 'Huyền Quy', hanh: Hanh.tho, look: 'turtle',
      desc: 'Rùa thần ngàn năm, mai cứng hơn sắt thép.',
      bonus: Bonus.defPct, base: 0.06, perLv: 0.006, boss: 'scorpionKing',
      evolved: ['Huyền Giáp Quy', 'Huyền Vũ Thần Quy'], power: PetPower.shield),
  PetDef(
      id: 'fox', name: 'Tuyết Hồ', hanh: Hanh.thuy, look: 'fox',
      desc: 'Hồ ly tuyết linh, khuếch đại nội công của chủ.',
      bonus: Bonus.skillDmg, base: 0.05, perLv: 0.005, boss: 'yetiKing',
      evolved: ['Tam Vĩ Tuyết Hồ', 'Cửu Vĩ Tuyết Hồ'], power: PetPower.mana),
  PetDef(
      id: 'kylin', name: 'Kỳ Lân Con', hanh: Hanh.hoa, look: 'kylin',
      desc: 'Hậu duệ Hỏa Kỳ Lân, hơi thở nóng như dung nham.',
      bonus: Bonus.atkPct, base: 0.05, perLv: 0.005, boss: 'kylin',
      evolved: ['Xích Diễm Kỳ Lân', 'Thánh Hỏa Kỳ Lân'], power: PetPower.strike),
  PetDef(
      id: 'dragon', name: 'Tiểu Bạch Long', hanh: Hanh.kim, look: 'dragon',
      desc: 'Rồng con của Bạch Long Vương, ra đòn nhanh như chớp.',
      bonus: Bonus.aspd, base: 0.04, perLv: 0.003, boss: 'whiteDragon',
      evolved: ['Ngân Long', 'Cửu Thiên Thần Long'], power: PetPower.strike),
];

final Map<String, PetDef> petById = {for (final p in pets) p.id: p};

/// Gold to raise a pet from [lv] to lv+1.
int petLevelCost(int lv) => (400 * math.pow(lv, 1.6)).round();

/// Bolt damage as a multiple of the hero's attack.
double petPower(int lv) => 0.3 + 0.03 * petLevelUnits(lv);
const double petAttackInterval = 1.5;
const double petRange = 280;

/// Pet that drops from boss [mobId], if any.
PetDef? petFromBoss(String mobId) {
  for (final p in pets) {
    if (p.boss == mobId) return p;
  }
  return null;
}

/// A boss drops its pet 20% of the time, and surely by the fifth kill.
const double petDropChance = 0.2;
const int petPity = 5;

String petSource(PetDef p) =>
    p.price > 0 ? tr('Mua tại tiệm: {price} lượng', {'price': p.price}) : tr('Rơi từ {p0}', {'p0': tr(mobById[p.boss]!.name)});
