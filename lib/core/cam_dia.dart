import 'content.dart';
import 'hero.dart';
import 'ngo_dao.dart';
import 'i18n.dart';

/// Huyết Hải Cấm Địa (1.32.0): who may enter, and its tickets. The map
/// itself is [camDiaMap]; the world runs the ticket down while inside.
extension CamDia on HeroData {
  /// Hóa Thần or past, in the sixth life.
  bool get camDiaOpen => rebirths >= camDiaMap.rebirths && daoLv >= camDiaDao;

  /// Tickets bought on [day] (a VN day key).
  int camDiaBought(String day) => bcDay == day ? bcBuys : 0;

  /// Why a ticket cannot be bought on [day], or null when it can.
  String? camDiaCantBuy(String day) {
    if (!camDiaOpen) return tr('Cần đạt {p0}.', {'p0': daoName(camDiaDao)});
    if (camDiaBought(day) >= camDiaDayBuys) return tr('Hôm nay đã mua đủ {n} vé.', {'n': camDiaDayBuys});
    if (gold < camDiaFee) return tr('Không đủ lượng.');
    return null;
  }

  /// Buys one ticket on [day]; false when [camDiaCantBuy].
  bool buyCamDia(String day) {
    if (camDiaCantBuy(day) != null) return false;
    gold -= camDiaFee;
    if (bcDay != day) {
      bcDay = day;
      bcBuys = 0;
    }
    bcBuys++;
    bcLeft += camDiaMinutes * 60;
    return true;
  }
}

/// "47:05" for [sec] seconds of ticket.
String camDiaClock(double sec) {
  final s = sec.ceil().clamp(0, 999999);
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}
