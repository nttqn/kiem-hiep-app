import 'package:flutter/material.dart';

import '../core/festival.dart';
import '../core/hanh.dart';
import '../core/world_boss.dart';
import '../services/leaderboard.dart';
import '../services/save.dart';
import 'theme.dart';
import '../core/i18n.dart';

/// Bảng hạ boss lễ hội (1.32.0): who beat the festival boss most, this
/// hero's place, and what the places pay once the land closes.
Future<void> showFestBoard(BuildContext context, FestDef f) {
  final lb = Leaderboard.instance;
  final h = SaveService.instance.hero;
  final board = festBoardId(f);
  Future<(List<LbEntry>, int?)> load() async {
    if (festOn(vnDayKey()) != null) await lb.submitFest(SaveService.instance.active, h, board);
    final rows = await lb.topFest(board);
    final mine = h.festBossAll > 0 ? await lb.placeFest(board, h.festBossAll) : null;
    return (rows, mine);
  }

  final future = lb.available ? load() : null;
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: lacquer,
      title: Text(tr('Bảng hạ boss · {p0}', {'p0': tr(f.name)}), style: titleStyle(18)),
      content: SizedBox(
        width: 560,
        height: 260,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
                tr('Hạ boss lễ hội nhiều nhất cả mùa. Hết lễ hội: hạng 1 «{t1}» +{s1} Tinh Phách, top {u2} «{t2}» +{s2}, top {u3} +{s3} Tinh Phách.', {
                  't1': tr(festRanks[0].title),
                  's1': festRanks[0].souls,
                  'u2': festRanks[1].upTo,
                  't2': tr(festRanks[1].title),
                  's2': festRanks[1].souls,
                  'u3': festRanks[2].upTo,
                  's3': festRanks[2].souls,
                }),
                style: small.copyWith(fontSize: 11)),
            const SizedBox(height: 4),
            Expanded(
              child: future == null
                  ? Center(child: Text(tr('Cần đăng nhập để xem bảng xếp hạng.'), style: body))
                  : FutureBuilder<(List<LbEntry>, int?)>(
                      future: future,
                      builder: (_, snap) {
                        if (snap.hasError) return Center(child: Text(tr('Không tải được bảng xếp hạng.'), style: body));
                        final data = snap.data;
                        if (data == null) return const Center(child: CircularProgressIndicator());
                        final (rows, mine) = data;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                                mine == null
                                    ? tr('Bạn đã hạ {n} boss lễ hội.', {'n': h.festBossAll})
                                    : tr('Bạn đã hạ {n} boss lễ hội · hạng #{mine}', {'n': h.festBossAll, 'mine': mine}),
                                style: bold.copyWith(color: goldLight, fontSize: 12)),
                            const SizedBox(height: 4),
                            Expanded(
                              child: rows.isEmpty
                                  ? Center(child: Text(tr('Chưa có ai trên bảng.'), style: body))
                                  : ListView.builder(
                                      itemCount: rows.length,
                                      itemBuilder: (_, i) => _row(i + 1, rows[i]),
                                    ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Đóng')))],
    ),
  );
}

Widget _row(int place, LbEntry e) {
  final hanh = Hanh.values[e.hanh.clamp(0, Hanh.values.length - 1)];
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      children: [
        SizedBox(
          width: 34,
          child: Text('#$place', style: bold.copyWith(fontSize: 12, color: place <= 3 ? goldLight : cream)),
        ),
        Icon(Icons.circle, size: 9, color: Color(hanh.color)),
        const SizedBox(width: 6),
        Expanded(child: Text(e.name, style: body.copyWith(fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis)),
        Text(e.rebirths > 0 ? tr('{r} chuyển · cấp {lv}', {'r': e.rebirths, 'lv': e.level}) : tr('Cấp {lv}', {'lv': e.level}),
            style: small.copyWith(fontSize: 10.5, color: creamDim)),
        const SizedBox(width: 10),
        SizedBox(
          width: 70,
          child: Text(fmt(e.power), style: bold.copyWith(fontSize: 12, color: const Color(0xFFBFE8FF)), textAlign: TextAlign.right),
        ),
      ],
    ),
  );
}

/// Pays the finished festival's board place when it can be read; the lines.
Future<List<String>> settleFestBoard(FestDef f) async {
  final h = SaveService.instance.hero;
  final lb = Leaderboard.instance;
  if (!h.festRankDue(f, vnDayKey()) || !lb.available) return const [];
  final place = await lb.placeFestMine(SaveService.instance.active, h, festBoardId(f));
  if (place == null) return const [];
  final lines = h.payFestRank(f, place);
  await SaveService.instance.save();
  return lines;
}
