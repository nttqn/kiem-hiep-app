import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/content.dart';
import '../core/gold_sets.dart';
import '../core/hanh.dart';
import '../core/hero.dart';
import '../core/manuals.dart';
import '../core/sect_duty.dart';
import '../core/world_boss.dart';
import '../services/analytics.dart';
import '../services/save.dart';
import 'lists.dart';
import 'play_screen.dart';
import 'sub_screen.dart';
import 'theme.dart';
import '../core/i18n.dart';

/// Sư môn: the hero's chức vị and khảo hạch, the day's chain of duties, and
/// Tàng Kinh Các where cống hiến is spent.
class SectScreen extends StatefulWidget {
  const SectScreen({super.key});

  @override
  State<SectScreen> createState() => _SectScreenState();
}

class _SectScreenState extends State<SectScreen> {
  HeroData get h => SaveService.instance.hero;
  final _rng = math.Random();

  void _changed() {
    SaveService.instance.save();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    h.sectRollDay(vnDayKey(), _rng);
    return SubScreen(
      title: tr('Sư môn · {sectName}', {'sectName': tr(h.sect.name)}),
      // Side panels narrow on a small phone so the duty keeps its room.
      child: LayoutBuilder(builder: (_, box) {
        final side = (box.maxWidth * 0.31).clamp(180.0, 250.0);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: side, child: _rankPanel()),
            const SizedBox(width: 8),
            Expanded(child: _dutyPanel()),
            const SizedBox(width: 8),
            SizedBox(width: side, child: _shopPanel()),
          ],
        );
      }),
    );
  }

  // ---------------------------------------------------------- chức vị

  Widget _rankPanel() {
    final next = h.nextSectRank;
    final bonus = sectRankBonus(h.hanh, h.sectRank);
    return Panel(
      padding: const EdgeInsets.all(10),
      border: hanhColor(h.hanh),
      // The numbers scroll; Khảo hạch stays in sight on a short phone.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              children: [
          Text(tr('Chức vị'), style: small),
          Text(tr(sectRanks[h.sectRank].name), style: titleStyle(20)),
          const SizedBox(height: 4),
          if (bonus.isEmpty)
            Text(tr('Chưa có thưởng chức vị'), style: small.copyWith(fontSize: 11))
          else
            Text(bonus.entries.map((e) => '${bonusLabel(e.key)} +${(e.value * 100).toStringAsFixed(1)}%').join(' · '),
                style: small.copyWith(fontSize: 11, color: const Color(0xFF8CE07A))),
          const SizedBox(height: 8),
          Text(tr('Cống hiến tích lũy: {p0}', {'p0': fmt(h.sectContrib)}), style: bold.copyWith(fontSize: 13)),
          if (next != null) ...[
            const SizedBox(height: 4),
            Bar(
              value: (h.sectContrib / next.need).clamp(0, 1).toDouble(),
              color: expGold,
              height: 8,
            ),
            const SizedBox(height: 4),
            Text(tr('Lên {nextName}: {p0} cống hiến · cấp {level}', {'nextName': tr(next.name), 'p0': fmt(next.need), 'level': next.level}),
                style: small.copyWith(fontSize: 11)),
            const SizedBox(height: 6),
            Text(tr('Khảo hạch: tỉ thí với {p0}', {'p0': sectExaminer(h.hanh, h.sectRank + 1)}),
                style: small.copyWith(fontSize: 11, color: cream)),
          ] else ...[
            const SizedBox(height: 8),
            Text(tr('Đã là Chưởng môn của {sectName}.', {'sectName': tr(h.sect.name)}), style: bold.copyWith(color: goldLight)),
          ],
              ],
            ),
          ),
          if (next != null) ...[
            const SizedBox(height: 4),
            LButton(
              label: tr('Khảo hạch'),
              icon: Icons.sports_kabaddi,
              color: seal,
              enabled: h.sectCanTrial,
              onTap: _trial,
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _trial() async {
    final r = h.sectExaminerNow();
    Analytics.instance.log('sect_trial_start', {'rank': h.sectRank + 1});
    await Navigator.of(context).push(fadeRoute(PlayScreen.dungeon(sectTrialDef(r))));
    if (mounted) setState(() {});
  }

  // ---------------------------------------------------------- nhiệm vụ

  Widget _dutyPanel() {
    final d = h.sectDuty;
    return Panel(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(tr('Nhiệm vụ sư môn'),
                    style: titleStyle(18), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 6),
              Text(tr('Hôm nay {sectDone}/{sectDutiesPerDay}', {'sectDone': h.sectDone, 'sectDutiesPerDay': sectDutiesPerDay}), style: bold.copyWith(fontSize: 13)),
            ],
          ),
          if (d == null) ...[
            const SizedBox(height: 4),
            Text(tr('Mỗi ngày {sectDutiesPerDay} việc nối nhau; việc thứ 5 và 10 là truy bắt phản đồ, thưởng gấp đôi.', {'sectDutiesPerDay': sectDutiesPerDay}),
                style: small.copyWith(fontSize: 11)),
            Expanded(
              child: Center(
                child: Text(tr('Hôm nay đã xong hết việc. Mai quay lại nhé!'),
                    style: body.copyWith(color: creamDim), textAlign: TextAlign.center),
              ),
            ),
          ] else ...[
            // The duty scrolls; Phục mệnh / Đi ngay stay in sight on a short
            // phone (1.13.0: Phục mệnh fell off the bottom).
            Expanded(
              child: ListView(
                children: [
            const SizedBox(height: 4),
            Text(tr('Mỗi ngày {sectDutiesPerDay} việc nối nhau; việc thứ 5 và 10 là truy bắt phản đồ, thưởng gấp đôi.', {'sectDutiesPerDay': sectDutiesPerDay}),
                style: small.copyWith(fontSize: 11)),
            const SizedBox(height: 8),
            Panel(
              padding: const EdgeInsets.all(10),
              border: d.done ? const Color(0xFF8CE07A) : gold,
              child: Row(
                children: [
                  Icon(_dutyIcon(d.kind), color: d.kind == DutyKind.traitor ? const Color(0xFFFF8A6A) : goldLight, size: 30),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr(d.goal), style: bold.copyWith(color: goldLight)),
                        Text(
                          d.kind == DutyKind.dungeon ? tr('Ải hoặc tầng tháp bất kỳ') : tr('Tại {mapName}', {'mapName': d.mapName}),
                          style: small,
                        ),
                        if (d.count > 1) Text(tr('Tiến độ {progress}/{count}', {'progress': d.progress, 'count': d.count}), style: small.copyWith(color: cream)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              tr('Thưởng: +{p0} cống hiến, '
              '{p1} lượng và kinh nghiệm', {'p0': dutyContribution(h.sectDone), 'p1': fmt(dutyGold(h.level) * (dutyContribution(h.sectDone) > 25 ? 2 : 1))}),
              style: small.copyWith(color: cream),
            ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                if (d.done)
                  Expanded(
                    child: LButton(
                      label: tr('Phục mệnh'),
                      color: jade,
                      onTap: () {
                        final lines = h.sectClaim(_rng);
                        if (lines == null) return;
                        Analytics.instance.log('sect_duty', {'n': h.sectDone});
                        _changed();
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(lines.join(' · '))));
                      },
                    ),
                  )
                else ...[
                  Expanded(child: LButton(label: tr('Đi ngay'), small: true, color: jade, onTap: () => _go(d))),
                  const SizedBox(width: 6),
                  // Short label: on small phones "Đi ngay" needs the room.
                  LButton(
                    label: fmt(dutyRerollCost(h.level)),
                    icon: Icons.refresh,
                    small: true,
                    color: const Color(0xFF5A4A3A),
                    enabled: h.gold >= dutyRerollCost(h.level),
                    onTap: () {
                      if (h.sectReroll(_rng)) _changed();
                    },
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  IconData _dutyIcon(DutyKind k) => switch (k) {
        DutyKind.kill => Icons.gps_fixed,
        DutyKind.boss => Icons.whatshot,
        DutyKind.herb => Icons.spa,
        DutyKind.fish => Icons.phishing,
        DutyKind.dungeon => Icons.castle,
        DutyKind.traitor => Icons.person_off,
      };

  Future<void> _go(SectDuty d) async {
    final Widget page = d.kind == DutyKind.dungeon ? const DungeonListScreen() : PlayScreen.field(mapById[d.map]!);
    await Navigator.of(context).push(fadeRoute(page));
    if (mounted) setState(() {});
  }

  // ---------------------------------------------------------- tàng kinh các

  Widget _shopPanel() {
    return Panel(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(tr('Tàng Kinh Các'), style: titleStyle(18)),
          Text(tr('Cống hiến: {p0}', {'p0': fmt(h.sectCoins)}), style: bold.copyWith(color: goldLight)),
          const SizedBox(height: 6),
          Expanded(
            child: ListView(
              children: [
                for (final o in sectOffers) _offer(o),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _offer(SectOffer o) {
    final locked = h.sectRank < o.rank;
    final name = switch (o.kind) {
      SectWare.gem => tr('Ngọc ngũ hành bậc {p0}', {'p0': sectGemTier(h.sectRank)}),
      _ => tr(o.name),
    };
    final pageLocked = o.kind == SectWare.page && !h.manualOpen;
    final left = o.perWeek > 0 ? h.wareLeft(o.wareId, o.perWeek) : -1;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Panel(
        padding: const EdgeInsets.fromLTRB(8, 6, 6, 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: bold.copyWith(fontSize: 12.5), maxLines: 2),
                  Text(
                    locked
                        ? tr('Cần chức {p0}', {'p0': tr(sectRanks[o.rank].name)})
                        : (pageLocked
                            ? tr('Bí kíp mở ở cấp {manualOpenLevel}', {'manualOpenLevel': manualOpenLevel})
                            : tr('{price} cống hiến', {'price': o.price}) +
                                (left >= 0 ? tr(' · tuần này còn {left}/{per}', {'left': left, 'per': o.perWeek}) : '')),
                    style: small.copyWith(fontSize: 11, color: locked || pageLocked ? const Color(0xFFFF8A7A) : creamDim),
                  ),
                ],
              ),
            ),
            LButton(
              label: tr('Đổi'),
              small: true,
              color: jade,
              enabled: !locked && !pageLocked && left != 0 && h.sectCoins >= o.price,
              onTap: () async {
                String? page;
                Hanh? hanh;
                if (o.kind == SectWare.page) {
                  page = await pickManualPage(context, h);
                  if (page == null) return;
                }
                if (o.kind == SectWare.gem7) {
                  hanh = await _pickHanh(context);
                  if (hanh == null) return;
                }
                if (h.sectBuy(o, _rng, page: page, hanh: hanh)) _changed();
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Lets the player pick the hành of a bought ngọc bậc 7.
Future<Hanh?> _pickHanh(BuildContext context) => showDialog<Hanh>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: lacquer,
        title: Text(tr('Chọn hành của ngọc'), style: titleStyle(18)),
        content: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final x in Hanh.values)
              LButton(
                label: tr(x.label),
                small: true,
                color: Color(x.color),
                onTap: () => Navigator.pop(ctx, x),
              ),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Hủy')))],
      ),
    );

/// Lets the player pick a skill and school for a bought page.
Future<String?> pickManualPage(BuildContext context, HeroData h) {
  final sect = h.sect;
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: lacquer,
      title: Text(tr('Chọn trang bí kíp'), style: titleStyle(18)),
      content: SizedBox(
        width: 560,
        height: 260,
        child: ListView(
          children: [
            for (final i in manualSkills(sect))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    SizedBox(width: 130, child: Text(tr(sect.skills[i].name), style: bold.copyWith(fontSize: 12.5))),
                    for (final k in manualKindsFor(sect.skills[i]))
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: LButton(
                          label: '${tr(manualKinds[k]!.name)} ${h.manualPagesOf(manualKey(sect.skills[i].id, k))}',
                          small: true,
                          color: const Color(0xFF5A3A7A),
                          // A full school takes no more pages.
                          enabled: h.manualPagesOf(manualKey(sect.skills[i].id, k)) < manualFullPages,
                          onTap: () => Navigator.pop(ctx, manualKey(sect.skills[i].id, k)),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Hủy')))],
    ),
  );
}
