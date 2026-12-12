import 'package:flame/extensions.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../core/world.dart';
import '../render/ground_tex.dart';
import '../render/quality.dart';
import '../render/hero_sprites.dart';
import '../render/mount_sprites.dart';
import '../render/pet_sprites.dart';
import '../render/vfx.dart';
import '../render/world_renderer.dart';

/// Steps the [World] in small fixed slices and paints it. The HUD, buttons
/// and dialogs are Flutter widgets on top.
class BattleGame extends Game {
  BattleGame({required this.world, required this.onEvent, required this.onSound, this.onSlow, this.onIntro});

  final World world;
  final WorldRenderer renderer = WorldRenderer();
  final void Function(GameEvent e) onEvent;
  final void Function(String cue) onSound;

  /// Called once with the frame rate when the first [slowWindow] seconds of
  /// play (after [slowSkip]) ran under [slowFps]: the phone struggles.
  final void Function(double fps)? onSlow;

  /// A boss came on stage: the screen shows their name while the camera
  /// holds on them and the fight waits.
  final void Function(Mob boss)? onIntro;

  /// Real seconds left of a crit's freeze, a falling boss's slow motion,
  /// and a boss's entrance.
  double _freeze = 0, _slow = 0, _intro = 0;

  /// Whether a boss's entrance is holding the fight.
  bool get introducing => _intro > 0;
  static const double slowSkip = 2, slowWindow = 10, slowFps = 35;
  double _perfTime = 0;
  int _perfFrames = 0;
  bool _perfDone = false;

  void _measure(double dt) {
    if (_perfDone || onSlow == null || halted || afk) return;
    _perfTime += dt;
    if (_perfTime <= slowSkip) return;
    _perfFrames++;
    if (_perfTime < slowSkip + slowWindow) return;
    _perfDone = true;
    final fps = _perfFrames / (_perfTime - slowSkip);
    if (fps < slowFps) onSlow!(fps);
  }

  /// Bumped about 15 times a second so the HUD rebuilds cheaply.
  final ValueNotifier<int> hudTick = ValueNotifier(0);
  bool halted = false;
  double speed = debugSpeed;

  /// Treo máy (1.32): the engine is paused (nothing is drawn) and the
  /// screen steps the world from a timer about ten times a second; the
  /// HUD, hidden, refreshes once a second for the quest helpers.
  bool afk = false;

  /// Dev build only: slow the whole battle down (animations included) so a
  /// screen recorder can catch every frame; the video is sped up after.
  static double debugSpeed = 1;

  /// Dev build only: the battle stands still from this moment of the
  /// world's time, stepped evenly until then, so that with
  /// [World.debugSeed] every run shows the same scene.
  static double? debugFreezeAt;
  double _evenDebt = 0;

  /// Dev build only: print each sound cue so a recorder can lay the game's
  /// own effects under a captured video.
  static bool debugLogSfx = false;

  /// The painted ground, and the sheets of the hero, the mount, the pet and
  /// the bosses to come, are read before the first frame: read when first
  /// drawn, a boss made its entrance a beat late.
  @override
  Future<void> onLoad() => Future.wait([
        GroundTex.load(world.scenery.theme),
        HeroSprites.load(world.hero.hanh, world.hero.female),
        if (world.hero.ridingMount case final m?) MountSprites.preload(m),
        if (world.pet case final p?) PetSprites.preload(p.def.look, p.stage),
        for (final d in world.bossesToCome) BossSprites.preload(d),
      ]);

  double _clock = 0;
  double _sinceHud = 0;
  double _lastDt = 1 / 60;
  double _smoothDt = 1 / 60, _dtDebt = 0;
  bool _paused = false;
  double _visDt = 0;

