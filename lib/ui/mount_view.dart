import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../core/hanh.dart';
import '../core/hero.dart';
import '../core/mount_skins.dart';
import '../core/mount_stars.dart';
import '../core/mounts.dart';
import '../core/clock.dart';
import '../core/premium.dart';
import '../services/ads.dart';
import '../render/art_chibi.dart';
import '../render/art_figures.dart';
import '../render/hero_sprites.dart';
import '../services/save.dart';
import 'theme.dart';
import '../core/i18n.dart';

/// Thú cưỡi: buy, earn, feed and ride.
class MountView extends StatefulWidget {
  const MountView({super.key});

  @override
  State<MountView> createState() => _MountViewState();
}

class _MountViewState extends State<MountView> {
  HeroData get h => SaveService.instance.hero;

  void _changed() {
    SaveService.instance.save();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Ten mounts and counting: cards keep a readable width and the row
    // scrolls sideways once they no longer fit.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stable(),
        const SizedBox(height: 4),
        Expanded(
          child: LayoutBuilder(
            builder: (_, c) {
              final w = math.max(158.0, c.maxWidth / mounts.length);
              return ListView(
                scrollDirection: Axis.horizontal,
                children: [for (final m in mounts) SizedBox(width: w, child: _card(m))],
              );
            },
          ),
        ),
      ],
    );
  }

  /// Chuồng thú: what every mount owned adds, and Mã Hồn held.
  Widget _stable() {
    final (full, stars) = h.stableCounts;
    final b = h.stableBonuses;
    final parts = [
      for (final e in b.entries) '${mountBonusName(e.key)} +${(e.value * 100).toStringAsFixed(1)}%',
    ];
    return GestureDetector(
      onTap: _stableHelp,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: gold.withValues(alpha: 0.5)),
        ),
        child: Row(
          children: [
            const Icon(Icons.home_work, size: 16, color: goldLight),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                tr('Chuồng thú: {full} con cấp {max} · {stars} sao · {bonus}', {
                  'full': full,
                  'max': maxMountLevel,
                  'stars': stars,
                  'bonus': parts.isEmpty ? tr('chưa có chỉ số') : parts.join(', '),
                }),
                style: small.copyWith(fontSize: 11, color: cream),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 6),
            Image.asset('assets/art/icons/mat_mahon.webp',
                width: 18, height: 18, errorBuilder: (_, _, _) => const SizedBox(width: 18)),
            Text(' ${fmt(h.mountSouls)}', style: bold.copyWith(fontSize: 12, color: const Color(0xFFFFB86A))),
            const SizedBox(width: 4),
            const Icon(Icons.info_outline, size: 16, color: creamDim),
          ],
        ),
      ),
    );
  }

  void _stableHelp() => showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: lacquer,
          title: Text(tr('Chuồng thú & Thăng sao'), style: titleStyle(18, color: goldLight)),
          content: Text(
            tr('• Mọi thú cưỡi đã có đều cộng chỉ số, kể cả con không cưỡi: mỗi con cấp {max} +{hp}% Sinh lực, '
                'mỗi sao (cộng dồn mọi con) +{atk}% Công lực và +{def}% Phòng thủ.\n'
                '• Thú cưỡi cấp {max} có thể Thăng sao (tối đa {s} sao): mỗi sao tăng {mul}% chỉ số chính và +{mv}% tốc chạy; '
                '★{s2} mở thêm chỉ số phụ, ★{s} gấp đôi chỉ số phụ.\n'
                '• Mã Hồn: boss ngoài bản đồ cấp {lv}+ rơi 1 viên mỗi lần hạ, vượt Bí cảnh cấp {lv}+ được {n} viên.', {
              'max': maxMountLevel,
              'hp': (stableHpPerMount * 100).toStringAsFixed(1),
              'atk': (stableAtkPerStar * 100).toStringAsFixed(1),
              'def': (stableDefPerStar * 100).toStringAsFixed(1),
              's': maxMountStar,
              'mul': (mountStarMul * 100).round(),
              'mv': (mountStarMove * 100).round(),
              's2': mountSecondStar,
              'lv': mountSoulMobLevel,
              'n': mountSoulRealm,
            }),
            style: small.copyWith(fontSize: 12.5, color: cream),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Đóng')))],
        ),
      );

  Future<void> _starUp(MountDef m) async {
    await showDialog<void>(context: context, builder: (_) => _MountStarDialog(mount: m));
    _changed();
  }

  Future<void> _skins(MountDef m) async {
    await showDialog<void>(context: context, builder: (_) => MountSkinDialog(mount: m));
    _changed();
  }

  Widget _card(MountDef m) {
    final owned = h.ownsMount(m.id);
    final lv = h.mountLevels[m.id] ?? 1;
    final star = owned ? h.mountStar(m.id) : 0;
    final ridden = h.ridingMount?.id == m.id;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Panel(
        border: ridden ? goldLight : (owned ? gold : gold.withValues(alpha: 0.4)),
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(tr(m.name),
                      style: titleStyle(m.name.length > 12 ? 13.5 : 16, color: owned ? goldLight : creamDim),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
                if (skinsOf(m.id).isNotEmpty)
                  GestureDetector(
                    onTap: () => _skins(m),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Icon(Icons.palette, size: 20, color: owned ? goldLight : creamDim),
                    ),
                  ),
              ],
            ),
            Expanded(
              child: Opacity(
                opacity: owned ? 1 : 0.45,
                child: LayoutBuilder(builder: (_, c) {
                  final chibi = MountPreview(
                    mount: owned ? h.dressed(m) : m,
                    rider: ridden ? lookOfHero(h) : null,
                    hanh: h.hanh,
                    recolor: h.costume.isNotEmpty,
                    size: math.max(60, math.min(c.maxWidth, c.maxHeight)),
                  );
                  // The painting (1.11.2) of the look it wears, the drawn
                  // figure while that one is not painted; the one ridden has
                  // its rider small in the corner.
                  final skin = owned ? h.skinOn(m.id) : null;
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(mountArtPath(m.id, skin?.id),
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.medium,
                          errorBuilder: (_, _, _) => Center(child: chibi)),
                      if (ridden)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: MountPreview(
                            mount: h.dressed(m),
                            rider: lookOfHero(h),
                            hanh: h.hanh,
                            recolor: h.costume.isNotEmpty,
                            size: math.max(40, math.min(c.maxWidth, c.maxHeight) * 0.42),
                          ),
                        ),
                    ],
                  );
                }),
              ),
            ),
            Text(tr(m.desc), style: small.copyWith(fontSize: 10.5), maxLines: 3, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Text.rich(
              TextSpan(children: [
                TextSpan(text: owned ? tr('Cấp {lv}/{maxMountLevel}', {'lv': lv, 'maxMountLevel': maxMountLevel}) : m.howTo),
                if (owned && lv >= maxMountLevel)
                  TextSpan(
                    text: ' · ★$star',
                    style: const TextStyle(color: Color(0xFFFFC34A)),
                  ),
              ]),
              style: bold.copyWith(fontSize: 12, color: cream),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(m.starText(lv, star, short: true), style: small.copyWith(fontSize: 10.5), maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 6),
            if (owned) ...[
              LButton(
                label: ridden ? tr('Xuống ngựa') : tr('Cưỡi'),
                small: true,
                color: ridden ? jade : seal,
                onTap: () {
                  h.rideMount(m.id);
                  _changed();
                },
              ),
              const SizedBox(height: 4),
              if (lv < maxMountLevel)
                LButton(
                  label: tr('Nâng {p0}', {'p0': fmt(mountLevelCost(lv))}),
                  small: true,
                  color: const Color(0xFF7A5A1A),
                  enabled: h.gold >= mountLevelCost(lv),
                  onTap: () {
                    if (h.feedMount(m)) _changed();
                  },
                )
              else
                LButton(
                  label: star >= maxMountStar ? tr('Tối đa') : tr('Thăng ★{n}', {'n': star + 1}),
                  small: true,
                  color: const Color(0xFF9A5A10),
                  enabled: star < maxMountStar,
                  onTap: () => _starUp(m),
                ),
            ] else if (m.source == MountSource.gold)
              LButton(
                label: h.mountsOpen ? tr('Mua {p0}', {'p0': fmt(m.need)}) : tr('Mở ở cấp {mountOpenLevel}', {'mountOpenLevel': mountOpenLevel}),
                small: true,
                color: jade,
                enabled: h.mountsOpen && h.gold >= m.need,
                onTap: () {
                  if (h.buyMount(m)) _changed();
                },
              )
            else
              Text(
                switch (m.source) {
                  MountSource.tower => tr('Tầng cao nhất: {towerBest}/{need}', {'towerBest': h.towerBest, 'need': m.need}),
                  MountSource.rebirth => tr('Đã chuyển sinh: {rebirths}/{need}', {'rebirths': h.rebirths, 'need': m.need}),
                  MountSource.abyss => tr('Đã hạ Ma Tôn: {abyssBossKills}/{need}', {'abyssBossKills': h.abyssBossKills, 'need': m.need}),
                  MountSource.sea => tr('Đã hạ Long Vương: {seaBossKills}/{need}', {'seaBossKills': h.seaBossKills, 'need': m.need}),
                  MountSource.west => tr('Đã hạ Pháp Vương: {westBossKills}/{need}', {'westBossKills': h.westBossKills, 'need': m.need}),
                  MountSource.south => tr('Đã hạ Cổ Vương: {southBossKills}/{need}', {'southBossKills': h.southBossKills, 'need': m.need}),
                  MountSource.kunlun => tr('Đã hạ Kỳ Lân: {kunlunBossKills}/{need}', {'kunlunBossKills': h.kunlunBossKills, 'need': m.need}),
                  _ => tr('Uy danh: {p0}/{p1}', {'p0': fmt(h.arenaCoins), 'p1': fmt(m.need)}),
                },
                style: small.copyWith(fontSize: 10.5, color: creamDim),
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }
}

/// Thăng sao: now and next, what it costs, and the button.
class _MountStarDialog extends StatefulWidget {
  const _MountStarDialog({required this.mount});
  final MountDef mount;

  @override
  State<_MountStarDialog> createState() => _MountStarDialogState();
}

class _MountStarDialogState extends State<_MountStarDialog> {
  HeroData get h => SaveService.instance.hero;

  @override
  Widget build(BuildContext context) {
    final m = widget.mount;
    final lv = h.mountLevels[m.id] ?? 1;
    final s = h.mountStar(m.id);
    final block = h.mountStarBlock(m);
    String stars(int n) => '${'★' * n}${'☆' * (maxMountStar - n)}';
    Widget row(String label, String value, {Color color = cream}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 88, child: Text(label, style: small.copyWith(fontSize: 12, color: creamDim))),
              Expanded(child: Text(value, style: small.copyWith(fontSize: 12, color: color))),
            ],
          ),
        );
    final children = <Widget>[
      row(tr('Hiện tại'), '${stars(s)}  ${m.starText(lv, s)}'),
    ];
    if (s < maxMountStar) {
      final soulsOk = h.mountSouls >= mountStarSouls[s];
      final goldOk = h.gold >= mountStarGold[s];
      children.addAll([
        row(tr('Sau khi thăng'), '${stars(s + 1)}  ${m.starText(lv, s + 1)}', color: goldLight),
        if (s + 1 == mountSecondStar) row('', tr('Mở chỉ số phụ'), color: jade),
        if (s + 1 == maxMountStar) row('', tr('Gấp đôi chỉ số phụ'), color: jade),
        row(tr('Chuồng thú'), tr('+{atk}% Công lực, +{def}% Phòng thủ', {
          'atk': (stableAtkPerStar * 100).toStringAsFixed(1),
          'def': (stableDefPerStar * 100).toStringAsFixed(1),
        })),
        const SizedBox(height: 6),
        row(tr('Mã Hồn'), '${fmt(h.mountSouls)} / ${fmt(mountStarSouls[s])}', color: soulsOk ? jade : const Color(0xFFFF7A6A)),
        row(tr('Lượng'), '${fmt(h.gold)} / ${fmt(mountStarGold[s])}', color: goldOk ? jade : const Color(0xFFFF7A6A)),
      ]);
    }
    return AlertDialog(
      backgroundColor: lacquer,
      title: Text(tr('Thăng sao · {mName}', {'mName': tr(m.name)}), style: titleStyle(18, color: goldLight)),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: children),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Đóng'))),
        if (s < maxMountStar)
          LButton(
            label: switch (block) {
              MountStarBlock.souls => tr('Thiếu Mã Hồn'),
              MountStarBlock.gold => tr('Thiếu lượng'),
              _ => tr('Thăng ★{n}', {'n': s + 1}),
            },
            small: true,
            color: const Color(0xFF9A5A10),
            enabled: block == null,
            onTap: () {
              if (h.starMount(m)) {
                SaveService.instance.save();
                setState(() {});
              }
            },
          ),
      ],
    );
  }
}

