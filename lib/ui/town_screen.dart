import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_version.dart';
import '../core/bond.dart';
import '../core/content.dart';
import '../core/ngo_dao.dart';
import '../core/clock.dart';
import '../core/fatigue.dart';
import '../core/festival.dart';
import '../core/word_event.dart';
import '../core/gold_boss.dart';
import '../core/guide.dart';
import '../core/helper.dart';
import '../core/comeback.dart';
import '../core/legacy.dart';
import '../core/live_event.dart';
import '../core/newbie.dart';
import '../core/guild.dart';
import '../core/guild_war.dart';
import '../core/hero.dart';
import '../core/mentor.dart';
import '../core/week_goals.dart';
import '../core/world_boss.dart';
import '../services/ads.dart';
import '../services/analytics.dart';
import '../services/guild.dart';
import '../services/leaderboard.dart';
import '../services/mail.dart';
import '../services/news.dart';
import '../services/review.dart';
import '../services/notify.dart';
import '../services/cloud.dart';
import '../services/save.dart';
import 'activity_screen.dart';
import 'alchemy_screen.dart';
import 'backdrop.dart';
import 'bag_screen.dart';
import '../core/rewards.dart';
import 'character_screen.dart';
import 'chat_screen.dart';
import 'fest_screen.dart';
import 'word_screen.dart';
import 'gold_boss_screen.dart';
import 'guild_screen.dart';
import 'leaderboard_screen.dart';
import 'world_boss_screen.dart';
import 'pet_screen.dart';
import 'rebirth_screen.dart';
import 'rewards_ui.dart';
import 'sect_screen.dart';
import 'settings_dialog.dart';
import 'lists.dart';
import 'manor_screen.dart';
import '../core/unlocks.dart';
import 'mail_dialog.dart';
import 'news_dialog.dart';
import 'newbie_dialog.dart';
import 'play_screen.dart';
import 'prologue.dart';
import 'shop_screen.dart';
import '../core/premium.dart';
import '../services/purchase.dart';
import 'luan_kiem_screen.dart' show settleLuanKiem;
import 'stronger_dialog.dart';
import 'theme.dart';
import 'title_screen.dart';
import 'week_goals_dialog.dart';
import '../core/i18n.dart';
import '../core/newcomer.dart';

class TownScreen extends StatefulWidget {
  const TownScreen({super.key, this.firstVisit = false});
  final bool firstVisit;

  @override
  State<TownScreen> createState() => _TownScreenState();
}

class _TownScreenState extends State<TownScreen> {
  HeroData get h => SaveService.instance.hero;

  @override
  void initState() {
    super.initState();
    h.refreshDaily(todayKey());
    applyLegacy(h, SaveService.instance.slots, SaveService.instance.active);
    SaveService.instance.save();
    // Play screens replace the list that opened them, so refresh on saves.
    SaveService.instance.addListener(_refresh);
    MailService.instance.addListener(_refresh);
    MailService.instance.refresh();
    NewsService.instance.addListener(_refresh);
    NewsService.instance.refresh();
    unawaited(ReviewService.instance.init());
    final away = SaveService.instance.pendingAway;
    SaveService.instance.pendingAway = null;
    WidgetsBinding.instance.addPostFrameCallback((_) => _welcome(away));
  }

