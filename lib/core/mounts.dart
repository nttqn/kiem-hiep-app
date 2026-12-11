import 'dart:math' as math;

import 'sects.dart';
import 'i18n.dart';

/// Thú cưỡi: the hero rides one on every map. Each mount adds running speed
/// and one stat; feeding (gold) raises its level and both bonuses.
enum MountSource { gold, tower, arena, rebirth, abyss, sea, west, south, kunlun }

class MountDef {
  const MountDef({
    required this.id,
    required this.name,
    required this.desc,
    required this.look,
    required this.c1,
    required this.c2,
    required this.c3,
    required this.move,
    required this.bonus,
    required this.base,
    required this.perLv,
    required this.source,
    required this.need,
    this.aura = 0,
    this.skin = '',
  });

  final String id, name, desc;

  /// Drawing: horse, deer, tiger, kylin, sword.
  final String look;

  /// Body, mane (or stripes) and saddle colours.
  final int c1, c2, c3;

  /// Running speed bonus at level 1 (grows 1% a level).
  final double move;
  final Bonus bonus;
  final double base, perLv;
  final MountSource source;

  /// Gold price, tower floor, Uy danh price or rebirth count, by [source].
  final int need;

  /// Glow and sparkles round a dressed mount (see mount_skins.dart), 0 none.
  final int aura;

  /// The ngoại hình worn (a MountSkin id), '' for none: a painted mount
  /// looks for its own sheet (lib/render/mount_sprites.dart).
  final String skin;

  /// This mount wearing other colours; stats unchanged.
  MountDef skinned(int c1, int c2, int c3, int aura, {String skin = ''}) => MountDef(
      id: id, name: name, desc: desc, look: look, c1: c1, c2: c2, c3: c3,
      move: move, bonus: bonus, base: base, perLv: perLv, source: source, need: need, aura: aura, skin: skin);

  double moveAt(int lv) => move + 0.01 * (lv - 1);
  double bonusAt(int lv) => base + perLv * (lv - 1);

  String get bonusName => switch (bonus) {
        Bonus.hpPct => tr('Sinh lực'),
        Bonus.defPct => tr('Phòng thủ'),
        Bonus.atkPct => tr('Công lực'),
        Bonus.crit => tr('Chí mạng'),
        Bonus.skillDmg => tr('Uy lực kỹ năng'),
        _ => bonus.name,
      };

  String bonusText(int lv) => tr('Tốc chạy +{p0}% · '
      '{bonusName} +{p1}%', {'p0': (moveAt(lv) * 100).round(), 'bonusName': bonusName, 'p1': (bonusAt(lv) * 100).toStringAsFixed(1)});

  String get howTo => switch (source) {
        MountSource.gold => tr('Mua: {p0} lượng', {'p0': _thousands(need)}),
        MountSource.tower => tr('Vượt Tháp Thử Luyện tầng {need}', {'need': need}),
        MountSource.arena => tr('Đổi {p0} Uy danh ở Lôi đài', {'p0': _thousands(need)}),
        MountSource.rebirth => tr('Chuyển sinh lần {need}', {'need': need}),
        MountSource.abyss => tr('Hạ Cửu U Ma Tôn {need} lần (Cửu U Ma Vực)', {'need': need}),
        MountSource.sea => tr('Hạ Đông Hải Long Vương {need} lần (Đông Hải Quần Đảo)', {'need': need}),
        MountSource.west => tr('Hạ Xích Sa Pháp Vương {need} lần (Tây Vực Cổ Đạo)', {'need': need}),
        MountSource.south => tr('Hạ Vạn Độc Cổ Vương {need} lần (Miêu Cương Cổ Lâm)', {'need': need}),
        MountSource.kunlun => tr('Hạ Băng Ngọc Kỳ Lân {need} lần (Côn Lôn Tiên Cảnh)', {'need': need}),
      };
}

String _thousands(int n) {
  final s = '$n';
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(thouSep);
    b.write(s[i]);
  }
  return b.toString();
}

const int maxMountLevel = 10;

/// Hero level that lets them ride.
const int mountOpenLevel = 10;

