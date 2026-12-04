import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../core/hanh.dart';
import '../core/hero.dart';
import '../core/pet_evolve.dart';
import '../core/pets.dart';
import '../render/art_chibi.dart';
import '../render/art_figures.dart';
import '../services/analytics.dart';
import '../services/save.dart';
import '../services/sound.dart';
import 'companion_view.dart';
import 'mount_view.dart';
import 'sub_screen.dart';
import 'theme.dart';
import '../core/i18n.dart';

/// Spirit beasts: buy, tame (boss drops), level up and send one out.
class PetScreen extends StatefulWidget {
  const PetScreen({super.key, this.tab = 0});

  /// 0 spirit beasts, 1 mounts, 2 hiệp khách.
  final int tab;

  @override
  State<PetScreen> createState() => _PetScreenState();
}

class _PetScreenState extends State<PetScreen> {
  HeroData get h => SaveService.instance.hero;
  late int _tab = widget.tab;

  void _changed() {
    SaveService.instance.save();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    const tabs = [(2, 'Hiệp khách'), (0, 'Linh thú'), (1, 'Thú cưỡi')];
    return SubScreen(
      title: tr(tabs.firstWhere((t) => t.$1 == _tab).$2),
      actions: [
        for (final (i, name) in tabs) tabChip(tr(name), _tab == i, () => setState(() => _tab = i)),
      ],
      child: switch (_tab) {
        1 => const MountView(),
        2 => const CompanionView(),
        // Cards keep a readable width; on small phones the row slides.
        _ => LayoutBuilder(
            builder: (_, box) {
              const minCard = 168.0;
              if (box.maxWidth >= minCard * pets.length) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [for (final p in pets) Expanded(child: _card(p))],
                );
              }
              return ListView(
                scrollDirection: Axis.horizontal,
                children: [for (final p in pets) SizedBox(width: minCard, child: _card(p))],
              );
            },
          ),
      },
    );
  }

  /// The pet's picture; evolved ones have their own (`pet_{id}_{stage}`),
  /// the plain one in a glow until that is painted.
  Widget _petArt(PetDef p, int stage, BoxConstraints c) {
    Widget img(String path, Widget Function() orElse) => Image.asset(path,
        width: c.maxWidth,
        height: c.maxHeight,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => orElse());
    Widget plain() => img(
        'assets/art/pet_${p.id}.webp',
        () => Center(
              child: PetPreview(look: p.look, size: math.max(60, math.min(c.maxWidth, c.maxHeight) * 0.95)),
            ));
    if (stage <= 0) return plain();
    return img(
        'assets/art/pet_${p.id}_$stage.webp',
        () => Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(colors: [
                      hanhColor(p.hanh).withValues(alpha: stage > 1 ? 0.75 : 0.45),
                      hanhColor(p.hanh).withValues(alpha: 0),
                    ]),
                  ),
                ),
                plain(),
              ],
            ));
  }

  /// Its story, bolt and thần thông.
  void _about(PetDef p) {
    final s = h.petStage(p.id);
    final lv = h.petLevels[p.id] ?? 1;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: lacquer,
        title: Text(tr(p.nameAt(s)), style: titleStyle(19)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr(p.desc), style: body),
            const SizedBox(height: 6),
            Text(p.bonusText(lv), style: bold.copyWith(color: cream)),
            Text(tr('Chưởng {hanhLabel}: {p0}% công lực', {'hanhLabel': tr(p.hanh.label), 'p0': (petPower(lv) * 100).round()}), style: body),
            for (var i = math.max(1, s); i <= maxPetStage; i++)
              Text('${tr(p.nameAt(i))}: ${petPowerText(p, i)}', style: body.copyWith(color: hanhColor(p.hanh))),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Đóng')))],
      ),
    );
  }

  /// What the next evolution takes and gives, and the button for it.
  Future<void> _evolve(PetDef p) async {
    final s = h.petStage(p.id);
    final block = h.petEvolveBlock(p);
    final need = petEvolveSouls[s], cost = petEvolveGold[s];
    const red = Color(0xFFFF9A8A);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: lacquer,
        title: Text(tr('Tiến hóa {a} thành {b}', {'a': tr(p.nameAt(s)), 'b': tr(p.nameAt(s + 1))}), style: titleStyle(19)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('• Cấp tối đa {a} lên {b}', {'a': petLevelCap(s), 'b': petLevelCap(s + 1)}), style: body),
            Text('• ${tr('Thần thông: {text}', {'text': petPowerText(p, s + 1)})}', style: body),
            Text(tr('Thần thông tự thi triển khi có quái ở gần, không dùng trong tỷ thí.'), style: small),
            const SizedBox(height: 8),
            Text(tr('Linh Nguyên: {have}/{need}', {'have': fmt(h.petSouls), 'need': need}),
                style: bold.copyWith(color: h.petSouls >= need ? cream : red)),
            Text(tr('Lượng: {have}/{need}', {'have': fmt(h.gold), 'need': fmt(cost)}),
                style: bold.copyWith(color: h.gold >= cost ? cream : red)),
            const SizedBox(height: 6),
            Text(tr('Linh Nguyên rơi từ quái cấp {lv} trở lên ngoài bản đồ luyện công (boss và tinh anh luôn rơi) và thưởng Bí cảnh.', {'lv': petSoulMobLevel}),
                style: small),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Đóng'))),
          if (block == null) TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('Tiến hóa'))),
        ],
      ),
    );
    if (ok != true || !mounted || !h.evolvePet(p)) return;
    SoundService.instance.cue('levelup');
    Analytics.instance.log('pet_evolve', {'id': p.id, 'stage': s + 1, 'level': h.level});
    _changed();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(tr('Tiến hóa thành công: {b}!', {'b': tr(p.nameAt(s + 1))})),
      duration: const Duration(seconds: 3),
    ));
  }

  Widget _card(PetDef p) {
    final owned = h.ownsPet(p.id);
    final lv = h.petLevels[p.id] ?? 1;
    final out = h.activePet == p.id;
    final stage = h.petStage(p.id);
    final cap = h.petCap(p.id);
    final name = tr(p.nameAt(stage));
    final kills = h.bossKillsById[p.boss] ?? 0;
    // Short phones: the thần thông line takes the place of the story and the
    // bolt, which a tap on the picture still tells.
    final power = owned && (stage > 0 || lv >= cap);
    final tight = power && MediaQuery.sizeOf(context).height < 400;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Panel(
        border: out ? goldLight : (owned ? hanhColor(p.hanh) : gold.withValues(alpha: 0.4)),
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(color: hanhColor(p.hanh), shape: BoxShape.circle),
                ),
                const SizedBox(width: 5),
                Expanded(child: Text(name, style: titleStyle(name.length > 12 ? 13.5 : 16, color: owned ? goldLight : creamDim), maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
            ),
            Expanded(
              child: GestureDetector(
                onTap: () => _about(p),
                child: Opacity(
                opacity: owned ? 1 : 0.4,
                child: LayoutBuilder(
                  builder: (_, c) => _petArt(p, stage, c),
                ),
              )),
            ),
            if (!tight) Text(tr(p.desc), style: small.copyWith(fontSize: 10.5), maxLines: stage > 0 ? 2 : 3, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Text(owned ? tr('Cấp {lv}/{maxPetLevel} · {p0}', {'lv': lv, 'maxPetLevel': cap, 'p0': p.bonusText(lv)}) : p.bonusText(1),
                style: bold.copyWith(fontSize: 12, color: cream)),
            if (!tight) Text(tr('Chưởng {hanhLabel}: {p0}% công lực', {'hanhLabel': tr(p.hanh.label), 'p0': (petPower(lv) * 100).round()}),
                style: small.copyWith(fontSize: 10.5)),
            if (power)
              Text(
                  stage > 0
                      ? tr('Thần thông: {text}', {'text': petPowerText(p, stage)})
                      : tr('Tiến hóa mở thần thông: {text}', {'text': petPowerText(p, 1)}),
                  style: small.copyWith(fontSize: 10.5, color: hanhColor(p.hanh)),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
            const SizedBox(height: 6),
            if (owned) ...[
              LButton(
                label: out ? tr('Đang theo') : tr('Xuất chiến'),
                small: true,
                color: out ? jade : seal,
                onTap: () {
                  h.setActivePet(p.id);
                  _changed();
                },
              ),
              const SizedBox(height: 4),
              if (lv >= cap && stage < maxPetStage)
                LButton(label: tr('Tiến hóa'), small: true, color: const Color(0xFF6A3A9A), onTap: () => _evolve(p))
              else
              LButton(
                label: lv >= cap ? tr('Tối đa') : tr('Nâng {p0}', {'p0': fmt(petLevelCost(lv))}),
                small: true,
                color: const Color(0xFF7A5A1A),
                enabled: lv < cap && h.gold >= petLevelCost(lv),
                onTap: () {
                  if (h.levelPet(p)) _changed();
                },
              ),
            ] else if (p.price > 0)
              LButton(
                label: tr('Mua {p0}', {'p0': fmt(p.price)}),
                small: true,
                color: jade,
                enabled: h.gold >= p.price,
                onTap: () {
                  if (h.buyPet(p)) _changed();
                },
              )
            else
              Text(
                tr('{p0}\nĐã hạ {p1}/{petPity} (chắc chắn rơi ở lần thứ {petPity})', {'p0': petSource(p), 'p1': kills.clamp(0, petPity), 'petPity': petPity}),
                style: small.copyWith(fontSize: 10.5, color: creamDim),
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }
}

/// A gently animated pet portrait.
class PetPreview extends StatefulWidget {
  const PetPreview({super.key, required this.look, this.size = 100});
  final String look;
  final double size;

  @override
  State<PetPreview> createState() => _PetPreviewState();
}

class _PetPreviewState extends State<PetPreview> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _t = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) => _t.value = d.inMicroseconds / 1e6)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _PetPainter(_t, widget.look),
        ),
      );
}

class _PetPainter extends CustomPainter {
  _PetPainter(this.t, this.look) : super(repaint: t);
  final ValueNotifier<double> t;
  final String look;

  @override
  void paint(Canvas c, Size s) {
    final time = t.value;
    final cycle = time % 3;
    c.save();
    c.translate(s.width * 0.48, s.height * 0.86);
    drawShadow(c, s.width * 0.22);
    final k = s.width / (look == 'crane' || look == 'dragon' ? 80 : 62);
    c.scale(k);
    setClock(time);
    drawPetChibi(c, look, t: time, attack: cycle < 0.3 ? 1 - cycle / 0.3 : 0);
    c.restore();
  }

  @override
  bool shouldRepaint(_PetPainter old) => old.look != look;
}
