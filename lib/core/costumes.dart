import 'arena.dart';
import 'sect_duty.dart';
import 'i18n.dart';

/// Ngoại trang: outfits that only change how the hero looks. Each one is
/// earned once (tower, rebirth, level 99, Boss Thế Giới, a Lôi đài season)
/// or bought with gold, and kept for good.
enum CostumeSource { tower, rebirth, level, worldBoss, gold, arena, sect, abyss, week, bloodSea, pass, fest, firstPay, fish, luanKiem }

class CostumeDef {
  const CostumeDef({
    required this.id,
    required this.name,
    required this.desc,
    required this.source,
    required this.need,
    required this.robe,
    required this.trim,
    required this.pants,
    this.cape = 0,
    this.blade = 0,
    this.glow = 0,
    this.aura = 0,
    this.armor = 0,
  });

  final String id, name, desc;
  final CostumeSource source;

  /// Tower floor, rebirth count, level, Boss Thế Giới milestone index, gold
  /// price or Lôi đài tier, by [source].
  final int need;

  // Look: outfit colours, then optional cape, blade and glow colours (0
  // keeps the gear's), drifting motes, and a floor for the armour look tier.
  final int robe, trim, pants, cape, blade, glow, aura, armor;

  String get howTo => switch (source) {
        CostumeSource.tower => tr('Vượt Tháp Thử Luyện tầng {need}', {'need': need}),
        CostumeSource.rebirth => tr('Chuyển sinh lần {need}', {'need': need}),
        CostumeSource.level => tr('Đạt cấp {need}', {'need': need}),
        CostumeSource.worldBoss => tr('Boss Thế Giới: nhận mốc {p0} sát thương', {'p0': const ['100 nghìn', '500 nghìn', '2 triệu', '6 triệu', '15 triệu'][need]}),
        CostumeSource.gold => tr('Mua với {p0} lượng', {'p0': _thousands(need)}),
        CostumeSource.arena => tr('Kết thúc một mùa Lôi đài ở hạng {p0}', {'p0': tr(arenaTiers[need].name)}),
        CostumeSource.sect => tr('Sư môn: đạt chức {p0}', {'p0': tr(sectRanks[need].name)}),
        CostumeSource.abyss => tr('Hạ Cửu U Ma Tôn {need} lần (Cửu U Ma Vực)', {'need': need}),
        CostumeSource.week => tr('Mở Rương 7 ngày (đủ 21 Mục tiêu 7 ngày)'),
        CostumeSource.bloodSea => tr('Hạ Huyết Hải Ma Đế {need} lần (U Minh Huyết Hải)', {'need': need}),
        CostumeSource.pass => tr('Lệnh Bài: bậc 30 nhánh Hào Kiệt (mùa {p0}, {p1}, {p2}…)', {'p0': need + 1, 'p1': need + 4, 'p2': need + 7}),
        CostumeSource.fest => tr('Đổi ở cửa hàng lễ hội'),
        CostumeSource.firstPay => tr('Quà nạp đầu (mua bất kỳ gói nào trong Ưu đãi)'),
        CostumeSource.luanKiem => tr('Luận Kiếm: đạt đủ mốc trong {need} tuần', {'need': need}),
        CostumeSource.fish => need == 0 ? tr('Đổi 600 Ngư tệ ở Ngư phủ') : tr('Câu được đủ 13 loài cá Huyền thoại'),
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

const costumes = <CostumeDef>[
  // 1.5.0: the reward for finishing Mục tiêu 7 ngày, found nowhere else.
  CostumeDef(
    id: 'thatnhat', name: 'Thất Nhật Hiệp Y', desc: 'Áo trắng viền ngọc của tân hiệp khách vượt qua bảy ngày đầu giang hồ.',
    source: CostumeSource.week, need: 1,
    robe: 0xFFF2F0EA, trim: 0xFF3AB8A8, pants: 0xFF2A3A48, cape: 0xFF2A8A8A, glow: 0xFF6AE8D8, aura: 0xFFB8FFF0,
    armor: 2,
  ),
  CostumeDef(
    id: 'thanhsam', name: 'Thanh Sam Thư Sinh', desc: 'Áo xanh nho nhã của kẻ sĩ giang hồ.',
    source: CostumeSource.gold, need: 150000,
    robe: 0xFF3F8A8A, trim: 0xFFE8E2D4, pants: 0xFF24484A,
  ),
  CostumeDef(
    id: 'bachy', name: 'Bạch Y Kiếm Khách', desc: 'Bạch y phiêu dật, một kiếm tung hoành.',
    source: CostumeSource.tower, need: 30,
    robe: 0xFFF2F2F0, trim: 0xFF9AA4AE, pants: 0xFFD8DCE0, cape: 0xFFE8ECF0, blade: 0xFFE8F4FF,
  ),
  CostumeDef(
    id: 'hacklong', name: 'Hắc Long Bào', desc: 'Long bào đen viền vàng của bậc tái sinh.',
    source: CostumeSource.rebirth, need: 1,
    robe: 0xFF22222A, trim: 0xFFE8C547, pants: 0xFF14141A, cape: 0xFF2A1A12,
  ),
  CostumeDef(
    id: 'tuvan', name: 'Tử Vân Đạo Bào', desc: 'Đạo bào tím như mây chiều trên đỉnh tháp.',
    source: CostumeSource.tower, need: 60,
    robe: 0xFF6A3A9A, trim: 0xFFE8D8F8, pants: 0xFF3A2258, cape: 0xFF4A2A72, aura: 0xFFC8A0FF,
  ),
  CostumeDef(
    id: 'phuong', name: 'Phượng Hoàng Y', desc: 'Lông vũ phượng hoàng rực lửa, thưởng dũng sĩ diệt boss.',
    source: CostumeSource.worldBoss, need: 3,
    robe: 0xFFD8401E, trim: 0xFFFFC84A, pants: 0xFF7A1A10, cape: 0xFFFF8A2A, glow: 0xFFFF8A3D, aura: 0xFFFFB03A,
  ),
  CostumeDef(
    id: 'tuyetanh', name: 'Tuyết Ảnh Dạ Hành', desc: 'Dạ hành y đen tuyền, ánh kiếm như tuyết.',
    source: CostumeSource.gold, need: 500000,
    robe: 0xFF1A1E2A, trim: 0xFFBFE8FF, pants: 0xFF10121A, blade: 0xFFBFE8FF, glow: 0xFF7FDBFF,
  ),
  CostumeDef(
    id: 'huyetma', name: 'Huyết Y Ma Tôn', desc: 'Huyết y nhuốm sát khí, đao kiếm đỏ như máu.',
    source: CostumeSource.rebirth, need: 3,
    robe: 0xFF5A0E12, trim: 0xFF1A0A0A, pants: 0xFF2A0608, cape: 0xFF1A0A0A, blade: 0xFFFF5A4A,
    glow: 0xFFFF2A2A, aura: 0xFFFF3A3A,
  ),
  CostumeDef(
    id: 'bangtam', name: 'Băng Tâm Tiên Y', desc: 'Tiên y trong như băng, thưởng cao thủ diệt boss.',
    source: CostumeSource.worldBoss, need: 4,
    robe: 0xFFCFEFFF, trim: 0xFF3F8FC8, pants: 0xFFE8F6FF, cape: 0xFFA8DCF8, blade: 0xFFBFE8FF,
    glow: 0xFF7FDBFF, aura: 0xFFBFE8FF,
  ),
  CostumeDef(
    id: 'minhchu', name: 'Võ Lâm Minh Chủ', desc: 'Lễ phục của minh chủ võ lâm, áo lam choàng đỏ.',
    source: CostumeSource.level, need: 99,
    robe: 0xFF22386A, trim: 0xFFE8C547, pants: 0xFF14203E, cape: 0xFFB3261E, armor: 3,
  ),
  CostumeDef(
    id: 'kimgiap', name: 'Kim Giáp Thần Tướng', desc: 'Kim giáp của thần tướng ngũ chuyển, rực sáng hào quang.',
    source: CostumeSource.rebirth, need: 5,
    robe: 0xFFE8B83A, trim: 0xFF8A2A1A, pants: 0xFF5A3A1A, cape: 0xFFB3261E, glow: 0xFFFFD45A,
    aura: 0xFFFFE07A, armor: 4,
  ),
  CostumeDef(
    id: 'loidai', name: 'Lôi Đài Bá Chủ', desc: 'Chiến bào tím viền vàng của kẻ đứng vững trên lôi đài.',
    source: CostumeSource.arena, need: 4,
    robe: 0xFF3A2A5A, trim: 0xFFFFD34A, pants: 0xFF1E1630, cape: 0xFF8A1A2A, glow: 0xFFC8A0FF, armor: 3,
  ),
  CostumeDef(
    id: 'chiton', name: 'Chí Tôn Chiến Bào', desc: 'Bạch bào choàng đỏ, chỉ dành cho bậc Võ Lâm Chí Tôn.',
    source: CostumeSource.arena, need: 6,
    robe: 0xFFF4F0E6, trim: 0xFFFF6A4A, pants: 0xFFD8D0C0, cape: 0xFFFF6A4A, glow: 0xFFFF8A5A,
    aura: 0xFFFFC07A, armor: 4,
  ),
  CostumeDef(
    id: 'truonglao', name: 'Trưởng Lão Bào', desc: 'Áo nâu viền lục của bậc trưởng lão, nghiêm cẩn mà ung dung.',
    source: CostumeSource.sect, need: 4,
    robe: 0xFF5A4030, trim: 0xFF7ACB8A, pants: 0xFF3A2A20, cape: 0xFF2E5A3E, armor: 2,
  ),
  CostumeDef(
    id: 'chuongmon', name: 'Chưởng Môn Lễ Phục', desc: 'Lễ phục chưởng môn, áo đen thêu vàng, khoác hồng bào.',
    source: CostumeSource.sect, need: 6,
    robe: 0xFF1E1A22, trim: 0xFFFFD34A, pants: 0xFF141018, cape: 0xFF9A1E2A, glow: 0xFFFFD34A,
    aura: 0xFFFFE8A0, armor: 3,
  ),
  CostumeDef(
    id: 'cuuu', name: 'Cửu U Ma Bào', desc: 'Hắc bào viền tử quang, nhuốm ma khí vực Cửu U.',
    source: CostumeSource.abyss, need: 10,
    robe: 0xFF1A1020, trim: 0xFFB04AFF, pants: 0xFF0E0A14, cape: 0xFF3A0A2A, glow: 0xFFB04AFF,
    aura: 0xFF8A4AFF, armor: 4,
  ),
  CostumeDef(
    id: 'huyethai', name: 'Huyết Hải Đế Bào', desc: 'Long bào đỏ thẫm viền vàng của kẻ đã hạ Huyết Hải Ma Đế.',
    source: CostumeSource.bloodSea, need: 10,
    robe: 0xFF5A0A12, trim: 0xFFFFC34A, pants: 0xFF1A0608, cape: 0xFF2A0408, glow: 0xFFFF3A3A,
    aura: 0xFFFF6A4A, armor: 4,
  ),
  // Lệnh Bài season outfits (1.10.0), in turn: battle_pass.dart's
  // passCostumes; [need] is the turn (season need + 1, + 4…).
  CostumeDef(
    id: 'lb_thanhvan', name: 'Thanh Vân Lệnh Bào', desc: 'Bạch bào viền thanh ngọc của bậc hào kiệt mang Lệnh Bài.',
    source: CostumeSource.pass, need: 0,
    robe: 0xFFE8F4F0, trim: 0xFF3AB8A0, pants: 0xFF2A4A48, cape: 0xFF1E6A68, glow: 0xFF6AE8D0,
    aura: 0xFF9AF0E0, armor: 3,
  ),
  CostumeDef(
    id: 'lb_xichdiem', name: 'Xích Diệm Lệnh Bào', desc: 'Hồng bào thêu vàng, rực như lửa luyện Lệnh Bài.',
    source: CostumeSource.pass, need: 1,
    robe: 0xFF9A1E1A, trim: 0xFFFFC34A, pants: 0xFF2A0E0A, cape: 0xFFE85A1A, glow: 0xFFFFA03A,
    aura: 0xFFFFC07A, armor: 3,
  ),
  CostumeDef(
    id: 'lb_hanbang', name: 'Hàn Băng Lệnh Bào', desc: 'Lam bào viền bạc, lạnh như băng tuyết đỉnh núi.',
    source: CostumeSource.pass, need: 2,
    robe: 0xFF2A4A8A, trim: 0xFFE8F0FF, pants: 0xFF141E3A, cape: 0xFF8AC8FF, glow: 0xFFBFE8FF,
    aura: 0xFFE0F4FF, armor: 3,
  ),
  // Lễ hội (festival.dart, 1.11.0): bought with the festival's coins.
  CostumeDef(
    id: 'fest_hanmai', name: 'Hàn Mai Tuyết Y', desc: 'Bạch y thêu hoa mai đỏ, choàng lông tuyết của đêm hội Đông Chí.',
    source: CostumeSource.fest, need: 0,
    robe: 0xFFF4F8FC, trim: 0xFFC8342A, pants: 0xFF8A1A1A, cape: 0xFFE8F0F8, glow: 0xFFFFB0B0,
    aura: 0xFFFFFFFF, armor: 3,
  ),
  // 1.32.0: the dearer Đông Chí outfit.
  CostumeDef(
    id: 'fest_hannguyet', name: 'Hàn Nguyệt Băng Tâm Y', desc: 'Lam y bạc như ánh trăng trên tuyết, viền ngọc băng, áo choàng sương giá của đêm dài nhất năm.',
    source: CostumeSource.fest, need: 0,
    robe: 0xFFBFD8F0, trim: 0xFFE8F4FF, pants: 0xFF2A4A7A, cape: 0xFF6A9AD0, glow: 0xFF9FE8FF,
    aura: 0xFFCFF4FF, armor: 3,
  ),
  // Quà nạp đầu (premium.dart, 1.16.0).
  CostumeDef(
    id: 'np_kimlan', name: 'Kim Lân Chiến Bào', desc: 'Hắc giáp vảy vàng, áo choàng kim tuyến của nghĩa sĩ góp sức cho giang hồ.',
    source: CostumeSource.firstPay, need: 0,
    robe: 0xFF1C1A22, trim: 0xFFFFD34A, pants: 0xFF0E0C12, cape: 0xFFB8862A, glow: 0xFFFFE07A,
    aura: 0xFFFFD34A, armor: 4,
  ),
  // Câu cá (1.26.0): bought at the Ngư phủ, or for every legend fish.
  CostumeDef(
    id: 'ngu_thanhba', name: 'Thanh Ba Ngư Y', desc: 'Áo tơi xanh sóng nước, đai cỏ bện của ngư phủ ven hồ.',
    source: CostumeSource.fish, need: 0,
    robe: 0xFF3E7A8A, trim: 0xFFD8C08A, pants: 0xFF2A4A52, cape: 0xFF8A7A4A,
  ),
  CostumeDef(
    id: 'ngu_longmon', name: 'Long Môn Ngư Bào', desc: 'Bào vảy cá chép hóa rồng, chỉ dành cho kẻ câu được mọi loài cá Huyền thoại.',
    source: CostumeSource.fish, need: 1,
    robe: 0xFFC8402A, trim: 0xFFFFD34A, pants: 0xFF2A1A3A, cape: 0xFF2A6AC8, glow: 0xFF8AD8FF,
    aura: 0xFFFFE08A, armor: 3,
  ),
  // Luận Kiếm (1.30.0): every milestone in lkCostumeWeeks weeks.
  CostumeDef(
    id: 'lk_bachy', name: 'Luận Kiếm Bạch Y', desc: 'Bạch y viền mực, thanh thoát như nét kiếm của người thắng bằng tay nghề.',
    source: CostumeSource.luanKiem, need: 4,
    robe: 0xFFF2F0E8, trim: 0xFF1E2430, pants: 0xFF3A4252, cape: 0xFF2A3448, glow: 0xFFBFE0FF,
    aura: 0xFFDCEBFF, armor: 3,
  ),
];

final Map<String, CostumeDef> costumeById = {for (final c in costumes) c.id: c};
