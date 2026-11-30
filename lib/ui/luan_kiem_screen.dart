import 'package:flutter/material.dart';

import '../core/content.dart';
import '../core/hanh.dart';
import '../core/hero.dart';
import '../core/i18n.dart';
import '../core/luan_kiem.dart';
import '../core/world_boss.dart' show vnDayKey;
import '../services/analytics.dart';
import '../services/leaderboard.dart';
import '../services/save.dart';
import 'cloud_panel.dart';
import 'endgame_screens.dart' show huntDaysLeftShown;
import 'hero_card.dart';
import 'play_screen.dart';
import 'sub_screen.dart';
import 'theme.dart';
import 'world_boss_screen.dart' show BossPreview;

/// Luận Kiếm (1.30.0): the week's three bosses, the milestones, and the
/// sect's board of times.
class LuanKiemScreen extends StatefulWidget {
  const LuanKiemScreen({super.key});

  @override
  State<LuanKiemScreen> createState() => _LuanKiemScreenState();
}

class _LuanKiemScreenState extends State<LuanKiemScreen> {
  HeroData get h => SaveService.instance.hero;
  Leaderboard get lb => Leaderboard.instance;

  /// The sect whose board is shown.
  late int _sect = h.hanh.index;
  List<LbEntry>? _rows;
  int? _place;
  bool _failed = false;
  int _load = 0;

  @override
  void initState() {
    super.initState();
    h.lkRoll(vnDayKey());
    _loadBoard();
    _settle();
  }

  /// Last week's place and its reward, once the board can be reached.
  Future<void> _settle() async {
    final lines = await settleLuanKiem();
    if (lines.isEmpty || !mounted) return;
    setState(() {});
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: lacquer,
        title: Text(tr('Thưởng Luận Kiếm'), style: titleStyle(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(lines.first, style: bold.copyWith(color: goldLight)),
            const SizedBox(height: 6),
            for (final l in lines.skip(1)) Text('• $l', style: body),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Nhận')))],
      ),
    );
  }

  Future<void> _loadBoard() async {
    if (!lb.available) return;
    final n = ++_load;
    setState(() {
      _rows = null;
      _failed = false;
    });
    final slot = SaveService.instance.active;
    if (slot >= 0) await lb.submitLk(slot, h);
    try {
      final rows = await lb.topLk(h.lkWeek, _sect);
      final mine = _sect == h.hanh.index && h.lkBest > 0 && !lb.hidden ? await lb.placeLk(h.lkWeek, _sect, h.lkBest) : null;
      if (!mounted || n != _load) return;
      setState(() {
        _rows = rows;
        _place = mine;
      });
    } catch (_) {
      if (mounted && n == _load) setState(() => _failed = true);
    }
  }

  Future<void> _fight() async {
    if (!h.lkStart(vnDayKey())) return;
    await SaveService.instance.save();
    if (!mounted) return;
    Analytics.instance.log('luan_kiem_start', {'level': h.level, 'cs': h.rebirths});
    await Navigator.of(context).push(fadeRoute(PlayScreen.dungeon(lkDungeon(h, h.lkWeek))));
    await SaveService.instance.save();
    if (!mounted) return;
    setState(() {});
    _loadBoard();
  }

