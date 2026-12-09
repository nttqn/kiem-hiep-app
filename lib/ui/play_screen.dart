import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/bond.dart';
import '../core/content.dart';
import '../core/gold_boss.dart';
import '../core/guild.dart';
import '../core/helper.dart';
import '../core/newbie.dart';
import '../core/quest_go.dart';
import '../core/realm.dart';
import '../core/stats.dart';
import '../core/tower.dart';
import '../core/world_boss.dart';
import '../services/analytics.dart';
import '../services/guild.dart';
import '../services/leaderboard.dart';
import '../core/hero.dart';
import '../core/luan_kiem.dart';
import '../core/ma_vuc.dart';
import '../core/tam_ma.dart';
import '../core/world.dart';
import '../game/battle_game.dart';
import '../services/ads.dart';
import '../services/frame_stats.dart';
import '../services/perf.dart';
import '../services/review.dart';
import '../services/save.dart';
import '../services/screen_awake.dart';
import '../services/window_mode.dart';
import 'top_note.dart';
import '../services/sound.dart';
import '../core/sects.dart';
import '../render/art_figures.dart' show rivalGear;
import 'backdrop.dart' show FigurePreview;
import 'bag_screen.dart';
import 'fishing_view.dart';
import 'world_boss_screen.dart' show BossPreview, bossArtIds;
import 'hud.dart';
import 'land_splash.dart';
import 'theme.dart';
import 'auto_dialog.dart';
import 'chat_screen.dart';
import 'helper_picker.dart';
import 'run_gate.dart';
import '../core/dummy.dart';
import '../core/i18n.dart';

class PlayScreen extends StatefulWidget {
  const PlayScreen.field(MapDef this.map, {super.key})
      : dungeon = null,
        callHelper = false;
  const PlayScreen.dungeon(DungeonDef this.dungeon, {super.key, this.callHelper = false}) : map = null;

  final MapDef? map;
  final DungeonDef? dungeon;

  /// Open Trợ chiến as the fight starts (a retry after a loss, 1.14.0).
  final bool callHelper;

  /// Dev build only: battle without the HUD, for thumbnails.
  static bool debugHideHud = false;

  /// Dev build: open with Kênh Thế Giới showing.
  static bool debugChat = false;

  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

class _Toast {
  _Toast(this.text, this.color, this.at);
  final String text;
  final Color color;
  final double at;
}

class _PlayScreenState extends State<PlayScreen> {
  /// Who fights: the player's hero, or Luận Kiếm's model of them.
  late final HeroData hero = widget.dungeon?.fairHero ?? SaveService.instance.hero;

  bool get _fair => widget.dungeon?.isFair ?? false;
  late final World world;
  late final BattleGame game;
  final List<_Toast> _toasts = [];
  String? _banner;
  Color _bannerColor = goldLight;
  double _bannerAt = -10;
  bool _paused = false;

  /// Túi đồ is open over the battle, which waits for it.
  bool _bagOpen = false;
  bool _fishing = false;

  /// Kênh Thế Giới open over the fight (1.13.3); the fight goes on, and
  /// keys go to the text box, not the hero.
  late bool _chat = PlayScreen.debugChat;

  bool get _chatAllowed => !(widget.dungeon?.isArena ?? false);

  void _setChat(bool v) {
    if (v) {
      _keys.clear();
      world.input.attack = false;
      world.input.moveX = 0;
      world.input.moveY = 0;
    } else {
      FocusManager.instance.primaryFocus?.unfocus();
    }
    setState(() => _chat = v);
  }

  /// The land's painting is up (1.11.2); the fight waits behind it.
  bool _splash = false;
  bool _dead = false;
  bool? _cleared;
  int _stars = 0;
  Timer? _autosave;
  final Stopwatch _clock = Stopwatch()..start();
  double get _now => _clock.elapsedMilliseconds / 1000;

  // Joystick.
  int? _joyPointer;
  Offset? _joyBase;
  Offset _joyKnob = Offset.zero;
  static const _joyRadius = 56.0;

  /// 1.28.0: the stick redraws on its own. A setState per finger move used
  /// to rebuild the whole battle screen, painted buttons and all, 60 to 120
  /// times a second while walking.
  final ValueNotifier<int> _joyTick = ValueNotifier(0);
  void _joyRepaint() => _joyTick.value++;

  final Set<LogicalKeyboardKey> _keys = {};

