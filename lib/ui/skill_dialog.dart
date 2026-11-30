import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/hero.dart';
import '../core/i18n.dart';
import '../core/manuals.dart';
import '../core/sects.dart';
import 'theme.dart';

/// What skill [i] of [h] does in full: the whole description, its numbers
/// now and a level up ([numbers], the card's line), reach, status, bí kíp
/// and Lưu phái. Opened by a tap or a long press on the skill's card.
Future<void> showSkillInfo(BuildContext context, HeroData h, int i, String Function(SkillDef s, int lv) numbers) {
  final base = h.sect.skills[i];
  final s = h.castSkill(i);
  final lv = h.skillLv[i];
  final cap = h.skillCap(i);
  final mod = h.branchDef?.mods.where((m) => m.skill == base.id).firstOrNull;
  final manual = h.manualOf(base.id);

  String n1(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
  final more = <String>[
    if (!s.isPassive && h.stats.cdr > 0)
      tr('Hồi chiêu thực tế: {p0}s (đã giảm {p1}%)',
          {'p0': n1(s.cooldown * (1 - h.stats.cdr)), 'p1': (h.stats.cdr * 100).round()}),
    if (s.range > 0) tr('Tầm đánh: {p0}', {'p0': s.range.round()}),
    if (s.radius > 0) tr('Bán kính: {p0}', {'p0': s.radius.round()}),
    if (s.pierce) tr('Xuyên qua mục tiêu'),
    switch (s.status) {
      Status.stun => tr('Choáng {p0}s (boss kháng phần lớn)', {'p0': n1(s.statusTime)}),
      Status.slow => tr('Làm chậm {p0}% trong {p1}s', {'p0': (s.statusPower * 100).round(), 'p1': n1(s.statusTime)}),
      Status.poison => tr('Trúng độc: mỗi giây {p0}% công lực, trong {p1}s',
          {'p0': (s.statusPower * 100).round(), 'p1': n1(s.statusTime)}),
      Status.burn => tr('Thiêu đốt: mỗi giây {p0}% công lực, trong {p1}s',
          {'p0': (s.statusPower * 100).round(), 'p1': n1(s.statusTime)}),
      Status.none => '',
    },
  ].where((t) => t.isNotEmpty).toList();

  Widget line(String label, String text, {Color color = cream}) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text.rich(TextSpan(children: [
          TextSpan(text: '$label: ', style: bold.copyWith(fontSize: 13, color: goldLight)),
          TextSpan(text: text, style: small.copyWith(fontSize: 13, color: color)),
        ])),
      );

  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: lacquer,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      titlePadding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      title: Row(
        children: [
          SizedBox(width: 40, height: 40, child: SkillIcon(base, h.hanh, locked: !h.skillOpen(i))),
          const SizedBox(width: 10),
          Expanded(child: Text(tr(base.name), style: titleStyle(20), maxLines: 1, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 8),
          Text(h.skillOpen(i) ? '$lv/$cap' : tr('Cấp {unlock} mở', {'unlock': base.unlock}),
              style: bold.copyWith(fontSize: 14, color: h.skillOpen(i) ? cream : const Color(0xFFFF8A7A))),
        ],
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr(base.desc), style: body),
              line(tr('Cấp {p0}', {'p0': math.max(1, lv)}), numbers(s, math.max(1, lv))),
              if (lv > 0 && lv < cap)
                line(tr('Cấp {p0}', {'p0': lv + 1}), numbers(s, lv + 1), color: const Color(0xFF8CE07A)),
              if (more.isNotEmpty) ...[
                const SizedBox(height: 6),
                for (final t in more) Text('• $t', style: small.copyWith(fontSize: 12.5, color: cream)),
              ],
              if (manual != null)
                line(
                    tr('Bí kíp {p0} · tầng {p1}',
                        {'p0': tr(manualKinds[manual]!.name), 'p1': h.manualLevel(manualKey(base.id, manual))}),
                    manualEffect(base, manual, h.manualLevel(manualKey(base.id, manual)), h.hanh),
                    color: const Color(0xFFE0C8FF)),
              if (mod != null) line(tr(h.branchDef!.name), tr(mod.note)),
            ],
          ),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Đóng')))],
    ),
  );
}
