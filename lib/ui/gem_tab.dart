import 'package:flutter/material.dart';

import '../core/gem_extras.dart';
import '../core/gems.dart';
import '../core/hanh.dart';
import '../core/hero.dart';
import '../core/items.dart';
import '../services/save.dart';
import 'theme.dart';
import '../core/i18n.dart';

/// A faceted gem in its phase colour with one pip per tier.
class GemIcon extends StatelessWidget {
  const GemIcon({super.key, required this.gem, this.size = 30, this.dim = false});
  final Gem? gem;
  final double size;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final g = gem;
    if (g == null) return CustomPaint(size: Size.square(size), painter: _GemPainter(gem, dim));
    // 1.11.1: the painted gem of its phase, the tier pips drawn below it.
    return SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          Positioned.fill(
            bottom: size * 0.12,
            child: Opacity(
              opacity: dim ? 0.35 : 1,
              child: Image.asset(
                'assets/art/icons/gem_${g.hanh.name}.webp',
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, _, _) => CustomPaint(painter: _GemPainter(gem, dim)),
              ),
            ),
          ),
          Positioned.fill(child: CustomPaint(painter: _GemPainter(gem, dim, pipsOnly: true))),
        ],
      ),
    );
  }
}

class _GemPainter extends CustomPainter {
  _GemPainter(this.gem, this.dim, {this.pipsOnly = false});
  final Gem? gem;
  final bool dim;
  final bool pipsOnly;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final g = gem;
    if (pipsOnly && g != null) {
      _pips(c, w, h, g);
      return;
    }
    if (g == null) {
      // Empty socket: a dark ring.
      c.drawCircle(Offset(w / 2, h / 2), w * 0.36, Paint()..color = const Color(0xFF120A08));
      c.drawCircle(
          Offset(w / 2, h / 2),
          w * 0.36,
          Paint()
            ..color = gold.withValues(alpha: 0.5)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4);
      return;
    }
    final col = Color(g.hanh.color).withValues(alpha: dim ? 0.35 : 1);
    final p = Path()
      ..moveTo(w * 0.5, h * 0.08)
      ..lineTo(w * 0.86, h * 0.36)
      ..lineTo(w * 0.5, h * 0.82)
      ..lineTo(w * 0.14, h * 0.36)
      ..close();
    c.drawPath(
        p,
        Paint()
          ..color = col.withValues(alpha: dim ? 0.15 : 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    c.drawPath(
        p,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(col, Colors.white, 0.45)!, col, Color.lerp(col, Colors.black, 0.35)!],
          ).createShader(Offset.zero & s));
    // Thiên (8): a gold rim instead of the dark one.
    final thien = g.tier >= 8;
    c.drawPath(
        p,
        Paint()
          ..color = thien ? goldLight : const Color(0xFF2A1810)
          ..style = PaintingStyle.stroke
          ..strokeWidth = thien ? 1.8 : 1.2);
    c.drawLine(Offset(w * 0.14, h * 0.36), Offset(w * 0.86, h * 0.36),
        Paint()..color = Colors.white.withValues(alpha: 0.6)..strokeWidth = 0.8);
    _pips(c, w, h, g);
  }

  /// Tier pips, closer together for eight (Thiên, in gold).
  void _pips(Canvas c, double w, double h, Gem g) {
    final thien = g.tier >= 8;
    final gap = thien ? 0.11 : 0.14;
    for (var i = 0; i < g.tier; i++) {
      final x = w * 0.5 + (i - (g.tier - 1) / 2) * w * gap;
      c.drawCircle(Offset(x, h * 0.93), w * (thien ? 0.05 : 0.045) + 0.6, Paint()..color = const Color(0xFF2A1810));
      c.drawCircle(Offset(x, h * 0.93), w * (thien ? 0.04 : 0.045), Paint()..color = thien ? const Color(0xFFFFF4C8) : goldLight);
    }
  }

  @override
  bool shouldRepaint(_GemPainter old) => old.gem != gem || old.dim != dim || old.pipsOnly != pipsOnly;
}

/// Character screen tab: socket gems into worn gear, fuse gems.
class GemTab extends StatefulWidget {
  const GemTab({super.key, required this.onChanged, required this.openItem});
  final VoidCallback onChanged;
  final void Function(Item it) openItem;

  @override
  State<GemTab> createState() => _GemTabState();
}

class _GemTabState extends State<GemTab> {
  HeroData get h => SaveService.instance.hero;
  Slot? _sel;
  String? _msg;

  Item? get _item => _sel == null ? null : h.equip[_sel];

  void _changed([String? msg]) {
    SaveService.instance.save();
    setState(() => _msg = msg);
    widget.onChanged();
  }