  @override
  void initState() {
    super.initState();
    RunGate.opened();
    world = widget.dungeon != null
        ? World.dungeon(hero, widget.dungeon!)
        : World.field(hero, widget.map!);
    world.auto = SaveService.instance.autoFight;
    game = BattleGame(
        world: world, onEvent: _onEvent, onSound: SoundService.instance.cue, onSlow: _onSlow, onIntro: _onIntro);
    SoundService.instance.setBattle(true);
    ScreenAwake.hold();
    // Each map has its own tune; every dungeon shares the battle theme. A
    // bí cảnh plays its land's tune.
    final d = widget.dungeon;
    SoundService.instance.playMusic(d != null
        ? (d.isRealm ? _tune(d.map.theme) : 'battle')
        : _tune(widget.map!.theme));
    HardwareKeyboard.instance.addHandler(_onKey);
    _autosave = Timer.periodic(const Duration(seconds: 20), (_) => SaveService.instance.save());
    _stallTimer = Timer.periodic(const Duration(milliseconds: 200), (_) => _stallRun());
    game.hudTick.addListener(_pruneToasts);
    game.hudTick.addListener(_questTick);
    game.hudTick.addListener(_afkHintTick);
    FrameStats.instance.context = 'battle';
    _lastTouch = _now;
    // A bar left over from town must not sit on the fight's buttons.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
    });
    _questDungeon = d != null &&
        !hero.mainLocked &&
        hero.currentMain?.type == QuestType.dungeon &&
        hero.currentMain?.target == d.id;
    final name = widget.dungeon?.name ?? widget.map!.name;
    _splash = !PlayScreen.debugHideHud &&
        (d == null || !(d.isTower || d.isWorldBoss || d.isArena || d.isDummy || d.isFair));
    if (_splash) {
      game.halted = true;
    } else {
      _showBanner(name, goldLight);
    }
  }

  void _splashDone() {
    setState(() => _splash = false);
    game.halted = _paused || _fishing || _dead || _cleared != null;
    if (widget.callHelper) Future.microtask(_pickHelper);
  }

  // ------------------------------------------------------------ Trợ chiến

  bool _picking = false;

  bool get _helperHere => widget.dungeon != null && helperAllowed(widget.dungeon!);

  /// Shows who may be called in, the fight held meanwhile.
  Future<void> _pickHelper() async {
    if (_picking || !mounted || !world.canCallHelper) return;
    final day = vnDayKey();
    if (hero.helpsLeft(day) <= 0) {
      _toast(tr('Hết lượt mời trợ chiến hôm nay'), const Color(0xFFFF8A7A));
      return;
    }
    _picking = true;
    game.halted = true;
    _keys.clear();
    world.input
      ..attack = false
      ..moveX = 0
      ..moveY = 0;
    final p = await showHelperPicker(context, hero);
    _picking = false;
    if (!mounted) return;
    if (p != null && world.canCallHelper && hero.canCallHelper(p.entry.id, day)) {
      world.callHelper(p.entry.toRival(), hero.helperMulFor(p.entry.id, p.entry.power));
      hero.useHelper(p.entry.id, day);
      if (hero.bonded && p.entry.id == hero.kdPartner) {
        final love = hero.addLove(LoveWay.called, day);
        if (love.isNotEmpty) _toast(love.join(' · '), const Color(0xFFFFB0C8));
      }
      GuildService.instance.sendHelp(hero, p.entry.id, day);
      Analytics.instance.log('helper_call', {
        'src': p.source.name,
        'd': widget.dungeon!.id,
        'level': hero.level,
        'mul': (helperMul(p.entry.power, hero.power) * 10).round(),
      });
      SaveService.instance.save();
    }
    setState(() {});
    game.halted = _paused || _fishing || _dead || _cleared != null || _splash;
  }

  Widget _splashView() {
    final d = widget.dungeon;
    return Positioned.fill(
      child: LandSplash(
        map: world.map,
        title: tr(d?.name ?? widget.map!.name),
        subtitle: d == null
            ? tr(widget.map!.desc)
            : (d.name == d.map.name ? null : tr(d.map.name)),
        onDone: _splashDone,
      ),
    );
  }

  /// A land's tune: Cửu U Ma Vực borrows Ma Giáo's, Đông Hải Vân Vụ's.
  static String _tune(MapTheme t) => switch (t) {
        MapTheme.abyss => 'fortress',
        MapTheme.sea => 'cloud',
        MapTheme.bloodSea => 'fortress',
        MapTheme.canyon => 'desert',
        MapTheme.jungle => 'bamboo',
        MapTheme.kunlun => 'summit',
        _ => t.name,
      };

  // ------------------------------------------------------------ Treo máy

  /// Treo máy (1.32): for leaving the phone to farm on auto. Nothing is
  /// drawn (black page, dimmest screen, no sound) while the fight goes on
  /// at full pace from a timer; a double tap or Back brings it back.
  bool _afk = false;
  Timer? _afkTimer;
  final Stopwatch _afkStep = Stopwatch();
  final ValueNotifier<int> _afkTick = ValueNotifier(0);
  double _afkSecs = 0, _afkSinceTick = 0;
  int _afkKills0 = 0, _afkGold0 = 0, _afkLevel0 = 0;

  bool get _afkAllowed => !_fair && !_dead && _cleared == null && !_splash && !_paused && !_fishing;

  void _setAfk(bool v) {
    if (v == _afk || (v && !_afkAllowed) || !mounted) return;
    if (v) {
      if (!world.auto) _toggleAuto();
      _keys.clear();
      _joyPointer = null;
      _joyBase = null;
      _joyKnob = Offset.zero;
      _joyRepaint();
      world.input
        ..attack = false
        ..moveX = 0
        ..moveY = 0;
      _afkSecs = 0;
      _afkSinceTick = 0;
      _afkKills0 = hero.kills;
      _afkGold0 = hero.gold;
      _afkLevel0 = hero.level;
      game.afk = true;
      game.pauseEngine();
      _afkHint = false;
      FrameStats.instance.context = 'afk';
      _afkStep
        ..reset()
        ..start();
      _afkTimer = Timer.periodic(const Duration(milliseconds: 100), (_) => _afkRun());
      Analytics.instance.log('afk_on', {'level': hero.level, 'd': widget.dungeon == null ? 0 : 1});
    } else {
      _afkTimer?.cancel();
      _afkTimer = null;
      _afkStep.stop();
      game.afk = false;
      game.resumeEngine();
      FrameStats.instance.context = 'battle';
      _lastTouch = _now;
      Analytics.instance.log('afk_off', {'min': (_afkSecs / 60).round(), 'level': hero.level});
    }
    SoundService.instance.setQuiet(v);
    ScreenAwake.dim(v);
    setState(() {
      _afk = v;
      if (v) _chat = false;
    });
  }

  void _afkRun() {
    if (!mounted || !_afk) return;
    final dt = _afkStep.elapsedMicroseconds / 1e6;
    _afkStep.reset();
    // Nothing moves on the home screen or behind the lock screen; beside
    // another app (split screen, floating window) the farming goes on.
    if (!WindowMode.onScreen) return;
    if (_dead || _cleared != null || _paused) {
      _setAfk(false);
      return;
    }
    var left = math.min(dt, 0.5);
    while (left > 0) {
      final step = math.min(left, 0.1);
      game.update(step);
      left -= step;
      if (!_afk) return;
    }
    if (!game.halted) _afkSecs += math.min(dt, 0.5);
    _afkSinceTick += dt;
    if (_afkSinceTick >= 1) {
      _afkSinceTick = 0;
      _afkTick.value++;
    }
  }

  /// Beside another app, a phone on battery saver may stop drawing
  /// the game (no frames, or Android calls it stopped) and the auto-fight
  /// froze. While the window is still on screen and no frame has come for
  /// a while, this timer steps the world instead; the next drawn frame
  /// takes over again.
  Timer? _stallTimer;
  final Stopwatch _stallStep = Stopwatch()..start();

  void _stallRun() {
    final dt = _stallStep.elapsedMicroseconds / 1e6;
    _stallStep.reset();
    // A page over the fight (bag, shop) stops it on purpose: not a stall.
    if (!mounted || _afk || !game.framesStalled || ModalRoute.of(context)?.isCurrent == false) return;
    if (!WindowMode.onScreen) return;
    var left = math.min(dt, 0.5);
    while (left > 0) {
      final step = math.min(left, 0.1);
      game.update(step);
      left -= step;
      if (!mounted || _afk) return;
    }
  }

  /// Gợi ý Treo máy (1.31.1): the last touch or key, in [_now] seconds.
  double _lastTouch = 0;
  bool _afkHint = false;
  static const double _afkHintAfter = 300;

  void _touched() {
    _lastTouch = _now;
    if (_afkHint) setState(() => _afkHint = false);
  }

  void _afkHintTick() {
    if (_afkHint || _afk || !mounted || _fair || !world.auto || !AfkHint.instance.canShow) return;
    if (_paused || _bagOpen || _fishing || _dead || _chat || _splash || _cleared != null || game.halted) {
      _lastTouch = _now;
      return;
    }
    if (_now - _lastTouch < _afkHintAfter) return;
    AfkHint.instance.mark();
    Analytics.instance.log('afk_hint', {'n': AfkHint.instance.shown, 'level': hero.level});
    setState(() => _afkHint = true);
  }

  Widget _afkOverlay() {
    const dim = Color(0xFF6E665C);
    const lit = Color(0xFF9A8E7E);
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTap: () => _setAfk(false),
        child: ColoredBox(
          color: Colors.black,
          child: ValueListenableBuilder<int>(
            valueListenable: _afkTick,
            builder: (_, _, _) {
              // The text wanders a little each minute so no pixel stays lit
              // for hours on an OLED screen.
              final m = (_afkSecs / 60).floor();
              final align = Alignment(math.sin(m * 1.7) * 0.5, math.cos(m * 1.3) * 0.4);
              final s = _afkSecs.round();
              final time = s >= 3600
                  ? '${s ~/ 3600}:${(s % 3600 ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}'
                  : '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
              final p = world.player;
              final hp = (p.hp / math.max(1, p.maxHp) * 100).round();
              final exp = (hero.exp / math.max(1, hero.expNeeded) * 100).clamp(0, 100).toStringAsFixed(1);
              final ups = hero.level - _afkLevel0;
              final st = small.copyWith(fontSize: 13, color: dim);
              return Align(
                alignment: align,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.battery_saver, color: dim, size: 26),
                    const SizedBox(height: 6),
                    Text(tr('Đang treo máy · tiết kiệm pin'), style: bold.copyWith(fontSize: 15, color: lit)),
                    const SizedBox(height: 4),
                    Text(tr(widget.dungeon?.name ?? widget.map!.name), style: st),
                    const SizedBox(height: 8),
                    Text(tr('Cấp {level} · {p0}% · Sinh lực {p1}%', {'level': hero.level, 'p0': exp, 'p1': hp}),
                        style: st.copyWith(color: hp < 30 ? const Color(0xFFA05A50) : dim)),
                    Text(tr('Đã treo {p0} · Hạ {p1} quái · +{p2} vàng', {
                      'p0': time,
                      'p1': fmt(hero.kills - _afkKills0),
                      'p2': fmt(math.max(0, hero.gold - _afkGold0)),
                    }), style: st),
                    if (ups > 0) Text(tr('Lên {p0} cấp', {'p0': ups}), style: st.copyWith(color: lit)),
                    if (!world.auto) Text(tr('Tự đánh đang tắt'), style: st.copyWith(color: const Color(0xFFA05A50))),
                    const SizedBox(height: 14),
                    Text(tr('Chạm 2 lần để thoát'), style: st.copyWith(fontSize: 12)),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    if (_afk) {
      _afkTimer?.cancel();
      SoundService.instance.setQuiet(false);
      ScreenAwake.dim(false);
    }
    _afkTick.dispose();
    ScreenAwake.release();
    HardwareKeyboard.instance.removeHandler(_onKey);
    _autosave?.cancel();
    _stallTimer?.cancel();
    _bannerTimer?.cancel();
    _introTimer?.cancel();
    game.hudTick.removeListener(_pruneToasts);
    game.hudTick.removeListener(_questTick);
    game.hudTick.removeListener(_afkHintTick);
    FrameStats.instance.context = 'menu';
    _joyTick.dispose();
    // Walking out of a duel concedes it (a khảo hạch or Độ kiếp can just be
    // retried; a Tỉ thí just ends, its turn spent).
    final d = widget.dungeon;
    if (d != null && d.isArena && !d.trial && !d.isKiep && !d.spar && !d.war && !world.finished) {
      if (d.isTamMa) {
        hero.tamMaResult(false, d.tamMa, math.Random());
      } else {
        d.daiHoi ? hero.daiHoiResult(false) : hero.arenaResult(false, d.rival!);
      }
    }
    world.payBossOnLeave();
    if (!_logged && !_fair) _logRun(RunResult.left);
    SaveService.instance.save();
    super.dispose();
  }

  /// The boss being shown off on arrival.
  Mob? _intro;
  Timer? _introTimer;

  void _onIntro(Mob m) {
    SoundService.instance.cue('gong');
    setState(() => _intro = m);
    _introTimer?.cancel();
    _introTimer = Timer(const Duration(milliseconds: 1700), () {
      if (mounted) setState(() => _intro = null);
    });
  }

  /// A dark band across the lower screen: the boss's likeness, their name
  /// in large letters and where they hold court, sliding in.
  Widget _introView(Mob m) {
    final r = m.rival;
    final portrait = r != null
        ? FigurePreview(hanh: r.hanh, female: r.female, scale: 0.9, gear: rivalGear(r), rebirths: r.rebirths, mount: r.mountDef)
        : BossPreview(def: m.def, size: 92);
    final sub = r != null
        ? tr('{p0} · Cấp {level}{p1}', {'p0': tr(sectOf(r.hanh).name), 'level': r.level, 'p1': r.rebirths > 0 ? tr(' · Chuyển sinh {rebirths}', {'rebirths': r.rebirths}) : ''})
        : (m.def.boss ? tr('Đầu lĩnh · {p0}', {'p0': tr(widget.dungeon?.name ?? world.map.name)}) : tr(widget.dungeon?.name ?? world.map.name));
    return Positioned(
      left: 0,
      right: 0,
      bottom: 64,
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
          builder: (_, v, child) => Opacity(
            opacity: v,
            child: Transform.translate(offset: Offset((1 - v) * 120, 0), child: child),
          ),
          child: Container(
            height: 104,
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Color(0x00120A0A), Color(0xE6120A0A), Color(0xE6120A0A), Color(0x00120A0A)],
                  stops: [0, 0.2, 0.8, 1]),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // A painted boss stands taller than the band, out over its top.
                r == null && bossArtIds.contains(m.def.id)
                    ? SizedBox(
                        width: 150,
                        height: 104,
                        child: OverflowBox(
                          maxHeight: 156,
                          alignment: Alignment.bottomCenter,
                          child: SizedBox(width: 150, height: 156, child: FittedBox(child: portrait)),
                        ),
                      )
                    : SizedBox(width: 110, height: 104, child: FittedBox(child: portrait)),
                const SizedBox(width: 10),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r != null ? (r.bot ? tr(m.def.name) : m.def.name) : tr(m.def.name).toUpperCase(),
                        style: titleStyle(32, color: const Color(0xFFFF8A6A)).copyWith(letterSpacing: 2)),
                    Container(width: 220, height: 2, color: const Color(0xFFFFD34A)),
                    const SizedBox(height: 4),
                    Text(sub, style: bold.copyWith(color: cream, fontSize: 13)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool _logged = false;

  /// Records this battle was the best yet at, shown on the result panel.
  List<String> _records = const [];

  void _logRun(RunResult r) {
    _logged = true;
    _records = hero.logRun(world.runSummary(r), world.combatTime);
  }

  // ------------------------------------------------------------ quest go

  /// Seconds the autopilot waits before heading off for the story quest.
  static const _goDelay = 6.0;

  /// This run is the story quest's ải: after a clear, the next stop.
  bool _questDungeon = false;

  /// The stop the countdown runs for, when it fires (on [_now]), and the
  /// stop the player chose to stay away from for this visit.
  String? _goId;
  double? _goAt;
  String? _goStay;

  /// The story quest's next stop seen from here: on a plain field (not in a
  /// bí cảnh), or after a quest ải was cleared.
  QuestGo? get _questGo {
    final d = widget.dungeon;
    if (d == null) return world.realm == null ? questGo(hero, hereMap: world.map.id) : null;
    if (_questDungeon && _cleared == true) return questGo(hero);
    return null;
  }

  bool get _autoGo => world.auto && hero.autoCfg.questGo;

  /// Runs the countdown on every HUD tick: held while anything is open,
  /// restarted when the stop changes, off when the player said stay.
  void _questTick() {
    if (_going || !mounted) return;
    final g = _questGo;
    final blocked =
        _paused || _bagOpen || _fishing || _dead || _chat || _splash || _adBusy || _picking || (_cleared == null && game.halted);
    if (g == null || !_autoGo || g.id == _goStay || blocked) {
      if (_goAt != null || (g == null && _goId != null)) {
        setState(() {
          _goAt = null;
          if (g == null) _goId = null;
        });
      }
      return;
    }
    if (g.id != _goId || _goAt == null) {
      setState(() {
        _goId = g.id;
        _goAt = _now + (_cleared == true ? _goDelay + 2 : _goDelay);
      });
      return;
    }
    if (_now >= _goAt!) {
      _goTo(g, auto: true);
    } else if (_cleared != null) {
      // The result panel is not rebuilt by the HUD tick.
      final left = (_goAt! - _now).ceil();
      if (left != _goLeft) setState(() => _goLeft = left);
    }
  }

  int _goLeft = 0;

  bool _going = false;

  void _goTo(QuestGo g, {bool auto = false}) {
    if (_going) return;
    _going = true;
    _goAt = null;
    _goId = null;
    Analytics.instance.log('quest_go',
        {'to': g.id, 'auto': auto ? 1 : 0, 'q': hero.mainQuest, 'level': hero.level});
    SaveService.instance.save();
    Navigator.of(context).pushReplacement(fadeRoute(
        g.dungeon != null ? PlayScreen.dungeon(g.dungeon!) : PlayScreen.field(g.map!)));
  }

  /// Under the quest tracker: the way to the next stop, with the countdown
  /// and a "stay" while the autopilot is about to leave.
  Widget _questGoView(QuestGo g) {
    final left = _goAt == null ? null : math.max(0, (_goAt! - _now).ceil());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            LButton(
              label: left == null ? tr(g.label) : '${tr(g.label)} ($left)',
              icon: g.dungeon != null ? Icons.fort : Icons.directions_walk,
              small: true,
              color: const Color(0xFF8A5A10),
              onTap: () => _goTo(g),
            ),
            if (left != null) ...[
              const SizedBox(width: 6),
              LButton(label: tr('Ở lại'), small: true, onTap: () => setState(() {
                    _goStay = g.id;
                    _goAt = null;
                  })),
            ],
          ],
        ),
        if (left != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(tr('Tự đánh sẽ đi làm nhiệm vụ'), style: small.copyWith(fontSize: 10.5, color: creamDim)),
          ),
      ],
    );
  }

  void _pruneToasts() {
    final before = _toasts.length;
    _toasts.removeWhere((t) => _now - t.at > 3.2);
    if (before != _toasts.length) setState(() {});
  }

  void _showBanner(String text, Color c) {
    setState(() {
      _banner = text;
      _bannerColor = c;
      _bannerAt = _now;
    });
    // The HUD tick does not rebuild the banner, so clear it on time.
    _bannerTimer?.cancel();
    _bannerTimer = Timer(const Duration(milliseconds: 2700), () {
      if (mounted) setState(() => _banner = null);
    });
  }

  Timer? _bannerTimer;

  void _toast(String text, Color c) {
    setState(() {
      _toasts.add(_Toast(text, c, _now));
      if (_toasts.length > 4) _toasts.removeAt(0);
    });
  }

  void _onEvent(GameEvent e) {
    switch (e.kind) {
      case EvKind.notice:
        if (e.cue != null) SoundService.instance.cue(e.cue!);
        if (e.big) {
          _showBanner(e.text, Color(e.color));
        } else {
          _toast(e.text, Color(e.color));
        }
        SaveService.instance.save();
      case EvKind.loot:
        _toast(e.text, Color(e.color));
      case EvKind.bagFull:
        _showBanner(e.text, Color(e.color));
      case EvKind.wave || EvKind.boss:
        SoundService.instance.cue('gong');
        _showBanner(e.text, Color(e.color));
      case EvKind.heroDied when _fair:
        // No second wind here: a fall ends the run.
        world.giveUp();
      case EvKind.heroDied:
        _resultAt = _now;
        setState(() => _dead = true);
      case EvKind.cleared when widget.dungeon?.isDummy ?? false:
        // Mộc nhân: no run log, no reward; the record and the report.
        final dps = world.dummyReport.dps(dummyTime).round();
        hero.dummyBest = math.max(hero.dummyBest, dps);
        SaveService.instance.save();
        Analytics.instance.log('dummy_run', {'dps': dps, 'level': hero.level});
        _resultAt = _now;
        setState(() => _cleared = true);
      case EvKind.cleared when _fair:
        // Luận Kiếm: the model hero fought, the real one is paid.
        final real = SaveService.instance.hero;
        world.rewardLines = real.lkResult(world.finishTime, widget.dungeon!.fair, math.Random());
        _logged = true;
        SaveService.instance.save();
        Leaderboard.instance.submitLk(SaveService.instance.active, real);
        Analytics.instance.log('luan_kiem_clear', {'sec': world.finishTime.round(), 'level': real.level, 'hanh': real.hanh.index});
        _resultAt = _now;
        setState(() => _cleared = true);
      case EvKind.cleared:
        _logRun(RunResult.won);
        SaveService.instance.save();
        final d = widget.dungeon;
        if (d != null && d.isWorldBoss) {
          if (!d.guild) Leaderboard.instance.submitBoss(SaveService.instance.active, hero, golden: d.golden);
          Analytics.instance.log(d.guild ? 'guild_boss_run' : d.golden ? 'gold_boss_run' : 'world_boss_run',
              {'damage': world.bossDamage.round(), 'level': hero.level});
        } else if (d != null && d.isArena) {
          Analytics.instance.log(d.trial ? 'sect_trial' : d.isKiep ? 'do_kiep' : d.war ? 'guild_war' : d.spar ? 'spar' : 'arena_fight', {'won': 1, 'level': hero.level, if (d.isKiep) 'stage': d.kiep});
        } else if (d != null && d.isRealm) {
          Analytics.instance.log('realm_clear',
              {'id': d.id, 'stars': e.value.round(), 'explored': (world.explored * 100).round(), 'level': hero.level});
          _reviewMoment = e.value.round() >= 3;
        } else if (d != null && !d.isTower) {
          Analytics.instance.log('dungeon_clear', {'id': d.id, 'stars': e.value.round()});
          _reviewMoment = e.value.round() >= 3 && !d.isDummy && !d.isTamMa && !d.isMaVuc && !d.isBeast && !d.isFair;
        }
        _resultAt = _now;
        setState(() {
          _cleared = true;
          _stars = e.value.round();
        });
      case EvKind.failed when _fair:
        _logged = true;
        Analytics.instance.log('luan_kiem_fail', {'boss': world.wave + 1, 'hanh': hero.hanh.index});
        _resultAt = _now;
        setState(() => _cleared = false);
      case EvKind.failed:
        _logRun(RunResult.lost);
        SaveService.instance.save();
        if (widget.dungeon?.isArena ?? false) {
          Analytics.instance.log(widget.dungeon!.trial ? 'sect_trial' : widget.dungeon!.isKiep ? 'do_kiep' : widget.dungeon!.war ? 'guild_war' : widget.dungeon!.spar ? 'spar' : 'arena_fight',
              {'won': 0, 'level': hero.level, if (widget.dungeon!.isKiep) 'stage': widget.dungeon!.kiep});
        }
        if (widget.dungeon?.isRealm ?? false) {
          Analytics.instance.log('realm_fail', {'id': widget.dungeon!.id, 'pillars': world.pillarsLit, 'level': hero.level});
        }
        _resultAt = _now;
        setState(() => _cleared = false);
      case EvKind.shake:
        break;
      case EvKind.merchant:
        Future.microtask(_merchant);
      case EvKind.ticketOut:
        // Huyết Hải Cấm Địa: the ticket ran out; home after the banner.
        _showBanner(e.text, Color(e.color));
        SaveService.instance.save();
        Future.delayed(const Duration(milliseconds: 2500), _leaveWhenFree);
    }
  }

  /// Leaves once nothing (a dialog, the bag) is open over the field.
  void _leaveWhenFree() {
    if (!mounted) return;
    if (ModalRoute.of(context)?.isCurrent == true) {
      _leave();
    } else {
      Future.delayed(const Duration(seconds: 1), _leaveWhenFree);
    }
  }

  /// Thương nhân bí ẩn: three wares, each bought once, the battle paused.
  Future<void> _merchant() async {
    if (!mounted) return;
    game.halted = true;
    world.input
      ..attack = false
      ..moveX = 0
      ..moveY = 0;
    final level = widget.dungeon!.level;
    final wares = hero.merchantWares(level);
    final bought = <int>{};
    final rng = math.Random();
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          scrollable: true,
          backgroundColor: lacquer,
          title: Text(tr('Thương nhân bí ẩn'), style: titleStyle(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr('"Hàng hiếm khó tìm, đại hiệp xem qua. Ta chỉ dừng chân một lát thôi."'),
                  style: small.copyWith(fontStyle: FontStyle.italic, color: cream)),
              const SizedBox(height: 4),
              Text(tr('Lượng: {p0}', {'p0': fmt(hero.gold)}), style: bold.copyWith(color: goldLight, fontSize: 13)),
              for (var i = 0; i < wares.length; i++)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    children: [
                      Expanded(child: Text(tr(wares[i].label), style: body.copyWith(fontSize: 13))),
                      LButton(
                        label: bought.contains(i) ? tr('Đã mua') : fmt(wares[i].price),
                        icon: bought.contains(i) ? null : Icons.monetization_on,
                        small: true,
                        color: jade,
                        enabled: !bought.contains(i) && hero.gold >= wares[i].price,
                        onTap: () {
                          final got = hero.buyMerchant(wares[i], level, rng);
                          if (got == null) return;
                          setD(() => bought.add(i));
                          _toast(tr('Mua được {got}', {'got': got}), goldLight);
                        },
                      ),
                    ],
                  ),
                ),
            ],
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Đi tiếp')))],
        ),
      ),
    );
    await SaveService.instance.save();
    if (mounted) game.halted = _paused || _fishing || _dead || _cleared != null || _splash;
  }

  /// The battle ran slowly on this phone: Chế độ máy yếu goes on by itself,
  /// once per install (one in seven players stuttered and few took the old
  /// offer), with a note on how to turn it off.
  void _onSlow(double fps) {
    if (!LiteMode.instance.shouldOffer) return;
    LiteMode.instance.markOffered();
    Analytics.instance.log('slow_fps', {'fps': fps.round(), 'auto': 1});
    LiteMode.instance.toggle();
    if (mounted) {
      _toast(tr('Máy hơi giật ({p0} khung hình/giây): đã bật Chế độ máy yếu. '
          'Tắt trong Cài đặt hoặc menu Tạm dừng.', {'p0': fps.round()}), goldLight);
    }
  }

  void _setPaused(bool v) {
    setState(() => _paused = v);
    game.halted = v || _fishing || _dead || _cleared != null || _splash;
    if (v) SaveService.instance.save();
  }

  /// Túi đồ over the battle: the fight waits, held keys and the stick are
  /// let go, and gear put on there counts as soon as it closes.
  Future<void> _openBag() async {
    if (_fair || _bagOpen || _dead || _cleared != null || _paused || _fishing || _splash) return;
    setState(() => _bagOpen = true);
    game.halted = true;
    _keys.clear();
    _joyBase = null;
    _joyRepaint();
    world.input
      ..attack = false
      ..moveX = 0
      ..moveY = 0;
    await Navigator.of(context).push(fadeRoute(const BagScreen(inBattle: true)));
    hero.recompute();
    await SaveService.instance.save();
    if (!mounted) return;
    setState(() => _bagOpen = false);
    game.halted = _paused || _fishing || _dead || _cleared != null || _splash;
  }

  /// The pond's mini-game pauses the field around it.
  void _setFishing(bool v) {
    setState(() => _fishing = v);
    game.halted = v || _paused || _dead || _cleared != null || _splash;
    if (v) {
      world.input.attack = false;
      world.input.moveX = 0;
      world.input.moveY = 0;
      _joyPointer = null;
      _joyBase = null;
      _joyKnob = Offset.zero;
      _joyRepaint();
    }
  }

  void _leave() {
    SaveService.instance.save();
    // Not in dispose: "Đánh lại" builds the next play screen before this
    // one is disposed, and must keep its own music.
    SoundService.instance.setBattle(false);
    SoundService.instance.playMusic('menu');
    // 1.18.1: what the full bag / Tự bán / Tự phân giải did meanwhile.
    // At the top and out of the way of every button (1.32.2 review: the
    // bar at the bottom covered the town's and the next fight's buttons);
    // Cài đặt → Báo đồ tự bán turns it off.
    final tally = SaveService.instance.hero.takeGoneTally();
    if (tally != null && LootNoteSetting.instance.on.value) showTopNote(context, tally);
    Navigator.of(context).pop();
    final h = SaveService.instance.hero;
    unawaited(_afterLeave(h.level, h.rebirths, _reviewMoment));
  }

  /// Back in town: after a 3-star clear the store's rating card, rarely
  /// (ReviewService), and then no full-screen ad on the same walk.
  static Future<void> _afterLeave(int level, int rebirths, bool happy) async {
    if (happy && await ReviewService.instance.maybeAsk(level, rebirths)) return;
    // A full-screen ad only ever on the walk back to town, and rarely.
    if (!newbieAdFree(level, rebirths)) AdsService.instance.maybeShowInterstitial();
  }

  /// This run was a 3-star ải or realm: a good moment to ask for a rating.
  bool _reviewMoment = false;

  bool _doubled = false;
  bool _adBusy = false;

  /// When the death, victory or defeat panel came up.
  double _resultAt = -10;

  /// Plays a rewarded ad and runs [reward] if it was watched through.
  Future<void> _watchAd(VoidCallback reward) async {
    if (_adBusy) return;
    setState(() => _adBusy = true);
    final earned = await AdsService.instance.showRewarded();
    if (!mounted) return;
    setState(() => _adBusy = false);
    if (earned) {
      reward();
    } else {
      _toast(tr('Chưa xem hết quảng cáo, chưa nhận thưởng'), const Color(0xFFFF8A7A));
    }
  }

  Widget _adButton(String label, VoidCallback reward) {
    return ValueListenableBuilder<bool>(
      valueListenable: AdsService.instance.rewardedReady,
      builder: (_, ready, _) => LButton(
        label: ready ? label : tr('Quảng cáo đang tải…'),
        icon: Icons.ondemand_video,
        width: 320,
        fit: true,
        color: const Color(0xFF8A5A10),
        enabled: ready && !_adBusy,
        onTap: () {
          // The result panel pops up mid-fight: a tap still meant for the
          // attack button must not start an ad.
          if (_now - _resultAt < 1) return;
          _watchAd(reward);
        },
      ),
    );
  }

  // ------------------------------------------------------------ input

  bool _onKey(KeyEvent e) {
    if (!mounted || _bagOpen) return false;
    _touched();
    if (_chat) {
      if (e is KeyDownEvent && e.logicalKey == LogicalKeyboardKey.escape) _setChat(false);
      return false;
    }
    final k = e.logicalKey;
    final down = e is KeyDownEvent || e is KeyRepeatEvent;
    if (e is KeyDownEvent) {
      _keys.add(k);
      if (k == LogicalKeyboardKey.escape || k == LogicalKeyboardKey.keyP) {
        if (!_dead && _cleared == null) _setPaused(!_paused);
      }
      if (k == LogicalKeyboardKey.keyB) _openBag();
      const skillKeys = [
        [LogicalKeyboardKey.digit1, LogicalKeyboardKey.keyU],
        [LogicalKeyboardKey.digit2, LogicalKeyboardKey.keyI],
        [LogicalKeyboardKey.digit3, LogicalKeyboardKey.keyO],
        [LogicalKeyboardKey.digit4, LogicalKeyboardKey.keyK],
        [LogicalKeyboardKey.digit5, LogicalKeyboardKey.keyL],
      ];
      for (var i = 0; i < skillKeys.length; i++) {
        if (skillKeys[i].contains(k)) _useSkill(i);
      }
      if (k == LogicalKeyboardKey.keyQ) world.input.hpPot = true;
      if (k == LogicalKeyboardKey.keyE) world.input.mpPot = true;
      if (k == LogicalKeyboardKey.keyT) _toggleAuto();
    } else if (e is KeyUpEvent) {
      _keys.remove(k);
    }
    if (!down && e is! KeyUpEvent) return false;
    bool any(List<LogicalKeyboardKey> ks) => ks.any(_keys.contains);
    if (_joyPointer == null) {
      var x = 0.0, y = 0.0;
      if (any([LogicalKeyboardKey.keyA, LogicalKeyboardKey.arrowLeft])) x -= 1;
      if (any([LogicalKeyboardKey.keyD, LogicalKeyboardKey.arrowRight])) x += 1;
      if (any([LogicalKeyboardKey.keyW, LogicalKeyboardKey.arrowUp])) y -= 1;
      if (any([LogicalKeyboardKey.keyS, LogicalKeyboardKey.arrowDown])) y += 1;
      world.input.moveX = x;
      world.input.moveY = y;
    }
    world.input.attack = any([LogicalKeyboardKey.keyJ, LogicalKeyboardKey.space]);
    return false;
  }

  /// Skill buttons map to the active skills in sect order: four on the arc,
  /// then the tuyệt kỹ.
  List<int> get _activeIdx => [
        for (var i = 0; i < hero.sect.skills.length; i++)
          if (!hero.sect.skills[i].isPassive) i,
      ];

  void _useSkill(int slot) {
    final idx = _activeIdx;
    if (slot < idx.length) world.input.skills.add(idx[slot]);
  }

  void _toggleAuto() {
    world.auto = !world.auto;
    SaveService.instance.setAuto(world.auto);
    _toast(world.auto ? tr('Bật tự động đánh') : tr('Tắt tự động đánh'), goldLight);
  }

  void _joyDown(PointerDownEvent e) {
    if (_joyPointer != null) return;
    _joyPointer = e.pointer;
    _joyBase = e.localPosition;
    _joyKnob = Offset.zero;
    _joyRepaint();
  }

  void _joyMove(PointerMoveEvent e) {
    if (e.pointer != _joyPointer || _joyBase == null) return;
    var d = e.localPosition - _joyBase!;
    if (d.distance > _joyRadius * 1.3) {
      // Drag the base along so the stick never "runs out".
      _joyBase = e.localPosition - d / d.distance * _joyRadius * 1.3;
      d = e.localPosition - _joyBase!;
    }
    final len = math.min(d.distance, _joyRadius);
    final dir = d.distance > 0 ? d / d.distance : Offset.zero;
    _joyKnob = dir * len;
    _joyRepaint();
    final mag = len / _joyRadius;
    world.input.moveX = mag < 0.15 ? 0 : dir.dx * mag;
    world.input.moveY = mag < 0.15 ? 0 : dir.dy * mag;
  }

  void _joyUp(PointerEvent e) {
    if (e.pointer != _joyPointer) return;
    _joyPointer = null;
    _joyBase = null;
    _joyKnob = Offset.zero;
    _joyRepaint();
    world.input.moveX = 0;
    world.input.moveY = 0;
  }

  // ------------------------------------------------------------ build

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_afk) {
          _setAfk(false);
          return;
        }
        if (_chat) {
          _setChat(false);
          return;
        }
        if (_dead || _cleared != null) return;
        if (_fishing) {
          _setFishing(false);
          return;
        }
        _setPaused(!_paused);
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        // The chat's keyboard must not shrink the battlefield.
        resizeToAvoidBottomInset: false,
        body: LayoutBuilder(
          builder: (context, box) {
            final size = box.biggest;
            return Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (_) => _touched(),
              child: Stack(
              children: [
                Positioned.fill(child: GameWidget(game: game)),
                // Joystick zone: the left half under the HUD.
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: size.width * 0.48,
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: _joyDown,
                    onPointerMove: _joyMove,
                    onPointerUp: _joyUp,
                    onPointerCancel: _joyUp,
                  ),
                ),
                if (!PlayScreen.debugHideHud)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: RepaintBoundary(
                        child: ValueListenableBuilder<int>(
                          valueListenable: _joyTick,
                          builder: (_, _, _) => _joystick(),
                        ),
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: Offstage(
                    offstage: _afk,
                    child: TickerMode(
                      enabled: !_afk,
                      child: SafeArea(
                        child: RepaintBoundary(
                          child: ValueListenableBuilder<int>(
                            valueListenable: game.hudTick,
                            builder: (_, _, _) => PlayScreen.debugHideHud ? const SizedBox.shrink() : _hud(size),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_banner != null && _now - _bannerAt < 2.6) _bannerView(),
                if (_intro != null) _introView(_intro!),
                if (_fishing && !_paused)
                  _dim(FishingPanel(mapId: world.map.id, onClose: () => _setFishing(false))),
                if (_chat && !_paused && !_dead && _cleared == null)
                  Positioned(
                    right: 8,
                    top: 8,
                    bottom: 8 + MediaQuery.viewInsetsOf(context).bottom,
                    width: math.min(440, size.width * 0.52),
                    child: SafeArea(left: false, child: ChatScreen(embedded: true, onClose: () => _setChat(false))),
                  ),
                if (_afk) _afkOverlay(),
                if (_paused) _pauseOverlay(),
                if (_dead) _deadOverlay(),
                if (_cleared != null) _resultOverlay(),
                if (_splash) _splashView(),
              ],
            ),
            );
          },
        ),
      ),
    );
  }

  /// The stick, over the battle and under the HUD: where the thumb is, or
  /// a faint one at rest. The finger's position is in the screen's
  /// coordinates (the touch zone is not inside the safe area).
  Widget _joystick() {
    final base = _joyBase;
    if (base != null) {
      return Stack(children: [
        Positioned(
          left: base.dx - _joyRadius,
          top: base.dy - _joyRadius,
          child: JoystickView(knob: _joyKnob, radius: _joyRadius),
        ),
      ]);
    }
    return SafeArea(
      child: Stack(children: [
        Positioned(
          left: 70,
          bottom: 40,
          child: Opacity(opacity: 0.45, child: JoystickView(knob: Offset.zero, radius: _joyRadius)),
        ),
      ]),
    );
  }

  Widget _hud(Size size) {
    final ids = _activeIdx;
    return Stack(
      children: [
        Positioned(left: 8, top: 6, child: HeroFrame(world: world)),
        Positioned(
            left: 8,
            top: 80,
            // 1.28.0: the HUD rebuilds 15 times a second for the bars; the
            // painted buttons around them sit in their own layers so they
            // are not drawn again with every tick.
            child: RepaintBoundary(
              child: world.realm != null
                ? RealmTracker(world: world)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!_fair) QuestTracker(hero: hero),
                      if (_questGo case final g? when widget.dungeon == null) ...[
                        const SizedBox(height: 4),
                        _questGoView(g),
                      ],
                      if (_helperHere && world.canCallHelper && !_dead && _cleared == null) ...[
                        const SizedBox(height: 4),
                        LButton(
                          label: tr('Trợ chiến ({p0})', {'p0': hero.helpsLeft(vnDayKey())}),
                          icon: Icons.group_add,
                          small: true,
                          color: const Color(0xFF2E6A8A),
                          enabled: hero.helpsLeft(vnDayKey()) > 0,
                          onTap: _pickHelper,
                        ),
                      ],
                    ],
                  ))),
        Positioned(
          left: 0,
          right: 0,
          top: 4,
          child: Center(child: TopInfo(world: world)),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 64,
          child: IgnorePointer(
            child: Column(
              children: [
                for (final t in _toasts)
                  Opacity(
                    opacity: (1 - math.max(0, _now - t.at - 2.4) / 0.8).clamp(0, 1),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 3),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xAA120A08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(tr(t.text), style: bold.copyWith(fontSize: 13, color: t.color)),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Positioned(
          right: 8,
          top: 6,
          child: RepaintBoundary(
            child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_chatAllowed) ...[
                RoundIcon(icon: Icons.forum_outlined, onTap: () => _setChat(!_chat)),
                const SizedBox(width: 6),
              ],
              if (!_fair) Badge(
                // Full: pickups are being sold, worth a look.
                isLabelVisible: hero.bag.length >= bagSize,
                label: Text(tr('Đầy')),
                backgroundColor: seal,
                child: RoundIcon(icon: Icons.backpack_outlined, onTap: _openBag),
              ),
              const SizedBox(width: 6),
              Column(
                children: [
                  RoundIcon(icon: Icons.pause, onTap: () => _setPaused(true)),
                  const SizedBox(height: 6),
                  AutoToggle(on: world.auto, onTap: _toggleAuto),
                  if (!_fair) ...[
                    const SizedBox(height: 6),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        RoundIcon(icon: Icons.battery_saver, onTap: () => _setAfk(true)),
                        if (_afkHint)
                          Positioned(
                            right: 46,
                            top: 2,
                            child: IgnorePointer(
                              child: Container(
                                width: 190,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: const Color(0xEE1E140E),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: goldLight, width: 1.2),
                                ),
                                child: Text(tr('Treo máy lâu? Bấm nút pin để tắt hình, tiết kiệm pin →'),
                                    style: small.copyWith(fontSize: 11.5, color: goldLight)),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
              const SizedBox(width: 6),
              if (world.mode == WorldMode.field || world.realm != null) MiniMap(world: world),
            ],
          )),
        ),
        if (!_fair) Positioned(left: 60, right: 60, bottom: 2, child: ExpStrip(hero: hero)),
        // Tàng Bảo Đồ: read one here, or a reminder of where the spot is.
        if (world.canReadMap)
          Positioned(
            right: 8,
            // Under the Treo máy button (1.32).
            top: 140,
            child: RepaintBoundary(
              child: LButton(
              label: tr('Tàng Bảo Đồ ({tbdMaps})', {'tbdMaps': hero.tbdMaps}),
              leading: const MatIcon(Mat.map, size: 26),
              small: true,
              color: const Color(0xFF8A5A10),
              onTap: () {
                world.readTreasureMap();
                SaveService.instance.save();
              },
            )),
          )
        else if (world.mode == WorldMode.field && hero.tbdSpot != null && world.digSpot == null)
          Positioned(
            right: 8,
            // Under the Treo máy button (1.32).
            top: 140,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: const Color(0x99120A08), borderRadius: BorderRadius.circular(6)),
                child: Text(tr('Điểm đào ở {p0}', {'p0': tr(mapById[hero.tbdSpot!.mapId]!.name)}),
                    style: small.copyWith(fontSize: 11, color: goldLight)),
              ),
            ),
          ),
        if (world.nearPond && hero.fishOpen && !_fishing)
          Positioned(
            right: 330,
            bottom: 30,
            child: RepaintBoundary(
              child: LButton(
              label: tr('Câu cá'),
              icon: Icons.phishing,
              small: true,
              color: const Color(0xFF2E6A8A),
              onTap: () => _setFishing(true),
            )),
          ),
        // Combat buttons.
        Positioned(
          right: 18,
          bottom: 22,
          child: SizedBox(
            width: 290,
            height: 225,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: AttackButton(
                    hanh: hero.hanh,
                    onDown: () => world.input.attack = true,
                    onUp: () => world.input.attack = false,
                    engaged: world.engaged,
                    onEngage: (v) => world.engaged = v,
                  ),
                ),
                for (var k = 0; k < ids.length && k < 4; k++)
                  _skillAt(k, ids[k]),
                if (ids.length > 4 && hero.skillOpen(ids[4])) _ultimateAt(ids[4]),
                Positioned(
                  left: 0,
                  bottom: 0,
                  child: PotionButton(
                    count: hero.hpPots,
                    color: const Color(0xFFE84B4A),
                    mat: Mat.hp,
                    ready: world.player.potCd <= 0,
                    onTap: () => world.input.hpPot = true,
                  ),
                ),
                Positioned(
                  left: 0,
                  bottom: 58,
                  child: PotionButton(
                    count: hero.mpPots,
                    color: const Color(0xFF4A7AE8),
                    mat: Mat.mp,
                    ready: world.player.potCd <= 0,
                    onTap: () => world.input.mpPot = true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _skillAt(int k, int idx) {
    // An arc from left of the attack button up to above it.
    const r = 120.0;
    final a = math.pi + k * (math.pi / 2) / 3;
    final cx = 290 - 42 + math.cos(a) * r;
    final cy = 225 - 42 + math.sin(a) * r;
    const s = 56.0;
    final sk = hero.sect.skills[idx];
    final lv = hero.skillLv[idx];
    final cd = world.player.cd[idx];
    return Positioned(
      left: cx - s / 2,
      top: cy - s / 2,
      child: SkillButton(
        skill: sk,
        hanh: hero.hanh,
        size: s,
        learned: lv > 0,
        unlockLevel: sk.unlock,
        cooldown: lv > 0 && cd > 0 ? (cd / (world.skills[idx].cooldown * (1 - hero.stats.cdr))).clamp(0, 1) : 0,
        cdText: cd >= 0.1 ? cd.toStringAsFixed(cd < 1 ? 1 : 0) : null,
        noMp: lv > 0 && world.player.mp < hero.skillMp(world.skills[idx], lv),
        onTap: () => world.input.skills.add(idx),
      ),
    );
  }

  /// The tuyệt kỹ: a bigger button above the potions, shown from level 60.
  Widget _ultimateAt(int idx) {
    const s = 64.0;
    final sk = hero.sect.skills[idx];
    final lv = hero.skillLv[idx];
    final cd = world.player.cd[idx];
    return Positioned(
      left: -6,
      bottom: 116,
      child: SkillButton(
        skill: sk,
        hanh: hero.hanh,
        size: s,
        learned: lv > 0,
        unlockLevel: sk.unlock,
        cooldown: lv > 0 && cd > 0 ? (cd / (world.skills[idx].cooldown * (1 - hero.stats.cdr))).clamp(0, 1) : 0,
        cdText: cd >= 0.1 ? cd.toStringAsFixed(cd < 1 ? 1 : 0) : null,
        noMp: lv > 0 && world.player.mp < hero.skillMp(world.skills[idx], lv),
        onTap: () => world.input.skills.add(idx),
      ),
    );
  }

  Widget _bannerView() {
    final age = _now - _bannerAt;
    final a = age < 0.2 ? age / 0.2 : (age > 2.0 ? (2.6 - age) / 0.6 : 1.0);
    return Positioned(
      left: 0,
      right: 0,
      top: MediaQuery.sizeOf(context).height * 0.26,
      child: IgnorePointer(
        child: Opacity(
          opacity: a.clamp(0, 1),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0x00120A08), Color(0xCC120A08), Color(0x00120A08)]),
                border: Border.symmetric(horizontal: BorderSide(color: _bannerColor.withValues(alpha: 0.7))),
              ),
              child: Text(_banner!, style: titleStyle(26, color: _bannerColor)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dim(Widget child) => Positioned.fill(
        child: Container(
          color: const Color(0xAA000000),
          alignment: Alignment.center,
          child: child,
        ),
      );

  Widget _pauseOverlay() {
    // Scrolls on short landscape phones.
    return _dim(SingleChildScrollView(child: _pausePanel()));
  }

  Widget _pausePanel() {
    return Panel(
        padding: const EdgeInsets.all(18),
        child: SizedBox(
          width: 340,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tr('Tạm dừng'), style: titleStyle(26)),
              const SizedBox(height: 6),
              Text(tr('{heroName} · Cấp {level} · {p0} lượng', {'heroName': hero.name, 'level': hero.level, 'p0': fmt(hero.gold)}), style: small),
              const SizedBox(height: 14),
              LButton(label: tr('Tiếp tục'), width: 240, color: jade, onTap: () => _setPaused(false)),
              const SizedBox(height: 8),
              LButton(label: tr('Về thành'), width: 240, onTap: _leave),
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ValueListenableBuilder<bool>(
                    valueListenable: SoundService.instance.musicOn,
                    builder: (_, on, _) => LButton(
                      label: on ? tr('Nhạc: Bật') : tr('Nhạc: Tắt'),
                      width: 116,
                      small: true,
                      color: const Color(0xFF5A4A3A),
                      icon: on ? Icons.music_note : Icons.music_off,
                      onTap: SoundService.instance.toggleMusic,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder<bool>(
                    valueListenable: SoundService.instance.sfxOn,
                    builder: (_, on, _) => LButton(
                      label: on ? tr('Tiếng: Bật') : tr('Tiếng: Tắt'),
                      width: 116,
                      small: true,
                      color: const Color(0xFF5A4A3A),
                      icon: on ? Icons.volume_up : Icons.volume_off,
                      onTap: SoundService.instance.toggleSfx,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ValueListenableBuilder<bool>(
                valueListenable: LiteMode.instance.on,
                builder: (_, on, _) => LButton(
                  label: on ? tr('Máy yếu: Bật') : tr('Máy yếu: Tắt'),
                  width: 240,
                  small: true,
                  color: on ? jade : const Color(0xFF5A4A3A),
                  icon: Icons.speed,
                  onTap: LiteMode.instance.toggle,
                ),
              ),
              Text(tr('Giật, lag? Bật để bỏ rung màn hình và hiệu ứng mờ.'),
                  style: small.copyWith(fontSize: 10.5), textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ValueListenableBuilder<int>(
                    valueListenable: ViewRange.instance.level,
                    builder: (_, lv, _) => LButton(
                      label: tr('Tầm: {p0}', {'p0': tr(ViewRange.names[lv])}),
                      width: 116,
                      small: true,
                      color: const Color(0xFF5A4A3A),
                      icon: Icons.zoom_out_map,
                      onTap: ViewRange.instance.next,
                    ),
                  ),
                  const SizedBox(width: 8),
                  LButton(
                    label: tr('Tự đánh'),
                    width: 116,
                    small: true,
                    color: const Color(0xFF2E6A5A),
                    icon: Icons.tune,
                    onTap: () => showAutoSettings(context, hero),
                  ),
                ],
              ),
              Text(tr('Tầm xa: thấy rộng hơn, nhân vật nhỏ hơn.'),
                  style: small.copyWith(fontSize: 10.5), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Text(tr('Bàn phím: WASD đi · J/Space đánh · 1-4 chiêu · Q/E thuốc · T tự động'),
                  style: small.copyWith(fontSize: 11), textAlign: TextAlign.center),
            ],
          ),
        ),
      );
  }

  void _resume() {
    setState(() => _dead = false);
    game.halted = _paused;
  }

  Widget _deadOverlay() {
    game.halted = true;
    final inDungeon = widget.dungeon != null;
    return _dim(
      Panel(
        padding: const EdgeInsets.all(18),
        child: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tr('Trọng thương!'), style: titleStyle(28, color: const Color(0xFFFF7A6A))),
              const SizedBox(height: 6),
              Text(
                inDungeon
                    ? tr('Bạn ngã xuống giữa {p0}. Có thể hồi sinh tại chỗ một lần.', {'p0': widget.dungeon!.isRealm ? tr('bí cảnh') : tr('ải')})
                    : hero.level < newbieShieldLevel && hero.rebirths == 0
                        ? tr('Bạn bị đánh bại. Dưới cấp {newbieShieldLevel} hồi sinh ở cổng không mất kinh nghiệm.', {'newbieShieldLevel': newbieShieldLevel})
                        : tr('Bạn bị đánh bại. Hồi sinh ở cổng sẽ mất 3% kinh nghiệm của cấp hiện tại.'),
                style: body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              _adButton(tr('Hồi sinh tại chỗ'), () {
                world.reviveHere();
                _resume();
              }),
              const SizedBox(height: 8),
              if (inDungeon)
                LButton(
                  label: tr('Bỏ cuộc'),
                  width: 280,
                  onTap: () {
                    setState(() => _dead = false);
                    world.giveUp();
                    game.halted = false;
                  },
                )
              else ...[
                LButton(
                  label: tr('Hồi sinh ở cổng'),
                  width: 280,
                  color: jade,
                  onTap: () {
                    world.revive();
                    _resume();
                  },
                ),
                const SizedBox(height: 8),
                LButton(
                  label: tr('Về thành'),
                  width: 280,
                  onTap: () {
                    world.revive();
                    _leave();
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _resultOverlay() => Stack(
        children: [
          Positioned.fill(child: _resultPanel()),
          Positioned(left: 0, right: 0, bottom: 6, child: Center(child: _runStrip())),
        ],
      );

  /// This battle's damage figures under the result panel, and any record.
  Widget _runStrip() {
    final dps = world.combatTime > 0 ? world.dmgDealt / (world.combatTime < 5 ? 5 : world.combatTime) : 0.0;
    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(color: const Color(0xCC1A1410), borderRadius: BorderRadius.circular(10)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tr('Sát thương/giây {p0} · đòn mạnh nhất {p1}', {'p0': fmt(dps.round()), 'p1': fmt(world.bestHit.round())}),
                style: small.copyWith(fontSize: 11.5, color: cream)),
            for (final r in _records) Text(r, style: bold.copyWith(fontSize: 12, color: goldLight)),
          ],
        ),
      ),
    );
  }

  Widget _resultPanel() {
    final ok = _cleared == true;
    final d = widget.dungeon!;
    if (d.isTower) return _towerResult(ok, d);
    if (d.isWorldBoss) return _bossResult();
    if (d.isDummy) return _dummyResult();
    if (d.isTamMa) return _climbResult(ok, d);
    if (d.isMaVuc) return _climbResult(ok, d);
    if (d.isBeast) return _beastResult(ok, d);
    if (d.isFair) return _fairResult(ok);
    if (d.isArena) return _arenaResult(ok, d);
    if (d.isRealm) return _realmResult(ok, d);
    return _dim(
      Panel(
        padding: const EdgeInsets.all(18),
        child: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(ok ? tr('Vượt ải thành công!') : tr('Vượt ải thất bại'),
                  style: titleStyle(26, color: ok ? goldLight : const Color(0xFFFF7A6A))),
              const SizedBox(height: 6),
              if (ok) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 3; i++)
                      Icon(i < _stars ? Icons.star : Icons.star_border, color: goldLight, size: 40),
                  ],
                ),
                Text(tr('Thời gian: {p0} giây '
                    '(3 sao ≤ {p1}s, 2 sao ≤ {p2}s)', {'p0': world.finishTime.toStringAsFixed(1), 'p1': d.threeStar.round(), 'p2': d.twoStar.round()}),
                    style: small),
                const SizedBox(height: 6),
                for (final l in world.rewardLines) Text(l, style: bold.copyWith(color: cream)),
                const SizedBox(height: 10),
                if (!_doubled && hero.lastDungeonGold > 0)
                  _adButton(tr('Nhân đôi lượng & kinh nghiệm'), () {
                    hero.gold += hero.lastDungeonGold;
                    hero.gainExp(hero.lastDungeonExp);
                    SaveService.instance.save();
                    setState(() => _doubled = true);
                    _toast(tr('+{lastDungeonGold} lượng · +{p0} kinh nghiệm', {'lastDungeonGold': hero.lastDungeonGold, 'p0': hero.lastDungeonExp.round()}),
                        goldLight);
                  })
                else if (_doubled)
                  Text(tr('Đã nhân đôi phần thưởng!'), style: bold.copyWith(color: goldLight)),
              ] else ...[
                Text(tr('Hãy luyện thêm cấp, nâng trang bị rồi quay lại.'), style: body),
                // 1.14.0: stuck at an ải, call a stronger player in.
                if (_helperHere && hero.helpsLeft(vnDayKey()) > 0) ...[
                  const SizedBox(height: 10),
                  LButton(
                    label: tr('Đánh lại cùng trợ chiến'),
                    icon: Icons.group_add,
                    width: 280,
                    color: const Color(0xFF2E6A8A),
                    onTap: () {
                      if (_now - _resultAt < 1) return;
                      SaveService.instance.save();
                      Navigator.of(context).pushReplacement(fadeRoute(PlayScreen.dungeon(d, callHelper: true)));
                    },
                  ),
                ],
              ],
              if (_questGo case final g? when ok) ...[
                const SizedBox(height: 10),
                LButton(
                  label: tr('Tiếp nhiệm vụ: {gLabel}{p0}', {'gLabel': tr(g.label), 'p0': _goAt != null ? ' ($_goLeft)' : ''}),
                  icon: Icons.auto_stories,
                  width: 320,
                  color: const Color(0xFF8A5A10),
                  onTap: () {
                    if (_now - _resultAt < 1) return;
                    _goTo(g);
                  },
                ),
                if (_goAt != null)
                  TextButton(
                    onPressed: () => setState(() {
                      _goStay = g.id;
                      _goAt = null;
                    }),
                    child: Text(tr('Không tự đi'), style: small.copyWith(color: creamDim)),
                  ),
              ],
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  LButton(label: tr('Về thành'), onTap: _leave),
                  const SizedBox(width: 10),
                  LButton(
                    label: tr('Đánh lại'),
                    color: jade,
                    onTap: () {
                      SaveService.instance.save();
                      Navigator.of(context).pushReplacement(fadeRoute(PlayScreen.dungeon(d)));
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Bí cảnh run over: what was found, the pay, another run.
  Widget _realmResult(bool ok, DungeonDef d) {
    final day = vnDayKey();
    hero.realmRollDay(day);
    final left = hero.realmRunsLeft;
    final explored = (world.explored * 100).floor();
    return _dim(
      Panel(
        padding: const EdgeInsets.all(18),
        child: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(ok ? tr('Thám hiểm thành công!') : tr('Thám hiểm thất bại'),
                  style: titleStyle(26, color: ok ? goldLight : const Color(0xFFFF7A6A))),
              const SizedBox(height: 4),
              if (ok)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < 3; i++)
                      Icon(i < _stars ? Icons.star : Icons.star_border, color: goldLight, size: 36),
                  ],
                ),
              Text(
                tr('Khám phá {explored}% · Rương {chestsOpened}/{realmChests} · '
                'Cứu {captivesFreed}/{realmCaptives} người', {'explored': explored, 'chestsOpened': world.chestsOpened, 'realmChests': realmChests, 'captivesFreed': world.captivesFreed, 'realmCaptives': realmCaptives}),
                style: small.copyWith(color: cream),
              ),
              Text(
                ok
                    ? tr('★ hạ đầu lĩnh · ★ mở đủ {realmChests} rương · ★ khám phá {p0}%', {'realmChests': realmChests, 'p0': (realmExploreStar * 100).round()})
                    : tr('Đồ nhặt và lượng từ rương vẫn được giữ.'),
                style: small.copyWith(fontSize: 11),
              ),
              const SizedBox(height: 6),
              // One wrapped line: a short screen has no room for five.
              if (world.rewardLines.isNotEmpty)
                Text(world.rewardLines.join(' · '), style: bold.copyWith(color: cream), textAlign: TextAlign.center),
              const SizedBox(height: 10),
              if (ok && !_doubled && hero.lastDungeonGold > 0)
                _adButton(tr('Nhân đôi lượng & kinh nghiệm'), () {
                  hero.gold += hero.lastDungeonGold;
                  hero.gainExp(hero.lastDungeonExp);
                  SaveService.instance.save();
                  setState(() => _doubled = true);
                  _toast(tr('+{lastDungeonGold} lượng · +{p0} kinh nghiệm', {'lastDungeonGold': hero.lastDungeonGold, 'p0': hero.lastDungeonExp.round()}), goldLight);
                })
              else if (_doubled)
                Text(tr('Đã nhân đôi phần thưởng!'), style: bold.copyWith(color: goldLight)),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  LButton(label: tr('Về thành'), onTap: _leave),
                  const SizedBox(width: 10),
                  LButton(
                    label: left > 0 ? tr('Thám hiểm lại ({left})', {'left': left}) : tr('Hết lượt hôm nay'),
                    color: jade,
                    enabled: left > 0,
                    onTap: () {
                      if (!RunGate.take()) return;
                      if (!hero.realmStartRun(day)) return;
                      SaveService.instance.save();
                      Navigator.of(context).pushReplacement(fadeRoute(PlayScreen.dungeon(realmDungeon(d.realm - 1, hero.level))));
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Boss Thế Giới run over: the damage, the day so far, another run.
  Widget _bossResult() {
    final day = vnDayKey();
    final golden = widget.dungeon!.golden;
    final guild = widget.dungeon!.guild;
    final left = guild
        ? hero.guildBossLeft(day)
        : golden
            ? hero.gbRunsLeft
            : hero.wbRunsLeft;
    return _dim(
      Panel(
        padding: const EdgeInsets.all(18),
        child: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(tr('Kết thúc khiêu chiến'), style: titleStyle(26)),
              const SizedBox(height: 6),
              Text(fmt(world.bossDamage.round()), style: titleStyle(40, color: const Color(0xFFFF9A5A))),
              Text(tr('sát thương lượt này'), style: small),
              const SizedBox(height: 8),
              Text(
                  guild
                      ? tr('Tổng tuần này: {p0}', {'p0': fmt(hero.gBossDmg)})
                      : golden
                      ? tr('Tổng hôm nay: {p0} · Cao nhất: {p1}', {'p0': fmt(hero.gbTotal), 'p1': fmt(hero.gbBest)})
                      : tr('Tổng hôm nay: {p0} · Cao nhất: {p1}', {'p0': fmt(hero.wbTotal), 'p1': fmt(hero.wbBest)}),
                  style: bold.copyWith(color: cream)),
              for (final l in world.rewardLines.skip(1)) Text(l, style: bold.copyWith(color: goldLight)),
              const SizedBox(height: 10),
              if (!_doubled && hero.lastDungeonGold > 0)
                _adButton(tr('Nhân đôi lượng'), () {
                  hero.gold += hero.lastDungeonGold;
                  SaveService.instance.save();
                  setState(() => _doubled = true);
                  _toast(tr('+{p0} lượng', {'p0': fmt(hero.lastDungeonGold)}), goldLight);
                })
              else if (_doubled)
                Text(tr('Đã nhân đôi phần thưởng!'), style: bold.copyWith(color: goldLight)),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  LButton(label: tr('Về'), onTap: _leave),
                  const SizedBox(width: 10),
                  LButton(
                    label: left > 0 ? tr('Đánh tiếp (còn {left})', {'left': left}) : golden ? tr('Hết lượt khung này') : tr('Hết lượt hôm nay'),
                    color: jade,
                    enabled: left > 0,
                    onTap: () {
                      if (!RunGate.take()) return;
                      if (!(guild
                          ? hero.guildBossStart(day)
                          : golden
                              ? hero.gbStartRun(day)
                              : hero.wbStartRun(day))) {
                        return;
                      }
                      SaveService.instance.save();
                      Navigator.of(context).pushReplacement(fadeRoute(PlayScreen.dungeon(
                          guild
                              ? guildBossDef(day)
                              : golden
                                  ? goldBossDef()
                                  : worldBossDef())));
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Lôi đài duel over: the points and Uy danh, then back to the list.
  Widget _arenaResult(bool won, DungeonDef d) {
    final r = d.rival!;
    return _dim(
      Panel(
        padding: const EdgeInsets.all(18),
        child: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(d.isKiep ? (won ? tr('Độ kiếp thành công!') : tr('Độ kiếp thất bại')) : won ? tr('Đánh bại {rName}!', {'rName': r.name}) : tr('Thua {rName}', {'rName': r.name}),
                  style: titleStyle(26, color: won ? goldLight : const Color(0xFFFF7A6A)), textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text(won ? tr('Thời gian: {p0} giây', {'p0': world.finishTime.toStringAsFixed(1)}) : tr('Hãy luyện thêm rồi phục thù.'),
                  style: small),
              const SizedBox(height: 8),
              for (final l in world.rewardLines) Text(l, style: bold.copyWith(color: cream)),
              const SizedBox(height: 14),
              LButton(
                  label: d.trial
                      ? tr('Về Sư môn')
                      : d.isKiep
                          ? tr('Về Ngộ Đạo')
                          : d.daiHoi
                              ? tr('Về Đại Hội')
                              : d.spar || d.war
                                  ? tr('Quay lại')
                                  : tr('Về Lôi đài'),
                  color: jade,
                  onTap: _leave),
            ],
          ),
        ),
      ),
    );
  }

  /// Tower floor done or failed: climb on, retry, or go home.
  Widget _towerResult(bool ok, DungeonDef d) {
    final next = ok ? d.floor + 1 : d.floor;
    return _dim(
      Panel(
        padding: const EdgeInsets.all(18),
        child: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(ok ? tr('Vượt tầng {floor}!', {'floor': d.floor}) : tr('Dừng bước ở tầng {floor}', {'floor': d.floor}),
                  style: titleStyle(26, color: ok ? goldLight : const Color(0xFFFF7A6A))),
              const SizedBox(height: 4),
              Text(tr('Tầng cao nhất: {towerBest}', {'towerBest': hero.towerBest}), style: small),
              const SizedBox(height: 8),
              if (ok) ...[
                for (final l in world.rewardLines) Text(l, style: bold.copyWith(color: cream)),
                const SizedBox(height: 10),
                if (hero.lastDungeonGold > 0 && !_doubled)
                  _adButton(tr('Nhân đôi lượng & kinh nghiệm'), () {
                    hero.gold += hero.lastDungeonGold;
                    hero.gainExp(hero.lastDungeonExp);
                    SaveService.instance.save();
                    setState(() => _doubled = true);
                    _toast(tr('+{lastDungeonGold} lượng', {'lastDungeonGold': hero.lastDungeonGold}), goldLight);
                  })
                else if (_doubled)
                  Text(tr('Đã nhân đôi phần thưởng!'), style: bold.copyWith(color: goldLight)),
              ] else
                Text(tr('Quái tầng này quá mạnh. Hãy nâng trang bị, ngọc, kỹ năng rồi thử lại.'), style: body),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  LButton(label: tr('Về thành'), onTap: _leave),
                  const SizedBox(width: 10),
                  LButton(
                    label: ok ? tr('Lên tầng {next}', {'next': next}) : tr('Thử lại'),
                    color: jade,
                    onTap: () {
                      SaveService.instance.save();
                      Navigator.of(context).pushReplacement(fadeRoute(PlayScreen.dungeon(towerFloor(next))));
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
  /// Tâm Ma or Ma Vực floor over: climb on, try again, or go back.
  Widget _climbResult(bool ok, DungeonDef d) {
    final tm = d.isTamMa;
    final floor = tm ? d.tamMa : d.maVuc;
    final next = ok ? floor + 1 : floor;
    final left = tm ? hero.tmTriesLeft : 1;
    final best = tm ? hero.tmBest : hero.mvBest;
    return _dim(
      Panel(
        padding: const EdgeInsets.all(18),
        child: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(ok ? (tm ? tr('Thắng Tâm Ma tầng {floor}!', {'floor': floor}) : tr('Vượt Ma Vực tầng {floor}!', {'floor': floor})) : tr('Dừng bước ở tầng {floor}', {'floor': floor}),
                  style: titleStyle(26, color: ok ? goldLight : const Color(0xFFFF7A6A)), textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text(tm ? tr('Tầng cao nhất: {best}', {'best': best}) : tr('Tuần này: tầng {best}', {'best': best}), style: small),
              const SizedBox(height: 8),
              for (final l in world.rewardLines) Text(l, style: bold.copyWith(color: cream)),
              if (!ok)
                Text(tm ? tr('Nâng trang bị, Thăng Tinh, rồi đối mặt lại chính mình.') : tr('Ma khí quá nặng. Hãy mạnh hơn rồi quay lại.'),
                    style: body, textAlign: TextAlign.center),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  LButton(label: tr('Về'), onTap: _leave),
                  const SizedBox(width: 10),
                  LButton(
                    label: left <= 0 ? tr('Hết lượt hôm nay') : (ok ? tr('Lên tầng {next}', {'next': next}) : tr('Thử lại')),
                    color: jade,
                    enabled: left > 0,
                    onTap: () {
                      SaveService.instance.save();
                      final nd = tm ? tamMaDef(hero, next) : maVucFloor(next, hero.mvWeek);
                      Navigator.of(context).pushReplacement(fadeRoute(PlayScreen.dungeon(nd)));
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Hung Thú slain or not: the pay, the week's mark, back to its screen.
  /// Mộc nhân luyện công (1.27.0): damage a second, by source, the record.
  Widget _dummyResult() {
    final r = world.dummyReport;
    final total = r.total;
    final dps = r.dps(dummyTime).round();
    return _dim(
      Panel(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(tr('Mộc nhân luyện công'), style: titleStyle(24)),
                const SizedBox(height: 4),
                Text(fmt(dps), style: titleStyle(38, color: const Color(0xFFFF9A5A))),
                Text(tr('sát thương mỗi giây · kỷ lục {p0}', {'p0': fmt(hero.dummyBest)}), style: small),
                const SizedBox(height: 6),
                Text(tr('Tổng {p0} trong {p1} giây · chí mạng {p2}%', {'p0': fmt(total.round()), 'p1': dummyTime.round(), 'p2': (r.critRate * 100).round()}),
                    style: bold.copyWith(color: cream, fontSize: 13)),
                const SizedBox(height: 6),
                for (var i = 0; i < dummyKinds.length; i++)
                  if (r.dmg[i] > 0)
                    Row(
                      children: [
                        Expanded(child: Text(tr(dummyKinds[i]), style: body.copyWith(fontSize: 13))),
                        Text('${fmt(r.dmg[i].round())} · ${(r.dmg[i] / math.max(1, total) * 100).round()}%',
                            style: bold.copyWith(fontSize: 13, color: goldLight)),
                      ],
                    ),
                const SizedBox(height: 4),
                Text(tr('Phòng thủ như Boss Thế Giới. Không tốn lượt, không có thưởng.'), style: small.copyWith(fontSize: 11)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    LButton(label: tr('Về'), onTap: _leave),
                    const SizedBox(width: 10),
                    LButton(
                      label: tr('Đánh lại'),
                      color: jade,
                      onTap: () {
                        if (!RunGate.take()) return;
                        Navigator.of(context).pushReplacement(fadeRoute(PlayScreen.dungeon(dummyDef())));
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Luận Kiếm: the time, what it paid, and another go.
  Widget _fairResult(bool ok) {
    final real = SaveService.instance.hero;
    final left = real.lkTriesLeft;
    return _dim(
      Panel(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(ok ? tr('Luận Kiếm hoàn thành!') : tr('Luận Kiếm thất bại'),
                    style: titleStyle(26, color: ok ? goldLight : const Color(0xFFFF7A6A)), textAlign: TextAlign.center),
                const SizedBox(height: 4),
                if (ok) Text(lkTimeLabel((world.finishTime * 10).round()), style: titleStyle(36, color: const Color(0xFFFF9A5A))),
                if (real.lkBest > 0) Text(tr('Kỷ lục tuần: {t}', {'t': lkTimeLabel(real.lkBest)}), style: small),
                const SizedBox(height: 6),
                if (ok) for (final l in world.rewardLines) Text(l, style: bold.copyWith(color: cream)),
                if (!ok) Text(tr('Né vùng đỏ và giữ bình máu cho boss cuối.'), style: body, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    LButton(label: tr('Về'), onTap: _leave),
                    const SizedBox(width: 10),
                    LButton(
                      label: left > 0 ? tr('Đánh lại ({left})', {'left': left}) : tr('Hết lượt hôm nay'),
                      color: jade,
                      enabled: left > 0,
                      onTap: () {
                        if (!RunGate.take() || !real.lkStart(vnDayKey())) return;
                        SaveService.instance.save();
                        Navigator.of(context).pushReplacement(fadeRoute(PlayScreen.dungeon(lkDungeon(real, real.lkWeek))));
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _beastResult(bool ok, DungeonDef d) {
    return _dim(
      Panel(
        padding: const EdgeInsets.all(18),
        child: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(ok ? tr('Hạ {beastName}!', {'beastName': d.beastName}) : tr('{beastName} vẫn đứng vững', {'beastName': d.beastName}),
                  style: titleStyle(26, color: ok ? goldLight : const Color(0xFFFF7A6A)), textAlign: TextAlign.center),
              const SizedBox(height: 4),
              Text(ok ? tr('Thời gian: {p0} giây', {'p0': world.finishTime.toStringAsFixed(1)}) : tr('Còn {p0}% sinh lực', {'p0': (100 * (world.boss?.hp ?? 0) / (world.boss?.maxHp ?? 1)).round()}),
                  style: small),
              const SizedBox(height: 8),
              for (final l in world.rewardLines) Text(l, style: bold.copyWith(color: cream)),
              if (!ok) Text(tr('Né vùng đỏ, mang đủ thuốc, Thăng Tinh trang bị rồi thử lại.'), style: body, textAlign: TextAlign.center),
              const SizedBox(height: 14),
              LButton(label: tr('Về'), color: jade, onTap: _leave),
            ],
          ),
        ),
      ),
    );
  }
}