  @override
  void update(double dt) {
    _measure(dt);
    // Frame times wobble on weak phones (16, 33, 20 ms...); moving the world
    // by each raw gap makes walking and the camera judder. Ease toward it,
    // and carry what is left over so game time never drifts.
    final raw = dt.clamp(0, 0.1).toDouble() + _dtDebt;
    _smoothDt += (raw - _smoothDt) * 0.25;
    _lastDt = raw < _smoothDt ? raw : _smoothDt;
    _dtDebt = raw - _lastDt;
    if (_dtDebt > 0.1) _dtDebt = 0;
    if (world.hitStop > 0) {
      if (world.hitStop > _freeze) _freeze = world.hitStop;
      world.hitStop = 0;
    }
    if (world.slowMo > 0) {
      _slow = world.slowMo;
      world.slowMo = 0;
    }
    final intro = world.introBoss;
    if (intro != null) {
      world.introBoss = null;
      if (intro.alive && !halted) {
        _intro = bossIntroTime;
        renderer.focus = intro;
        onIntro?.call(intro);
      }
    }
    _paused = halted;
    if (!halted) {
      if (_intro > 0) {
        // The fight waits; idle animations go on.
        _intro -= _lastDt;
        if (_intro <= 0) renderer.focus = null;
        _clock += _lastDt * speed;
      } else if (_freeze > 0) {
        // A blink of stillness as a heavy blow lands.
        _freeze -= _lastDt;
        _paused = true;
      } else {
        final slow = _slow > 0 ? 0.35 : 1.0;
        if (_slow > 0) _slow -= _lastDt;
        var left = _lastDt * speed * slow;
        final stop = debugFreezeAt;
        if (stop != null) {
          _evenDebt += left;
          left = 0;
          while (_evenDebt >= 1 / 60 && world.time < stop) {
            world.update(1 / 60);
            _evenDebt -= 1 / 60;
          }
          _paused = world.time >= stop;
        }
        while (left > 0) {
          final step = left > 1 / 60 ? 1 / 60 : left;
          world.update(step);
          left -= step;
        }
        if (!_paused) _clock += _lastDt * speed * slow;
        _visDt = _lastDt * speed * slow;
      }
    }
    if (world.events.isNotEmpty) {
      final events = List<GameEvent>.of(world.events);
      world.events.clear();
      for (final e in events) {
        if (e.kind == EvKind.shake) {
          // The strongest at once, not the sum: many hits together used to
          // stack into a violent jitter (1.24.2 review).
          final v = e.value * 0.7;
          if (!liteGraphics && screenShake && v > renderer.shake) renderer.shake = v > 8 ? 8 : v;
        } else {
          onEvent(e);
        }
      }
    }
    if (world.sounds.isNotEmpty) {
      final cues = world.sounds.toSet();
      cues.forEach(onSound);
      if (debugLogSfx) {
        for (final c in cues) {
          debugPrint('SFX $c');
        }
      }
      world.sounds.clear();
    }
    _sinceHud += dt;
    // Chế độ máy yếu: the HUD (bars, cooldowns) refreshes 8 times a second.
    if (_sinceHud >= (afk ? 1 : liteGraphics ? 1 / 8 : 1 / 15)) {
      _sinceHud = 0;
      hudTick.value++;
    }
  }

  /// When the engine last drew a frame. Beside another app (split screen,
  /// a floating window) a phone on battery saver may stop sending this
  /// window frames; [PlayScreen] then steps the world itself.
  final Stopwatch _wall = Stopwatch()..start();
  int _paintedMs = -1;

  /// No frame for a while after the first one: the frames stopped.
  bool get framesStalled => _paintedMs >= 0 && _wall.elapsedMilliseconds - _paintedMs > 400;

  @override
  void render(Canvas canvas) {
    _paintedMs = _wall.elapsedMilliseconds;
    renderer.render(canvas, size.toSize(), world, _clock, _paused ? 0 : (_intro > 0 ? _lastDt : _visDt));
  }

  @override
  void onRemove() {
    renderer.dispose();
    super.onRemove();
  }
}