  void _socket(Gem g) {
    final it = _item;
    if (it == null) {
      setState(() => _msg = tr('Chọn một món đồ đang mặc ở bên trái trước.'));
      return;
    }
    if (it.gems.isEmpty) {
      setState(() => _msg = tr('{itName} không có lỗ khảm (cần độ hiếm Tinh xảo trở lên).', {'itName': tr(it.name)}));
      return;
    }
    var i = it.gems.indexOf(null);
    if (i < 0) i = 0; // all full: replace the first
    h.socketGem(it, i, g);
    _changed(tr('Đã khảm {gName} vào {itName}.', {'gName': tr(g.name), 'itName': tr(it.name)}));
  }

  @override
  Widget build(BuildContext context) {
    final phases = h.gemPhases;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 330,
          child: Panel(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(tr('Trang bị đang mặc · chạm để chọn, chạm ngọc để gỡ'), style: small),
                const SizedBox(height: 4),
                Expanded(
                  child: ListView(
                    children: [for (final s in Slot.values) _row(s)],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Panel(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    for (final hn in Hanh.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: _phasePip(hn),
                      ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _ringInfo,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(setBonusText(phases),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: bold.copyWith(fontSize: 12, color: phases >= 3 ? goldLight : creamDim)),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(ringText(h.gemRing),
                                  style: bold.copyWith(fontSize: 11.5, color: h.gemRing.$1 > 0 ? const Color(0xFF8CE07A) : creamDim)),
                            ),
                          ],
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: _ringInfo,
                      child: const Padding(
                        padding: EdgeInsets.only(left: 4),
                        child: Icon(Icons.info_outline, size: 18, color: goldLight),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(child: LButton(label: tr('Hợp tất cả'), icon: Icons.merge_type, small: true, color: jade, onTap: _fuseAllDialog)),
                    const SizedBox(width: 6),
                    Expanded(child: LButton(label: tr('Chuyển hệ'), icon: Icons.swap_horiz, small: true, color: const Color(0xFF3A6A8A), onTap: _convertDialog)),
                    const SizedBox(width: 6),
                    Expanded(child: LButton(label: tr('Luyện hóa'), icon: Icons.auto_awesome, small: true, color: const Color(0xFF8A2A6A), onTap: _refineDialog)),
                  ],
                ),
                const SizedBox(height: 6),
                Expanded(child: _bagGrid()),
                if (_msg != null) Text(_msg!, style: small.copyWith(color: cream), maxLines: 2),
                if (MediaQuery.sizeOf(context).height >= 420)
                Text(tr('Ngọc cùng hệ {hanhLabel} với môn phái (bản mệnh) mạnh hơn 50%. '
                    'Ngọc rơi từ quái theo hệ của quái, đầu lĩnh luôn rơi.', {'hanhLabel': tr(h.hanh.label)}),
                    style: small.copyWith(fontSize: 11)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _ringInfo() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: lacquer,
        title: Text(tr('Vòng Ngũ Hành'), style: titleStyle(20)),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    tr('Cứ đủ 5 ngọc khác hệ (Kim, Mộc, Thủy, Hỏa, Thổ) trên đồ đang mặc là một bộ, tối đa {max} bộ. '
                        'Bộ ngọc Thiên tăng {p}% công lực và sinh lực, nhân sau cùng; bộ có ngọc thấp hơn tính theo viên thấp nhất.',
                        {'max': ringMax, 'p': (ringBonus * 100).round()}),
                    style: body),
                const SizedBox(height: 8),
                for (final hn in Hanh.values)
                  Text(
                      tr('{hanh}: {n} viên', {
                        'hanh': tr(hn.label),
                        'n': h.equip.values.fold<int>(0, (a, it) => a + it.gems.where((g) => g?.hanh == hn).length)
                      }),
                      style: small.copyWith(color: cream)),
                const SizedBox(height: 8),
                Text(ringText(h.gemRing), style: bold.copyWith(color: goldLight)),
              ],
            ),
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Đóng')))],
      ),
    );
  }

  Widget _phasePip(Hanh hn) {
    final on = h.equip.values.any((it) => it.gems.any((g) => g?.hanh == hn));
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? hanhColor(hn) : lacquerDeep,
        border: Border.all(color: hanhColor(hn), width: 1.5),
      ),
      // Two letters in English, where Wood and Water share the first.
      child: Text(tr(hn.label).substring(0, currentLang == Lang.en ? 2 : 1), style: TextStyle(fontSize: currentLang == Lang.en ? 8.5 : 10, fontWeight: FontWeight.w800, color: on ? Colors.white : creamDim)),
    );
  }

  Widget _row(Slot s) {
    final it = h.equip[s];
    final sel = _sel == s;
    return GestureDetector(
      onTap: () => setState(() => _sel = s),
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          color: sel ? Color.lerp(lacquer, seal, 0.4) : lacquerDeep,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: sel ? goldLight : gold.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            ItemTile(item: it, slot: s, size: 38, onTap: it == null ? null : () => widget.openItem(it)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(it?.title ?? tr('{sLabel} (trống)', {'sLabel': tr(s.label)}),
                  style: small.copyWith(fontSize: 12, color: it == null ? creamDim : rarityColor(it.rarity)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ),
            if (it != null)
              for (var i = 0; i < it.gems.length; i++)
                GestureDetector(
                  onTap: () {
                    final g = it.gems[i];
                    if (g == null) {
                      setState(() => _sel = s);
                      return;
                    }
                    h.unsocketGem(it, i);
                    _changed(tr('Đã gỡ {gName}.', {'gName': tr(g.name)}));
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(left: 2),
                    child: GemIcon(gem: it.gems[i], size: 26),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _bagGrid() {
    return Column(
      children: [
        for (final hn in Hanh.values)
          Expanded(
            child: Row(
              children: [
                SizedBox(
                  width: 92,
                  child: Text(gemEffectText(Gem(hn, 1), banMenh: hn == h.hanh).split(',').first,
                      style: small.copyWith(fontSize: 10.5, color: hanhColor(hn)), maxLines: 2),
                ),
                for (var t = 1; t <= maxGemTier; t++) Expanded(child: _cell(Gem(hn, t))),
              ],
            ),
          ),
      ],
    );
  }

  Widget _cell(Gem g) {
    final n = h.gemCount(g);
    final canFuse = n >= 3 && g.tier < maxGemTier;
    return Padding(
      padding: const EdgeInsets.all(2),
      child: GestureDetector(
        onTap: n > 0 ? () => _socket(g) : null,
        child: Container(
          decoration: BoxDecoration(
            color: lacquerDeep,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: n > 0 ? hanhColor(g.hanh).withValues(alpha: 0.7) : Colors.white10),
          ),
          // A small phone gives cells about 30 points: the gem and its count
          // share the top line, the Hợp tag the bottom.
          child: LayoutBuilder(builder: (_, c) {
            final tight = c.maxHeight < 46;
            return Stack(
            children: [
              Align(
                alignment: tight ? const Alignment(-0.65, -0.6) : Alignment.center,
                child: GemIcon(gem: g, size: tight ? 15 : 26, dim: n == 0),
              ),
              Positioned(
                right: tight ? 2 : 3,
                top: tight ? 0 : 1,
                child: Text(n > 0 ? '$n' : '', style: bold.copyWith(fontSize: tight ? 9.5 : 11)),
              ),
              if (canFuse)
                Positioned(
                  left: 2,
                  bottom: 1,
                  child: GestureDetector(
                    onTap: () async {
                      // 1.31.0: a fuse that takes a Hung Thú Tinh Phách asks
                      // first; the small Hợp tag was easy to hit by mistake.
                      final souls = fuseSouls(g.tier);
                      if (souls > 0 && h.beastSouls >= souls && h.gold >= fuseCost(g.tier)) {
                        if (!await _confirmSoulFuse(g, souls) || !mounted) return;
                      }
                      if (h.fuseGem(g)) {
                        _changed(tr('Hợp thành {p0} (-{p1} lượng).', {'p0': tr(Gem(g.hanh, g.tier + 1).name), 'p1': fuseCost(g.tier)}));
                      } else {
                        setState(() => _msg = fuseSouls(g.tier) > 0
                            ? tr('Hợp ngọc Thiên cần 3 ngọc Thánh, 1 Hung Thú Tinh Phách (có {beastSouls}) và {p0} lượng.', {'beastSouls': h.beastSouls, 'p0': fuseCost(g.tier)})
                            : tr('Cần {p0} lượng để hợp ngọc.', {'p0': fuseCost(g.tier)}));
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(color: jade, borderRadius: BorderRadius.circular(4)),
                      child: Text(tr('Hợp'), style: TextStyle(fontSize: tight ? 7.5 : 9, fontWeight: FontWeight.w800)),
                    ),
                  ),
                ),
            ],
          );
          }),
        ),
      ),
    );
  }
  // -------------------------------------------------------------- 1.8.0

  Widget _choice(String label, bool on, VoidCallback tap, {Color? color}) => Padding(
        padding: const EdgeInsets.only(right: 5, bottom: 5),
        child: GestureDetector(
          onTap: tap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: on ? seal : lacquerDeep,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: on ? goldLight : (color ?? gold).withValues(alpha: 0.6)),
            ),
            child: Text(label, style: bold.copyWith(fontSize: 12, color: color ?? cream)),
          ),
        ),
      );

  Future<void> _dialog(String title, Widget Function(StateSetter set) body) => showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, set) => AlertDialog(
            backgroundColor: lacquer,
            title: Text(title, style: titleStyle(20)),
            content: SizedBox(width: 470, child: SingleChildScrollView(child: body(set))),
            actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Đóng')))],
          ),
        ),
      );

  /// Asks before a fuse that spends Hung Thú Tinh Phách.
  Future<bool> _confirmSoulFuse(Gem g, int souls) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: lacquer,
        title: Text(tr('Hợp ngọc Thiên?'), style: titleStyle(20)),
        content: Text(
          tr('Dùng 3 {p0}, {souls} Hung Thú Tinh Phách (còn {beastSouls}) và {p1} lượng để hợp thành 1 {p2}.', {
            'p0': tr(g.name),
            'souls': souls,
            'beastSouls': h.beastSouls,
            'p1': fmt(fuseCost(g.tier)),
            'p2': tr(Gem(g.hanh, g.tier + 1).name),
          }),
          style: body,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Hủy'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('Hợp'), style: const TextStyle(color: goldLight, fontWeight: FontWeight.w800))),
        ],
      ),
    );
    return ok == true;
  }

  /// Hợp tất cả: every gem below a tier, of a phase or all, fused up to it.
  Future<void> _fuseAllDialog() async {
    var upTo = 5;
    Hanh? only;
    await _dialog(tr('Hợp tất cả'), (set) {
      final plan = h.fusePlan(upTo, only: only);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tr('Hợp mọi ngọc bậc thấp hơn, 3 viên thành 1, cho tới bậc:'), style: body),
          const SizedBox(height: 4),
          Wrap(children: [
            for (var t = 2; t <= maxRewardGemTier; t++) _choice('${tr(gemTierNames[t - 1])} ($t)', upTo == t, () => set(() => upTo = t)),
          ]),
          Text(tr('Hệ:'), style: body),
          const SizedBox(height: 4),
          Wrap(children: [
            _choice(tr('Tất cả'), only == null, () => set(() => only = null)),
            for (final hn in Hanh.values) _choice(hn.label, only == hn, () => set(() => only = hn), color: hanhColor(hn)),
          ]),
          const SizedBox(height: 6),
          if (plan.fuses == 0)
            Text(tr('Không đủ ngọc để hợp.'), style: small)
          else ...[
            Text(tr('{fuses} lần hợp · {p0} lượng', {'fuses': plan.fuses, 'p0': fmt(plan.gold)}), style: bold.copyWith(color: goldLight)),
            Text(tr('Được: {p0}', {'p0': [for (final e in plan.made.entries) '${e.value} ${Gem(e.key, upTo).name}'].join(', ')}),
                style: small.copyWith(color: cream)),
          ],
          const SizedBox(height: 8),
          LButton(
            label: h.gold < plan.gold ? tr('Thiếu lượng') : tr('Hợp ngay'),
            color: jade,
            enabled: plan.fuses > 0 && h.gold >= plan.gold,
            onTap: () {
              if (h.fuseAll(upTo, only: only)) {
                _changed(tr('Đã hợp {fuses} lần (-{p0} lượng).', {'fuses': plan.fuses, 'p0': fmt(plan.gold)}));
                set(() {});
              }
            },
          ),
        ],
      );
    });
  }

  /// Chuyển hệ: gems of one phase for another, same tier: two for one, or
  /// one for one for Thiên (asks first, as the fee is high).
  Future<void> _convertDialog() async {
    var from = Hanh.values.firstWhere((hn) => hn != h.hanh);
    var to = h.hanh;
    var tier = 5;
    Future<void> convert(Gem g, Hanh to, int n, StateSetter set) async {
      final p = {
        'p0': n * convertRatio(g.tier),
        'gName': tr(g.name),
        'n': n,
        'p1': tr(Gem(to, g.tier).name),
      };
      if (g.tier >= maxGemTier) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: lacquer,
            title: Text(tr('Chuyển hệ ngọc'), style: titleStyle(20)),
            content: Text(
                tr('Đổi {p0} {gName} lấy {n} {p1}, tốn {cost} lượng?', {...p, 'cost': fmt(convertCost(g.tier) * n)}),
                style: body),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Hủy'))),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('Đổi'))),
            ],
          ),
        );
        if (ok != true || !mounted) return;
      }
      if (h.convertGem(g, to, n)) {
        _changed(tr('Đã đổi {p0} {gName} lấy {n} {p1}.', p));
        set(() {});
      }
    }

    await _dialog(tr('Chuyển hệ ngọc'), (set) {
      final g = Gem(from, tier);
      final have = h.gemCount(g);
      final most = have ~/ convertRatio(tier);
      Widget go(int n) => Padding(
            padding: const EdgeInsets.only(right: 6),
            child: LButton(
              label: n == most ? tr('Đổi hết ({n})', {'n': n}) : tr('Đổi {n}', {'n': n}),
              small: true,
              color: const Color(0xFF3A6A8A),
              enabled: n > 0 && n <= most && h.gold >= convertCost(tier) * n && from != to,
              onTap: () => convert(g, to, n, set),
            ),
          );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tr('{convertRatio} viên hệ này đổi 1 viên hệ khác cùng bậc, thêm {p0} lượng mỗi viên.', {'convertRatio': convertRatio(tier), 'p0': fmt(convertCost(tier))}), style: body),
          const SizedBox(height: 6),
          Text(tr('Bậc:'), style: body),
          Wrap(children: [for (var t = 1; t <= maxGemTier; t++) _choice(tr(gemTierNames[t - 1]), tier == t, () => set(() => tier = t))]),
          Text(tr('Đổi từ:'), style: body),
          Wrap(children: [
            for (final hn in Hanh.values)
              _choice('${tr(hn.label)} (${h.gemCount(Gem(hn, tier))})', from == hn, () => set(() => from = hn), color: hanhColor(hn)),
          ]),
          Text(tr('Sang:'), style: body),
          Wrap(children: [
            for (final hn in Hanh.values)
              if (hn != from)
                _choice(hn == h.hanh ? tr('{hnLabel} (bản mệnh)', {'hnLabel': tr(hn.label)}) : tr(hn.label), to == hn, () => set(() => to = hn), color: hanhColor(hn)),
          ]),
          const SizedBox(height: 6),
          Row(children: [go(1), go(10), go(most)]),
          if (most > 0 && h.gold < convertCost(tier))
            Text(tr('Thiếu lượng'), style: small.copyWith(color: const Color(0xFFFF9A8A))),
        ],
      );
    });
  }

  /// Luyện hóa: Thần, Tiên and Thánh gems into Tinh Thạch, capped a week.
  Future<void> _refineDialog() async {
    var tier = 5;
    var hanhSel = Hanh.values.firstWhere((hn) => hn != h.hanh);
    await _dialog(tr('Luyện hóa ngọc'), (set) {
      final g = Gem(hanhSel, tier);
      final per = gemsPerStone(tier)!;
      final left = h.gemStonesLeft;
      final most = [h.gemCount(g) ~/ per, left].reduce((a, b) => a < b ? a : b);
      Widget go(int n) => Padding(
            padding: const EdgeInsets.only(right: 6),
            child: LButton(
              label: n == most ? tr('Tối đa ({n})', {'n': n}) : tr('{n} viên', {'n': n}),
              small: true,
              color: const Color(0xFF8A2A6A),
              enabled: n > 0 && n <= most,
              onTap: () {
                if (h.refineGems(g, n)) {
                  _changed(tr('Luyện {p0} {gName} thành {n} Tinh Thạch.', {'p0': n * per, 'gName': tr(g.name), 'n': n}));
                  set(() {});
                }
              },
            ),
          );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tr('Luyện ngọc bậc cao thành Tinh Thạch (dùng để Thăng Tinh): 10 Thần, 3 Tiên hoặc 1 Thánh được 1 viên.'), style: body),
          Text(tr('Tuần này còn luyện được {left}/{gemStonesPerWeek} Tinh Thạch. Đang có {p0}.', {'left': left, 'gemStonesPerWeek': gemStonesPerWeek, 'p0': fmt(h.starStones)}),
              style: bold.copyWith(color: goldLight)),
          const SizedBox(height: 6),
          Wrap(children: [for (final t in const [5, 6, 7]) _choice('${tr(gemTierNames[t - 1])} (${gemsPerStone(t)} → 1)', tier == t, () => set(() => tier = t))]),
          Wrap(children: [
            for (final hn in Hanh.values)
              _choice('${tr(hn.label)} (${h.gemCount(Gem(hn, tier))})', hanhSel == hn, () => set(() => hanhSel = hn), color: hanhColor(hn)),
          ]),
          const SizedBox(height: 6),
          Row(children: [go(1), go(10), go(most)]),
        ],
      );
    });
  }
}