  Widget _line(String s, {Color color = cream, double size = 13}) => Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Text(s, style: body.copyWith(fontSize: size, color: color)),
      );

  @override
  Widget build(BuildContext context) {
    h.lkRoll(vnDayKey());
    final wk = lkWeekOf(h.lkWeek);
    final left = h.lkTriesLeft;
    return SubScreen(
      title: tr('Luận Kiếm'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 250,
            child: Panel(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(tr('Tuần này'), style: titleStyle(20), textAlign: TextAlign.center),
                  Expanded(
                    child: Row(
                      children: [
                        for (final id in wk.bosses)
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(child: FittedBox(child: BossPreview(def: mobById[id]!, size: 110))),
                                Text(tr(mobById[id]!.name),
                                    style: small.copyWith(fontSize: 10.5, color: cream),
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(h.lkBest > 0 ? tr('Kỷ lục tuần: {t}', {'t': lkTimeLabel(h.lkBest)}) : tr('Chưa có thành tích tuần này'),
                      style: bold.copyWith(color: goldLight), textAlign: TextAlign.center),
                  Text(tr('Làm mới sau {p0} ngày', {'p0': huntDaysLeftShown()}), style: small, textAlign: TextAlign.center),
                  const SizedBox(height: 6),
                  LButton(
                    label: !h.lkOpen
                        ? tr('Mở ở cấp {lv}', {'lv': lkOpenLevel})
                        : left > 0
                            ? tr('Khiêu chiến · {left} lượt', {'left': left})
                            : tr('Hết lượt hôm nay'),
                    icon: Icons.sports_martial_arts,
                    enabled: h.lkOpen && left > 0,
                    onTap: _fight,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Panel(
              padding: const EdgeInsets.all(12),
              child: ListView(
                children: [
                  Text(tr('Ai cũng như ai, hơn nhau ở tay nghề'), style: titleStyle(18)),
                  _line(tr('Mọi người cùng phái dùng chung cấp 99, trang bị, ngọc và tiềm năng như nhau. Lực chiến thật không có tác dụng. '
                      'Chỉ giữ ngoại hình, Lưu phái và cài đặt tự đánh của bạn.')),
                  _line(tr('Hạ lần lượt 3 boss thật nhanh, né vùng đỏ. Mỗi trận {hp} bình máu, {mp} bình nội lực, ngã là thua.',
                      {'hp': lkHpPots, 'mp': lkMpPots})),
                  _line(tr('{n} lượt mỗi ngày. Trận đấu không rơi đồ, không tốn đồ của nhân vật thật.', {'n': lkTriesPerDay}), color: creamDim),
                  const SizedBox(height: 4),
                  Text(tr('Mốc thưởng tuần'), style: bold.copyWith(color: goldLight)),
                  for (var i = 0; i < lkMarks.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Row(
                        children: [
                          Icon(h.lkMarkPaid(i) ? Icons.check_circle : Icons.circle_outlined,
                              size: 15, color: h.lkMarkPaid(i) ? const Color(0xFF8CE07A) : creamDim),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              tr('Trong {s} giây: {g} lượng, {iron} Thần Thiết', {
                                    's': lkMarks[i].seconds,
                                    'g': fmt(lkMarks[i].goldFor(h)),
                                    'iron': lkMarks[i].iron,
                                  }) +
                                  (lkMarks[i].stones > 0 ? tr(', {n} Tinh Thạch', {'n': lkMarks[i].stones}) : '') +
                                  (lkMarks[i].gemTier > 0 ? tr(', 1 ngọc bậc {n}', {'n': lkMarks[i].gemTier}) : ''),
                              style: body.copyWith(fontSize: 12.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  _line(tr('Đủ cả mốc trong {n} tuần ({have}/{n}): ngoại trang Luận Kiếm Bạch Y.', {'n': lkCostumeWeeks, 'have': h.lkFull.clamp(0, lkCostumeWeeks)}),
                      color: creamDim),
                  const SizedBox(height: 4),
                  Text(tr('Thưởng xếp hạng tuần, riêng từng phái'), style: bold.copyWith(color: goldLight)),
                  for (var i = 0; i < lkRanks.length; i++)
                    _line(
                        tr('Hạng {a}: {iron} Thần Thiết, {n} Tinh Thạch', {
                              'a': i == 0 ? '1' : '${lkRanks[i - 1].upTo + 1}–${lkRanks[i].upTo}',
                              'iron': lkRanks[i].iron,
                              'n': lkRanks[i].stones,
                            }) +
                            (lkRanks[i].title.isNotEmpty ? tr(', danh hiệu « {t} »', {'t': tr(lkRanks[i].title)}) : ''),
                        size: 12.5),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(width: 240, child: _board()),
        ],
      ),
    );
  }

  Widget _board() {
    final me = lb.myUid;
    Widget list;
    if (!lb.available) {
      list = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(tr('Đăng nhập để lên bảng xếp hạng'), style: bold.copyWith(color: cream), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          LButton(label: tr('Đăng nhập'), small: true, color: jade, onTap: () => showCloudPanel(context)),
        ],
      );
    } else if (_failed) {
      list = Center(child: Text(tr('Không tải được, thử lại sau.'), style: small));
    } else if (_rows == null) {
      list = const Center(child: CircularProgressIndicator(color: goldLight));
    } else if (_rows!.isEmpty) {
      list = Center(child: Text(tr('Chưa có ai. Hãy là người đầu tiên!'), style: small, textAlign: TextAlign.center));
    } else {
      list = ListView.builder(
        itemCount: _rows!.length,
        itemBuilder: (_, i) {
          final e = _rows![i];
          final mine = me != null && e.id.startsWith('${me}_');
          return GestureDetector(
            onTap: () => showLbHeroMenu(context, e, mine: mine),
            child: Container(
              margin: const EdgeInsets.only(bottom: 3),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: mine ? Color.lerp(lacquer, seal, 0.35) : lacquerDeep,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  SizedBox(width: 26, child: Text('${i + 1}', style: bold.copyWith(color: i < 3 ? goldLight : cream))),
                  Expanded(child: Text(e.name, style: small.copyWith(fontSize: 12, color: cream), overflow: TextOverflow.ellipsis)),
                  Text(lkTimeLabel(e.power), style: bold.copyWith(fontSize: 12, color: const Color(0xFFFF9A5A))),
                ],
              ),
            ),
          );
        },
      );
    }
    return Panel(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final hn in Hanh.values)
                GestureDetector(
                  onTap: () {
                    if (_sect == hn.index) return;
                    _sect = hn.index;
                    _loadBoard();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                    decoration: BoxDecoration(
                      color: _sect == hn.index ? seal : lacquerDeep,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _sect == hn.index ? goldLight : hanhColor(hn).withValues(alpha: 0.6)),
                    ),
                    child: Text(tr(hn.label), style: bold.copyWith(fontSize: 11.5, color: hanhColor(hn))),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          if (_place != null && _sect == h.hanh.index)
            Text(tr('Hạng của bạn: #{_place}', {'_place': _place}), style: bold.copyWith(color: goldLight)),
          Expanded(child: list),
        ],
      ),
    );
  }
}

/// Pays the finished week's Luận Kiếm place when the board can be reached;
/// what was paid.
Future<List<String>> settleLuanKiem() async {
  final h = SaveService.instance.hero;
  final lb = Leaderboard.instance;
  h.lkRoll(vnDayKey());
  if (!h.lkRankDue || !lb.available) return const [];
  final place = await lb.placeLkWeek(SaveService.instance.active, h);
  if (place == null) return const [];
  final lines = h.payLkRank(place);
  await SaveService.instance.save();
  return lines;
}
