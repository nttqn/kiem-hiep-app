import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../core/arena.dart';
import '../core/content.dart';
import '../core/divine.dart';
import '../core/dummy.dart';
import '../core/gems.dart';
import '../core/gold_boss.dart';
import '../core/gold_sets.dart';
import '../core/hanh.dart';
import '../core/hero.dart';
import '../core/hung_thu.dart';
import '../core/luan_kiem.dart';
import '../core/ma_vuc.dart';
import '../core/tam_ma.dart';
import '../core/tower.dart';
import '../core/world_boss.dart';
import '../render/art_figures.dart';
import '../services/ads.dart';
import '../services/leaderboard.dart';
import '../services/save.dart';
import 'arena_screen.dart';
import 'cloud_panel.dart';
import 'endgame_screens.dart';
import 'gold_boss_screen.dart';
import 'hero_card.dart';
import 'luan_kiem_screen.dart';
import 'play_screen.dart';
import 'sub_screen.dart';
import 'theme.dart';
import '../core/i18n.dart';
import 'run_gate.dart';

/// Thử thách: the endless tower, the daily world boss and the Lôi đài.
class ChallengeScreen extends StatefulWidget {
  const ChallengeScreen({super.key, this.tab = 0});

  /// The tab to open on.
  final int tab;

  @override
  State<ChallengeScreen> createState() => _ChallengeScreenState();
}

class _ChallengeScreenState extends State<ChallengeScreen> {
  HeroData get h => SaveService.instance.hero;