/// The painting of mount [id], or of its look [skin] (mount_{skin}.webp).
String mountArtPath(String id, [String? skin]) => 'assets/art/mount_${skin ?? id}.webp';

/// Ngoại hình: the looks a mount can wear.
class MountSkinDialog extends StatefulWidget {
  const MountSkinDialog({super.key, required this.mount});
  final MountDef mount;

  @override
  State<MountSkinDialog> createState() => _MountSkinDialogState();
}

class _MountSkinDialogState extends State<MountSkinDialog> {
  HeroData get h => SaveService.instance.hero;

  @override
  Widget build(BuildContext context) {
    final m = widget.mount;
    final owned = h.ownsMount(m.id);
    final worn = h.mountSkin[m.id];
    Widget card({required String name, required MountDef look, required bool on, required Widget action, String? note, String? skinId}) =>
        SizedBox(
          width: 150,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Panel(
              border: on ? goldLight : gold.withValues(alpha: 0.5),
              padding: const EdgeInsets.all(6),
              child: Column(
                children: [
                  Text(name, style: bold.copyWith(fontSize: 12.5, color: on ? goldLight : cream),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  Expanded(
                    child: Image.asset(mountArtPath(m.id, skinId),
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                        errorBuilder: (_, _, _) => ClipRect(
                            child: Center(child: MountPreview(mount: look, size: look.look == 'sword' ? 82 : 110)))),
                  ),
                  if (note != null) Text(note, style: small.copyWith(fontSize: 10.5), textAlign: TextAlign.center),
                  const SizedBox(height: 4),
                  action,
                ],
              ),
            ),
          ),
        );
    return Dialog(
      backgroundColor: lacquer,
      insetPadding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tr('Ngoại hình · {mName}', {'mName': tr(m.name)}), style: titleStyle(18, color: goldLight)),
            Text(owned ? tr('Chỉ đổi dáng vẻ, chỉ số giữ nguyên.') : tr('Cần có {mName} trước.', {'mName': tr(m.name)}),
                style: small.copyWith(fontSize: 11)),
            const SizedBox(height: 6),
            SizedBox(
              height: 262,
              child: ListView(
                scrollDirection: Axis.horizontal,
                shrinkWrap: true,
                children: [
                  card(
                    name: tr('Nguyên bản'),
                    look: m,
                    on: worn == null,
                    action: LButton(
                      label: worn == null ? tr('Đang dùng') : tr('Dùng'),
                      small: true,
                      color: jade,
                      enabled: owned && worn != null,
                      onTap: () => setState(() => h.wearSkin(m.id, null)),
                    ),
                  ),
                  for (final s in skinsOf(m.id))
                    card(
                      name: s.name,
                      look: m.skinned(s.c1, s.c2, s.c3, s.aura, skin: s.id),
                      skinId: s.id,
                      on: worn == s.id,
                      note: h.ownsSkin(s.id) ? null : s.howTo,
                      action: h.ownsSkin(s.id)
                          ? LButton(
                              label: worn == s.id ? tr('Đang dùng') : tr('Dùng'),
                              small: true,
                              color: jade,
                              enabled: worn != s.id,
                              onTap: () => setState(() => h.wearSkin(m.id, s.id)),
                            )
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                LButton(
                                  label: switch (s.source) {
                                    SkinSource.tower => tr('Nhận'),
                                    SkinSource.fest => tr('Lễ hội'),
                                    _ => tr('Đổi'),
                                  },
                                  small: true,
                                  color: seal,
                                  enabled: h.canGetSkin(s),
                                  onTap: () => setState(() => h.getSkin(s)),
                                ),
                                if (owned) ...[
                                  const SizedBox(height: 3),
                                  h.trialAt(GameClock.nowMs())?.id == s.id
                                      ? Text(tr('Đang mặc thử'), style: small.copyWith(fontSize: 10.5, color: jade))
                                      : ValueListenableBuilder<bool>(
                                          valueListenable: AdsService.instance.rewardedReady,
                                          builder: (_, ready, _) => LButton(
                                            label: tr('Mặc thử'),
                                            small: true,
                                            color: const Color(0xFF8A5A10),
                                            enabled: ready,
                                            onTap: () async {
                                              if (!await AdsService.instance.showRewarded() || !mounted) return;
                                              setState(() => h.trySkin(s, GameClock.nowMs()));
                                            },
                                          ),
                                        ),
                                ],
                              ],
                            ),
                    ),
                ],
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Đóng'))),
            ),
          ],
        ),
      ),
    );
  }
}