const mounts = <MountDef>[
  MountDef(
      id: 'nau', name: 'Ngựa Nâu', look: 'horse', desc: 'Ngựa thồ chân chắc, bạn đồng hành của khách giang hồ.',
      c1: 0xFF8A5A34, c2: 0xFF3A2416, c3: 0xFFB3261E,
      move: 0.15, bonus: Bonus.hpPct, base: 0.03, perLv: 0.003, source: MountSource.gold, need: 5000),
  MountDef(
      id: 'bachma', name: 'Bạch Mã', look: 'horse', desc: 'Tuấn mã lông trắng như tuyết, phi nước đại không mỏi.',
      c1: 0xFFF2F0EA, c2: 0xFFC8C4BC, c3: 0xFF2A5A9A,
      move: 0.2, bonus: Bonus.defPct, base: 0.05, perLv: 0.004, source: MountSource.gold, need: 60000),
  MountDef(
      id: 'hanhuyet', name: 'Hãn Huyết Bảo Mã', look: 'horse', desc: 'Mồ hôi đỏ như máu, ngày đi nghìn dặm.',
      c1: 0xFFB8402A, c2: 0xFF5A1A10, c3: 0xFFE8C547,
      move: 0.25, bonus: Bonus.atkPct, base: 0.05, perLv: 0.004, source: MountSource.tower, need: 40),
  MountDef(
      id: 'bachho', name: 'Bạch Hổ', look: 'tiger', desc: 'Hổ trắng lôi đài, chỉ theo kẻ mạnh nhất.',
      c1: 0xFFF0EEE8, c2: 0xFF2A2A2E, c3: 0xFF3A6AA8,
      move: 0.25, bonus: Bonus.crit, base: 0.03, perLv: 0.002, source: MountSource.arena, need: 4000),
  MountDef(
      id: 'thanloc', name: 'Thần Lộc', look: 'deer', desc: 'Hươu thần chốn tiên sơn, sừng tỏa linh quang.',
      c1: 0xFFC89A5A, c2: 0xFFF4E8D0, c3: 0xFF3AA87A,
      move: 0.28, bonus: Bonus.skillDmg, base: 0.05, perLv: 0.004, source: MountSource.rebirth, need: 2),
  MountDef(
      id: 'kylan', name: 'Hỏa Kỳ Lân', look: 'kylin', desc: 'Thần thú lửa, chỉ phục tùng bậc tứ chuyển.',
      c1: 0xFFD8402E, c2: 0xFFFFC34A, c3: 0xFF3AD0C0,
      move: 0.3, bonus: Bonus.atkPct, base: 0.08, perLv: 0.005, source: MountSource.rebirth, need: 4),
  MountDef(
      id: 'huyenminh', name: 'Huyền Minh Kỳ Lân', look: 'kylin',
      desc: 'Kỳ lân đen của vực Cửu U, chỉ cúi đầu trước kẻ hạ được Ma Tôn.',
      c1: 0xFF2A1A3A, c2: 0xFFB04AFF, c3: 0xFFFF3A5A,
      move: 0.32, bonus: Bonus.atkPct, base: 0.1, perLv: 0.006, source: MountSource.abyss, need: 30),
  MountDef(
      id: 'longma', name: 'Long Mã', look: 'horse',
      desc: 'Ngựa thần mình phủ vảy rồng, rẽ sóng Đông Hải mà đi.',
      c1: 0xFF2E8AA0, c2: 0xFF8AE8D8, c3: 0xFFFFC34A,
      move: 0.27, bonus: Bonus.hpPct, base: 0.06, perLv: 0.004, source: MountSource.sea, need: 20),
  MountDef(
      id: 'bachda', name: 'Bạch Đà Tây Vực', look: 'camel',
      desc: 'Lạc đà trắng hai bướu của thương đoàn Tây Vực, vượt cát đỏ không biết mệt.',
      c1: 0xFFE8DCC4, c2: 0xFFB89A70, c3: 0xFFB3261E,
      move: 0.22, bonus: Bonus.defPct, base: 0.06, perLv: 0.004, source: MountSource.west, need: 15),
  // 1.19.0: the new side lands' mounts.
  MountDef(
      id: 'hacbao', name: 'Hắc Báo Miêu Cương', look: 'tiger',
      desc: 'Báo đen của Miêu tộc, lặng lẽ như bóng đêm giữa rừng độc.',
      c1: 0xFF2A2A34, c2: 0xFF3E3E4E, c3: 0xFF8CE07A,
      move: 0.2, bonus: Bonus.atkPct, base: 0.04, perLv: 0.003, source: MountSource.south, need: 12),
  MountDef(
      id: 'tienhac', name: 'Côn Lôn Tiên Hạc', look: 'crane',
      desc: 'Hạc tiên Dao Trì, chở người tu đạo bay qua biển mây Côn Lôn.',
      c1: 0xFFFFFFFF, c2: 0xFF1A1A1A, c3: 0xFF3AB8D0,
      move: 0.33, bonus: Bonus.skillDmg, base: 0.07, perLv: 0.005, source: MountSource.kunlun, need: 25),
  MountDef(
      id: 'cuusac', name: 'Cửu Sắc Thần Lộc', look: 'deer',
      desc: 'Hươu thần chín sắc, chỉ hiện thân trước bậc lục chuyển.',
      c1: 0xFFF4F0F8, c2: 0xFFB8A0FF, c3: 0xFFFFC34A,
      move: 0.34, bonus: Bonus.hpPct, base: 0.1, perLv: 0.006, source: MountSource.rebirth, need: 6),
  MountDef(
      id: 'phikiem', name: 'Thanh Phong Phi Kiếm', look: 'sword',
      desc: 'Ngự kiếm phi hành, đứng trên thân kiếm mà lướt gió vượt núi.',
      c1: 0xFFE8EEF4, c2: 0xFF6AD8FF, c3: 0xFFFFC34A,
      move: 0.33, bonus: Bonus.skillDmg, base: 0.06, perLv: 0.005, source: MountSource.tower, need: 100),
];

final Map<String, MountDef> mountById = {for (final m in mounts) m.id: m};

/// Gold to feed a mount from [lv] to lv+1.
int mountLevelCost(int lv) => (1500 * math.pow(lv, 1.7)).round();