  Future<void> _go(Widget page) async {
    await Navigator.of(context).push(fadeRoute(page));
    await SaveService.instance.save();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final towerOpen = h.level >= towerOpenLevel || h.rebirths > 0;
    final bossOpen = h.level >= worldBossOpenLevel || h.rebirths > 0;
    final arenaOpen = h.arenaOpen;
    h.arenaRollDay(vnDayKey());
    final boss = worldBossOf();
    h.wbRollDay(vnDayKey());
    h.tmRollDay(vnDayKey());
    h.mvRollWeek();
    h.htRoll(vnDayKey());
    final beast = beastOfWeek(h.htWeek);
    h.gbRollDay(vnDayKey());
    h.lkRoll(vnDayKey());
    final gb = goldBossOf();
    final gbSession = goldBossSessionAt();
    final cards = <Widget>[
      // 1.12.0: twice a day, at fixed hours.
      _card(
        title: tr('Boss Hoàng Kim'),
        icon: Icons.workspace_premium,
        lines: [
          tr('Hôm nay: {gbName}', {'gbName': tr(gb.name)}),
          gbSession >= 0
              ? tr('Đang xuất hiện! Lượt còn: {gbRunsLeft}', {'gbRunsLeft': h.gbRunsLeft})
              : tr('Xuất hiện {p0}', {'p0': [for (var i = 0; i < goldBossSessions.length; i++) goldBossSessionLabel(i)].join(tr(' và '))}),
        ],
        art: BossPreview(def: gb, size: 150),
        button: h.goldBossOpen ? tr('Vào Boss Hoàng Kim') : tr('Mở ở cấp {goldBossOpenLevel}', {'goldBossOpenLevel': goldBossOpenLevel}),
        enabled: h.goldBossOpen,
        isNew: true,
        onTap: () => _go(const GoldBossScreen()),
      ),
      _card(
        title: tr('Tháp Thử Luyện'),
        icon: Icons.temple_buddhist,
        lines: [
          tr('Tầng cao nhất: {towerBest}', {'towerBest': h.towerBest}),
          tr('Tháp vô tận, càng lên cao quái càng mạnh.'),
          tr('Mỗi 5 tầng có đầu lĩnh và ngọc; tầng 60 rơi ngọc Tiên, 72 ngọc Thánh.'),
        ],
        art: Text('${h.towerBest + 1}', style: titleStyle(84, color: goldLight.withValues(alpha: 0.85))),
        button: towerOpen ? tr('Leo tầng {p0}', {'p0': h.towerBest + 1}) : tr('Mở ở cấp {towerOpenLevel}', {'towerOpenLevel': towerOpenLevel}),
        enabled: towerOpen,
        onTap: () => _go(PlayScreen.dungeon(towerFloor(h.towerBest + 1))),
      ),
      _card(
        title: tr('Boss Thế Giới'),
        icon: Icons.whatshot,
        lines: [
          tr('Hôm nay: {bossName}', {'bossName': tr(boss.name)}),
          tr('Lượt còn: {wbRunsLeft} · Tổng sát thương: {p0}', {'wbRunsLeft': h.wbRunsLeft, 'p0': fmt(h.wbTotal)}),
          tr('Đánh 60 giây, so tổng sát thương trong ngày với cả server. Đổi boss lúc 0 giờ.'),
        ],
        art: BossPreview(def: boss, size: 150),
        button: bossOpen ? tr('Vào Boss Thế Giới') : tr('Mở ở cấp {worldBossOpenLevel}', {'worldBossOpenLevel': worldBossOpenLevel}),
        enabled: bossOpen,
        onTap: () => _go(const WorldBossScreen()),
      ),
      _card(
        title: tr('Lôi đài'),
        icon: Icons.sports_kabaddi,
        lines: [
          tr('Hạng: {p0} · {arenaPoints} điểm', {'p0': tr(arenaTiers[h.arenaTier].name), 'arenaPoints': h.arenaPoints}),
          tr('Lượt còn: {p0} · Uy danh: {p1}', {'p0': arenaOpen ? h.arenaFightsLeft : 0, 'p1': fmt(h.arenaCoins)}),
          tr('Tỷ thí với bản sao cao thủ khác, đổi Uy danh lấy thú cưỡi, ngọc, đan dược.'),
        ],
        art: ArtIcon('arena_${h.arenaTier}', fallback: Icons.sports_kabaddi, size: 110, color: Color(arenaTiers[h.arenaTier].color)),
        button: arenaOpen ? tr('Lên lôi đài') : tr('Mở ở cấp {arenaOpenLevel}', {'arenaOpenLevel': arenaOpenLevel}),
        enabled: arenaOpen,
        onTap: () => _go(const ArenaScreen()),
      ),
      // 1.27.0: Mộc nhân luyện công, to try a build.
      _card(
        title: tr('Mộc nhân'),
        icon: Icons.accessibility_new,
        lines: [
          tr('Kỷ lục: {p0} sát thương mỗi giây', {'p0': fmt(h.dummyBest)}),
          tr('Đánh thử {p0} giây, xem sát thương theo từng nguồn.', {'p0': dummyTime.round()}),
          tr('Không tốn lượt, không có thưởng.'),
        ],
        art: const Icon(Icons.accessibility_new, size: 110, color: Color(0xFFC89A5A)),
        button: tr('Luyện công'),
        enabled: true,
        isNew: true,
        onTap: () {
          if (!RunGate.take()) return;
          _go(PlayScreen.dungeon(dummyDef()));
        },
      ),
      // 1.30.0: a weekly time trial on equal terms.
      _card(
        title: tr('Luận Kiếm'),
        icon: Icons.sports_martial_arts,
        lines: [
          tr('Kỷ lục tuần: {t} · Lượt còn: {n}', {'t': h.lkBest > 0 ? lkTimeLabel(h.lkBest) : '-', 'n': h.lkTriesLeft}),
          tr('Ai cũng cùng cấp, cùng đồ: hơn nhau ở tay nghề. Mỗi phái một bảng.'),
          tr('Thưởng Thần Thiết, Tinh Thạch, danh hiệu, ngoại trang.'),
        ],
        art: const Icon(Icons.sports_martial_arts, size: 110, color: Color(0xFF9FD8FF)),
        button: h.lkOpen ? tr('Vào Luận Kiếm') : tr('Mở ở cấp {lv}', {'lv': lkOpenLevel}),
        enabled: h.lkOpen,
        isNew: true,
        onTap: () => _go(const LuanKiemScreen()),
      ),
      // 1.8.0: the endgame.
      _card(
        title: tr('Tâm Ma'),
        icon: Icons.person_off,
        lines: [
          tr('Tầng cao nhất: {tmBest} · Lượt còn: {tmTriesLeft}', {'tmBest': h.tmBest, 'tmTriesLeft': h.tmTriesLeft}),
          tr('Đấu với bóng tối của chính mình, mỗi tầng mạnh hơn 5%.'),
          tr('Thưởng Tinh Thạch để Thăng Tinh trang bị.'),
        ],
        art: Text('${h.tmBest + 1}', style: titleStyle(84, color: const Color(0xFFC88CFF).withValues(alpha: 0.85))),
        button: h.tamMaOpen ? tr('Vào Tâm Ma') : tr('Mở khi lực chiến {p0}', {'p0': fmt(tamMaOpenPower)}),
        enabled: h.tamMaOpen,
        isNew: true,
        onTap: () => _go(const TamMaScreen()),
      ),
      _card(
        title: tr('Hung Thú'),
        icon: Icons.pest_control,
        lines: [
          tr('Tuần này: {beastName} · Lượt còn: {htTriesLeft}', {'beastName': tr(beast.name), 'htTriesLeft': h.htTriesLeft}),
          tr('Boss tuần 3 độ khó, phải né vùng đỏ và hạ trong 3 phút.'),
          tr('Thưởng Hung Thú Tinh Phách để Thăng Tinh trang bị lên 4★ và 5★.'),
        ],
        art: BossPreview(def: mobById[beast.base]!, size: 150),
        button: h.beastOpen ? tr('Săn Hung Thú') : tr('Mở ở chuyển sinh {beastOpenRebirths}', {'beastOpenRebirths': beastOpenRebirths}),
        enabled: h.beastOpen,
        isNew: true,
        onTap: () => _go(const BeastScreen()),
      ),
      _card(
        title: tr('Ma Vực'),
        icon: Icons.blur_circular,
        lines: [
          tr('Tuần này: tầng {mvBest}', {'mvBest': h.mvBest}),
          tr('Leo vô tận, mở lại mỗi thứ Hai, ma khí đổi theo tuần.'),
          tr('Mỗi tầng mới trong tuần đều có Tinh Thạch.'),
        ],
        art: Text('${h.mvBest + 1}', style: titleStyle(84, color: const Color(0xFFB04AFF).withValues(alpha: 0.85))),
        button: h.maVucOpen ? tr('Vào Ma Vực') : tr('Mở khi qua tháp tầng {maVucOpenTower}', {'maVucOpenTower': maVucOpenTower}),
        enabled: h.maVucOpen,
        isNew: true,
        onTap: () => _go(const MaVucScreen()),
      ),
    ];
    // Thường ngày has six cards (Boss Hoàng Kim first, Luận Kiếm last);
    // the row slides.
    final shown = _tab == 0 ? cards.sublist(0, 6) : cards.sublist(6, 9);
    Widget chip(int i, String label, {bool isNew = false}) => Padding(
          padding: const EdgeInsets.only(left: 6),
          child: GestureDetector(
            onTap: () => setState(() => _tab = i),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _tab == i ? seal : lacquer,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _tab == i ? goldLight : gold.withValues(alpha: 0.5)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label, style: bold.copyWith(fontSize: 13)),
                  if (isNew && _tab != i) ...[
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(color: const Color(0xFFE0402A), borderRadius: BorderRadius.circular(5)),
                      child: Text(tr('MỚI'), style: bold.copyWith(fontSize: 10, color: Colors.white)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
    return SubScreen(
      title: tr('Thử thách'),
      actions: [chip(0, tr('Thường ngày')), chip(1, tr('Cao thủ'))],
      child: LayoutBuilder(
        builder: (_, box) {
          final w = (box.maxWidth - 20) / 3;
          return ListView(
            scrollDirection: Axis.horizontal,
            physics: shown.length > 3 ? null : const NeverScrollableScrollPhysics(),
            children: [
              for (var i = 0; i < shown.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                SizedBox(width: w, child: shown[i]),
              ],
            ],
          );
        },
      ),
    );
  }

  /// 0: tower, world boss, Lôi đài; 1: the endgame (1.8.0).
  late int _tab = widget.tab;

  Widget _card({
    required String title,
    required IconData icon,
    required List<String> lines,
    required Widget art,
    required String button,
    required bool enabled,
    required VoidCallback onTap,
    bool isNew = false,
  }) {
    // On a short phone the card goes compact: smaller head, the lines and
    // picture scroll, the button stays in sight (1.13.0: "Vào Boss Thế
    // Giới" fell off the bottom).
    return LayoutBuilder(builder: (_, box) {
      final compact = box.maxHeight < 330;
      final head = Row(
        children: [
          Icon(icon, color: goldLight, size: compact ? 26 : 40),
          SizedBox(width: compact ? 6 : 10),
          Flexible(
              child: Text(title, style: titleStyle(compact ? 19 : 24, color: cream), overflow: TextOverflow.ellipsis)),
          if (isNew) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(color: seal, borderRadius: BorderRadius.circular(6)),
              child: Text(tr('MỚI'), style: bold.copyWith(fontSize: 11, color: Colors.white)),
            ),
          ],
        ],
      );
      if (!compact) return _fullCard(head, lines, art, button, enabled, onTap);
      return Panel(
        border: goldLight,
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            head,
            const SizedBox(height: 6),
            Expanded(
              child: ListView(
                children: [
                  for (final l in lines)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(l, style: body.copyWith(fontSize: 12.5)),
                    ),
                  SizedBox(height: 90, child: Center(child: FittedBox(child: art))),
                ],
              ),
            ),
            const SizedBox(height: 6),
            LButton(label: button, color: jade, small: true, enabled: enabled, onTap: onTap),
          ],
        ),
      );
    });
  }

  Widget _fullCard(Widget head, List<String> lines, Widget art, String button, bool enabled, VoidCallback onTap) {
    return Panel(
      border: goldLight,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          head,
          const SizedBox(height: 10),
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(l, style: body.copyWith(fontSize: 14)),
            ),
          Expanded(child: Center(child: FittedBox(child: art))),
          LButton(label: button, color: jade, enabled: enabled, onTap: onTap),
        ],
      ),
    );
  }
}