  /// Guide for a new hero; otherwise the closed-door training payout and
  /// today's login gift, one after the other.
  Future<void> _welcome(Duration? away) async {
    if (widget.firstVisit) {
      // Lời mở đầu, then straight into the first fight (the guide stays in
      // Cài đặt for later).
      final go = await showPrologue(context, h);
      await _legacyGift();
      if (go && mounted) _goQuest();
      return;
    }
    await _legacyGift();
    await _comeback();
    await _hiepNghia();
    if (away != null) {
      final r = offlineReward(h, away);
      if (r != null && mounted) await showOfflineDialog(context, h, r);
    }
    if (mounted && h.lastLoginDate != todayKey()) await showLoginGiftDialog(context, h);
    if (mounted && h.newbieReady(vnDayKey())) await showNewbieDialog(context);
    await _huntReward();
    await _fishReward();
    await _lkReward();
    // Bought on the title screen, before a hero was open.
    // ...and purchases a sync gave back (a save from another phone had lost them).
    final back = CloudSave.instance.restoredGrants.join('\n');
    CloudSave.instance.restoredGrants.clear();
    final bought = [PurchaseService.instance.applyQueued() ?? '', back].where((l) => l.isNotEmpty).join('\n');
    if (bought.isNotEmpty && mounted) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: lacquer,
          title: Text(tr('Quà đã mua'), style: titleStyle(20)),
          content: Text(bought, style: body),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Nhận')))],
        ),
      );
    }
    // Ask for notifications once the player has stuck around a little.
    if (h.level >= 5 || h.rebirths > 0) await NotifyService.instance.askOnce();
    // Bảng tin: an important notice opens by itself once per phone.
    final pop = await NewsService.instance.takePopup();
    if (pop != null && mounted) await showNewsDialog(context, first: pop);
    if (mounted) setState(() {});
  }

  Future<void> _gotDialog(String title, String lead, List<String> lines) async {
    if (!mounted || lines.isEmpty) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: lacquer,
        title: Text(title, style: titleStyle(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(lead, style: body),
            const SizedBox(height: 6),
            for (final l in lines) Text('• $l', style: bold.copyWith(color: goldLight)),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Nhận')))],
      ),
    );
  }

  /// Truyền thừa (1.14.0): a young hero's one-time gift from the account's
  /// strongest other hero.
  Future<void> _legacyGift() async {
    if (!legacyGiftReady(h)) return;
    final src = legacySource(SaveService.instance.slots, SaveService.instance.active);
    if (src == null) return;
    final lines = takeLegacyGift(h, src);
    await SaveService.instance.save();
    Analytics.instance.log('legacy_gift', {'from_cs': src.rebirths, 'bonus': (h.legacyExp * 100).round()});
    await _gotDialog(
      tr('Truyền thừa'),
      tr('{srcName} truyền lại kinh nghiệm giang hồ cho {hName}: nhận thêm '
          '{p0}% EXP quái cho tới khi theo kịp {srcName}.', {'srcName': src.name, 'hName': h.name, 'p0': (h.legacyExp * 100).round()}),
      lines,
    );
  }

  /// Quà hồi quy (1.17.0): back after days away (counted over every hero
  /// on the phone), before today's login gift moves the last login day.
  Future<void> _comeback() async {
    final save = SaveService.instance;
    final last = lastLoginOf(save.slots);
    final today = vnDayKey();
    final tier = comebackDue(h, last, today);
    if (tier <= 0) return;
    final days = daysBetween(last, today);
    final lines = takeComeback(h, tier, today);
    await save.save();
    Analytics.instance.log('comeback', {'days': days, 'tier': tier, 'lv': h.level, 'cs': h.rebirths});
    await _gotDialog(
      tr('Quà hồi quy'),
      tr('Mừng {hName} trở lại giang hồ sau {days} ngày! Quà đón chào và vài ngày luyện công nhanh hơn để bắt kịp:', {'hName': h.name, 'days': days}),
      lines,
    );
  }

  /// Hiệp nghĩa (1.14.0): times other players called this hero into a
  /// fight since the last look, paid once. At most every few minutes.
  static final Map<int, DateTime> _hnLooked = {};

  Future<void> _hiepNghia() async {
    final slot = SaveService.instance.active;
    final last = _hnLooked[slot];
    if (last != null && DateTime.now().difference(last) < const Duration(minutes: 5)) return;
    if (GuildService.instance.myRow == null) return;
    _hnLooked[slot] = DateTime.now();
    final (n, names) = await GuildService.instance.takeHelps();
    if (n <= 0 || !mounted) return;
    final lines = h.takeHiepNghia(n);
    if (h.bonded && GuildService.instance.lastHelpRows.contains(h.kdPartner)) {
      lines.addAll(h.addLove(LoveWay.helped, vnDayKey()));
    }
    await SaveService.instance.save();
    final who = names.length <= 3 ? names.join(', ') : tr('{p0} và {p1} người khác', {'p0': names.take(3).join(', '), 'p1': names.length - 3});
    await _gotDialog(tr('Hiệp nghĩa'), tr('{who} đã mời {hName} trợ chiến.', {'who': who, 'hName': h.name}), lines);
  }

  /// Last week's Câu cá place and its reward (1.26), as Săn quái tuần.
  Future<void> _fishReward() async {
    h.fishRollWeek(vnDayKey());
    if (!h.fishRankDue || !Leaderboard.instance.available) return;
    final place = await Leaderboard.instance.placeLastFishWeek(h.fishLastScore);
    if (place == null || !mounted) return;
    final lines = h.payFishRank(place);
    await SaveService.instance.save();
    if (lines.isEmpty || !mounted) return;
    await _gotDialog(tr('Thưởng Câu cá tuần'), lines.first, lines.skip(1).toList());
  }

  /// Last week's Luận Kiếm place and its reward (1.30.0).
  Future<void> _lkReward() async {
    final lines = await settleLuanKiem();
    if (lines.isEmpty || !mounted) return;
    await _gotDialog(tr('Thưởng Luận Kiếm'), lines.first, lines.skip(1).toList());
  }

  /// Last week's Săn quái place and its reward, once the board can be
  /// reached (else tried on the next visit to town).
  Future<void> _huntReward() async {
    h.huntRollDay(vnDayKey());
    if (!h.huntRankDue || !Leaderboard.instance.available) return;
    final place = await Leaderboard.instance.placeLastWeek(h.huntLastScore);
    if (place == null || !mounted) return;
    final lines = h.payHuntRank(place, math.Random());
    await SaveService.instance.save();
    if (lines.isEmpty || !mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        backgroundColor: lacquer,
        title: Text(tr('Thưởng Săn quái tuần'), style: titleStyle(20)),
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

  /// Strips between the quest and the grid: the newbie gifts while they
  /// last, and today's events.
  List<Widget> _banners() {
    final day = vnDayKey();
    final on = EventBoost(day).on;
    final fest = festShopOn(day);
    final word = wordShopOn(day);
    // A new hero sees the next thing worth doing first.
    // The story quest has its own card just above.
    final steps = h.rebirths == 0 && h.level < 30
        ? nextSteps(h, day).where((s) => s.kind != StepKind.quest).toList()
        : const <NextStep>[];
    // At most two, so the grid keeps its room on short screens.
    return <Widget>[
      // 1.9.0: offline past midnight, the new day waits for a connection.
      if (GameClock.dayHeld)
        _banner(
          icon: Icons.wifi_off,
          color: const Color(0xFF9FD8FF),
          title: tr('Ngày mới đang chờ'),
          text: tr('Kết nối mạng để nhận quà, nhiệm vụ và lượt khiêu chiến của ngày mới. Vẫn chơi bình thường khi chưa có mạng.'),
        ),
      // 1.12.0: Boss Hoàng Kim while a session is open, or its board
      // reward waiting.
      if (h.goldBossOpen && (goldBossSessionAt() >= 0 || h.gbRankDue))
        _banner(
          icon: Icons.workspace_premium,
          color: const Color(0xFFFFD34A),
          title: goldBossSessionAt() >= 0 ? tr('Boss Hoàng Kim xuất hiện!') : tr('Boss Hoàng Kim'),
          text: goldBossSessionAt() >= 0
              ? tr('{p0} đang giáng thế · còn {p1} phút · lượt còn {gbRunsLeft}', {'p0': tr(goldBossOf().name), 'p1': goldBossLeft().inMinutes + 1, 'gbRunsLeft': h.gbRunsLeft})
              : tr('Thưởng xếp hạng hôm qua đang chờ nhận.'),
          action: goldBossSessionAt() >= 0 ? tr('Vào') : tr('Nhận'),
          onTap: () async {
            await Navigator.of(context).push(fadeRoute(const GoldBossScreen()));
            if (mounted) setState(() {});
          },
        ),
      // 1.11.0: a festival's land and shop.
      if (fest != null && h.festOpenFor)
        _banner(
          icon: Icons.ac_unit,
          color: const Color(0xFFBFE8FF),
          title: tr(fest.name),
          text: festOn(day) != null
              ? tr('{landName} đang mở đến {p0} · có {p1} {coin}', {'landName': fest.landName, 'p0': dayLabel(fest.until), 'p1': fmt(h.festId == fest.id ? h.festCoins : 0), 'coin': fest.coin})
              : tr('Đã kết thúc, đổi {coin} lấy quà đến hết {p0}', {'coin': fest.coin, 'p0': dayLabel(dayAfter(fest.until, fest.shopDays))}),
          action: h.festTasksReady > 0 ? tr('Nhận') : tr('Vào'),
          onTap: () async {
            await Navigator.of(context).push(fadeRoute(const FestScreen()));
            if (mounted) setState(() {});
          },
        ),
      // 1.31.0: Ghép chữ while letters drop, and its exchange a few days after.
      if (word != null && h.wordOpenFor)
        _banner(
          icon: Icons.translate,
          color: const Color(0xFFFF9A5A),
          title: tr(word.$2.name),
          text: wordRunOn(day) != null
              ? (word.$1.until.isEmpty
                  ? tr('Đánh quái ngoài bản đồ nhặt chữ, ghép câu đổi quà.')
                  : tr('Đánh quái ngoài bản đồ nhặt chữ, ghép câu đổi quà · đến hết {d}', {'d': dayLabel(word.$1.until)}))
              : tr('Đã hết rơi chữ, đổi quà đến hết {d}', {'d': dayLabel(dayAfter(word.$1.until, wordShopDays))}),
          action: tr('Vào'),
          onTap: () async {
            await Navigator.of(context).push(fadeRoute(const WordScreen()));
            if (mounted) setState(() {});
          },
        ),
      // 1.17.0: Quà hồi quy's boost while it lasts.
      if (comebackOn(h, day))
        _banner(
          icon: Icons.auto_awesome,
          color: const Color(0xFFFFB86B),
          title: tr('Hồi quy: +{p0}% EXP và lượng', {'p0': (comebackExp * 100).round()}),
          text: tr('Từ quái, đến hết ngày {p0}. Tranh thủ luyện công bắt kịp giang hồ!', {'p0': dayLabel(h.comebackUntil)}),
        ),
      // 1.24.0: Tân hiệp khách's first week.
      if (newcomerOn(h, day))
        _banner(
          icon: Icons.waving_hand,
          color: const Color(0xFF8AD8FF),
          title: tr('Tân hiệp khách: +{p0}% EXP và lượng', {'p0': (newcomerExp * 100).round()}),
          text: tr('Từ quái, tới hết ngày {p0}. Chào mừng đến giang hồ!', {'p0': dayLabel(newcomerUntil(h))}),
        ),
      if (steps.isNotEmpty)
        _banner(
          icon: Icons.lightbulb,
          color: const Color(0xFFFFE08A),
          title: tr('Nên làm: {firstTitle}', {'firstTitle': tr(steps.first.title)}),
          text: steps.first.text,
          action: steps.first.action,
          onTap: () => _doStep(steps.first),
        ),
      if (h.newbieOpen)
        _banner(
          icon: Icons.redeem,
          color: const Color(0xFF8CE07A),
          title: h.newbieReady(day)
              ? tr('Quà tân thủ · ngày {p0}/{newbieDays}', {'p0': h.newbieClaimed + 1, 'newbieDays': newbieDays})
              : tr('Quà tân thủ · đã nhận {newbieClaimed}/{newbieDays}', {'newbieClaimed': h.newbieClaimed, 'newbieDays': newbieDays}),
          text: h.newbieReady(day)
              ? tr('Quà hôm nay đang chờ! Đủ 7 ngày nhận Thú cưỡi Bạch Mã.')
              : tr('Đã nhận hôm nay, mai quay lại nhận tiếp nhé.'),
          action: h.newbieReady(day) ? tr('Nhận') : tr('Xem'),
          onTap: () async {
            await showNewbieDialog(context);
            if (mounted) setState(() {});
          },
        ),
      if (h.weekGoalsOpen(day))
        _banner(
          icon: Icons.flag,
          color: goldLight,
          title: tr('Mục tiêu 7 ngày · {weekClaimedLength}/{weekGoalsLength}', {'weekClaimedLength': h.weekClaimed.length, 'weekGoalsLength': weekGoals.length}),
          text: h.weekGoalsReady(day) > 0
              ? tr('{p0} phần thưởng đang chờ nhận!', {'p0': h.weekGoalsReady(day)})
              : tr('Làm mục tiêu mỗi ngày, đủ 21 mục mở Rương 7 ngày.'),
          action: h.weekGoalsReady(day) > 0 ? tr('Nhận') : tr('Xem'),
          onTap: () async {
            await showWeekGoalsDialog(context);
            if (mounted) setState(() {});
          },
        ),
      for (final e in on)
        if (e.perks.isNotEmpty)
        _banner(
          icon: Icons.celebration,
          color: const Color(0xFFFFB03A),
          title: tr(e.name),
          text: [if (e.desc.isNotEmpty) e.desc, e.perks.join(' · ')].join(' · '),
        ),
    ].take(2).toList();
  }

  /// A short screen (see build).
  bool _short = false;

  Widget _banner({
    required IconData icon,
    required Color color,
    required String title,
    required String text,
    String? action,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: _short ? 4 : 6),
      child: GestureDetector(
        onTap: onTap,
        child: Panel(
          border: color,
          padding: _short ? const EdgeInsets.fromLTRB(8, 3, 6, 3) : const EdgeInsets.fromLTRB(10, 6, 8, 6),
          child: Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: '$title  ', style: bold.copyWith(fontSize: 13, color: color)),
                    TextSpan(text: text, style: small.copyWith(fontSize: 11.5, color: cream)),
                  ]),
                  maxLines: _short ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (action != null) ...[
                const SizedBox(width: 6),
                LButton(label: action, small: true, color: jade, onTap: onTap),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {});
    // Firebase may come up after the town opened; this is throttled.
    MailService.instance.refresh();
  }

  @override
  void dispose() {
    SaveService.instance.removeListener(_refresh);
    MailService.instance.removeListener(_refresh);
    NewsService.instance.removeListener(_refresh);
    super.dispose();
  }

  Future<void> _go(Widget page) async {
    await Navigator.of(context).push(fadeRoute(page));
    h.refreshDaily(todayKey());
    await SaveService.instance.save();
    if (mounted) setState(() {});
  }

  /// Carries out a "Nên làm gì tiếp" step.
  Future<void> _doStep(NextStep s) async {
    switch (s.kind) {
      case StepKind.rebirth:
        await _go(const RebirthScreen());
      case StepKind.equip:
        final n = h.autoEquip();
        await SaveService.instance.save();
        if (!mounted) return;
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr('Đã mặc {n} món tốt hơn. Lực chiến {p0}', {'n': n, 'p0': fmt(h.power)})),
          duration: const Duration(seconds: 2),
        ));
      case StepKind.points:
        await _go(const CharacterScreen(tab: 0));
      case StepKind.skills:
        await _go(const CharacterScreen(tab: 1));
      case StepKind.potions:
        await _go(const ShopScreen());
      case StepKind.quest:
        _goQuest();
      case StepKind.train:
        await _go(PlayScreen.field(trainingMap(h)));
      case StepKind.realm:
        await _go(const DungeonListScreen(realm: true));
      case StepKind.treasure:
        final s = h.tbdSpot;
        await _go(s != null ? PlayScreen.field(mapById[s.mapId]!) : PlayScreen.field(trainingMap(h)));
    }
  }

  /// Every step worth doing now, in a list.
  Future<void> _showSteps() async {
    final steps = nextSteps(h, vnDayKey());
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: lacquer,
        title: Text(tr('Nên làm gì tiếp'), style: titleStyle(20)),
        content: SizedBox(
          width: 440,
          child: steps.isEmpty
              ? Text(tr('Mọi việc đã xong, hãy luyện công hoặc thử thách bản thân!'), style: body)
              : SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final s in steps)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text.rich(TextSpan(children: [
                                  TextSpan(text: '${tr(s.title)}  ', style: bold.copyWith(fontSize: 13, color: goldLight)),
                                  TextSpan(text: tr(s.text), style: small.copyWith(fontSize: 12, color: cream)),
                                ])),
                              ),
                              const SizedBox(width: 6),
                              LButton(
                                label: s.action,
                                small: true,
                                color: jade,
                                onTap: () {
                                  Navigator.pop(ctx);
                                  _doStep(s);
                                },
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await showStrongerDialog(context);
              if (mounted) setState(() {});
            },
            child: Text(tr('Gợi ý mạnh hơn')),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Đóng'))),
        ],
      ),
    );
  }

  /// Jumps straight to whatever the current main quest needs.
  void _goQuest() {
    final q = h.currentMain;
    if (q == null) return;
    if (q.type == QuestType.dungeon) {
      final d = dungeonById[q.target]!;
      _go(PlayScreen.dungeon(d));
      return;
    }
    final m = questMap(q);
    if (m != null) {
      _go(PlayScreen.field(m));
    } else {
      _go(const MapListScreen());
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = h.currentMain;
    final pending = h.freePoints > 0 || h.skillPoints > 0;
    // Small phones (about 360 points tall): tighter banners and tiles, a
    // narrower hero card, and the quest and banners scroll instead of
    // pushing the doors off the bottom.
    final size = MediaQuery.sizeOf(context);
    _short = size.height < 420;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pushReplacement(fadeRoute(const TitleScreen()));
      },
      child: Scaffold(
        body: Backdrop(
          town: true,
          image: 'assets/art/town.webp',
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(width: (size.width * 0.24).clamp(150.0, 200.0), child: _heroCard()),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            // Shrinks rather than push the icons off a narrow screen.
                            Expanded(
                              child: Text(tr('Thành Lạc An'),
                                  style: titleStyle(24), maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                            IconButton(
                              tooltip: tr('Túi đồ'),
                              onPressed: () => _go(const BagScreen()),
                              icon: Badge(
                                // Nearly full: pickups would start selling themselves.
                                isLabelVisible: h.bag.length >= bagSize - 10,
                                label: Text(h.bag.length >= bagSize ? tr('Đầy') : '${h.bag.length}'),
                                backgroundColor: seal,
                                child: const ArtIcon('t_bag', fallback: Icons.backpack_outlined, size: 30),
                              ),
                            ),
                            IconButton(
                              tooltip: tr('Nên làm gì tiếp'),
                              onPressed: _showSteps,
                              icon: const ArtIcon('t_guide', fallback: Icons.lightbulb_outline, size: 30),
                            ),
                            IconButton(
                              tooltip: tr('Bảng tin'),
                              onPressed: () async {
                                await showNewsDialog(context);
                                if (mounted) setState(() {});
                              },
                              icon: Badge(
                                isLabelVisible: NewsService.instance.unread > 0,
                                label: Text('${NewsService.instance.unread}'),
                                backgroundColor: seal,
                                child: const ArtIcon('t_news', fallback: Icons.campaign_outlined, size: 30),
                              ),
                            ),
                            IconButton(
                              tooltip: tr('Hòm thư'),
                              onPressed: () async {
                                await showMailDialog(context);
                                if (mounted) setState(() {});
                              },
                              icon: Badge(
                                isLabelVisible: MailService.instance.open(h).isNotEmpty,
                                label: Text('${MailService.instance.open(h).length}'),
                                backgroundColor: seal,
                                child: const ArtIcon('t_mail', fallback: Icons.mail_outline, size: 30),
                              ),
                            ),
                            IconButton(
                              tooltip: tr('Kênh Thế Giới'),
                              onPressed: () => _go(const ChatScreen()),
                              icon: const ArtIcon('t_chat', fallback: Icons.forum_outlined, size: 30),
                            ),
                            const SettingsButton(),
                            IconButton(
                              tooltip: tr('Đổi nhân vật'),
                              onPressed: () => Navigator.of(context)
                                  .pushReplacement(fadeRoute(const TitleScreen())),
                              icon: const Icon(Icons.people_alt_outlined, color: goldLight),
                            ),
                          ],
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (q != null) _questCard(q),
                                SizedBox(height: _short ? 4 : 6),
                                ..._banners(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        _grid(pending),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _heroCard() {
    return Panel(
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Expanded(
            child: FittedBox(
              child: FigurePreview.of(h, scale: 2, aura: true),
            ),
          ),
          Text(h.name, style: titleStyle(20, color: cream)),
          if (h.title.isNotEmpty)
            Text('« ${tr(h.title)} »', style: small.copyWith(color: goldLight, fontStyle: FontStyle.italic)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(tr('{sectName} · Cấp {level}', {'sectName': tr(h.sect.name), 'level': h.level}), style: body.copyWith(color: hanhColor(h.hanh)), maxLines: 1),
          ),
          Text(tr('Lực chiến {p0}', {'p0': fmt(h.power)}), style: small.copyWith(color: goldLight, fontWeight: FontWeight.w700)),
          if (h.rebirths > 0)
            Text(tr('Chuyển sinh lần {rebirths}', {'rebirths': h.rebirths}), style: small.copyWith(color: goldLight, fontWeight: FontWeight.w700)),
          // Mệt mỏi, from an hour before monster EXP starts to drop.
          if (h.fatigueDay == vnDayKey() && h.fatigueSec >= fatigueStart - 3600)
            Text(
              fatigueMul(h.fatigueSec) < 1
                  ? tr('Mệt mỏi: EXP quái {p0}%', {'p0': (fatigueMul(h.fatigueSec) * 100).round()})
                  : tr('Đã luyện {p0} hôm nay', {'p0': fatigueLabel(h.fatigueSec)}),
              style: small.copyWith(fontSize: 11, color: const Color(0xFFF0C060)),
            ),
          // Truyền thừa (1.14.0) from a stronger hero of this account.
          if (h.legacyExp > 0)
            Text(
              tr('Truyền thừa: +{p0}% EXP quái (từ {legacyFrom})', {'p0': (h.legacyExp * 100).round(), 'legacyFrom': h.legacyFrom}),
              style: small.copyWith(fontSize: 11, color: const Color(0xFF9FE0C0)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          const SizedBox(height: 6),
          if (h.daoOpen && h.expFull)
            Bar(
              value: h.daoProgress,
              color: Color(daoColor(h.daoLv)),
              height: 13,
              label: h.daoWaiting ? tr('{p0} · VIÊN MÃN', {'p0': daoName(h.daoLv)}) : daoName(h.daoLv),
            )
          else
            Bar(
              value: (h.exp / h.expNeeded).clamp(0.0, 1.0),
              color: expGold,
              height: 13,
              label: h.expFull ? tr('ĐẦY') : '${fmt(h.exp)} / ${fmt(h.expNeeded)}',
            ),
          if (h.level >= maxLevel) ...[
            const SizedBox(height: 6),
            LButton(
              label: h.daoOpen ? (h.canKiep ? tr('Độ kiếp!') : tr('Ngộ Đạo')) : h.canRebirth ? tr('Chuyển sinh!') : tr('Chuyển sinh'),
              icon: h.daoOpen ? Icons.auto_awesome : Icons.autorenew,
              small: true,
              color: h.canRebirth || h.canKiep ? seal : const Color(0xFF5A4A3A),
              onTap: () => _go(const RebirthScreen()),
            ),
          ],
          const SizedBox(height: 8),
          // Shrinks to fit a big purse on a narrow panel.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                _chip(Icons.monetization_on, fmt(h.gold), goldLight),
                const SizedBox(width: 10),
                _matChip(Mat.hp, '${h.hpPots}'),
                const SizedBox(width: 10),
                _matChip(Mat.mp, '${h.mpPots}'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _matChip(Mat m, String v) => Row(
        children: [
          MatIcon(m, size: 18),
          const SizedBox(width: 2),
          Text(v, style: bold.copyWith(fontSize: 13)),
        ],
      );

  Widget _chip(IconData i, String v, Color c) => Row(
        children: [
          Icon(i, size: 16, color: c),
          const SizedBox(width: 3),
          Text(v, style: bold.copyWith(fontSize: 13)),
        ],
      );

  Widget _questCard(QuestDef q) {
    final locked = h.mainLocked;
    return Panel(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      child: Row(
        children: [
          const Icon(Icons.auto_stories, color: goldLight, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${tr(h.questLabel)}: ${tr(q.title)}',
                    style: bold.copyWith(color: goldLight)),
                Text(
                  locked
                      ? tr('Cần đạt cấp {minLv} để nhận nhiệm vụ này.', {'minLv': q.minLv})
                      : '${tr(q.goal)}'
                          '${q.type == QuestType.kill ? '  (${h.mainProgress}/${q.count})' : ''}',
                  style: body.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
          if (!locked) LButton(label: tr('Đi ngay'), small: true, color: jade, onTap: _goQuest),
        ],
      ),
    );
  }

  /// Ưu đãi: Nguyệt thẻ to claim, or today's ad chests not yet touched.
  int _offersBadge() {
    final d = vnDayKey();
    return (h.canClaimCard(d) ? 1 : 0) +
        (h.level >= 5 && h.adChestsLeft(d) == adChestMax ? 1 : 0) +
        (h.firstPayReady(AdsService.instance.adFree.value) ? 1 : 0);
  }

  /// Boss Thế Giới runs still free today, for the Thử thách badge.
  int _bossRunsLeft() {
    h.wbRollDay(vnDayKey());
    return h.wbRunsLeft;
  }

  /// A finished duty to hand in, or a khảo hạch ready.
  int _sectBadge() {
    if (!h.sectOpen) return 0;
    h.sectRollDay(vnDayKey(), math.Random());
    return ((h.sectDuty?.done ?? false) ? 1 : 0) + (h.sectCanTrial ? 1 : 0);
  }

  /// Bí cảnh runs still left today, for the Vượt ải badge.
  int _realmRunsLeft() {
    if (!h.realmOpen(0)) return 0;
    h.realmRollDay(vnDayKey());
    return h.realmRunsLeft;
  }

  /// Ripe fields and a full silkworm house at the Trang viên.
  int _manorReady() {
    if (!h.manorOpen) return 0;
    final now = GameClock.nowMs();
    final m = h.manor;
    final ripe = m.plots.take(m.openPlots).where((p) => p.ready(now)).length;
    return ripe + (m.silkSince > 0 && now >= m.silkFullAt() ? 1 : 0);
  }

  /// Lôi đài duels still left today.
  int _arenaLeft() {
    if (!h.arenaOpen) return 0;
    h.arenaRollDay(vnDayKey());
    return h.arenaFightsLeft;
  }

  Widget _grid(bool pending) {
    // Each door opens at its level (Mở khóa dần); a closed one shows when.
    _Tile tile(String id, IconData icon, VoidCallback open, {int badge = 0}) {
      final f = townFeatureById[id]!;
      final ok = h.featureIsOpen(id);
      return _Tile(
        tr(f.label),
        icon,
        art: 't_$id',
        ok
            ? () {
                if (h.seenFeatures.add(id)) SaveService.instance.save();
                open();
              }
            : () => ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(tr('{fLabel} mở ở cấp {openLv}', {'fLabel': tr(f.label), 'openLv': f.openLv})))),
        badge: ok ? badge : 0,
        lockedAt: ok ? 0 : f.openLv,
        fresh: h.featureIsNew(id),
      );
    }

    final tiles = [
      tile('maps', Icons.landscape, () => _go(const MapListScreen())),
      tile('dungeons', Icons.castle, () => _go(const DungeonListScreen()), badge: _realmRunsLeft()),
      tile('challenge', Icons.whatshot, () => _go(const ChallengeScreen()),
          badge: (h.level >= worldBossOpenLevel || h.rebirths > 0 ? _bossRunsLeft() : 0) + _arenaLeft()),
      tile('quests', Icons.assignment, () => _go(const QuestScreen()),
          badge: h.daily.where((d) => !d.done).length + h.bounties.where((b) => b.done).length),
      tile('hero', Icons.person, () => _go(const CharacterScreen(tab: 0)),
          badge: pending ? h.freePoints + h.skillPoints : 0),
      tile('manor', Icons.villa, () => _go(const ManorScreen()), badge: _manorReady()),
      tile('companions', Icons.groups, () => _go(PetScreen(tab: h.companionsOpen ? 2 : 0))),
      tile('rank', Icons.leaderboard, () => _go(const LeaderboardScreen())),
      tile('guild', Icons.shield, () => _go(const GuildScreen()),
          badge: (h.inGuild ? h.warLeft(vnDayKey()) + (h.gwRankDue ? 1 : 0) : 0) + h.mentorBadge + h.bondBadge(vnDayKey())),
      tile('alchemy', Icons.science, () => _go(const AlchemyScreen())),
      tile('activity', Icons.local_fire_department, () => _go(const ActivityScreen()), badge: activityClaimable(h)),
      tile('sect', Icons.temple_buddhist, () => _go(const SectScreen()), badge: _sectBadge()),
      tile('shop', Icons.storefront, () => _go(ShopScreen(tab: _offersBadge() > 0 ? 2 : 0)), badge: _offersBadge()),
      tile('forge', Icons.hardware, () => _go(const CharacterScreen(tab: 3, forge: true))),
      tile('ach', Icons.emoji_events, () => _go(const AchievementsScreen()), badge: claimableCount(h)),
      tile('gift', Icons.card_giftcard, () async {
        await showLoginGiftDialog(context, h);
        if (mounted) setState(() {});
      }, badge: h.lastLoginDate == todayKey() ? 0 : 1),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        // Two rows; on a narrow screen the labels wrap to two lines.
        final per = (tiles.length / 2).ceil();
        final w = (c.maxWidth - (per - 1) * 6) / per;
        return Wrap(
          spacing: 6,
          runSpacing: _short ? 7 : 8,
          children: [for (final t in tiles) SizedBox(width: w, height: _short ? 60 : 68, child: t)],
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.label, this.icon, this.onTap, {required this.art, this.badge = 0, this.lockedAt = 0, this.fresh = false});
  final String label;
  final IconData icon;

  /// The painted icon (assets/art/icons/t_{id}.webp, 1.25).
  final String art;
  final VoidCallback onTap;
  final int badge;

  /// Level it opens at, 0 when open.
  final int lockedAt;

  /// Just opened and not yet visited.
  final bool fresh;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: lockedAt > 0 ? 0.45 : 1,
              child: Panel(
                outset: 1,
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ArtIcon(art, fallback: icon, size: lockedAt > 0 ? 24 : 30),
                        if (lockedAt > 0) ...[
                          const SizedBox(width: 2),
                          const Icon(Icons.lock, size: 10, color: creamDim),
                          Text('$lockedAt', style: small.copyWith(fontSize: 9.5)),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Flexible(
                      child: Text(label,
                          style: bold.copyWith(fontSize: 10.5, height: 1.2),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (fresh)
            Positioned(
              left: -2,
              top: -6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(color: const Color(0xFF2E8A4A), borderRadius: BorderRadius.circular(6)),
                child: Text(tr('MỚI'), style: bold.copyWith(fontSize: 9, color: Colors.white)),
              ),
            ),
          if (badge > 0)
            Positioned(
              right: -4,
              top: -6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: seal,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: goldLight),
                ),
                child: Text('$badge', style: bold.copyWith(fontSize: 11)),
              ),
            ),
        ],
      ),
    );
  }
}

void showGuide(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: lacquer,
      title: Text(tr('Bí kíp nhập môn'), style: titleStyle(20)),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('• Kéo bên trái màn hình để di chuyển. Giữ nút lớn bên phải để đánh, '
                'chạm các nút nhỏ để ra chiêu.\n'
                '• Bật TỰ ĐỘNG để nhân vật tự tìm quái, ra chiêu và uống thuốc. '
                'Di chuyển tay sẽ tạm dừng tự động.\n'
                '• Mỗi cấp được 5 điểm tiềm năng và 1 điểm kỹ năng. Vào Nhân vật để cộng.\n'
                '• Ngũ hành: Kim khắc Mộc, Mộc khắc Thổ, Thổ khắc Thủy, Thủy khắc Hỏa, '
                'Hỏa khắc Kim. Đánh quái bị khắc gây thêm 25% sát thương.\n'
                '• Làm nhiệm vụ chính tuyến để nhận nhiều kinh nghiệm và trang bị quý. '
                'Nhiệm vụ hằng ngày làm mới mỗi ngày.\n'
                '• Vượt ải càng nhanh càng được nhiều sao. Đầu lĩnh có đòn đánh lan '
                'báo trước bằng vòng đỏ — hãy tránh ra!\n'
                '• Thợ rèn cường hóa trang bị tới +10, thất bại chỉ mất bạc.\n'
                '• Ra bản đồ luyện công nhặt Tàng Bảo Đồ, vào Vượt ải → Bí cảnh để thám hiểm.'),
                style: body.copyWith(height: 1.45),
              ),
              const Divider(color: gold, height: 18),
              // The version and where to write, as the last line.
              Text(tr('Phiên bản {appVersion} · Hỗ trợ: {supportEmail}', {'appVersion': appVersion, 'supportEmail': supportEmail}), style: small.copyWith(color: creamDim)),
            ],
          ),
        ),
      ),
      actions: [
        if (AdsService.instance.privacyOptionsRequired.value)
          TextButton(
            onPressed: AdsService.instance.showPrivacyOptions,
            child: Text(tr('Tùy chọn quảng cáo')),
          ),
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Đã hiểu'))),
      ],
    ),
  );
}