/// A mount, galloping on the spot, optionally with a rider.
class MountPreview extends StatefulWidget {
  const MountPreview({super.key, required this.mount, this.rider, this.hanh, this.recolor = false, this.size = 100});
  final MountDef mount;
  final HumanLook? rider;

  /// The rider's sect: with it the rider is drawn from the painted sheets
  /// ([HeroSprites]), as in battle; [recolor] when wearing an outfit.
  final Hanh? hanh;
  final bool recolor;
  final double size;

  @override
  State<MountPreview> createState() => _MountPreviewState();
}

class _MountPreviewState extends State<MountPreview> with SingleTickerProviderStateMixin {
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
          painter: _MountPainter(_t, widget.mount, widget.rider, widget.hanh, widget.recolor),
        ),
      );
}

class _MountPainter extends CustomPainter {
  _MountPainter(this.t, this.mount, this.rider, this.hanh, this.recolor) : super(repaint: t);
  final ValueNotifier<double> t;
  final MountDef mount;
  final HumanLook? rider;
  final Hanh? hanh;
  final bool recolor;

  @override
  void paint(Canvas c, Size s) {
    final time = t.value;
    // Trot for two seconds, stand for two.
    final moving = time % 4 < 2;
    c.save();
    c.translate(s.width * 0.45, s.height * 0.9);
    // About 80 units wide, 110 tall with a rider; a tall painted mount
    // (Bạch Đà, its seat high) zooms out to fit.
    final seat = mountSeatOf(mount);
    final k = s.width / (rider == null ? math.max(90.0, (seat + 14) * 1.9) : math.max(110.0, (seat + 50) / 0.85));
    c.scale(k);
    drawShadow(c, 24);
    setClock(time);
    drawMount(c, mount, walk: time * 4, moving: moving, t: time);
    if (rider != null) {
      c.translate(0, -mountSeatOf(mount));
      final r = rider!, hn = hanh;
      final sheet = hn == null ? null : HeroSprites.pick(hn, r.female, ride: mount.look != 'sword', gold: r.goldSet);
      if (sheet != null) {
        sheet.draw(c, t: time, look: r, recolor: recolor);
      } else {
        drawChibi(c, r, t: time);
      }
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_MountPainter old) => old.mount != mount || old.rider != rider || old.hanh != hanh || old.recolor != recolor;
}