/// The day's boss, its runs, damage milestones and the daily board.
class WorldBossScreen extends StatefulWidget {
  const WorldBossScreen({super.key});

  @override
  State<WorldBossScreen> createState() => _WorldBossScreenState();
}

class _WorldBossScreenState extends State<WorldBossScreen> {
  HeroData get h => SaveService.instance.hero;
  Leaderboard get lb => Leaderboard.instance;
  String get _day => vnDayKey();
  List<LbEntry>? _rows;
  int? _place;
  bool _loadFailed = false;
  final _rng = math.Random();

  @override
  void initState() {
    super.initState();
    h.wbRollDay(_day);
    _load();
  }

  Future<void> _load() async {
    if (!lb.available) return;
    setState(() {
      _rows = null;
      _loadFailed = false;
    });
    final slot = SaveService.instance.active;
    if (slot >= 0 && h.wbTotal > 0) await lb.submitBoss(slot, h);
    try {
      final rows = await lb.topBoss(_day);
      final place = h.wbTotal > 0 && !lb.hidden ? await lb.placeBoss(_day, h.wbTotal) : null;
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _place = place;
      });
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  Future<void> _fight() async {
    if (!RunGate.take() || !h.wbStartRun(_day)) return;
    await SaveService.instance.save();
    if (!mounted) return;
    await Navigator.of(context).push(fadeRoute(PlayScreen.dungeon(worldBossDef())));
    await SaveService.instance.save();
    if (!mounted) return;
    setState(() {});
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final boss = worldBossOf();
    return SubScreen(
      title: tr('Boss Thế Giới'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: 270, child: _bossPanel(boss)),
          const SizedBox(width: 10),
          Expanded(child: _milestones()),
          const SizedBox(width: 10),
          SizedBox(width: 270, child: _board()),
        ],
      ),
    );
  }

  Widget _bossPanel(MobDef boss) {
    final left = h.wbRunsLeft;
    return Panel(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(tr(boss.name), style: titleStyle(20, color: hanhColor(boss.hanh)), textAlign: TextAlign.center),
          Expanded(child: Center(child: BossPreview(def: boss, size: 150))),
          Text(tr('Lượt còn: {left} ({p0} hôm nay)', {'left': left, 'p0': h.wbFreeRuns + h.wbAdRuns}),
              style: bold.copyWith(color: cream), textAlign: TextAlign.center),
          Text(tr('Cao nhất: {p0}', {'p0': fmt(h.wbBest)}), style: small, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          LButton(label: tr('Khiêu chiến'), icon: Icons.whatshot, enabled: left > 0, onTap: _fight),
          if (h.wbAdRuns < worldBossAdTries) ...[
            const SizedBox(height: 6),
            ValueListenableBuilder<bool>(
              valueListenable: AdsService.instance.rewardedReady,
              builder: (_, ready, _) => LButton(
                label: tr('Xem quảng cáo: +1 lượt'),
                icon: Icons.ondemand_video,
                small: true,
                color: const Color(0xFF8A5A10),
                enabled: ready,
                onTap: () async {
                  final earned = await AdsService.instance.showRewarded();
                  if (!earned || !mounted) return;
                  h.wbAddAdRun(_day);
                  SaveService.instance.save();
                  setState(() {});
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _milestones() {
    return Panel(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(tr('Mốc sát thương hôm nay'), style: titleStyle(18)),
          Text(tr('Tổng: {p0}', {'p0': fmt(h.wbTotal)}), style: bold.copyWith(color: const Color(0xFFFF9A5A))),
          const SizedBox(height: 6),
          Expanded(
            child: ListView(
              children: [for (var i = 0; i < worldBossMilestones.length; i++) _milestone(i)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _milestone(int i) {
    final goal = worldBossMilestones[i];
    final done = h.wbClaimed & (1 << i) != 0;
    final can = h.wbCanClaim(i);
    final gemName = gemTierNames[worldBossMilestoneGem[i] - 1];
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
      decoration: BoxDecoration(
        color: lacquerDeep,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: can ? goldLight : gold.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(fmt(goal), style: bold.copyWith(color: cream)),
                Text(
                    tr('{p0} lượng · 1 ngọc {gemName} ngẫu nhiên'
                    '{p1}'
                    '{p2}', {'p0': fmt(worldBossMilestoneGold(i)), 'gemName': gemName, 'p1': worldBossGoldShards[i] > 0 ? tr(' · {p0} mảnh Hoàng Kim', {'p0': worldBossGoldShards[i]}) : '', 'p2': worldBossIron[i] > 0 ? tr(' · {p0} Thần Thiết', {'p0': worldBossIron[i]}) : ''}),
                    style: small.copyWith(fontSize: 11)),
                const SizedBox(height: 3),
                Bar(value: (h.wbTotal / goal).clamp(0.0, 1.0), color: const Color(0xFFFF9A5A), height: 6),
              ],
            ),
          ),
          const SizedBox(width: 8),
          done
              ? const Icon(Icons.check_circle, color: Color(0xFF8CE07A))
              : LButton(
                  label: tr('Nhận'),
                  small: true,
                  color: jade,
                  enabled: can,
                  onTap: () {
                    final g = h.wbClaim(i, _rng);
                    if (g == null) return;
                    SaveService.instance.save();
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(
                            content: Text(tr('Nhận {p0} lượng và {gName}'
                                '{p1}'
                                '{p2}', {'p0': fmt(worldBossMilestoneGold(i)), 'gName': tr(g.name), 'p1': worldBossGoldShards[i] > 0 ? tr(', {p0} mảnh Hoàng Kim', {'p0': worldBossGoldShards[i]}) : '', 'p2': worldBossIron[i] > 0 ? tr(', {p0} Thần Thiết', {'p0': worldBossIron[i]}) : ''}))));
                    setState(() {});
                  },
                ),
        ],
      ),
    );
  }

  Widget _board() {
    final me = lb.myUid;
    Widget body;
    if (!lb.available) {
      body = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(tr('Đăng nhập để lên bảng xếp hạng'), style: bold.copyWith(color: cream), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          LButton(label: tr('Đăng nhập'), small: true, color: jade, onTap: () => showCloudPanel(context)),
        ],
      );
    } else if (_loadFailed) {
      body = Center(child: Text(tr('Không tải được, thử lại sau.'), style: small));
    } else if (_rows == null) {
      body = const Center(child: CircularProgressIndicator(color: goldLight));
    } else if (_rows!.isEmpty) {
      body = Center(child: Text(tr('Chưa ai khiêu chiến hôm nay.'), style: small, textAlign: TextAlign.center));
    } else {
      body = ListView.builder(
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
                Container(
                  width: 9,
                  height: 9,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(color: hanhColor(Hanh.values[e.hanh]), shape: BoxShape.circle),
                ),
                Expanded(
                  child: Text(e.name, style: small.copyWith(fontSize: 12, color: cream), overflow: TextOverflow.ellipsis),
                ),
                Text(fmt(e.power), style: bold.copyWith(fontSize: 12, color: const Color(0xFFFF9A5A))),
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
          Text(tr('Xếp hạng hôm nay'), style: titleStyle(18)),
          if (_place != null) Text(tr('Hạng của bạn: #{_place}', {'_place': _place}), style: bold.copyWith(color: goldLight)),
          const SizedBox(height: 4),
          Expanded(child: body),
        ],
      ),
    );
  }
}

/// Bosses with a painted portrait in assets/art/{id}.webp (1.11.1).
const bossArtIds = {
  'banditBoss', 'snakeKing', 'zombieKing', 'scorpionKing', 'yetiKing', 'kylin', 'demonLord', //
  'whiteDragon', 'heavenDemon', 'seaDragon', 'tvKing', 'abyssLord', 'hhLord', 'fdDragon', //
  'mcKing', 'klKylin', //
  'gbSpear', 'gbBandit', 'gbLady', 'gbWood', 'gbFire',
};

/// Bosses whose portrait is still to be painted (drawn meanwhile); the art
/// test lets these through until assets/art/{id}.webp lands.
const bossArtPending = <String>{};

/// A boss's painted portrait, or a gently animated drawing of the monster
/// for those without one yet.
class BossPreview extends StatefulWidget {
  const BossPreview({super.key, required this.def, this.size = 120});
  final MobDef def;
  final double size;

  @override
  State<BossPreview> createState() => _BossPreviewState();
}

class _BossPreviewState extends State<BossPreview> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _t = ValueNotifier(0);
  bool get _painted => bossArtIds.contains(widget.def.id);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) => _t.value = d.inMicroseconds / 1e6);
    if (!_painted) _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  Widget _drawn() => RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _BossPainter(_t, widget.def),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (!_painted) return _drawn();
    // A little larger than the drawing: a portrait fills its square.
    return SizedBox.square(
      dimension: widget.size * 1.2,
      child: Image.asset(
        'assets/art/${widget.def.id}.webp',
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => _drawn(),
      ),
    );
  }
}

class _BossPainter extends CustomPainter {
  _BossPainter(this.t, this.def) : super(repaint: t);
  final ValueNotifier<double> t;
  final MobDef def;

  @override
  void paint(Canvas c, Size s) {
    final time = t.value;
    final cycle = time % 3;
    c.save();
    c.translate(s.width * 0.5, s.height * 0.88);
    drawShadow(c, s.width * 0.25);
    // Bosses are drawn about 2x their base; fit that into the box.
    final k = s.width / (95 * def.size);
    c.scale(k * def.size);
    drawMob(c, def, t: time, attack: cycle < 0.4 ? 1 - cycle / 0.4 : 0);
    c.restore();
  }

  @override
  bool shouldRepaint(_BossPainter old) => old.def != def;
}

