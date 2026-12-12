import 'dart:math' as math;

import 'alchemy.dart';
import 'arena.dart';
import 'auto_config.dart';
import 'clock.dart';
import 'companions.dart';
import 'content.dart';
import 'divine.dart';
import 'festival.dart';
import 'fishing.dart';
import 'gems.dart';
import 'gold_sets.dart';
import 'hanh.dart';
import 'helper.dart';
import 'hero.dart';
import 'codex_more.dart';
import 'word_event.dart';
import 'dummy.dart';
import 'hung_thu.dart';
import 'ky_ngo.dart';
import 'items.dart';
import 'live_event.dart';
import 'lore.dart';
import 'manuals.dart';
import 'newbie.dart';
import 'nightmare.dart';
import 'luan_kiem.dart';
import 'mount_stars.dart';
import 'pet_evolve.dart';
import 'pets.dart';
import 'realm.dart';
import 'scenery.dart';
import 'sects.dart';
import 'stats.dart';
import 'gold_boss.dart';
import 'ngo_dao.dart';
import 'guild_war.dart';
import 'spar.dart';
import 'guild.dart';
import 'tam_ma.dart';
import 'ma_vuc.dart';
import 'tang_bao.dart';
import 'weather.dart';
import 'world_boss.dart' show vnDayKey;
import 'i18n.dart';

const double heroRadius = 18;

/// Seconds a field boss takes to come back after it falls.
const int fieldBossRespawnSec = 150;

/// Seconds still to wait, on entering a field, for a boss last felled at
/// [killedAtMs] (null: never) that comes back after [respawn] seconds; a
/// clock set back counts as a full wait.
double fieldBossWait(int? killedAtMs, int nowMs, [int respawn = fieldBossRespawnSec]) {
  if (killedAtMs == null) return 0;
  final left = respawn - (nowMs - killedAtMs) / 1000;
  return left.clamp(0, respawn).toDouble();
}

/// Autopilot, ranged heroes: a melee monster this close makes them back off
/// for [autoBackTime] seconds (or until it is [autoBackClear] away), then
/// they hold their ground at least [autoBackRest] seconds.
const double autoBackNear = 80;
const double autoBackClear = 170;
const double autoBackTime = 0.7;
const double autoBackRest = 1.0;

/// Poison and burn (1.11.0): the share of the skill power bonus they get,
/// and of the crit bonus a critical tick adds.
const double dotSkillShare = 0.5;
const double dotCritShare = 0.5;

/// A fan or ring of missiles from one cast (1.13.3): the first to hit a
/// target lands in full, every later one of that cast on the same target
/// for this share. A big boss stood inside used to take all 20+ needles of
/// Bạo Vũ Lê Hoa at once; crowds still take one each.
const double volleyExtraShare = 0.25;

/// The share of the [n]th hit (1-based) of one volley on one target.
double volleyShare(int n) => n <= 1 ? 1 : (World.debugVolleyShare ?? volleyExtraShare);

class Dot {
  Dot(this.kind, this.perTick, this.until, this.next);
  final Status kind;
  final double perTick;
  final double until;
  double next;
}

/// Shared state of anything that walks and bleeds.
abstract class Actor {
  Actor(this.x, this.y, this.radius);
  double x, y;
  final double radius;
  double hp = 1, maxHp = 1;

  /// Last facing (1 right, -1 left) and aim unit vector.
  double face = 1;
  double aimX = 1, aimY = 0;
  double walk = 0;
  bool moving = false;

  /// 1 right after an attack, falls to 0.
  double attackAnim = 0;

  /// The running [attackAnim] is a skill cast, not a basic blow (the
  /// painted hero's cast pose).
  bool skillAnim = false;
  double hurt = 0;
  double slowUntil = 0, slowPct = 0, stunUntil = 0;
  double kx = 0, ky = 0;
  final List<Dot> dots = [];

  bool get alive => hp > 0;
}

enum MobState { idle, wander, chase, leash }

/// The hero's spirit beast following them around.
class PetActor {
  PetActor(this.def, this.x, this.y, [this.stage = 0]);
  final PetDef def;

  /// Evolutions, and seconds to the next thần thông.
  final int stage;
  double powerCd = 4;
  double x, y;
  double face = 1;
  double walk = 0;
  bool moving = false;
  double cd = 1;
  double attackAnim = 0;
}

/// The hiệp khách along with the hero: monsters ignore them; they pick the
/// hero's fights and use their sect's skills.
class CompanionActor {
  CompanionActor(CompanionDef this.def, this.bond, this.x, this.y)
      : ally = null,
        mul = 1,
        skillCd = List.filled(def.sect.skills.length, 0);

  /// Trợ chiến (1.14.0): another player's hero called in, hitting at [mul]
  /// ([helperMul]) of a full-hảo-cảm companion.
  CompanionActor.ally(ArenaRival this.ally, this.mul, this.x, this.y)
      : def = null,
        bond = 10,
        skillCd = List.filled(sectOf(ally.hanh).skills.length, 0);
  final CompanionDef? def;
  final ArenaRival? ally;
  final double mul;
  final int bond;

  SectDef get sect => def?.sect ?? sectOf(ally!.hanh);
  Hanh get hanh => def?.hanh ?? ally!.hanh;
  String get name => def?.name ?? ally!.name;
  double get hitMul => ally != null ? helperHit * mul : companionHit(bond);
  double get skillMul => ally != null ? helperSkill * mul : companionSkillMul(bond);
  double x, y;
  double face = 1;
  double walk = 0;
  bool moving = false;
  double attackAnim = 0;
  double cd = 0.5;

  /// When each skill is ready again, and when any may be cast next.
  final List<double> skillCd;
  double next = 1.5;
}

class Mob extends Actor {
  Mob(this.uid, this.def, this.level, double x, double y)
      : homeX = x,
        homeY = y,
        super(x, y, (def.body == Body.quad ? 24 : 20) * def.size) {
    maxHp = mobHpAt(level) * def.hp;
    hp = maxHp;
    atk = mobAtkAt(level) * def.atk;
    defense = mobDefAt(level) * def.def;
  }

  final int uid;
  final MobDef def;
  final int level;
  double homeX, homeY;
  MobState state = MobState.idle;
  double attackCd = 0.8;
  double wanderT = 0;
  double tx = 0, ty = 0;
  late double atk;
  late double defense;
  double respawnAt = -1;
  double bossCd = 5;
  int camp = -1;

  /// Set on a tinh anh: the quest or bounty key it answers to, and its name.
  String? eliteKey;
  String eliteName = '';
  bool get elite => eliteKey != null;

  /// A Dạ Yêu: a night-born monster of the field.
  bool nightborn = false;

  /// Set on a Lôi đài challenger, drawn as a hero of their sect.
  ArenaRival? rival;

  // A challenger's skill cooldowns, when it may cast next, and its guard.
  List<double> rivalCd = const [];
  double rivalNext = 1.5;
  double guardUntil = 0, guardPct = 0;

  /// Trấn Địa (Địa Chấn Quyết): takes [tranDiaAmp] more damage until then.
  double tranUntil = 0;

  /// Bosses and elites: bigger loot, a name bar, a screen shake.
  bool get big => def.boss || elite;

  /// Ma khí Cuồng bạo makes them run faster.
  double speedMul = 1;
}

class Proj {
  Proj({
    required this.fromHero,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.maxDist,
    required this.radius,
    required this.fx,
    required this.power,
    this.pierce = false,
    this.status = Status.none,
    this.statusPower = 0,
    this.statusTime = 0,
    this.skill = false,
    this.knock = 0,
    this.hanh,
    this.volley,
  });

  final bool fromHero;

  /// Phase used for khắc bonuses; null means the hero's (pets use their own).
  final Hanh? hanh;
  double x, y;
  final double vx, vy;
  final double maxDist;
  double dist = 0;
  final double radius;
  final String fx;

  /// Hero missiles: attack multiple. Monster missiles: raw damage.
  final double power;
  final bool pierce;
  final Status status;
  final double statusPower, statusTime;
  final bool skill;
  final double knock;

  /// Hits so far per target (mob uid, -1 the hero) of the cast this missile
  /// flew out with, shared by its whole volley (see [volleyExtraShare]).
  final Map<int, int>? volley;
  final Set<int> hit = {};
  bool dead = false;
  double get angle => math.atan2(vy, vx);
}

/// A circle that hurts after [delay], once or [ticks] times.
class Zone {
  Zone({
    required this.fromHero,
    required this.x,
    required this.y,
    required this.r,
    required this.delay,
    required this.ticks,
    required this.interval,
    required this.power,
    required this.fx,
    this.status = Status.none,
    this.statusPower = 0,
    this.statusTime = 0,
    this.knock = 0,
    this.visualOnly = false,
    this.hanh,
    this.tran = false,
  }) : life = delay + interval * math.max(0, ticks - 1) + (fx == 'buddhaPalm' || fx == 'fireLine' ? 0.8 : 0.4);

  final bool fromHero;

  /// Leaves Trấn Địa on what it hits (the hero's own Địa Chấn Quyết).
  final bool tran;

  /// Phase for khắc bonuses on the hero's side; null means the hero's.
  final Hanh? hanh;

  /// Drawn like a hero skill but hits nothing (a challenger's skill art over
  /// its red telegraph).
  final bool visualOnly;
  final double x, y, r;
  final double life;
  final double delay;
  int ticks;
  final double interval;
  final double power;
  final String fx;
  final Status status;
  final double statusPower, statusTime;
  final double knock;
  double t = 0;
  double next = 0;
}

/// Pure visuals the renderer animates and drops.
class Fx {
  Fx(this.kind, this.x, this.y,
      {this.life = 0.4,
      this.angle = 0,
      this.radius = 0,
      this.spread = 0,
      this.x2 = 0,
      this.y2 = 0,
      this.onHero = false,
      this.color = 0,
      this.text = '',
      this.tier = 0});
  final String kind;
  double x, y;
  final double life;
  final double angle, radius, spread;
  final double x2, y2;
  final bool onHero;

  /// The element's tint, where the drawing takes one (0 for its own).
  final int color;

  /// What a callout writes (the skill's name, 1.32.2).
  final String text;

  /// How grand a cast seal is drawn: the skill's level, 0 (below 5) to
  /// 3 (15, past the breakthrough), so a trained skill looks trained.
  final int tier;
  double t = 0;
}

class FloatText {
  FloatText(this.x, this.y, this.text, this.color,
      {this.big = false, this.small = false, this.dot = false});
  final double x, y;
  final String text;
  final int color;
  final bool big;

  /// Damage-over-time ticks and EXP: printed small to cut clutter.
  final bool small;

  /// A poison or burn tick (1.33.0: players could not see them among the
  /// hits, crit ticks were yellow like any crit): printed a bit larger
  /// than EXP, always in the poison or fire colour.
  final bool dot;
  double t = 0;
}

/// A medicinal plant on a field map: walk over it to pick it.
class HerbNode {
  HerbNode(this.x, this.y, this.tier);
  final double x, y;
  final int tier;

  /// World time when it can be picked again.
  double readyAt = 0;
}

/// How near the hero a drop starts flying to it. 1.31.0: 150 → 380. At 150
/// a ranged hero on auto (Mộc shoots from 300, Thủy from 280) stood too far
/// from what fell and kept fighting until it lapsed: in Hoa Sơn and Tây Vực
/// Mộc took ~71% of the dropped gold and ~2/3 of the gear, Kim ~97%.
const double lootPull = 380;

class Drop {
  Drop(this.x, this.y, {this.item, this.gold = 0, this.potion = 0, this.gem});
  double x, y;
  final Item? item;
  final int gold;
  final Gem? gem;

  /// 1 HP potion, 2 MP potion.
  final int potion;
  double t = 0;
  bool flying = false;
  bool taken = false;
}

enum EvKind { notice, heroDied, wave, cleared, failed, boss, loot, shake, merchant, bagFull, ticketOut }

/// What the renderer's particles show: a hit landing, a critical one, a
/// monster falling, a boss falling.
enum CueKind { hit, crit, death, bossDeath, skill }

/// A cue for the renderer's particles. The world only records it; the
/// battle screen turns it into sparks and dust and clears the list.
class VfxCue {
  const VfxCue(this.kind, this.x, this.y, this.color, {this.size = 1});
  final CueKind kind;
  final double x, y;
  final int color;
  final double size;
}

class GameEvent {
  GameEvent(this.kind, {this.text = '', this.color = 0xFFFFF3C4,
      this.big = false, this.value = 0, this.cue});
  final EvKind kind;

  /// See [Notice.cue].
  final String? cue;
  final String text;
  final int color;
  final bool big;
  final double value;
}

/// What the player (or the autopilot) asks for this frame.
class Controls {
  double moveX = 0, moveY = 0;
  bool attack = false;

  /// Skill indexes tapped since the last update.
  final List<int> skills = [];
  bool hpPot = false, mpPot = false;
}

class Player extends Actor {
  Player(double x, double y) : super(x, y, heroRadius);
  double mp = 1;
  final List<double> cd = List.filled(7, 0);
  double basicCd = 0;
  double potCd = 0;
  double guardUntil = 0, guardPct = 0;
  double shield = 0, shieldUntil = 0;

  /// Khiên nổ: the size of the hero's own Thổ Linh Hộ Thể, which bursts
  /// when it breaks or runs out (0 when none is armed).
  double shieldBoom = 0;

  /// Phản chấn: the hero's own Kim Chung Tráo lasts until then, and the
  /// reflections of the current second.
  double bellUntil = 0, bellSecond = 0;
  int bellHits = 0;
  double hotPerSec = 0, hotUntil = 0;
  double auraUntil = 0, auraNext = 0, auraInterval = 0;
  SkillDef? aura;
  int auraLv = 1;
  double dashT = 0, dashVx = 0, dashVy = 0;
  final Set<int> dashHit = {};
  SkillDef? dashSkill;
  int dashLv = 1;
  double regenT = 0;
  double lastHurt = -99;
}

enum WorldMode { field, dungeon }

/// Move speed while attacking on the run.
const double runAttackMove = 0.8;

class World {
  /// Dev build only: the same fight every time (store screenshots).
  static int? debugSeed;

  World.field(this.hero, this.map, {int? seed})
      : mode = WorldMode.field,
        dungeon = null,
        width = map.width,
        height = map.height,
        rng = math.Random(seed ?? debugSeed ?? DateTime.now().millisecondsSinceEpoch),
        scenery = Scenery.generate(map.theme, map.width, map.height,
            map.id.hashCode),
        player = Player(220, map.height / 2) {
    _init();
    _buildCamps();
    if (debugNorth) player.y = 110;
    if (debugLandmark) {
      final lm = scenery.props.where((p) => p.kind.startsWith('lm_')).firstOrNull;
      if (lm != null) {
        player.x = lm.x + 40;
        player.y = lm.y + 110;
      }
    }
    _plantHerbs();
  }

  World.dungeon(this.hero, DungeonDef d, {int? seed})
      : mode = WorldMode.dungeon,
        dungeon = d,
        map = d.map,
        width = d.isRealm ? realmWidth : 1700,
        height = d.isRealm ? realmHeight : 1150,
        rng = math.Random(seed ?? debugSeed ?? DateTime.now().millisecondsSinceEpoch),
        scenery = d.isRealm
            // A bí cảnh has its own set pieces (trận nhãn, shrines, chests).
            ? Scenery.generate(d.map.theme, realmWidth, realmHeight, d.id.hashCode ^ (seed ?? 0x5ea1), landmarks: false)
            : Scenery.generate(d.map.theme, 1700, 1150, d.id.hashCode,
                arena: true),
        player = d.isRealm ? Player(RealmLayout.gateX, RealmLayout.gateY) : Player(300, 1150 / 2) {
    _init();
    if (d.isRealm) _buildRealm(seed ?? rng.nextInt(1 << 30));
  }

  final HeroData hero;
  final MapDef map;
  final DungeonDef? dungeon;
  final WorldMode mode;
  final double width, height;
  final math.Random rng;
  final Scenery scenery;
  final Player player;

  final List<Mob> mobs = [];
  final List<Proj> projs = [];
  final List<Zone> zones = [];
  final List<Fx> fx = [];
  final List<FloatText> texts = [];
  final List<Drop> drops = [];
  final List<GameEvent> events = [];
  final Controls input = Controls();

  double time = 0;
  bool auto = false;

  /// Particles to show, taken by the renderer (capped when nobody does).
  final List<VfxCue> cues = [];

  /// Real seconds the battle screen should hold the picture still (a crit
  /// or a big kill lands) and play in slow motion (a boss falls).
  double hitStop = 0, slowMo = 0;
  double _lastStop = -1;
  double _lastCallout = -9;

  /// The hit being dealt is the hero's own skill (its burst is drawn in the
  /// sect's colour).
  bool _skillCue = false;

  /// A boss just came on stage: the battle screen shows them off.
  Mob? introBoss;

  // Thống kê of this battle: damage dealt, the biggest hit, and the
  // seconds spent actually fighting (a hit landed in the last 1.5 s).
  double dmgDealt = 0, bestHit = 0, combatTime = 0;

  /// Of [dmgDealt], what poison and burn ticks did (balance probes).
  double dotDealt = 0;

  /// Damage the hero took, by where it came from (balance probes).
  final Map<String, double> hurtProbe = {};
  double _lastHitAt = -10;
  int _kills0 = 0, _gold0 = 0, _level0 = 0;

  /// The full-bag notice was given this battle (1.15.0).
  bool _bagFullTold = false;

  /// One tap on the attack button: keep fighting the nearest monsters, as
  /// if it were held, until the joystick moves or none is left in reach.
  bool engaged = false;

  /// Manual movement pauses the autopilot for a moment.
  double manualUntil = 0;
  Mob? target;
  int _uid = 0;
  Stats get st => hero.stats;
  SectDef get sect => hero.sect;

  // Field.
  final List<_Camp> _camps = [];
  Mob? boss;
  double bossRespawnAt = -1;

  /// The Cấm Địa ticket ran out ([EvKind.ticketOut] sent).
  bool ticketOut = false;

  // Dungeon.
  int wave = -1;
  double waveGap = 1.5;
  bool bossWave = false;
  bool finished = false;
  double finishTime = 0;
  List<String> rewardLines = const [];

  /// Sky over a field map or bí cảnh (dungeon arenas stay clear and lit).
  Weather weather = Weather.clear;
  bool night = false;

  /// Dev build: force the sky.
  static Weather? debugWeather;
  static bool? debugNight;

  /// Balance probes: overrides [volleyExtraShare].
  static double? debugVolleyShare;

  bool get _outdoors => mode == WorldMode.field || (dungeon?.isRealm ?? false);

  void _sky() {
    if (!_outdoors) return;
    weather = debugWeather ?? weatherOf(map.id, map.theme);
    night = debugNight ?? isNight();
  }

  void _init() {
    _kills0 = hero.kills;
    _gold0 = hero.gold;
    _level0 = hero.level;
    _sky();
    hero.recompute();
    player.maxHp = st.maxHp;
    player.hp = st.maxHp;
    player.mp = st.maxMp;
    skills = [for (var i = 0; i < sect.skills.length; i++) hero.castSkill(i)];
    if (debugPond && hasPond) {
      player.x = pondX - 40;
      player.y = pondY - pondRy - 40;
    }
    _spawnPet();
    _spawnCompanion();
  }

  /// The sect's skills as this hero casts them, bí kíp included (they are
  /// only changed in town).
  late final List<SkillDef> skills;

  // ------------------------------------------------------------ pond

  /// Screenshot aid for the dev build: start on the pond's bank.
  static bool debugPond = false;

  /// Dev build only: the field starts beside its first landmark.
  static bool debugLandmark = false;

  /// Dev build only: the field starts at its north edge (Đông Hải's shore).
  static bool debugNorth = false;

  /// The fishing pond by the gate of a field map.
  // Cửu U Ma Vực has no fish of its own.
  /// 1.26: every field map whose pond has fish, the later regions too
  /// (they were side maps, and side maps had none).
  bool get hasPond => mode == WorldMode.field && fishOfMap(map.id).isNotEmpty;
  double get pondX => pondDx;
  double get pondY => height / 2 + pondDy;

  bool get nearPond =>
      hasPond && player.alive && _d2(player.x, player.y, pondX, pondY) < pondReach * pondReach;

  /// Keeps the hero on the bank.
  void _pondBank(Actor a) {
    final dx = (a.x - pondX) / (pondRx + a.radius * 0.5), dy = (a.y - pondY) / (pondRy + a.radius * 0.5);
    final d = math.sqrt(dx * dx + dy * dy);
    if (d >= 1) return;
    if (d < 1e-6) {
      a.y = pondY - pondRy - a.radius * 0.5;
      return;
    }
    a.x = pondX + dx / d * (pondRx + a.radius * 0.5);
    a.y = pondY + dy / d * (pondRy + a.radius * 0.5);
  }

  // ------------------------------------------------------------ ác mộng

  /// The ma khí on this run's monsters: a nightmare's one, or Ma Vực's
  /// week (1.8.0).
  late final Set<NmAffix> affixSet = {
    if (dungeon?.isNightmare ?? false) NmAffix.values[dungeon!.affix],
    if (dungeon?.isMaVuc ?? false)
      for (final i in dungeon!.affixes)
        if (i >= 0 && i < NmAffix.values.length) NmAffix.values[i],
  };

  bool _has(NmAffix a) => affixSet.contains(a);

  /// A nightmare or Ma Vực monster: its ma khí on top of the level and
  /// multiplier.
  void _nightmare(Mob m) {
    if (_has(NmAffix.frenzy)) {
      m.atk *= 1.25;
      m.speedMul = 1.25;
    }
    if (_has(NmAffix.fortified)) {
      m.maxHp *= 1.6;
      m.hp = m.maxHp;
    }
    if (_has(NmAffix.bulwark)) {
      m.guardUntil = time + 4;
      m.guardPct = 0.4;
    }
  }

  int _summons = 0;
  final List<Mob> _newMobs = [];
  final List<Zone> _newZones = [];

  /// The nightmare boss (and Hung Thú) calls for help as it weakens.
  void _nightmareSummon(Mob m) {
    final d = dungeon!;
    final at = d.isBeast ? beastSummonAt : nightmareSummonAt;
    if (_summons >= at.length || m.hp > m.maxHp * at[_summons]) return;
    _summons++;
    final n = d.isBeast ? beastAdds : nightmareAdds;
    for (var k = 0; k < n; k++) {
      final a = math.pi * 2 * k / n;
      final def = mobById[map.mobs[rng.nextInt(map.mobs.length)]]!;
      final add = Mob(_uid++, def, d.level, m.x + math.cos(a) * 140, m.y + math.sin(a) * 100)
        ..state = MobState.chase;
      add.maxHp *= 1.2;
      add.hp = add.maxHp;
      _scale(add, d.isBeast ? beastAtkMul[d.beast - 1] * 0.5 : d.mul);
      _nightmare(add);
      _clamp(add);
      _newMobs.add(add);
      fx.add(Fx('spark_mob_${def.hanh.name}', add.x, add.y - 20, life: 0.4));
    }
    events.add(GameEvent(EvKind.boss, text: tr('{defName} gọi đồng bọn!', {'defName': tr(m.def.name)}), color: 0xFFFF6A4A, big: true));
  }

  // ------------------------------------------------------------ pet

  /// The companion out with the hero, if any.
  PetActor? pet;

  void _spawnPet() {
    final def = petById[hero.activePet];
    pet = def == null ? null : PetActor(def, player.x - 40, player.y + 10, hero.petStage(def.id));
  }

  void _updatePet(double dt) {
    final pt = pet;
    if (pt == null) return;
    final p = player;
    if (pt.attackAnim > 0) pt.attackAnim = math.max(0, pt.attackAnim - dt * 3);
    // Trail a little behind the hero; jump to them if left far behind.
    final tx = p.x - 42 * p.face, ty = p.y + 14;
    final d = _dist(pt.x, pt.y, tx, ty);
    if (d > 420) {
      pt.x = tx;
      pt.y = ty;
    } else if (d > 8) {
      final sp = math.min(d, (st.move * 1.15 + d) * dt);
      pt.x += (tx - pt.x) / d * sp;
      pt.y += (ty - pt.y) / d * sp;
      if ((tx - pt.x).abs() > 2) pt.face = (tx - pt.x).sign;
      pt.walk += sp / 20;
      pt.moving = true;
    } else {
      pt.moving = false;
    }
    _petPower(pt, dt);
    pt.cd -= dt;
    if (pt.cd > 0 || !p.alive) return;
    Mob? best;
    var bd = petRange * petRange;
    for (final m in mobs) {
      if (!m.alive) continue;
      final dd = _d2(m.x, m.y, pt.x, pt.y);
      if (dd < bd) {
        bd = dd;
        best = m;
      }
    }
    if (best == null) return;
    pt.cd = petAttackInterval;
    pt.attackAnim = 1;
    pt.face = (best.x - pt.x).sign == 0 ? pt.face : (best.x - pt.x).sign;
    final a = math.atan2(best.y - pt.y, best.x - pt.x);
    projs.add(Proj(
      fromHero: true,
      x: pt.x,
      y: pt.y - 22,
      vx: math.cos(a) * 480,
      vy: math.sin(a) * 480,
      maxDist: petRange + 60,
      radius: 11,
      fx: 'pet_${pt.def.hanh.name}',
      power: petPower(hero.petLevels[pt.def.id] ?? 1),
      hanh: pt.def.hanh,
    ));
  }

  /// An evolved pet's thần thông (1.30.0), by itself while foes are near.
  /// Not in duels: the other side's copy has no pet to answer with.
  void _petPower(PetActor pt, double dt) {
    if (pt.stage <= 0 || (dungeon?.isArena ?? false)) return;
    pt.powerCd -= dt;
    if (pt.powerCd > 0 || !player.alive) return;
    Mob? near;
    var bd = petRange * petRange;
    for (final m in mobs) {
      if (!m.alive) continue;
      final dd = _d2(m.x, m.y, pt.x, pt.y);
      if (dd < bd) {
        bd = dd;
        near = m;
      }
    }
    if (near == null) return;
    final p = player;
    final v = petPowerValue[pt.def.power]![pt.stage];
    switch (pt.def.power) {
      case PetPower.heal:
        if (p.hp > p.maxHp * 0.97) return;
        final got = p.maxHp * v;
        p.hp = math.min(p.maxHp, p.hp + got);
        _text(p.x, p.y - 60, '+${got.round()}', 0xFF7CF08A);
        fx.add(Fx('potionHp', p.x, p.y, life: 0.6, onHero: true));
      case PetPower.shield:
        if (p.shield >= p.maxHp * v) return;
        p.shield = p.maxHp * v;
        p.shieldUntil = math.max(p.shieldUntil, time + petShieldTime);
        fx.add(Fx('spark_mob_${pt.def.hanh.name}', p.x, p.y - 20, life: 0.5));
      case PetPower.mana:
        p.mp = math.min(st.maxMp, p.mp + st.maxMp * v);
        for (var i = 0; i < p.cd.length; i++) {
          if (p.cd[i] > 0) p.cd[i] = math.max(0, p.cd[i] - petManaCd(pt.stage));
        }
        fx.add(Fx('potionMp', p.x, p.y, life: 0.6, onHero: true));
      case PetPower.strike:
        fx.add(Fx('spark_mob_${pt.def.hanh.name}', near.x, near.y - 20, life: 0.6));
        final tx = near.x, ty = near.y;
        for (final m in mobs.toList()) {
          if (m.alive && _d2(m.x, m.y, tx, ty) < petStrikeRadius * petStrikeRadius) _hitMob(m, v, as: pt.def.hanh);
        }
    }
    pt.powerCd = petPowerEvery[pt.stage];
    pt.attackAnim = 1;
  }

  // ------------------------------------------------------------ hiệp khách

  /// The hiệp khách along, if any (field and ordinary dungeons only).
  CompanionActor? companion;

  bool get _companionAllowed {
    final d = dungeon;
    return d == null || !(d.isTower || d.isWorldBoss || d.isArena || d.isMaVuc || d.isFair);
  }

  void _spawnCompanion() {
    final def = companionById[hero.activeCompanion];
    companion = def == null || !_companionAllowed
        ? null
        : CompanionActor(def, hero.companionBonds[def.id] ?? 1, player.x - 34, player.y - 34);
  }

  /// Trợ chiến (1.14.0): another player's hero called into this ải.
  CompanionActor? helper;

  /// Whether an ally may be called in here now.
  bool get canCallHelper => dungeon != null && helperAllowed(dungeon!) && helper == null && !finished && player.alive;

  /// Brings [r] in beside the hero, hitting at [mul] ([helperMul]).
  void callHelper(ArenaRival r, double mul) {
    if (!canCallHelper) return;
    final p = player;
    final c = CompanionActor.ally(r, mul, p.x + 30 * p.face, p.y + 30);
    helper = c;
    fx.add(Fx('spark_mob_${r.hanh.name}', c.x, c.y - 20, life: 0.6));
    _sfx('levelup');
    events.add(GameEvent(EvKind.notice, text: tr('{rName} đến trợ chiến!', {'rName': r.bot ? tr(r.name) : r.name}), color: r.hanh.color, big: true));
  }

  void _updateCompanion(double dt) {
    final c = companion, hp = helper;
    if (c != null) _updateAlly(c, dt, -34);
    if (hp != null) _updateAlly(hp, dt, 30);
  }

  /// Moves and fights for one ally; [dy] keeps them apart beside the hero.
  void _updateAlly(CompanionActor c, double dt, double dy) {
    final p = player;
    final s = c.sect;
    final melee = s.basic == BasicKind.melee;
    if (c.attackAnim > 0) c.attackAnim = math.max(0, c.attackAnim - dt * 3);
    c.cd -= dt;
    // Fight what the hero fights, or whatever is closing in on them.
    Mob? t = target != null && target!.alive && _d2(target!.x, target!.y, p.x, p.y) < 380 * 380 ? target : null;
    if (t == null) {
      var bd = 320.0 * 320;
      for (final m in mobs) {
        if (!m.alive || m.state != MobState.chase) continue;
        final d = _d2(m.x, m.y, p.x, p.y);
        if (d < bd) {
          bd = d;
          t = m;
        }
      }
    }
    if (!p.alive) t = null;
    // Walk into reach of the target, else keep beside the hero.
    var tx = p.x - 34 * p.face, ty = p.y + dy;
    var stop = 10.0;
    if (t != null) {
      tx = t.x;
      ty = t.y;
      stop = melee ? s.basicRange * 0.8 + t.radius : s.basicRange * 0.85;
    }
    final d = _dist(c.x, c.y, tx, ty);
    if (_dist(c.x, c.y, p.x, p.y) > 650) {
      c.x = p.x - 34 * p.face;
      c.y = p.y + dy;
      c.moving = false;
    } else if (d > stop + 2) {
      // Not just > stop: having stepped to exactly [stop], rounding can
      // leave d a hair over it, and a step of ~0 kept them "running" in
      // one frozen stride (plain to see on a painted sprite).
      final sp = math.min(d - stop, math.max(st.move, 200.0) * 1.1 * dt);
      c.x += (tx - c.x) / d * sp;
      c.y += (ty - c.y) / d * sp;
      if ((tx - c.x).abs() > 2) c.face = (tx - c.x).sign;
      c.walk += sp / 22;
      c.moving = true;
    } else {
      c.moving = false;
    }
    c.x = c.x.clamp(40, width - 40);
    c.y = c.y.clamp(60, height - 40);
    if (t == null) return;
    if ((t.x - c.x).abs() > 2) c.face = (t.x - c.x).sign;
    final dist = _dist(c.x, c.y, t.x, t.y);
    if (time >= c.next && _companionSkill(c, t, dist)) return;
    if (c.cd > 0 || dist > stop + 12) return;
    c.cd = companionHitCd;
    c.attackAnim = 1;
    final ang = math.atan2(t.y - c.y, t.x - c.x);
    final pw = c.hitMul;
    if (melee) {
      fx.add(Fx(s.basicFx, c.x, c.y, life: 0.22, angle: ang, radius: s.basicRange + 10, spread: 1.6));
      for (final m in mobs) {
        if (m.alive && _inArcFrom(c.x, c.y, m, ang, s.basicRange + m.radius, 1.6)) {
          _hitMob(m, pw, as: c.hanh);
        }
      }
    } else {
      _fireFrom(c, ang, 560, s.basicRange + 30, 14, s.basicFx, pw);
    }
  }

  /// Casts one of [c]'s ready skills at [t] (some help the hero instead);
  /// false when none suits right now.
  bool _companionSkill(CompanionActor c, Mob t, double dist) {
    final s = c.sect;
    final p = player;
    final hp = p.hp / p.maxHp;
    final hurt = time - p.lastHurt < 3;
    final crowd = _countNearAt(c.x, c.y, 200);
    final ready = <int>[];
    companionSkillBond.forEach((i, need) {
      if (c.bond < need || i >= s.skills.length || time < c.skillCd[i]) return;
      final k = s.skills[i];
      final ok = switch (k.kind) {
        SkillKind.passive => false,
        SkillKind.heal => hp < 0.6,
        SkillKind.guard || SkillKind.shield => hurt && hp < 0.85,
        SkillKind.nova || SkillKind.aura => dist < k.radius + t.radius && (crowd >= 2 || t.big),
        _ => dist < math.max(k.range, k.radius) + 30,
      };
      if (ok && (!k.ultimate || crowd >= 3 || t.big)) ready.add(i);
    });
    if (ready.isEmpty) return false;
    final i = ready.firstWhere((k) => s.skills[k].ultimate, orElse: () => ready[rng.nextInt(ready.length)]);
    final k = s.skills[i];
    final lv = (hero.level ~/ 8).clamp(1, maxSkillLevel);
    // Heals and guards stay at a companion's strength: a much stronger
    // ally must not make the hero unkillable.
    final support = k.kind == SkillKind.heal || k.kind == SkillKind.guard || k.kind == SkillKind.shield;
    final pw = k.powerAt(lv) * (support ? companionSkillMul(c.bond) : c.skillMul);
    final h = c.hanh;
    c.skillCd[i] = time + k.cooldown * companionSkillCd;
    c.next = time + 1.4 + rng.nextDouble();
    c.attackAnim = 1;
    final ang = math.atan2(t.y - c.y, t.x - c.x);
    _sfx(k.fx);
    if (k.ultimate) events.add(GameEvent(EvKind.notice, text: '${c.def != null || (c.ally?.bot ?? false) ? tr(c.name) : c.name}: ${tr(k.name)}!', color: h.color));
    void hit(Mob m, double power) => _hitMob(m, power,
        skill: true,
        status: k.status,
        statusPower: k.statusPower,
        statusTime: k.statusTime,
        // A companion pushes: its pull would drag monsters onto the hero.
        knock: k.knock < 0 ? laHanPush : k.knock,
        as: h);
    void hitAround(double x, double y, double r, double power) {
      for (final m in mobs) {
        if (m.alive && _d2(m.x, m.y, x, y) < _sq(r + m.radius)) hit(m, power);
      }
    }

    Zone zone(double x, double y, double delay, int ticks) => Zone(
          fromHero: true,
          x: x,
          y: y,
          r: k.radius,
          delay: delay,
          ticks: ticks,
          interval: ticks > 1 ? k.duration / ticks : 0,
          power: pw,
          fx: k.fx,
          status: k.status,
          statusPower: k.statusPower,
          statusTime: k.statusTime,
          knock: k.knock,
          hanh: h,
        );

    switch (k.kind) {
      case SkillKind.arc:
        fx.add(Fx(k.fx, c.x, c.y, life: 0.3, angle: ang, radius: k.range, spread: k.spread));
        for (final m in mobs) {
          if (m.alive && _inArcFrom(c.x, c.y, m, ang, k.range + m.radius, k.spread)) hit(m, pw);
        }
      case SkillKind.nova:
        fx.add(Fx(k.fx, c.x, c.y, life: k.ultimate ? 1.0 : 0.55, radius: k.radius));
        hitAround(c.x, c.y, k.radius, pw);
      case SkillKind.aura:
        fx.add(Fx(k.fx, c.x, c.y, life: 1.2, radius: k.radius));
        hitAround(c.x, c.y, k.radius, pw * math.min(4, k.ticks) * 0.5);
      case SkillKind.projectile || SkillKind.radial:
        final n = math.max(1, k.count);
        final volley = <int, int>{};
        for (var j = 0; j < n; j++) {
          final a = k.kind == SkillKind.radial
              ? ang + math.pi * 2 * j / n
              : (n == 1 ? ang : ang - k.spread / 2 + k.spread * j / (n - 1));
          _fireFrom(c, a, 600, k.range, k.radius > 0 ? k.radius : 16, k.fx, pw,
              pierce: k.pierce,
              status: k.status,
              statusPower: k.statusPower,
              statusTime: k.statusTime,
              skill: true,
              knock: k.knock,
              volley: volley);
        }
      case SkillKind.ground:
        zones.add(zone(t.x, t.y, k.delay, k.ticks));
      case SkillKind.line:
        for (var j = 0; j < k.count; j++) {
          final dd = k.range * (j + 1) / k.count;
          zones.add(zone(c.x + math.cos(ang) * dd, c.y + math.sin(ang) * dd, 0.06 + j * 0.07, 1));
        }
      case SkillKind.dash:
        final go = math.max(0.0, math.min(k.range, dist - t.radius));
        fx.add(Fx(k.fx, c.x, c.y, life: 0.45, angle: ang, radius: go,
            x2: c.x + math.cos(ang) * go, y2: c.y + math.sin(ang) * go));
        c.x += math.cos(ang) * go;
        c.y += math.sin(ang) * go;
        hitAround(c.x, c.y, k.radius + 20, pw);
      case SkillKind.heal:
        final amount = pw * p.maxHp;
        p.hp = math.min(p.maxHp, p.hp + amount);
        _text(p.x, p.y - 60, '+${amount.round()}', 0xFF7CF08A, big: true);
        fx.add(Fx(k.fx, p.x, p.y, life: 1.0, onHero: true));
      case SkillKind.guard:
        // Never weakens a stronger guard of the hero's own.
        if (time >= p.guardUntil || p.guardPct <= pw) {
          p.guardPct = math.min(0.4, pw);
          p.guardUntil = time + k.duration;
        }
        fx.add(Fx(k.fx, p.x, p.y, life: k.duration, onHero: true));
      case SkillKind.shield:
        p.shield = math.max(p.shield, pw * p.maxHp);
        p.shieldUntil = math.max(p.shieldUntil, time + k.duration);
        fx.add(Fx(k.fx, p.x, p.y, life: k.duration, onHero: true));
      case SkillKind.passive:
        break;
    }
    return true;
  }

  void _fireFrom(CompanionActor c, double ang, double speed, double maxDist, double radius, String kind,
      double power,
      {bool pierce = false,
      Status status = Status.none,
      double statusPower = 0,
      double statusTime = 0,
      bool skill = false,
      double knock = 0,
      Map<int, int>? volley}) {
    projs.add(Proj(
      fromHero: true,
      x: c.x + math.cos(ang) * 20,
      y: c.y - 26 + math.sin(ang) * 20,
      vx: math.cos(ang) * speed,
      vy: math.sin(ang) * speed,
      maxDist: maxDist,
      radius: radius,
      fx: kind,
      power: power,
      pierce: pierce,
      status: status,
      statusPower: statusPower,
      statusTime: statusTime,
      skill: skill,
      knock: knock,
      hanh: c.hanh,
      volley: volley,
    ));
  }

  // ------------------------------------------------------------ setup

  void _buildCamps() {
    final r = math.Random(map.id.hashCode);
    final points = <List<double>>[];
    var tries = 0;
    while (points.length < 13 && tries < 2000) {
      tries++;
      final x = 600 + r.nextDouble() * (width - 1000);
      final y = 220 + r.nextDouble() * (height - 440);
      if (points.any((p) => _d2(p[0], p[1], x, y) < 400 * 400)) continue;
      points.add([x, y]);
    }
    points.sort((a, b) => a[0].compareTo(b[0]));
    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      final frac = ((p[0] - 600) / (width - 1000)).clamp(0.0, 1.0);
      final lv = (map.minLv + (map.maxLv - map.minLv) * frac).round();
      // The map's first monster (the first quest's target) lives near the
      // gate and the toughest one deeper in, with some mixing.
      final kind = (frac * 2.2 + r.nextDouble() * 0.9)
          .floor()
          .clamp(0, map.mobs.length - 1);
      final def = mobById[map.mobs[i < 2 ? 0 : kind]]!;
      final camp = _Camp(p[0], p[1], def, lv, 4 + r.nextInt(3) + map.campExtra);
      _camps.add(camp);
      for (var k = 0; k < camp.count; k++) {
        _spawnInCamp(_camps.length - 1);
      }
    }
    // A boss felled lately is still on its way back (1.24.1).
    final wait = fieldBossWait(hero.fieldBossAt[map.id], GameClock.nowMs(), map.bossRespawn);
    if (wait <= 0) {
      _spawnBoss();
    } else {
      bossRespawnAt = time + wait;
    }
  }

  /// Herb plants of the map's tier, scattered away from the gate.
  final List<HerbNode> herbs = [];

  // Cửu U Ma Vực grows the top tier, as the last map does.
  int get _herbTier => herbTierOfMap(map.rebirths > 0
      ? maps.length - 1
      // Đông Hải grows Ma Giáo's herbs.
      : map.id == dongHaiMap.id
          ? maps.indexWhere((m) => m.id == 'magiao')
          // Tây Vực grows Hỏa Diệm Sơn's.
          : map.id == tayVucMap.id
              ? maps.indexWhere((m) => m.id == 'hoadiem')
              // Miêu Cương grows Hoàng Sa's, Côn Lôn Hoa Sơn's.
              : map.id == mieuCuongMap.id
                  ? maps.indexWhere((m) => m.id == 'hoangsa')
                  : map.id == conLonMap.id
                      ? maps.length - 1
                      : math.max(0, maps.indexOf(map)));

  void _plantHerbs() {
    final r = math.Random(map.id.hashCode ^ 0x5eed);
    for (var i = 0; i < herbNodes; i++) {
      herbs.add(HerbNode(450 + r.nextDouble() * (width - 800), 160 + r.nextDouble() * (height - 320), _herbTier));
    }
    if (debugHerbNear) herbs.add(HerbNode(player.x + 150, player.y - 30, _herbTier));
  }

  /// Screenshot aid for the dev build: a herb plant beside the gate.
  static bool debugHerbNear = false;

  void _updateHerbs() {
    final p = player;
    if (!p.alive) return;
    for (final n in herbs) {
      if (time < n.readyAt || _d2(n.x, n.y, p.x, p.y) > 46 * 46) continue;
      n.readyAt = time + herbRegrow;
      hero.addHerb(n.tier);
      hero.onHerbPicked();
      fx.add(Fx('potionHp', n.x, n.y, life: 0.5));
      events.add(GameEvent(EvKind.loot, text: tr('Hái được {p0}', {'p0': tr(herbNames[n.tier])}), color: herbColors[n.tier]));
      _sfx('loot');
    }
  }

  void _spawnInCamp(int ci) {
    final c = _camps[ci];
    final a = rng.nextDouble() * math.pi * 2;
    final d = rng.nextDouble() * 120;
    final lv = (c.level + rng.nextInt(3) - 1).clamp(map.minLv, map.maxLv);
    final m = Mob(_uid++, c.def, lv, c.x + math.cos(a) * d,
        c.y + math.sin(a) * d)
      ..camp = ci;
    _scale(m, map.mul);
    // At night some come back as Dạ Yêu: tougher, better paid.
    if (night && rng.nextDouble() < nightMobChance) {
      m.nightborn = true;
      m.maxHp *= nightMobHp;
      m.hp = m.maxHp;
      m.atk *= nightMobAtk;
    }
    mobs.add(m);
  }

  /// The bosses this land or fight will bring, their art to be read first.
  List<MobDef> get bossesToCome {
    final d = dungeon;
    if (d == null) return [?mobById[map.boss]];
    if (d.isFair) return [for (final id in lkWeekOf(d.fair).bosses) ?mobById[id]];
    if (d.isWorldBoss) return [?mobById[d.worldBoss]];
    if (d.isBeast) return [?mobById[beastOfWeekNamed(d.beastName).base]];
    if (d.isArena || d.isDummy || !d.boss) return const [];
    return [?mobById[map.boss]];
  }

  void _spawnBoss() {
    final def = mobById[map.boss]!;
    final m = Mob(_uid++, def, map.maxLv, width - 320, height / 2);
    _scale(m, map.mul);
    boss = m;
    mobs.add(m);
  }

  void _spawnWave() {
    final d = dungeon!;
    wave++;
    if (d.isFair) {
      _spawnFair(d);
      return;
    }
    if (wave >= d.waves.length) {
      bossWave = true;
      if (d.isWorldBoss) {
        _spawnWorldBoss(d);
        return;
      }
      if (d.isArena) {
        _spawnRival(d.rival!);
        return;
      }
      if (d.isBeast) {
        _spawnBeast(d);
        return;
      }
      if (d.isDummy) {
        _spawnDummy();
        return;
      }
      // A tower floor without a boss is done once the wave is down.
      if (!d.boss) return;
      final def = mobById[map.boss]!;
      final m = Mob(_uid++, def, d.level + 1, width * 0.72, height / 2)
        ..state = MobState.chase;
      _scale(m, d.mul);
      if (d.isNightmare) {
        m.maxHp *= 1.5;
        m.hp = m.maxHp;
      }
      if (d.isNightmare || d.isMaVuc) _nightmare(m);
      mobs.add(m);
      boss = m;
      introBoss = m;
      events.add(GameEvent(EvKind.boss, text: tr('{defName} xuất hiện!', {'defName': tr(def.name)}),
          color: 0xFFFF6A4A, big: true));
      return;
    }
    events.add(GameEvent(EvKind.wave,
        text: tr('Đợt {p0}/{wavesLength}', {'p0': wave + 1, 'wavesLength': d.waves.length}), big: true));
    _pending = _has(NmAffix.swarm) ? (d.waves[wave] * 1.5).round() : d.waves[wave];
    _pendingT = 0;
  }

  /// Wave monsters still to arrive; they trickle in rather than all at
  /// once, which no low-level ranged hero could survive.
  int _pending = 0;
  double _pendingT = 0;

  void _trickle(double dt) {
    if (_pending <= 0) return;
    _pendingT -= dt;
    if (_pendingT > 0) return;
    _pendingT = 0.3;
    _pending--;
    final d = dungeon!;
    double x, y;
    do {
      x = 80 + rng.nextDouble() * (width - 160);
      y = 80 + rng.nextDouble() * (height - 160);
    } while (_d2(x, y, player.x, player.y) < 300 * 300 ||
        _d2(x, y, player.x, player.y) > 700 * 700);
    final def = mobById[map.mobs[rng.nextInt(map.mobs.length)]]!;
    final m = Mob(_uid++, def, d.level, x, y)..state = MobState.chase;
    m.maxHp *= 1.2;
    m.hp = m.maxHp;
    _scale(m, d.mul);
    _nightmare(m);
    mobs.add(m);
    fx.add(Fx('spark_mob_${def.hanh.name}', x, y - 20, life: 0.4));
  }

  /// Damage dealt to the Boss Thế Giới this run.
  double bossDamage = 0;

  /// Mộc nhân luyện công (1.27.0): the tally, and where the hit being
  /// dealt comes from (an index of [dummyKinds]).
  final DummyReport dummyReport = DummyReport();
  int _hitKind = 0;
  bool _isDummy(Mob m) => m == boss && (dungeon?.isDummy ?? false);

  void _spawnDummy() {
    final def = MobDef(
      id: 'mocnhan',
      name: 'Mộc nhân',
      hanh: hero.hanh, // no ngũ hành edge either way
      body: Body.human,
      c1: 0xFF9A6A3A,
      c2: 0xFF5A3A1A,
      c3: 0xFF3A2410,
      size: 1.3,
      speed: 0,
      atk: 0,
      attackCd: 9999,
      boss: true,
    );
    final m = Mob(_uid++, def, 99, width * 0.62, height / 2);
    m.maxHp = 1e15;
    m.hp = m.maxHp;
    m.atk = 0;
    mobs.add(m);
    boss = m;
  }

  void _endDummy() {
    if (finished) return;
    finished = true;
    finishTime = math.min(time, dungeon!.timeLimit);
    rewardLines = const [];
    events.add(GameEvent(EvKind.cleared, value: 0));
  }

  /// The day's boss: level 99 defence for a fair score, effectively endless
  /// HP, and an attack matched to the hero's level so anyone can last a while.
  void _spawnWorldBoss(DungeonDef d) {
    final def = mobById[d.worldBoss]!;
    final m = Mob(_uid++, def, 99, width * 0.68, height / 2)..state = MobState.chase;
    m.maxHp = 1e13;
    m.hp = m.maxHp;
    m.atk = mobAtkAt(hero.level.clamp(1, 99)) * def.atk * 1.15;
    mobs.add(m);
    boss = m;
    introBoss = m;
    events.add(GameEvent(EvKind.boss, text: tr('{defName} giáng thế!', {'defName': tr(def.name)}), color: 0xFFFF6A4A, big: true));
  }

  /// Luận Kiếm: the next of the week's three bosses, the same for all.
  void _spawnFair(DungeonDef d) {
    final i = wave.clamp(0, lkBosses - 1);
    bossWave = i == lkBosses - 1;
    final def = mobById[lkWeekOf(d.fair).bosses[i]]!;
    final m = Mob(_uid++, def, 99, width * 0.66, height / 2)..state = MobState.chase;
    m.maxHp = mobHpAt(99) * lkHpMul[i] * lkSectHp[hero.hanh.index];
    m.hp = m.maxHp;
    m.atk = mobAtkAt(99) * lkAtkMul[i] * lkSectAtk[hero.hanh.index];
    m.bossCd = 3;
    beastEnraged = false;
    mobs.removeWhere((o) => !o.alive);
    mobs.add(m);
    boss = m;
    introBoss = m;
    events.add(GameEvent(EvKind.boss, text: tr('{defName} xuất hiện!', {'defName': tr(def.name)}), color: 0xFFFF6A4A, big: true));
  }

  /// Hung Thú: the land's beast grown huge, its HP and attack set by the
  /// difficulty.
  bool beastEnraged = false;

  void _spawnBeast(DungeonDef d) {
    final b = beastOfWeekNamed(d.beastName);
    final base = mobById[b.base]!;
    final def = MobDef(
      id: base.id,
      name: b.name,
      hanh: base.hanh,
      body: base.body,
      c1: base.c1,
      c2: base.c2,
      c3: base.c3,
      variant: base.variant,
      size: base.size * 1.45,
      hp: base.hp,
      atk: base.atk,
      def: base.def,
      speed: base.speed,
      ranged: base.ranged,
      range: base.range,
      attackCd: base.attackCd,
      exp: base.exp,
      boss: true,
    );
    final i = d.beast - 1;
    final m = Mob(_uid++, def, 99, width * 0.7, height / 2)..state = MobState.chase;
    // Every beast is as tough as the next, whatever monster it is drawn from.
    m.maxHp = mobHpAt(99) * beastBaseHp * beastHpMul[i];
    m.hp = m.maxHp;
    m.atk = mobAtkAt(99) * beastBaseAtk * beastAtkMul[i];
    m.bossCd = 3;
    mobs.add(m);
    boss = m;
    introBoss = m;
    events.add(GameEvent(EvKind.boss, text: tr('{bName} thức tỉnh!', {'bName': tr(b.name)}), color: 0xFFFF6A4A, big: true));
  }

  /// The beast's blows: a chain of slams after the hero, a ring around
  /// itself, or a rain of strikes over the ground. Every one is shown red
  /// first; berserk, they come quicker.
  void _beastSkill(Mob m, double dt) {
    if (!beastEnraged && m.hp < m.maxHp * beastEnrageAt) {
      beastEnraged = true;
      m.atk *= 1.4;
      m.speedMul = 1.25;
      _shake(10);
      events.add(GameEvent(EvKind.boss, text: tr('{defName} cuồng nộ!', {'defName': tr(m.def.name)}), color: 0xFFFF3A2A, big: true));
    }
    m.bossCd -= dt;
    if (m.bossCd > 0) return;
    m.bossCd = (beastEnraged ? 4.2 : 5.8) + rng.nextDouble() * 1.5;
    final p = player;
    final slam = 'bossSlam_${m.def.hanh.name}';
    void hit(double x, double y, double r, double delay, double pw) => zones.add(Zone(
          fromHero: false,
          x: x.clamp(40, width - 40),
          y: y.clamp(40, height - 40),
          r: r,
          delay: delay,
          ticks: 1,
          interval: 0,
          power: m.atk * pw,
          fx: slam,
        ));
    switch (rng.nextInt(3)) {
      case 0:
        // Three slams: on the hero, then around where they will dodge to.
        hit(p.x, p.y, 110, 1.0, 2.2);
        for (var k = 1; k < 3; k++) {
          final a = rng.nextDouble() * math.pi * 2;
          hit(p.x + math.cos(a) * 130, p.y + math.sin(a) * 100, 110, 1.0 + 0.55 * k, 2.2);
        }
      case 1:
        // A ring round the beast: stand close in or well clear.
        for (var k = 0; k < 10; k++) {
          final a = math.pi * 2 * k / 10;
          hit(m.x + math.cos(a) * 230, m.y + math.sin(a) * 170, 90, 1.3, 2.6);
        }
      default:
        // Strikes rain over the land, one always on the hero.
        hit(p.x, p.y, 100, 1.4, 2.4);
        for (var k = 0; k < 6; k++) {
          hit(80 + rng.nextDouble() * (width - 160), 80 + rng.nextDouble() * (height - 160), 100, 1.2 + rng.nextDouble() * 0.6, 2.4);
        }
    }
    _shake(4);
  }

  // ------------------------------------------------------------ tâm ma

  late final Set<TmAffix> _tmSet = {
    for (final i in dungeon?.tmAffixes ?? const <int>[])
      if (i >= 0 && i < TmAffix.values.length) TmAffix.values[i],
  };

  bool _tm(TmAffix a) => _tmSet.contains(a);

  /// Damage the shadow will hand back (Phản chấn), paid in bursts.
  double _thorns = 0;
  double _thornsAt = 0;
  bool _tmRaged = false;
  double _tmGuardAt = 6;

  /// The shadow's twists, once a frame.
  void _tamMaTick(Mob m, double dt) {
    if (_tm(TmAffix.regen) && m.hp < m.maxHp) m.hp = math.min(m.maxHp, m.hp + m.maxHp * 0.015 * dt);
    if (_tm(TmAffix.guard) && time >= _tmGuardAt) {
      _tmGuardAt = time + 10;
      m.guardUntil = time + 3;
      m.guardPct = 0.6;
      fx.add(Fx('earthShield', m.x, m.y, life: 3, radius: 60));
      _text(m.x, m.y - 80, tr('Hộ thể!'), 0xFFFFD34A, big: true);
    }
    if (_tm(TmAffix.rage) && !_tmRaged && m.hp < m.maxHp * 0.4) {
      _tmRaged = true;
      m.atk *= 1.5;
      m.speedMul = 1.3;
      _shake(8);
      events.add(GameEvent(EvKind.boss, text: tr('Tâm Ma cuồng nộ!'), color: 0xFFFF3A2A, big: true));
    }
    if (_thorns > 0 && time >= _thornsAt) {
      _thornsAt = time + 0.5;
      final t = _thorns;
      _thorns = 0;
      _hurtHero(math.min(t, m.atk * 0.8), m.def.hanh, src: 'thorns');
    }
  }

  /// Walking out of a boss run (Tạm dừng → Về thành, or the app closing)
  /// still pays the damage dealt so far: the run is spent either way.
  void payBossOnLeave() {
    if ((dungeon?.isWorldBoss ?? false) && !finished && bossDamage > 0) _endWorldBoss();
  }

  /// Ends a Boss Thế Giới run (time up or knocked out) and pays for it.
  void _endWorldBoss() {
    if (finished) return;
    finished = true;
    finishTime = math.min(time, dungeon!.timeLimit);
    // Boss phổ (1.31.0): a run that did damage.
    if (bossDamage > 0 && !dungeon!.guild) {
      hero.bossBookNote(dungeon!.golden ? BossKind.golden : BossKind.world, dungeon!.worldBoss);
    }
    rewardLines = dungeon!.golden
        ? hero.goldBossReward(bossDamage.round())
        : dungeon!.guild
            ? hero.guildBossReward(bossDamage.round())
            : hero.worldBossReward(bossDamage.round(), rng);
    events.add(GameEvent(EvKind.cleared, value: 0));
  }

  /// HP potions drunk in this Lôi đài duel.
  int arenaPotsUsed = 0;

  /// The Lôi đài challenger: a hero-shaped boss whose toughness and hits
  /// follow the hero's own, scaled by how their power compares.
  void _spawnRival(ArenaRival r) {
    final def = MobDef(
      id: 'rival',
      name: r.name,
      hanh: r.hanh,
      body: Body.human,
      c1: r.hanh.color,
      c2: 0xFF2A2A2A,
      ranged: sectOf(r.hanh).basic == BasicKind.ranged,
      range: 300,
      speed: r.duelSpeed,
      attackCd: arenaRivalCd,
      boss: true,
    );
    final m = Mob(_uid++, def, hero.level, width * 0.68, height / 2)
      ..state = MobState.chase
      ..rival = r;
    final k = math.pow(r.power / math.max(1, hero.power), 1.2).toDouble();
    m.defense = mobDefAt(hero.level);
    // HP from the hero's own damage output, so an even duel lasts about the
    // same at every level.
    final atkEff = st.atk * (1 + st.crit * (st.critDmg - 1)) * st.aspd * (1 + st.skillDmg * 0.6);
    // Tâm Ma (Ngộ Đạo's kiếp) stays as it was: a trial, not a duel.
    final duel = !dungeon!.isKiep;
    m.maxHp = atkEff * (1 - mitigation(m.defense, hero.level)) * arenaRivalHp * (0.8 + hero.level / 150) * k *
        (duel ? arenaSectHp[hero.hanh.index] : 1);
    m.hp = m.maxHp;
    // Per hit, so that the hero (without potions) lasts [arenaRivalKill]
    // seconds against an even rival with basic hits alone.
    final (cut, sustain) = duel ? _duelSustain() : (0.0, 0.0);
    final perSec = (st.maxHp / arenaRivalKill + sustain * arenaSustainShare) /
        (1 - cut * arenaSustainShare) * k * (duel ? arenaRivalSectDmg[r.hanh.index] : 1);
    const hits = 1 / arenaRivalCd;
    m.atk = perSec / hits / (1 - mitigation(st.def, hero.level));
    mobs.add(m);
    boss = m;
    introBoss = m;
    events.add(GameEvent(EvKind.boss, text: dungeon!.isKiep ? tr('Tâm ma hiện hình!') : tr('{rName} lên lôi đài!', {'rName': r.bot ? tr(r.name) : r.name}), color: 0xFFFF6A4A, big: true));
  }

  /// The hero's defensive skills over a duel: the share of damage their
  /// guard takes off on average, and the HP per second their shield and
  /// heal are worth (each at its cooldown, as autopilot casts them).
  (double, double) _duelSustain() {
    var cut = 0.0, sustain = 0.0;
    for (var i = 0; i < skills.length; i++) {
      final s = skills[i];
      final lv = hero.skillLv[i];
      if (lv <= 0 || s.isPassive) continue;
      final cd = math.max(1.0, s.cooldown * (1 - st.cdr));
      final pw = s.powerAt(lv);
      switch (s.kind) {
        case SkillKind.guard:
          cut += math.min(0.7, pw) * math.min(1.0, s.duration / cd);
        case SkillKind.shield:
          sustain += pw * st.maxHp / cd;
        case SkillKind.heal:
          sustain += 2 * pw * st.maxHp / cd;
        default:
          break;
      }
    }
    return (math.min(0.7, cut), sustain);
  }

  void _endArena(bool won) {
    if (finished) return;
    finished = true;
    finishTime = math.min(time, dungeon!.timeLimit);
    final d = dungeon!;
    rewardLines = d.trial
        ? hero.sectTrialResult(won)
        : d.isKiep
        ? hero.kiepResult(won)
        : d.war
        ? hero.warResult(won, d.rival!)
        : d.spar
        ? hero.sparResult(won)
        : d.daiHoi
            ? hero.daiHoiResult(won)
            : d.isTamMa
                ? hero.tamMaResult(won, d.tamMa, rng)
                : hero.arenaResult(won, d.rival!);
    events.add(won ? GameEvent(EvKind.cleared, value: 1) : GameEvent(EvKind.failed, text: tr('Thua trận')));
  }

  /// Tower floors past level 99 make monsters tougher instead.
  void _scale(Mob m, double mul) {
    if (mul == 1) return;
    m.maxHp *= mul;
    m.hp = m.maxHp;
    m.atk *= mul;
  }

  // ------------------------------------------------------------ tàng bảo đồ

  /// The marked dig spot, if it is on this field map.
  TbdSpot? get digSpot {
    final s = hero.tbdSpot;
    return mode == WorldMode.field && s != null && s.mapId == map.id ? s : null;
  }

  // Not on a festival land: it closes, and the spot with it.
  bool get canReadMap => mode == WorldMode.field && !isFestMap(map) && hero.tbdMaps > 0 && hero.tbdSpot == null;

  final Set<int> _ambush = {};
  double _ambushX = 0, _ambushY = 0;

  /// Dev build: what the next dig turns up, and a spot marked beside the
  /// gate.
  static TbdOutcome? debugTbd;
  static bool debugTbdNear = false;

  /// Reads a Tàng Bảo Đồ: marks a spot well away from the hero.
  void readTreasureMap() {
    if (!canReadMap) return;
    final p = player;
    var x = 0.0, y = 0.0;
    for (var i = 0; i < 300; i++) {
      x = 300 + rng.nextDouble() * (width - 600);
      y = 220 + rng.nextDouble() * (height - 440);
      final far = _d2(x, y, p.x, p.y) >= tbdMinDistance * tbdMinDistance;
      final dry = !hasPond || _d2(x, y, pondX, pondY) > 320 * 320;
      if (far && dry) break;
    }
    if (debugTbdNear) {
      x = p.x + 220;
      y = p.y;
    }
    hero.tbdMaps--;
    hero.tbdSpot = TbdSpot(map.id, x, y);
    _sfx('loot');
    events.add(GameEvent(EvKind.notice,
        text: tr('Tàng Bảo Đồ chỉ về phía {p0}: tìm dấu X trên bản đồ nhỏ', {'p0': compassWord(p.x, p.y, x, y)}),
        color: 0xFFFFD34A, big: true));
  }

  void _updateDig() {
    if (_ambush.isNotEmpty && !mobs.any((m) => _ambush.contains(m.uid) && m.alive)) {
      _ambush.clear();
      _tbdChest(_ambushX, _ambushY, math.min(hero.level, map.maxLv));
      events.add(GameEvent(EvKind.wave, text: tr('Đã dẹp phục binh, rương báu là của bạn!'), color: 0xFFFFD34A, big: true));
    }
    final s = digSpot;
    final p = player;
    if (s == null || !p.alive || _d2(s.x, s.y, p.x, p.y) > tbdDigRadius * tbdDigRadius) return;
    hero.tbdSpot = null;
    final lv = math.min(hero.level, map.maxLv);
    final o = debugTbd ?? rollTbd(rng);
    fx.add(Fx('quake', s.x, s.y, life: 0.6, radius: 90));
    _shake(5);
    switch (o) {
      case TbdOutcome.chest:
        _tbdChest(s.x, s.y, lv);
      case TbdOutcome.portal:
        _tbdChest(s.x, s.y, lv);
        hero.tbdPortal(vnDayKey());
        fx.add(Fx('buddha', s.x, s.y, life: 1, radius: 200));
        events.add(GameEvent(EvKind.wave,
            text: tr('Cổng Bí cảnh hé mở! +1 lượt thám hiểm hôm nay'), color: 0xFF8CE0C8, big: true));
      case TbdOutcome.ambush:
        _ambushX = s.x;
        _ambushY = s.y;
        for (var i = 0; i < tbdAmbushSize; i++) {
          final a = i * math.pi * 2 / tbdAmbushSize + rng.nextDouble() * 0.5;
          final def = mobById[map.mobs[rng.nextInt(map.mobs.length)]]!;
          final m = Mob(_uid++, def, lv, (s.x + math.cos(a) * 220).clamp(60.0, width - 60),
              (s.y + math.sin(a) * 160).clamp(80.0, height - 60))
            ..state = MobState.chase;
          _scale(m, map.mul);
          _ambush.add(m.uid);
          mobs.add(m);
          fx.add(Fx('spark_mob_${def.hanh.name}', m.x, m.y - 20, life: 0.4));
        }
        events.add(GameEvent(EvKind.boss, text: tr('Phục binh! Hạ hết để lấy rương'), color: 0xFFFF6A4A, big: true));
      case TbdOutcome.guardian:
        final def = mobById[map.mobs.last]!;
        final m = Mob(_uid++, def, lv + 1, s.x + 60, s.y)
          ..eliteKey = 'tbd_guard'
          ..eliteName = tr('Hộ Bảo Tinh Anh')
          ..state = MobState.chase;
        m.maxHp *= 8 * map.mul;
        m.hp = m.maxHp;
        m.atk *= 1.4 * map.mul;
        mobs.add(m);
        events.add(GameEvent(EvKind.boss, text: tr('Hộ Bảo Tinh Anh trỗi dậy canh giữ kho báu!'), color: 0xFFFF6A4A, big: true));
    }
  }

  void _tbdChest(double x, double y, int lv) {
    final g = hero.tbdChestGold(lv);
    double j() => (rng.nextDouble() - 0.5) * 80;
    drops.add(Drop(x + j(), y + 30 + j() / 2,
        item: makeItem(
          slot: Slot.values[rng.nextInt(Slot.values.length)],
          level: math.min(maxLevel, lv),
          rarity: rollRarity(rng, boss: true),
          sect: sect,
          rng: rng,
        )));
    if (rng.nextDouble() < 0.5) {
      drops.add(Drop(x + j(), y + 30, gem: Gem(Hanh.values[rng.nextInt(5)], dropTier(lv, boss: true))));
    }
    hero.addHerb(_herbTier, 2);
    // A page of this land's Ký sự, now and then.
    final land = realms.where((r) => r.mapId == map.id).firstOrNull;
    if (land != null && rng.nextDouble() < loreTreasureChance) _lore(land.id);
    fx.add(Fx('buddha', x, y, life: 0.6, radius: 90));
    _sfx('loot');
    events.add(GameEvent(EvKind.loot, text: tr('Đào được rương báu: +{g} lượng', {'g': g}), color: 0xFFFFD34A));
  }

  // ------------------------------------------------------------ kỳ ngộ

  /// Dev build: the kind every field kill turns up (today's cap still holds).
  static KyNgo? debugKy;

  /// A fight to bring on at the next field update.
  KyNgo? _kyPending;

  /// A chance meeting off a field kill at (x, y): paid at once, or a fight.
  void _kyNgo(KyNgo k, double x, double y) {
    final lv = math.min(hero.level, map.maxLv);
    fx.add(Fx('buddha', x, y, life: 0.8, radius: 120));
    _sfx('loot');
    final lines = hero.payKy(k, rng, herbTier: _herbTier);
    switch (k) {
      case KyNgo.ruongCo:
        double j() => (rng.nextDouble() - 0.5) * 80;
        drops.add(Drop(x + j(), y + 30,
            item: makeItem(
              slot: Slot.values[rng.nextInt(Slot.values.length)],
              level: math.min(maxLevel, lv),
              rarity: rollRarity(rng, boss: true),
              sect: sect,
              rng: rng,
            )));
        drops.add(Drop(x + j(), y + 30, gem: Gem(Hanh.values[rng.nextInt(5)], dropTier(lv, boss: true))));
      case KyNgo.tienChi:
        fx.add(Fx('buddha', player.x, player.y, life: 1, radius: 200));
      case KyNgo.caoThu || KyNgo.maDau:
        // Not now: a kill can land while the mobs are being looped over.
        _kyPending = k;
      default:
    }
    events.add(GameEvent(EvKind.wave, text: tr('Kỳ ngộ · {kLabel}', {'kLabel': tr(k.label)}), color: 0xFFFFD34A, big: true));
    final say = [...lines, ...hero.kyTitles()];
    if (say.isNotEmpty) events.add(GameEvent(EvKind.loot, text: say.join(' · '), color: 0xFFFFE8A0));
    if (k == KyNgo.caoThu || k == KyNgo.maDau) {
      events.add(GameEvent(EvKind.boss, text: tr(k.desc), color: 0xFFFF6A4A, big: true));
    }
  }

  void _kySpawn(KyNgo k, int lv) {
    final p = player;
    final a = rng.nextDouble() * math.pi * 2;
    final x = (p.x + math.cos(a) * 320).clamp(80.0, width - 80);
    final y = (p.y + math.sin(a) * 220).clamp(100.0, height - 80);
    final maDau = k == KyNgo.maDau;
    final def = mobById[map.mobs.last]!;
    final m = Mob(_uid++, def, lv + (maDau ? 2 : 1), x, y)
      ..eliteKey = maDau ? kyMaDauKey : kyCaoThuKey
      ..eliteName = maDau ? kyMaDauName : kyCaoThuName
      ..state = MobState.chase;
    m.maxHp *= (maDau ? 14 : 9) * map.mul;
    m.hp = m.maxHp;
    m.atk *= (maDau ? 1.6 : 1.4) * map.mul;
    mobs.add(m);
    fx.add(Fx('quake', x, y, life: 0.6, radius: 90));
    if (!maDau) return;
    for (var i = 0; i < kyMaDauMinions; i++) {
      final b = i * math.pi * 2 / kyMaDauMinions;
      final d = mobById[map.mobs[rng.nextInt(map.mobs.length)]]!;
      final n = Mob(_uid++, d, lv, (x + math.cos(b) * 110).clamp(60.0, width - 60),
          (y + math.sin(b) * 80).clamp(80.0, height - 60))
        ..state = MobState.chase;
      _scale(n, map.mul);
      mobs.add(n);
      fx.add(Fx('spark_mob_${d.hanh.name}', n.x, n.y - 20, life: 0.4));
    }
    _shake(5);
  }

  /// The challenger or the ma đầu beaten: Sử thi pieces, a better gem,
  /// Tinh Hoa, and from the ma đầu now and then a Mảnh Hoàng Kim.
  void _kyWon(Mob m) {
    final maDau = m.eliteKey == kyMaDauKey;
    final k = maDau ? KyNgo.maDau : KyNgo.caoThu;
    final lv = math.min(maxLevel, m.level);
    for (var i = 0; i < (maDau ? 2 : 1); i++) {
      drops.add(Drop(m.x + 30 - 60.0 * i, m.y,
          item: makeItem(
            slot: Slot.values[rng.nextInt(Slot.values.length)],
            level: lv,
            rarity: Rarity.epic,
            sect: sect,
            rng: rng,
          )));
    }
    drops.add(Drop(m.x, m.y + 30, gem: Gem(m.def.hanh, math.min(maxDropTier, dropTier(lv, boss: true) + 1))));
    final lines = <String>[tr('Đã hạ {eliteName}!', {'eliteName': m.eliteName})];
    final ess = hero.kyFightEssence(k);
    if (ess > 0) lines.add(tr('+{ess} Tinh Hoa', {'ess': ess}));
    if (maDau && lv >= bossShardLevel && rng.nextDouble() < kyMaDauShardChance) {
      hero.goldShards++;
      lines.add(tr('+1 Mảnh Hoàng Kim'));
    }
    events.add(GameEvent(EvKind.wave, text: lines.join(' · '), color: 0xFFFFD34A, big: true));
  }

  // ------------------------------------------------------------ bí cảnh

  /// This run's bí cảnh (null outside one).
  RealmLayout? realm;

  /// Fog cells uncovered (row by row), and how many.
  late final List<bool> fog = List.filled(fogCols * fogRows, false);
  int fogOpen = 0;

  double get explored => fogOpen / fog.length;

  bool revealedAt(double x, double y) {
    final c = (x / fogCell).floor().clamp(0, fogCols - 1);
    final r = (y / fogCell).floor().clamp(0, fogRows - 1);
    return fog[r * fogCols + c];
  }

  final Set<RealmBuff> realmBuffs = {};
  int chestsOpened = 0, pillarsLit = 0, captivesFreed = 0;
  bool get lairOpen => pillarsLit >= realmPillars;

  double _fogCheck = 0;
  double _nagAt = 0;
  double _realmEndAt = -1;

  void _buildRealm(int seed) {
    final d = dungeon!;
    final lay = RealmLayout.generate(seed, kinds: map.mobs.length, force: debugRealmEvent);
    realm = lay;
    // No tree may stand on a chest or a shrine.
    scenery.props.removeWhere((pr) => lay.pois.any((o) =>
        _d2(o.x, o.y, pr.x, pr.y) < (o.kind == PoiKind.lair ? 200 * 200 : 90 * 90)));
    for (final c in lay.camps) {
      _camps.add(_Camp(c.x, c.y, mobById[map.mobs[c.kind]]!, d.level, c.count));
      for (var k = 0; k < c.count; k++) {
        _spawnInCamp(_camps.length - 1);
      }
    }
    // Each trận nhãn has its Hộ Trận Sứ, a tinh anh of the land.
    for (final p in lay.of(PoiKind.pillar)) {
      final def = mobById[map.mobs[rng.nextInt(map.mobs.length)]]!;
      final m = Mob(_uid++, def, d.level + 1, p.x + 80, p.y + 20)
        ..eliteKey = 'realm_guard'
        ..eliteName = tr('Hộ Trận Sứ');
      m.maxHp *= 6;
      m.hp = m.maxHp;
      m.atk *= 1.4;
      p.guard = m.uid;
      mobs.add(m);
    }
    _plantHerbs();
    // Screenshot aids for the dev build.
    for (final p in lay.of(PoiKind.pillar).take(debugRealmLit)) {
      mobs.removeWhere((m) => m.uid == p.guard);
      p.done = true;
      pillarsLit++;
    }
    if (lairOpen) _openLair();
    if (debugRealmWin && boss != null) {
      boss!.hp = 0;
      _realmEndAt = 0.5;
    }
    if (debugRealmNear.isNotEmpty) {
      final o = lay.pois.firstWhere((o) => o.kind.name == debugRealmNear, orElse: () => lay.lair);
      player
        ..x = o.x - 150
        ..y = o.y + 40;
    }
    _reveal();
  }

  /// Dev build: start next to a place of this [PoiKind] name, with this
  /// many trận nhãn already lit.
  static String debugRealmNear = '';
  static int debugRealmLit = 0;
  static bool debugRealmWin = false;
  static RealmEvent? debugRealmEvent;

  void _updateRealm(double dt) {
    final d = dungeon!;
    if (_realmEndAt >= 0) {
      // The master is down: a moment to pick up the spoils.
      if (time >= _realmEndAt) _endRealm();
      return;
    }
    if (time > d.timeLimit) {
      finished = true;
      events.add(GameEvent(EvKind.failed, text: tr('Hết giờ!')));
      return;
    }
    if (time >= _fogCheck) {
      _fogCheck = time + 0.2;
      _reveal();
    }
    _touchPois();
    _realmEvents();
    final b = boss;
    if (b != null && !b.alive) _realmEndAt = time + 2.5;
  }

  bool _eventsTold = false;
  bool _starsFell = false;
  bool _wandererCame = false;
  late final double _starAt = starfallFrom + rng.nextDouble() * (starfallTo - starfallFrom);

  /// Mật thất: whether the hero has read the door, and the levers pulled
  /// in the right order so far.
  bool vaultHintKnown = false;
  int vaultStep = 0;
  Poi? _onLever;

  bool hasEvent(RealmEvent e) => realm?.events.contains(e) ?? false;

  String get vaultHint => realm!.vaultOrder.map((i) => vaultSymbols[i]).join(' → ');

  void _realmEvents() {
    if (!_eventsTold && time > 3) {
      _eventsTold = true;
      events.add(GameEvent(EvKind.notice,
          text: tr('Biến cố: {p0}', {'p0': realm!.events.map((e) => e.label).join(' · ')}), color: 0xFFB8F0E0, big: true));
    }
    if (hasEvent(RealmEvent.starfall) && !_starsFell && time >= _starAt && player.alive) {
      _starsFell = true;
      for (var i = 0; i < starfallChests; i++) {
        final a = rng.nextDouble() * math.pi * 2, r = 250 + rng.nextDouble() * 400;
        final x = (player.x + math.cos(a) * r).clamp(150.0, width - 150);
        final y = (player.y + math.sin(a) * r * 0.75).clamp(180.0, height - 150);
        realm!.pois.add(Poi(PoiKind.star, x, y));
        fx.add(Fx('buddha', x, y, life: 0.7, radius: 70));
      }
      _shake(5);
      events.add(GameEvent(EvKind.wave, text: tr('Mưa sao băng! Nhặt rương sao quanh bạn'), color: 0xFFFFE08A, big: true));
      _pauseAuto();
    }
    if (hasEvent(RealmEvent.wanderer) && !_wandererCame && time >= wandererAt && player.alive) {
      _wandererCame = true;
      final a = rng.nextDouble() * math.pi * 2;
      final x = (player.x + math.cos(a) * 900).clamp(150.0, width - 150);
      final y = (player.y + math.sin(a) * 700).clamp(180.0, height - 150);
      final def = mobById[map.mobs.last]!;
      final m = Mob(_uid++, def, dungeon!.level + 2, x, y)
        ..eliteKey = 'realm_hunter'
        ..eliteName = tr('Ma Đầu Lang Bạt')
        ..state = MobState.chase;
      m.maxHp *= 9;
      m.hp = m.maxHp;
      m.atk *= 1.5;
      mobs.add(m);
      events.add(GameEvent(EvKind.boss, text: tr('Ma Đầu Lang Bạt đang truy đuổi bạn!'), color: 0xFFFF6A4A, big: true));
      _pauseAuto();
    }
    // The thương nhân or the mật thất coming into sight is the player's to
    // deal with.
    for (final o in realm!.pois) {
      if (o.kind != PoiKind.merchant && o.kind != PoiKind.vault) continue;
      if (o.done || _seen.contains(o) || !revealedAt(o.x, o.y)) continue;
      _seen.add(o);
      events.add(GameEvent(EvKind.notice,
          text: o.kind == PoiKind.merchant ? tr('Phát hiện Thương nhân bí ẩn gần đây!') : tr('Phát hiện cửa Mật thất gần đây!'),
          color: 0xFFB8F0E0, big: true));
      _pauseAuto();
    }
  }

  final Set<Poi> _seen = {};

  /// A biến cố hands control back: the autopilot stops for this run until
  /// switched on again (the saved preference is left alone).
  bool pauseAutoOnEvents = true;

  void _pauseAuto() {
    if (!auto || !pauseAutoOnEvents) return;
    auto = false;
    engaged = false;
    events.add(GameEvent(EvKind.loot, text: tr('Biến cố! Đã tắt tự động, hãy tự thao tác'), color: 0xFFFFD34A));
  }

  /// A lever pulled: right in turn lights it, wrong locks them all again.
  void _pullLever(Poi o) {
    final order = realm!.vaultOrder;
    if (o.index == order[vaultStep]) {
      o.done = true;
      vaultStep++;
      fx.add(Fx('buddha', o.x, o.y, life: 0.5, radius: 70));
      _sfx('loot');
      if (vaultStep >= order.length) {
        _openVault();
      } else {
        events.add(GameEvent(EvKind.loot, text: tr('Cơ quan {p0} đã mở ({vaultStep}/3)', {'p0': vaultSymbols[o.index], 'vaultStep': vaultStep}), color: 0xFF9FE8FF));
      }
      return;
    }
    vaultStep = 0;
    for (final l in realm!.of(PoiKind.lever)) {
      l.done = false;
    }
    _shake(4);
    events.add(GameEvent(EvKind.notice,
        text: vaultHintKnown ? tr('Sai thứ tự! Cơ quan khóa lại ({vaultHint})', {'vaultHint': vaultHint}) : tr('Sai thứ tự! Hãy đọc bia khắc trên cửa mật thất'),
        color: 0xFFFF8A7A));
  }

  void _openVault() {
    final v = realm!.of(PoiKind.vault).first;
    v.done = true;
    final lv = dungeon!.level;
    final g = (realmChestGold(lv) * 3 * hero.goldMul).round();
    hero.gold += g;
    double j() => (rng.nextDouble() - 0.5) * 120;
    for (var i = 0; i < 3; i++) {
      drops.add(Drop(v.x + j(), v.y + 50 + j() / 3,
          item: makeItem(
            slot: Slot.values[rng.nextInt(Slot.values.length)],
            level: math.min(maxLevel, lv),
            rarity: i == 0 ? Rarity.epic : rollRarity(rng, boss: true),
            sect: sect,
            rng: rng,
          )));
    }
    drops.add(Drop(v.x + j(), v.y + 50, gem: Gem(Hanh.values[rng.nextInt(5)], math.min(maxDropTier, dropTier(lv, boss: true) + 1))));
    fx.add(Fx('buddha', v.x, v.y, life: 1, radius: 200));
    _lore();
    _shake(6);
    events.add(GameEvent(EvKind.wave, text: tr('Mật thất đã mở! +{g} lượng', {'g': g}), color: 0xFFFFD34A, big: true));
  }

  void _openStar(Poi o) {
    o.done = true;
    final lv = dungeon!.level;
    final g = (realmChestGold(lv) * 0.5 * hero.goldMul).round();
    hero.gold += g;
    if (rng.nextDouble() < 0.35) {
      drops.add(Drop(o.x, o.y + 30, gem: Gem(Hanh.values[rng.nextInt(5)], dropTier(lv))));
    } else {
      drops.add(Drop(o.x, o.y + 30, potion: rng.nextBool() ? 1 : 2));
    }
    fx.add(Fx('buddha', o.x, o.y, life: 0.5, radius: 60));
    _sfx('loot');
    events.add(GameEvent(EvKind.loot, text: tr('Rương sao: +{g} lượng', {'g': g}), color: 0xFFFFE08A));
  }

  void _endRealm() {
    finished = true;
    finishTime = time;
    final stars = realmStarsFor(boss: true, chests: chestsOpened, explored: explored);
    rewardLines = hero.realmReward(dungeon!, stars, rng);
    final page = hero.gainLorePage(realms[dungeon!.realm - 1].id, rng);
    if (page != null) rewardLines = [...rewardLines, page];
    events.add(GameEvent(EvKind.cleared, value: stars.toDouble()));
  }

  /// Lifts the fog around the hero.
  void _reveal() {
    final p = player;
    final c0 = ((p.x - realmSight) / fogCell).floor().clamp(0, fogCols - 1);
    final c1 = ((p.x + realmSight) / fogCell).floor().clamp(0, fogCols - 1);
    final r0 = ((p.y - realmSight) / fogCell).floor().clamp(0, fogRows - 1);
    final r1 = ((p.y + realmSight) / fogCell).floor().clamp(0, fogRows - 1);
    for (var r = r0; r <= r1; r++) {
      for (var c = c0; c <= c1; c++) {
        final i = r * fogCols + c;
        if (fog[i]) continue;
        if (_d2((c + 0.5) * fogCell, (r + 0.5) * fogCell, p.x, p.y) > realmSight * realmSight) continue;
        fog[i] = true;
        fogOpen++;
      }
    }
  }

  void _nag(String text) {
    if (time < _nagAt) return;
    _nagAt = time + 4;
    events.add(GameEvent(EvKind.notice, text: text, color: 0xFFFFD34A));
  }

  /// Chests, trận nhãn, shrines and captives work by walking up to them.
  void _touchPois() {
    final p = player;
    if (!p.alive) return;
    // A lever works on stepping onto it, not on standing there.
    final lever = realm!.of(PoiKind.lever).where((o) => _d2(o.x, o.y, p.x, p.y) <= 64 * 64).firstOrNull;
    if (lever != _onLever) {
      _onLever = lever;
      if (lever != null && !lever.done && vaultStep < 3) _pullLever(lever);
    }
    for (final o in List<Poi>.of(realm!.pois)) {
      if (o.done || o.kind == PoiKind.lair || o.kind == PoiKind.lever) continue;
      if (_d2(o.x, o.y, p.x, p.y) > 64 * 64) continue;
      switch (o.kind) {
        case PoiKind.merchant:
          o.done = true;
          _sfx('loot');
          events.add(GameEvent(EvKind.merchant, text: tr('Thương nhân bí ẩn')));
        case PoiKind.vault:
          if (!vaultHintKnown) {
            vaultHintKnown = true;
            events.add(GameEvent(EvKind.notice, text: tr('Bia khắc trên cửa: {vaultHint}', {'vaultHint': vaultHint}), color: 0xFF9FE8FF, big: true));
          } else {
            _nag(tr('Mở cơ quan theo thứ tự: {vaultHint}', {'vaultHint': vaultHint}));
          }
        case PoiKind.star:
          _openStar(o);
        case PoiKind.lever:
          break;
        case PoiKind.chest:
          _openChest(o);
        case PoiKind.pillar:
          if (mobs.any((m) => m.uid == o.guard && m.alive)) {
            _nag(tr('Hạ Hộ Trận Sứ trước đã'));
            continue;
          }
          o.done = true;
          pillarsLit++;
          fx.add(Fx('buddha', o.x, o.y, life: 0.8, radius: 160));
          _sfx('loot');
          events.add(GameEvent(EvKind.wave,
              text: tr('Trận nhãn {pillarsLit}/{realmPillars} đã sáng', {'pillarsLit': pillarsLit, 'realmPillars': realmPillars}), color: 0xFF9FE8FF, big: true));
          if (lairOpen) _openLair();
        case PoiKind.shrine:
          o.done = true;
          final b = RealmBuff.values[o.index];
          realmBuffs.add(b);
          fx.add(Fx('buddha', o.x, o.y, life: 0.8, radius: 120));
          _sfx('loot');
          if (rng.nextDouble() < loreShrineChance) _lore();
          events.add(GameEvent(EvKind.notice, text: tr('Bia cổ ban phúc: {bLabel}', {'bLabel': tr(b.label)}), color: 0xFF8CE07A, big: true));
        case PoiKind.captive:
          if (mobs.any((m) => m.alive && _d2(m.x, m.y, o.x, o.y) < 240 * 240)) {
            _nag(tr('Quái còn canh giữ, hãy dẹp chúng trước'));
            continue;
          }
          o.done = true;
          captivesFreed++;
          final (who, line) = realmCaptiveLines[o.index];
          _sfx('loot');
          events.add(GameEvent(EvKind.notice, text: '${tr(who)}: “${tr(line)}”', color: 0xFFF3E6C8, big: true));
          if (rng.nextDouble() < loreCaptiveChance) _lore();
          for (final l in hero.realmCaptiveFreed(dungeon!.level)) {
            events.add(GameEvent(EvKind.loot, text: l, color: 0xFFFFD34A));
          }
        case PoiKind.lair:
          break;
      }
    }
  }

  void _openChest(Poi o) {
    o.done = true;
    chestsOpened++;
    final lv = dungeon!.level;
    final g = hero.realmChestOpened(lv);
    double j() => (rng.nextDouble() - 0.5) * 80;
    drops.add(Drop(o.x + j(), o.y + 34 + j() / 2,
        item: makeItem(
          slot: Slot.values[rng.nextInt(Slot.values.length)],
          level: math.min(maxLevel, lv),
          rarity: rollRarity(rng, boss: true),
          sect: sect,
          rng: rng,
        )));
    if (rng.nextDouble() < 0.5) {
      drops.add(Drop(o.x + j(), o.y + 34 + j() / 2, gem: Gem(Hanh.values[rng.nextInt(5)], dropTier(lv, boss: true))));
    }
    if (rng.nextDouble() < 0.3) drops.add(Drop(o.x + j(), o.y + 34 + j() / 2, potion: rng.nextBool() ? 1 : 2));
    hero.addHerb(_herbTier, 2);
    fx.add(Fx('buddha', o.x, o.y, life: 0.6, radius: 90));
    _sfx('loot');
    events.add(GameEvent(EvKind.loot,
        text: tr('Rương báu {chestsOpened}/{realmChests}: +{p0} lượng, +2 {p1}', {'chestsOpened': chestsOpened, 'realmChests': realmChests, 'p0': g.toString(), 'p1': tr(herbNames[_herbTier])}),
        color: 0xFFFFD34A));
  }

  /// A Giang Hồ Ký Sự page of [realmId] (this bí cảnh by default).
  void _lore([String? realmId]) {
    final id = realmId ?? realms[dungeon!.realm - 1].id;
    final line = hero.gainLorePage(id, rng);
    if (line != null) events.add(GameEvent(EvKind.loot, text: line, color: 0xFFB8F0E0));
  }

  /// All three trận nhãn lit: the seal breaks and the master comes out.
  void _openLair() {
    final l = realm!.lair;
    l.done = true;
    final def = mobById[map.boss]!;
    final m = Mob(_uid++, def, dungeon!.level + 2, l.x, l.y);
    m.maxHp *= 1.6;
    m.hp = m.maxHp;
    boss = m;
    mobs.add(m);
    fx.add(Fx('buddha', l.x, l.y, life: 1, radius: 260));
    _shake(8);
    introBoss = m;
    events.add(GameEvent(EvKind.boss,
        text: tr('Phong ấn đã phá! {defName} hiện thân ở phía đông', {'defName': tr(def.name)}), color: 0xFFFF6A4A, big: true));
  }

  /// Where the autopilot heads between fights: the nearest place of
  /// interest in sight, else the master once out, else the nearest fog.
  (double, double)? _realmWaypoint() {
    final p = player;
    (double, double)? best;
    var bd = double.infinity;
    final lay = realm!;
    for (final o in lay.pois) {
      if (o.done || o.kind == PoiKind.lair || !revealedAt(o.x, o.y)) continue;
      // The door first, to read the order; then the levers, in it.
      if (o.kind == PoiKind.vault && vaultHintKnown) continue;
      if (o.kind == PoiKind.lever && (!vaultHintKnown || o.index != lay.vaultOrder[vaultStep])) continue;
      final d = _d2(o.x, o.y, p.x, p.y);
      if (d < bd) {
        bd = d;
        best = (o.x, o.y);
      }
    }
    if (best != null) return best;
    final b = boss;
    if (b != null && b.alive) return (b.x, b.y);
    for (var i = 0; i < fog.length; i++) {
      if (fog[i]) continue;
      final x = (i % fogCols + 0.5) * fogCell, y = (i ~/ fogCols + 0.5) * fogCell;
      final d = _d2(x, y, p.x, p.y);
      if (d < bd) {
        bd = d;
        best = (x.clamp(80.0, width - 80), y.clamp(100.0, height - 80));
      }
    }
    return best;
  }

  // ------------------------------------------------------------ loop

  /// Screenshot aid for the dev build: fire the tuyệt kỹ whenever it is
  /// ready and a monster is close.
  static bool debugUltimate = false;

  double _dayCheck = 0;

  void update(double dt) {
    if (finished) return;
    time += dt;
    if (debugUltimate && sect.skills.length > 6 && ready(6) && _countNear(240) > 0) input.skills.add(6);
    hero.playSeconds += dt;
    if (cues.length > 160) cues.removeRange(0, cues.length - 80);
    if (time - _lastHitAt < 1.5) combatTime += dt;
    // Mệt mỏi: the date is checked now and then, not every frame.
    if (time >= _dayCheck) {
      _dayCheck = time + 30;
      hero.fatigueRoll(vnDayKey());
      final wasNight = night;
      _sky();
      if (night != wasNight) {
        events.add(GameEvent(EvKind.notice,
            text: night ? tr('Màn đêm buông xuống: Dạ Yêu bắt đầu xuất hiện') : tr('Trời đã sáng'),
            color: 0xFFB8C8F0, big: true));
      }
    }
    // Only time on the maps tires (1.13.0): monster EXP is what it cuts.
    if (mode == WorldMode.field) hero.tickFatigue(dt);
    if (hero.tickBuffs(dt)) player.maxHp = st.maxHp;
    hero.tickKyBless(dt);
    if (mode == WorldMode.dungeon) _updateDungeon(dt);
    if (mode == WorldMode.field) {
      _updateField(dt);
      _updateDig();
    }
    if (mode == WorldMode.field || realm != null) _updateHerbs();
    if (player.alive) {
      _updatePlayer(dt);
    }
    for (final m in mobs) {
      _updateMob(m, dt);
    }
    _updateProjs(dt);
    _updateZones(dt);
    _updateDrops(dt);
    _updatePet(dt);
    _updateCompanion(dt);
    _tickDots(player, dt, null);
    // Monsters and zones born mid-loop (a boss's adds, a body bursting).
    mobs.addAll(_newMobs);
    _newMobs.clear();
    zones.addAll(_newZones);
    _newZones.clear();
    for (final f in fx) {
      f.t += dt;
      if (f.onHero) {
        f.x = player.x;
        f.y = player.y;
      }
    }
    fx.removeWhere((f) => f.t >= f.life);
    for (final t in texts) {
      t.t += dt;
    }
    texts.removeWhere((t) => t.t > 1.0);
    if (mode == WorldMode.dungeon) {
      mobs.removeWhere((m) => !m.alive && m.hurt <= 0);
    }
    for (final n in hero.notices) {
      events.add(GameEvent(EvKind.notice, text: n.text, color: n.color,
          big: n.big, cue: n.cue));
    }
    hero.notices.clear();
  }

  double _eliteCheck = 0;
  final Map<String, double> _eliteAgain = {};

  /// Puts each tinh anh a quest or bounty wants on the map, at a camp away
  /// from the hero; a killed one that is still wanted returns after a while.
  void _spawnElites() {
    for (final w in hero.wantedElites(map.id)) {
      if (time < (_eliteAgain[w.key] ?? 0)) continue;
      if (mobs.any((m) => m.eliteKey == w.key && m.alive)) continue;
      final far = _camps.where((c) => _d2(c.x, c.y, player.x, player.y) > 500 * 500).toList();
      final c = far.isEmpty ? _camps[rng.nextInt(_camps.length)] : far[rng.nextInt(far.length)];
      final m = Mob(_uid++, mobById[w.mob]!, w.level, c.x + 50, c.y)
        ..eliteKey = w.key
        ..eliteName = w.name;
      m.maxHp *= w.hpMul;
      m.hp = m.maxHp;
      m.atk *= w.atkMul;
      mobs.add(m);
      events.add(GameEvent(EvKind.boss, text: tr('Tinh anh {wName} xuất hiện!', {'wName': tr(w.name)}), color: 0xFFFFD34A, big: true));
    }
  }

  void _updateField(double dt) {
    final ky = _kyPending;
    if (ky != null && player.alive) {
      _kyPending = null;
      _kySpawn(ky, math.min(hero.level, map.maxLv));
    }
    if (time >= _eliteCheck) {
      _eliteCheck = time + 1;
      _spawnElites();
    }
    // Elites and an ambush do not respawn: clear them once they have faded.
    mobs.removeWhere((m) => (m.elite || (m.camp < 0 && m != boss)) && !m.alive && m.hurt <= 0);
    for (final m in mobs) {
      if (m.alive || m.respawnAt < 0 || time < m.respawnAt) continue;
      if (m == boss) continue;
      // Respawn out of sight so camps do not pop in on top of the hero.
      final c = _camps[m.camp];
      if (_d2(c.x, c.y, player.x, player.y) < 420 * 420) {
        m.respawnAt = time + 3;
        continue;
      }
      m.respawnAt = -2;
    }
    final dead = mobs.where((m) => m.respawnAt == -2).toList();
    for (final m in dead) {
      mobs.remove(m);
      _spawnInCamp(m.camp);
    }
    // Huyết Hải Cấm Địa: the ticket runs down only while inside.
    if (dungeon == null && map.ticketed && !ticketOut) {
      hero.bcLeft = math.max(0, hero.bcLeft - dt);
      if (hero.bcLeft <= 0) {
        ticketOut = true;
        events.add(GameEvent(EvKind.ticketOut, text: tr('Hết thời gian Cấm Địa, trở về thành.'), color: 0xFFFF6A4A, big: true));
      }
    }
    if ((boss == null || !boss!.alive) && bossRespawnAt > 0 &&
        time >= bossRespawnAt) {
      if (boss != null) mobs.remove(boss);
      bossRespawnAt = -1;
      _spawnBoss();
      events.add(GameEvent(EvKind.boss,
          text: tr('{defName} đã xuất hiện ở phía đông!', {'defName': tr(boss!.def.name)}),
          color: 0xFFFF6A4A, big: true));
    }
  }

  void _updateDungeon(double dt) {
    final d = dungeon!;
    if (d.isRealm) {
      _updateRealm(dt);
      return;
    }
    if (d.isWorldBoss && time > d.timeLimit) {
      _endWorldBoss();
      return;
    }
    if (d.isDummy && time > d.timeLimit) {
      _endDummy();
      return;
    }
    if (d.isArena && time > d.timeLimit) {
      _endArena(false);
      return;
    }
    if (time > d.timeLimit && !finished) {
      finished = true;
      events.add(GameEvent(EvKind.failed, text: tr('Hết giờ!')));
      return;
    }
    _trickle(dt);
    final aliveCount = mobs.where((m) => m.alive).length + _pending;
    if (aliveCount == 0) {
      if (bossWave) {
        if (d.isArena) {
          _endArena(true);
          return;
        }
        if (!finished) {
          finished = true;
          finishTime = time;
          // Luận Kiếm pays the real hero (PlayScreen), not the model here.
          if (d.isFair) {
            events.add(GameEvent(EvKind.cleared, value: 3));
            return;
          }
          if (d.isTower) {
            rewardLines = hero.towerReward(d.floor, rng);
            events.add(GameEvent(EvKind.cleared, value: 3));
            return;
          }
          if (d.isMaVuc) {
            rewardLines = hero.maVucReward(d.maVuc, rng);
            events.add(GameEvent(EvKind.cleared, value: 3));
            return;
          }
          if (d.isBeast) {
            rewardLines = hero.beastReward(d.beast, time, rng);
            hero.bossBookNote(BossKind.beast, d.beastName);
            events.add(GameEvent(EvKind.cleared, value: 3));
            return;
          }
          final stars = d.starsFor(time);
          if (d.isNightmare) {
            rewardLines = hero.nightmareReward(d, stars, rng);
            events.add(GameEvent(EvKind.cleared, value: stars.toDouble()));
            return;
          }
          rewardLines = hero.dungeonReward(d, stars, rng);
          hero.onDungeonClear(d.id, stars, rng);
          events.add(GameEvent(EvKind.cleared, value: stars.toDouble()));
        }
        return;
      }
      waveGap -= dt;
      if (waveGap <= 0) {
        waveGap = 2;
        _spawnWave();
      }
    }
  }

  // ------------------------------------------------------------ player

  void _updatePlayer(double dt) {
    final p = player;
    p.maxHp = st.maxHp;
    for (var i = 0; i < p.cd.length; i++) {
      if (p.cd[i] > 0) p.cd[i] -= dt;
    }
    if (p.basicCd > 0) p.basicCd -= dt;
    if (p.potCd > 0) p.potCd -= dt;
    if (p.attackAnim > 0) p.attackAnim = math.max(0, p.attackAnim - dt * 3);
    if (p.hurt > 0) p.hurt -= dt;
    // Regen, faster out of combat.
    final calm = time - p.lastHurt > 5;
    p.hp = math.min(p.maxHp,
        p.hp + st.hpRegen * (calm ? 4 : 1) * dt + _hot(dt) +
            (realmBuffs.contains(RealmBuff.vigor) ? p.maxHp * 0.02 * dt : 0));
    p.mp = math.min(st.maxMp, p.mp + st.mpRegen * (calm ? 2 : 1) * dt);
    if (time > p.shieldUntil) {
      p.shield = 0;
      if (p.shieldBoom > 0) _khienNo();
    }

    if (p.dashT > 0) {
      _stepDash(dt);
      return;
    }
    if (time < p.stunUntil) return;

    final c = input;
    final manual = c.moveX.abs() + c.moveY.abs() > 0.05;
    if (manual) {
      manualUntil = time + 1.2;
      engaged = false;
    }
    final autoOn = auto && !manual && time >= manualUntil;
    if (autoOn) _autopilot();
    // Tân thủ hộ thể: a new hero drinks by themselves when nearly down.
    if (!autoOn && hero.level < newbieShieldLevel && hero.rebirths == 0 && p.hp < p.maxHp * newbieAutoPotion) {
      c.hpPot = true;
    }

    if (c.hpPot) _usePotion(true);
    if (c.mpPot) _usePotion(false);
    c.hpPot = false;
    c.mpPot = false;

    for (final i in c.skills) {
      _cast(i);
    }
    c.skills.clear();

    var mx = c.moveX, my = c.moveY;
    final kiting = autoOn && _kite;
    _kite = false;
    final fight = c.attack || engaged;
    if (!manual && !kiting && (fight || autoOn)) {
      final t = _pickTarget(
          sect.basic == BasicKind.melee ? 260 : sect.basicRange + 60);
      if (t == null) engaged = false;
      if (t != null) {
        target = t;
        final reach = sect.basic == BasicKind.melee
            ? sect.basicRange + t.radius * 0.5
            : sect.basicRange;
        final d = _dist(p.x, p.y, t.x, t.y);
        if (d > reach) {
          mx = (t.x - p.x) / d;
          my = (t.y - p.y) / d;
        } else {
          _aimAt(t.x, t.y);
          _basicAttack(t);
        }
      } else if (c.attack) {
        _basicAttack(null);
      }
    }
    // Đánh khi chạy (1.7.0): steering with the joystick while holding the
    // attack button (or with auto on) hits whatever is already in reach
    // without stopping; the hero just won't walk over to anything.
    Mob? runHit;
    if (manual && (c.attack || auto)) {
      final t = _pickTarget(sect.basic == BasicKind.melee ? 200 : sect.basicRange + 20);
      if (t != null) {
        final reach = sect.basic == BasicKind.melee ? sect.basicRange + t.radius * 0.5 : sect.basicRange;
        if (_dist(p.x, p.y, t.x, t.y) <= reach) {
          target = t;
          runHit = t;
          if (p.basicCd <= 0) {
            _aimAt(t.x, t.y);
            _basicAttack(t);
          }
        }
      }
    }
    if (autoOn && (kiting || (mx == 0 && my == 0)) && (_autoMoveX != 0 || _autoMoveY != 0)) {
      mx = _autoMoveX;
      my = _autoMoveY;
    }
    _autoMoveX = 0;
    _autoMoveY = 0;

    final len = math.sqrt(mx * mx + my * my);
    if (len > 0.05) {
      final sp = st.move * math.min(1, len) * _slowMul(p) * (realmBuffs.contains(RealmBuff.swift) ? 1.3 : 1) *
          (runHit != null ? runAttackMove : 1);
      p.x += mx / len * sp * dt;
      p.y += my / len * sp * dt;
      final back = kiting ? _backFrom : (runHit != null && p.attackAnim > 0 ? runHit : null);
      if (back != null) {
        // Walking backwards: eyes stay on the monster.
        _aimAt(back.x, back.y);
      } else {
        p.aimX = mx / len;
        p.aimY = my / len;
        if (mx.abs() > 0.1) p.face = mx.sign;
      }
      p.walk += dt * sp / 28;
      p.moving = true;
    } else {
      p.moving = false;
    }
    _clamp(p);
    if (hasPond) _pondBank(p);
  }

  double _hot(double dt) {
    if (time > player.hotUntil) return 0;
    return player.hotPerSec * dt;
  }

  void _clamp(Actor a) {
    a.x = a.x.clamp(40, width - 40);
    a.y = a.y.clamp(60, height - 40);
  }

  double _slowMul(Actor a) => time < a.slowUntil ? 1 - a.slowPct : 1;

  void _aimAt(double x, double y) {
    final p = player;
    final d = _dist(p.x, p.y, x, y);
    if (d < 1) return;
    p.aimX = (x - p.x) / d;
    p.aimY = (y - p.y) / d;
    // A monster almost straight above or below doesn't flip the hero round.
    if (p.aimX.abs() > 0.35) p.face = p.aimX.sign;
  }

  Mob? _pickTarget(double range) {
    final p = player;
    if (target != null && target!.alive &&
        _d2(target!.x, target!.y, p.x, p.y) < (range + 80) * (range + 80)) {
      return target;
    }
    Mob? best;
    var bd = range * range;
    for (final m in mobs) {
      if (!m.alive) continue;
      final d = _d2(m.x, m.y, p.x, p.y);
      if (d < bd) {
        bd = d;
        best = m;
      }
    }
    return best;
  }

  void _basicAttack(Mob? t) {
    final p = player;
    if (p.basicCd > 0) return;
    final melee = sect.basic == BasicKind.melee;
    p.basicCd = (melee ? 0.72 : 0.82) / st.aspd;
    p.attackAnim = 1;
    p.skillAnim = false;
    if (melee) {
      final ang = math.atan2(p.aimY, p.aimX);
      fx.add(Fx(sect.basicFx, p.x, p.y, life: 0.22, angle: ang,
          radius: sect.basicRange + 10, spread: 1.6, color: hero.hanh.color));
      var hitAny = false;
      for (final m in mobs) {
        if (!m.alive) continue;
        if (_inArc(m, ang, sect.basicRange + m.radius, 1.6)) {
          _hitMob(m, 1.0);
          hitAny = true;
        }
      }
      _sfx(hitAny ? 'hit' : 'swing');
    } else {
      final ang = t != null
          ? math.atan2(t.y - p.y, t.x - p.x)
          : math.atan2(p.aimY, p.aimX);
      _fire(ang, 560, sect.basicRange + 30, 14, sect.basicFx, 1.1);
      _sfx('shoot');
    }
    _goldBurst(t);
    _divineStrike(t);
  }

  double _burstReady = 0;
  double _divineReady = 0;

  /// Thần binh from level 5: now and then a basic attack calls down Thần
  /// Binh Giáng Thế, the hero's phase burst, on the target.
  void _divineStrike(Mob? t) {
    final lv = hero.divine;
    if (lv < divineStrikeLevel || t == null || !t.alive || time < _divineReady) return;
    if (rng.nextDouble() >= divineStrikeChance) return;
    _divineReady = time + divineStrikeCd;
    final look = goldSets.firstWhere((s) => s.hanh == hero.hanh, orElse: () => goldSets.first);
    zones.add(Zone(
      fromHero: true,
      x: t.x,
      y: t.y,
      r: divineStrikeRadius,
      delay: 0.15,
      ticks: 1,
      interval: 0,
      power: divineStrikePower(lv),
      fx: look.burstFx,
      hanh: hero.hanh,
    ));
    _text(t.x, t.y - 120, tr('Thần Binh Giáng Thế'), divineColor(lv));
  }

  /// A full Hoàng Kim set: now and then a basic attack sets off the set's
  /// phase burst around the target.
  void _goldBurst(Mob? t) {
    if (t == null || !t.alive || time < _burstReady) return;
    final set = fullGoldSet(goldPieces(hero.equip.values));
    if (set == null || rng.nextDouble() >= goldBurstChance) return;
    _burstReady = time + goldBurstCd;
    zones.add(Zone(
      fromHero: true,
      x: t.x,
      y: t.y,
      r: goldBurstRadius,
      delay: 0.15,
      ticks: 1,
      interval: 0,
      power: goldBurstPower,
      fx: set.burstFx,
      hanh: set.hanh,
    ));
    _text(t.x, t.y - 96, tr(set.burst), goldItemColor);
  }

  bool _inArc(Mob m, double ang, double range, double spread) =>
      _inArcFrom(player.x, player.y, m, ang, range, spread);

  bool _inArcFrom(double ox, double oy, Mob m, double ang, double range, double spread) {
    final dx = m.x - ox, dy = m.y - oy;
    final d = math.sqrt(dx * dx + dy * dy);
    if (d > range) return false;
    if (d < m.radius + heroRadius) return true;
    var diff = (math.atan2(dy, dx) - ang).abs() % (math.pi * 2);
    if (diff > math.pi) diff = math.pi * 2 - diff;
    return diff <= spread / 2;
  }

  void _fire(double ang, double speed, double maxDist, double radius,
      String kind, double power,
      {bool pierce = false,
      Status status = Status.none,
      double statusPower = 0,
      double statusTime = 0,
      bool skill = false,
      double knock = 0,
      Map<int, int>? volley,
      Actor? from}) {
    final p = from ?? player;
    projs.add(Proj(
      fromHero: true,
      x: p.x + math.cos(ang) * 20,
      y: p.y - 26 + math.sin(ang) * 20,
      vx: math.cos(ang) * speed,
      vy: math.sin(ang) * speed,
      maxDist: maxDist,
      radius: radius,
      fx: kind,
      power: power,
      pierce: pierce,
      status: status,
      statusPower: statusPower,
      statusTime: statusTime,
      skill: skill,
      knock: knock,
      volley: volley,
    ));
  }

  /// Phi Đao Thuật's fan (after 1.34.0), one angle per missile: past about 150 only
  /// the middle one of three still hit a lone target. The missile nearest the
  /// middle goes for [t]; each other one takes a monster of its own inside
  /// the fan (a little wider), else it closes in on [t] far enough to land.
  /// Not in duels, whose rivals throw the plain fan.
  List<double> _seekAngles(SkillDef s, Mob t, double ang) {
    final p = player;
    final fan = [for (var k = 0; k < s.count; k++) ang - s.spread / 2 + s.spread * k / (s.count - 1)];
    final dt = math.max(1.0, _dist(p.x, p.y, t.x, t.y));
    final r = s.radius > 0 ? s.radius : 16.0;
    final close = math.asin(math.min(1.0, (t.radius + r) * 0.6 / dt));
    final main = (s.count - 1) ~/ 2;
    double off(double a) {
      final d = (a - ang) % (math.pi * 2);
      return d > math.pi ? d - math.pi * 2 : d;
    }

    final free = [
      for (final m in mobs)
        if (m.alive && !identical(m, t) && _dist(p.x, p.y, m.x, m.y) < s.range + m.radius)
          (m, off(math.atan2(m.y - p.y, m.x - p.x))),
    ]..removeWhere((e) => e.$2.abs() > s.spread / 2 + 0.2);
    final out = List<double>.filled(s.count, ang);
    for (var k = 0; k < s.count; k++) {
      final want = off(fan[k]);
      if (k != main && free.isNotEmpty) {
        var b = 0;
        for (var i = 1; i < free.length; i++) {
          if ((free[i].$2 - want).abs() < (free[b].$2 - want).abs()) b = i;
        }
        out[k] = ang + free.removeAt(b).$2;
      } else {
        out[k] = ang + want.clamp(-close, close);
      }
    }
    return out;
  }

  /// Whether skill [i] could fire right now.
  bool ready(int i) {
    final s = skills[i];
    return !s.isPassive &&
        hero.skillLv[i] > 0 &&
        player.cd[i] <= 0 &&
        player.mp >= hero.skillMp(s, hero.skillLv[i]);
  }

  void _cast(int i) {
    if (!ready(i) || !player.alive) return;
    final s = skills[i];
    final lv = hero.skillLv[i];
    final p = player;
    p.mp -= hero.skillMp(s, lv);
    p.cd[i] = s.cooldown * (1 - st.cdr);
    p.attackAnim = 1;
    p.skillAnim = true;
    final pw = s.powerAt(lv);
    final reach = math.max(s.range, s.radius) + 80;
    final t = _pickTarget(reach);
    if (t != null) _aimAt(t.x, t.y);
    final ang = math.atan2(p.aimY, p.aimX);
    _sfx(s.fx);
    _castFlourish(s, lv);
    switch (s.kind) {
      case SkillKind.arc:
        fx.add(Fx(s.fx, p.x, p.y, life: 0.3, angle: ang, radius: s.range,
            spread: s.spread));
        for (final m in mobs) {
          if (m.alive && _inArc(m, ang, s.range + m.radius, s.spread)) {
            _hitSkill(m, s, pw);
          }
        }
      case SkillKind.nova:
        fx.add(Fx(s.fx, p.x, p.y, life: s.ultimate ? 1.0 : 0.55, radius: s.radius));
        if (s.ultimate || s.radius > 200) _shake(6);
        for (final m in mobs) {
          if (m.alive &&
              _d2(m.x, m.y, p.x, p.y) < _sq(s.radius + m.radius)) {
            _hitSkill(m, s, pw);
          }
        }
      case SkillKind.projectile:
        final volley = <int, int>{};
        final seek = s.seek && s.count > 1 && t != null && !(dungeon?.isArena ?? false)
            ? _seekAngles(s, t, ang)
            : null;
        for (var k = 0; k < s.count; k++) {
          final a = seek != null
              ? seek[k]
              : s.count == 1
                  ? ang
                  : ang - s.spread / 2 + s.spread * k / (s.count - 1);
          _fire(a, 600, s.range, s.radius > 0 ? s.radius : 16, s.fx, pw,
              pierce: s.pierce,
              status: s.status,
              statusPower: s.statusPower,
              statusTime: s.statusTime,
              skill: true,
              knock: s.knock,
              volley: volley);
        }
      case SkillKind.radial:
        // Bursts at the target (1.33.0): flung from the hero, a ranged sect
        // had to walk into the crowd for more than a needle or two to land.
        // Boss Thế Giới probe: auto +10..19%, the same as before for a hero
        // standing in the boss; a smaller [volleyExtraShare] would weaken him.
        final volley = <int, int>{};
        for (var k = 0; k < s.count; k++) {
          final a = ang + math.pi * 2 * k / s.count;
          _fire(a, 560, s.range, 16, s.fx, pw,
              from: t,
              pierce: s.pierce,
              status: s.status,
              statusPower: s.statusPower,
              statusTime: s.statusTime,
              skill: true,
              volley: volley);
        }
      case SkillKind.ground:
        double gx, gy;
        if (t != null && _dist(p.x, p.y, t.x, t.y) <= s.range + 60) {
          gx = t.x;
          gy = t.y;
        } else {
          gx = p.x + p.aimX * s.range * 0.6;
          gy = p.y + p.aimY * s.range * 0.6;
        }
        zones.add(Zone(
          fromHero: true,
          x: gx,
          y: gy,
          r: s.radius,
          delay: s.delay,
          ticks: s.ticks,
          interval: s.ticks > 1 ? s.duration / s.ticks : 0,
          power: pw,
          fx: s.fx,
          status: s.status,
          statusPower: s.statusPower,
          statusTime: s.statusTime,
          knock: s.knock,
        ));
      case SkillKind.line:
        for (var k = 0; k < s.count; k++) {
          final d = s.range * (k + 1) / s.count;
          zones.add(Zone(
            fromHero: true,
            x: p.x + math.cos(ang) * d,
            y: p.y + math.sin(ang) * d,
            r: s.radius,
            delay: 0.06 + k * 0.07,
            ticks: 1,
            interval: 0,
            power: pw,
            fx: s.fx,
            status: s.status,
            statusPower: s.statusPower,
            statusTime: s.statusTime,
            tran: s.id == 'tho3',
          ));
        }
      case SkillKind.dash:
        p.dashT = 0.24;
        p.dashVx = math.cos(ang) * s.range / 0.24;
        p.dashVy = math.sin(ang) * s.range / 0.24;
        p.dashHit.clear();
        p.dashSkill = s;
        p.dashLv = lv;
        if (_hoaGuard && !(dungeon?.isArena ?? false)) {
          p.guardPct = hoaDashGuard;
          p.guardUntil = time + hoaDashGuardTime;
        }
        fx.add(Fx(s.fx, p.x, p.y, life: 0.45, angle: ang, radius: s.range,
            x2: p.x + math.cos(ang) * s.range,
            y2: p.y + math.sin(ang) * s.range));
      case SkillKind.aura:
        p.aura = s;
        p.auraLv = lv;
        p.auraInterval = s.duration / s.ticks;
        p.auraUntil = time + s.duration;
        p.auraNext = time;
        fx.add(Fx(s.fx, p.x, p.y, life: s.duration, radius: s.radius,
            onHero: true));
      case SkillKind.guard:
        p.guardPct = math.min(0.7, pw);
        p.guardUntil = time + s.duration;
        if (hero.hanh == Hanh.kim) p.bellUntil = p.guardUntil;
        fx.add(Fx(s.fx, p.x, p.y, life: s.duration, onHero: true));
      case SkillKind.heal:
        final amount = pw * p.maxHp;
        p.hp = math.min(p.maxHp, p.hp + amount);
        p.hotPerSec = amount / s.duration;
        p.hotUntil = time + s.duration;
        _text(p.x, p.y - 60, '+${amount.round()}', 0xFF7CF08A, big: true);
        fx.add(Fx(s.fx, p.x, p.y, life: 1.0, onHero: true));
      case SkillKind.shield:
        p.shield = pw * p.maxHp;
        p.shieldUntil = time + s.duration;
        if (hero.hanh == Hanh.tho) p.shieldBoom = p.shield;
        fx.add(Fx(s.fx, p.x, p.y, life: s.duration, onHero: true));
      case SkillKind.passive:
        break;
    }
  }

  /// 1.32.2 (a review: "skills look monotonous"): every cast draws a seal of
  /// the sect's colour under the hero, grander as the skill levels up, and
  /// the big ones (cooldown 8 s or more, and the tuyệt kỹ) call their name.
  void _castFlourish(SkillDef s, int lv) {
    final p = player;
    final tier = lv >= 15 ? 3 : lv >= 10 ? 2 : lv >= 5 ? 1 : 0;
    final col = hero.hanh.color;
    fx.add(Fx('castSeal', p.x, p.y,
        life: s.ultimate ? 0.9 : 0.6,
        radius: s.ultimate ? 72 : 46 + tier * 4,
        color: col,
        tier: s.ultimate ? 3 : tier,
        onHero: true));
    if (s.ultimate || (s.cooldown >= 8 && time - _lastCallout > 1.2)) {
      _lastCallout = time;
      // One name at a time: a new one replaces the one still floating.
      fx.removeWhere((f) => f.kind == 'callout');
      fx.add(Fx('callout', p.x, p.y,
          life: s.ultimate ? 1.5 : 1.1, color: col, text: tr(s.name), tier: s.ultimate ? 3 : tier, onHero: true));
    }
  }

  /// Phản chấn: Kim Chung Tráo sends a blow back at [m].
  void _phanChan(Mob? m) {
    if (m == null || !m.alive || finished) return;
    final p = player;
    if (time - p.bellSecond >= 1) {
      p.bellSecond = time;
      p.bellHits = 0;
    }
    if (p.bellHits >= phanChanPerSec) return;
    p.bellHits++;
    final atk = math.max(1.0, st.atk);
    if (m.rival != null) {
      _hitMob(m, st.def * phanChanRivalDef / atk);
    } else {
      _hitMob(m, st.def * phanChanDef / atk + phanChanAtk(hero.rebirths), skill: true);
    }
  }

  /// The living monster nearest the hero, within reach of a blow sent back.
  Mob? _nearMob() {
    Mob? best;
    var bd = _sq(600);
    for (final m in mobs) {
      if (!m.alive) continue;
      final d = _d2(m.x, m.y, player.x, player.y);
      if (d < bd) {
        bd = d;
        best = m;
      }
    }
    return best;
  }

  /// Hỏa Thần Hộ Thể learned (see [hoaGuard]).
  bool get _hoaGuard => hero.hanh == Hanh.hoa && hero.skillLv[5] > 0;

  /// Độc Tâm Quyết learned (see [mocPoisonGuard]).
  bool get _mocGuard => mocPoisonGuard > 0 && hero.hanh == Hanh.moc && hero.skillLv[5] > 0;

  bool _burning(Mob m) => m.dots.any((d) => d.kind == Status.burn && d.until > time);

  /// Khiên nổ: Huyền Thổ Quán's shield bursts as it breaks or runs out.
  void _khienNo() {
    final p = player;
    final size = p.shieldBoom;
    p.shieldBoom = 0;
    if (size <= 0 || !p.alive || finished) return;
    fx.add(Fx('quake', p.x, p.y, life: 0.55, radius: khienNoRadius));
    _shake(5);
    _text(p.x, p.y - 74, tr('Khiên nổ!'), Hanh.tho.color, big: true);
    final mult = size * khienNoMul / math.max(1, st.atk);
    for (final m in List<Mob>.of(mobs)) {
      if (m.alive && _d2(m.x, m.y, p.x, p.y) < _sq(khienNoRadius + m.radius)) {
        _hitMob(m, mult, skill: true);
      }
    }
  }

  void _stepDash(double dt) {
    final p = player;
    final step = math.min(dt, p.dashT);
    p.dashT -= step;
    p.x += p.dashVx * step;
    p.y += p.dashVy * step;
    p.moving = true;
    p.walk += dt * 10;
    _clamp(p);
    final s = p.dashSkill!;
    for (final m in mobs) {
      if (!m.alive || p.dashHit.contains(m.uid)) continue;
      if (_d2(m.x, m.y, p.x, p.y) < _sq(s.radius + m.radius)) {
        p.dashHit.add(m.uid);
        _hitSkill(m, s, s.powerAt(p.dashLv));
      }
    }
  }

  void _usePotion(bool hp) {
    final p = player;
    if (p.potCd > 0) return;
    if (hp) {
      if (hero.hpPots <= 0 || p.hp >= p.maxHp) return;
      if (dungeon?.isArena ?? false) {
        if (arenaPotsUsed >= arenaPotions) return;
        arenaPotsUsed++;
      }
      hero.hpPots--;
      final v = p.maxHp * potionHeal;
      p.hp = math.min(p.maxHp, p.hp + v);
      _text(p.x, p.y - 60, '+${v.round()}', 0xFF7CF08A);
      fx.add(Fx('potionHp', p.x, p.y, life: 0.6, onHero: true));
    } else {
      if (hero.mpPots <= 0 || p.mp >= st.maxMp) return;
      hero.mpPots--;
      p.mp = math.min(st.maxMp, p.mp + st.maxMp * potionHeal * 1.4);
      fx.add(Fx('potionMp', p.x, p.y, life: 0.6, onHero: true));
    }
    p.potCd = potionCooldown;
    _sfx('potion');
  }

  // ------------------------------------------------------------ thống kê

  /// This battle as a line of the hero's log.
  RunLog runSummary(RunResult result) {
    final d = dungeon;
    final kind = d == null
        ? 'field'
        : d.isRealm
            ? 'realm'
            : d.isTower
                ? 'tower'
                : d.isWorldBoss
                    ? 'boss'
                    : d.isTamMa
                        ? 'tamma'
                    : d.isKiep
                        ? 'kiep'
                    : d.isMaVuc
                        ? 'mavuc'
                    : d.isBeast || d.isFair
                        ? 'beast'
                    : d.isArena
                        ? (d.daiHoi ? 'daihoi' : 'arena')
                        : d.isNightmare
                            ? 'nightmare'
                            : 'dungeon';
    return RunLog(
      name: d?.name ?? map.name,
      kind: kind,
      sec: time.round(),
      kills: math.max(0, hero.kills - _kills0),
      dmg: dmgDealt,
      bestHit: bestHit,
      dps: combatTime > 0 ? dmgDealt / math.max(combatTime, 5) : 0,
      gold: math.max(0, hero.gold - _gold0),
      levels: math.max(0, hero.level - _level0),
      result: result,
      at: GameClock.nowMs(),
    );
  }

  // ------------------------------------------------------------ autopilot

  AutoConfig get _cfg => hero.autoCfg;

  double _autoMoveX = 0, _autoMoveY = 0;

  /// Backing off this frame: the hero walks backwards, still facing [_backFrom].
  bool _kite = false;
  Mob? _backFrom;
  double _backUntil = 0, _backRestUntil = 0;

  void _backAway(Mob m) {
    final p = player;
    var dx = p.x - m.x, dy = p.y - m.y;
    final d = math.max(1.0, math.sqrt(dx * dx + dy * dy));
    dx /= d;
    dy /= d;
    // Slide along walls instead of pinning against them.
    if ((p.x < 120 && dx < 0) || (p.x > width - 120 && dx > 0)) dx = 0;
    if ((p.y < 140 && dy < 0) || (p.y > height - 120 && dy > 0)) dy = 0;
    if (dx.abs() + dy.abs() < 0.3) {
      // Cornered: run toward the middle of the map.
      dx = (width / 2 - p.x).sign * 0.5;
      dy = (height / 2 - p.y).sign;
    }
    _kite = true;
    _autoMoveX = dx;
    _autoMoveY = dy;
  }

  void _autopilot() {
    final p = player;
    // Potions first.
    if (p.hp < p.maxHp * _cfg.hpPot) input.hpPot = true;
    if (p.mp < st.maxMp * _cfg.mpPot) input.mpPot = true;

    _wanted = hero.wantedMobs();
    final near = _autoTarget();
    if (near != null) target = near;
    var count = 0;
    for (final m in mobs) {
      if (m.alive && _d2(m.x, m.y, p.x, p.y) < 200 * 200) count++;
    }

    // Skills, biggest first; the tuyệt kỹ waits for a crowd or a boss.
    for (final i in const [6, 4, 2, 1, 0]) {
      if (i >= skills.length || !ready(i) || _cfg.skillsOff.contains(i)) continue;
      final s = skills[i];
      if (s.ultimate && _cfg.saveUltimate && _countNear(260) < 3 && !(near?.def.boss ?? false)) continue;
      final use = switch (s.kind) {
        SkillKind.guard || SkillKind.shield =>
          count >= 2 ||
              p.hp < p.maxHp * 0.75 ||
              // Phản chấn is damage on a lone boss too (1.30.1).
              (s.kind == SkillKind.guard && hero.hanh == Hanh.kim && near != null && near.def.boss && near.rival == null &&
                  _dist(p.x, p.y, near.x, near.y) < 300),
        SkillKind.heal => p.hp < p.maxHp * 0.6,
        SkillKind.nova || SkillKind.aura => _countNear(s.radius) >=
            (i >= 4 && !(near?.def.boss ?? false) ? 2 : 1),
        SkillKind.dash => near != null &&
            _dist(p.x, p.y, near.x, near.y) < s.range,
        _ => near != null &&
            _dist(p.x, p.y, near.x, near.y) <
                math.max(s.range, s.radius) + 20,
      };
      if (use) {
        input.skills.add(i);
        break;
      }
    }

    if (near != null) {
      // Ranged heroes back off from a melee monster on their heels, in one
      // committed step while still facing it, then stand and shoot for a
      // while. (Stepping back after every shot made them spin round.)
      if (sect.basic == BasicKind.ranged) {
        final from = _backFrom;
        if (time < _backUntil && from != null && from.alive &&
            _d2(from.x, from.y, p.x, p.y) < autoBackClear * autoBackClear) {
          _backAway(from);
          return;
        }
        if (time >= _backRestUntil) {
          Mob? close;
          var cd = autoBackNear * autoBackNear;
          for (final m in mobs) {
            if (!m.alive || m.def.ranged || m.state != MobState.chase) continue;
            final d = _d2(m.x, m.y, p.x, p.y);
            if (d < cd) {
              cd = d;
              close = m;
            }
          }
          // A boss is faced squarely: no dancing in and out.
          if (close != null && !close.def.boss && (p.basicCd > 0.1 || count >= 2)) {
            _backFrom = close;
            _backUntil = time + autoBackTime;
            _backRestUntil = _backUntil + autoBackRest;
            _backAway(close);
            return;
          }
        }
      }
      // Close in only until the basic attack reaches, then stand there:
      // a ranged hero shoots from afar instead of walking into the monster.
      final reach = sect.basic == BasicKind.melee
          ? sect.basicRange + near.radius * 0.5
          : sect.basicRange - 20;
      if (_dist(p.x, p.y, near.x, near.y) > reach) _walkTo(near.x, near.y);
      return;
    }
    // Pick up loot nearby.
    Drop? loot;
    var ld = 600.0 * 600;
    for (final d in drops) {
      if (d.taken || d.flying) continue;
      final dd = _d2(d.x, d.y, p.x, p.y);
      if (dd < ld) {
        ld = dd;
        loot = d;
      }
    }
    if (loot != null && _cfg.loot) {
      _walkTo(loot.x, loot.y);
      return;
    }
    // Linh thảo grown back nearby, between fights.
    HerbNode? herb;
    var hd = 500.0 * 500;
    for (final n in herbs) {
      if (time < n.readyAt) continue;
      final dd = _d2(n.x, n.y, p.x, p.y);
      if (dd < hd) {
        hd = dd;
        herb = n;
      }
    }
    if (herb != null && _cfg.loot) {
      _walkTo(herb.x, herb.y);
      return;
    }
    // A Tàng Bảo Đồ spot to dig.
    final dig = digSpot;
    if (dig != null) {
      _walkTo(dig.x, dig.y);
      return;
    }
    // In a bí cảnh: on to the next find, or into the fog.
    if (realm != null) {
      final wp = _realmWaypoint();
      if (wp != null) {
        _walkTo(wp.$1, wp.$2);
        return;
      }
    }
    // Head for the nearest living monster, quest targets preferred.
    Mob? best;
    var bd = double.infinity;
    for (final m in mobs) {
      if (!m.alive || _avoid(m)) continue;
      var d = _d2(m.x, m.y, p.x, p.y) * _autoWeight(m, 0.02);
      if (m.level > hero.level + 4) d *= 4;
      if (d < bd) {
        bd = d;
        best = m;
      }
    }
    if (best != null) _walkTo(best.x, best.y);
  }

  /// Whether the autopilot should leave this monster alone for now.
  bool _avoid(Mob m) =>
      m.def.boss &&
      mode == WorldMode.field &&
      m.state != MobState.chase &&
      !_wanted.contains(m.def.id) &&
      hero.level < map.maxLv;

  /// Monster ids the story quest and bounties want, refreshed each
  /// autopilot step.
  Set<String> _wanted = const {};

  bool _isWanted(Mob m) => m.elite || _wanted.contains(m.def.id);

  /// How much nearer than it is a monster counts, by Cài đặt tự đánh:
  /// [wanted] for quest monsters when they come first.
  double _autoWeight(Mob m, double wanted) => switch (_cfg.target) {
        AutoTarget.nearest => 1,
        AutoTarget.quest => _isWanted(m) ? wanted : 1,
        AutoTarget.strong => m.elite || m.def.boss ? 0.05 : _wanted.contains(m.def.id) ? 0.4 : 1,
      };

  /// Nearest worthwhile monster within reach of a fight; ones already
  /// hitting the hero count as closer.
  Mob? _autoTarget() {
    final p = player;
    if (target != null && target!.alive &&
        _d2(target!.x, target!.y, p.x, p.y) < 500 * 500) {
      return target;
    }
    // While a quest's or bounty's monsters live on this map, only they and
    // whatever is already attacking count: the autopilot does the quest.
    final hunt = _cfg.target == AutoTarget.quest && mobs.any((m) => m.alive && _isWanted(m));
    Mob? best;
    var bd = 600.0 * 600;
    for (final m in mobs) {
      if (!m.alive || _avoid(m)) continue;
      if (hunt && !_isWanted(m) && m.state != MobState.chase) continue;
      var d = _d2(m.x, m.y, p.x, p.y) * _autoWeight(m, 1);
      if (m.state == MobState.chase) d *= 0.5;
      if (d < bd) {
        bd = d;
        best = m;
      }
    }
    return best;
  }


  int _countNear(double r) => _countNearAt(player.x, player.y, r);

  int _countNearAt(double x, double y, double r) {
    var n = 0;
    for (final m in mobs) {
      if (m.alive && _d2(m.x, m.y, x, y) < _sq(r + m.radius - 10)) n++;
    }
    return n;
  }

  void _walkTo(double x, double y) {
    final d = _dist(player.x, player.y, x, y);
    if (d < 4) return;
    _autoMoveX = (x - player.x) / d;
    _autoMoveY = (y - player.y) / d;
  }

  // ------------------------------------------------------------ damage

  void _hitSkill(Mob m, SkillDef s, double pw) {
    if (s.knock < 0) {
      // La Hán Trận: pull and stun, or the old push when the player chose it.
      final push = _cfg.laHanPush;
      final stun = !push && m.rival == null && (s.status == Status.none || s.status == Status.stun);
      _hitMob(m, pw,
          skill: true,
          status: stun ? Status.stun : s.status,
          statusPower: s.statusPower,
          statusTime: stun ? math.max(laHanStun, s.statusTime) : s.statusTime,
          knock: push ? laHanPush : s.knock);
      return;
    }
    _hitMob(m, pw,
        skill: true,
        status: s.status,
        statusPower: s.statusPower,
        statusTime: s.statusTime,
        knock: s.knock);
  }

  void _hitMob(Mob m, double mult,
      {bool skill = false,
      Status status = Status.none,
      double statusPower = 0,
      double statusTime = 0,
      double knock = 0,
      Hanh? as}) {
    if (!m.alive) return;
    var dmg = st.atk * mult * (skill ? 1 + st.skillDmg : 1);
    if (realmBuffs.contains(RealmBuff.power)) dmg *= 1.25;
    dmg *= hanhFactor(as ?? hero.hanh, m.def.hanh);
    // The hero's own hits on a boss (Kim Cang Tự phá giáp, 1.13.3).
    if (as == null && m.def.boss && m.rival == null) dmg *= 1 + hero.sect.bossDmg;
    final crit = rng.nextDouble() < st.crit;
    if (crit) dmg *= st.critDmg;
    dmg *= 1 - mitigation(m.defense, hero.level);
    dmg *= 0.9 + rng.nextDouble() * 0.2;
    _hitKind = as != null ? 3 : skill ? 1 : 0;
    if (_isDummy(m) && !finished) {
      dummyReport.hits++;
      if (crit) dummyReport.crits++;
    }
    _skillCue = skill && as == null;
    _damageMob(m, dmg, crit ? 0xFFFFD34A : 0xFFFFFFFF, big: crit);
    _skillCue = false;
    if (!m.alive) return;
    if (m.state != MobState.chase) _aggro(m);
    switch (status) {
      case Status.slow:
        m.slowUntil = time + statusTime;
        m.slowPct = statusPower;
      case Status.stun:
        // Bosses shrug most of it off.
        m.stunUntil = time + statusTime * (m.def.boss ? 0.3 : 1);
      case Status.poison || Status.burn:
        // 1.11.0: half the skill power bonus counts too (players asked
        // for stronger poison and burn); ticks may crit (see _tickDots).
        final per = st.atk * statusPower * 0.5 * (1 + st.dotPct) * (1 + st.skillDmg * dotSkillShare);
        // 1.32.0: a weaker poison or burn keeps a stronger one still running
        // (and stretches it) instead of wiping it: Liệt Diễm Đao used to
        // turn Phần Thiên's burn into its own small one.
        var keep = per;
        var next = time + 0.5;
        var until = time + statusTime;
        for (final d in m.dots) {
          if (d.kind == status && d.until > time && d.perTick > keep) {
            keep = d.perTick;
            next = d.next;
            until = math.max(until, d.until);
          }
        }
        m.dots.removeWhere((d) => d.kind == status);
        m.dots.add(Dot(status, keep, until, next));
      case Status.none:
        break;
    }
    if (knock > 0 && !m.def.boss) {
      final d = math.max(1, _dist(player.x, player.y, m.x, m.y));
      m.kx = (m.x - player.x) / d * knock * 4;
      m.ky = (m.y - player.y) / d * knock * 4;
    } else if (knock < 0 && !m.def.boss) {
      // A pull: a slide that ends [laHanPullTo] from the hero (the slide's
      // speed decays by 0.002 a second, so it covers speed / 6.21).
      final d = math.max(1.0, _dist(player.x, player.y, m.x, m.y));
      final go = d - laHanPullTo - m.radius;
      if (go > 0) {
        m.kx = (player.x - m.x) / d * go * 6.21;
        m.ky = (player.y - m.y) / d * go * 6.21;
      }
    }
  }

  void _damageMob(Mob m, double dmg, int color,
      {bool big = false, bool small = false, bool dot = false, bool dotCrit = false}) {
    if (time < m.guardUntil) dmg *= 1 - m.guardPct;
    if (time < m.tranUntil) dmg *= 1 + tranDiaAmp;
    if (m.rival != null && _tm(TmAffix.iron)) dmg *= 0.75;
    if (m.rival != null && _tm(TmAffix.thorns)) _thorns += dmg * 0.1;
    if (dmg > bestHit) bestHit = dmg;
    if (!small) {
      final hy = m.y - 30 * m.def.size;
      cues.add(big
          ? VfxCue(CueKind.crit, m.x, hy, hero.hanh.color)
          : _skillCue
              ? VfxCue(CueKind.skill, m.x, hy, hero.hanh.color)
              : VfxCue(CueKind.hit, m.x, hy, 0xFFFFF3C4));
      // A crit freezes the picture for a blink, at most once a second and
      // never while the hero walks (1.24.2 review: "stutters when moving").
      if (big && !player.moving && time - _lastStop > 1.0) {
        _lastStop = time;
        hitStop = math.max(hitStop, 0.045);
      }
    }
    dmgDealt += math.min(dmg, math.max(0, m.hp));
    _lastHitAt = time;
    m.hp -= dmg;
    if (m == boss && (dungeon?.isWorldBoss ?? false)) bossDamage += dmg;
    if (_isDummy(m) && !finished) dummyReport.dmg[_hitKind] += dmg;
    if (m == boss && m.hp > 0 && ((dungeon?.isNightmare ?? false) || (dungeon?.isBeast ?? false))) {
      _nightmareSummon(m);
    }
    m.hurt = 0.15;
    _text(m.x + (rng.nextDouble() - 0.5) * 20, m.y - 40 * m.def.size - 10,
        dmg.round().toString(), color,
        big: big || dotCrit, small: small, dot: dot);
    if (m.hp <= 0) _kill(m);
  }

  void _aggro(Mob m) {
    m.state = MobState.chase;
    if (m.camp < 0) return;
    // At most two close friends join in, so a whole camp never piles on;
    // fewer for a brand-new hero.
    final friends = newbieAggroFriends(hero.level, hero.rebirths);
    var n = 0;
    for (final o in mobs) {
      if (n >= friends) break;
      if (o.alive && o.camp == m.camp && o.state != MobState.chase &&
          _d2(o.x, o.y, m.x, m.y) < 150 * 150) {
        o.state = MobState.chase;
        n++;
      }
    }
  }

  void _kill(Mob m) {
    m.hp = 0;
    m.hurt = 0.6;
    if (m.rival == null && _hoaGuard && _burning(m) && player.alive) {
      player.hp = math.min(player.maxHp, player.hp + player.maxHp * hoaBurnHeal);
    }
    m.dots.clear();
    if (target == m) target = null;
    _sfx(m.big ? 'bossDie' : 'die');
    final bossFell = m.def.boss || m.rival != null;
    cues.add(VfxCue(bossFell ? CueKind.bossDeath : CueKind.death, m.x, m.y - 20 * m.def.size, m.def.c1,
        size: m.def.size * (m.elite ? 1.3 : 1)));
    if (bossFell) {
      slowMo = 0.7;
      hitStop = math.max(hitStop, 0.09);
    } else if (m.big && !player.moving) {
      hitStop = math.max(hitStop, 0.07);
    }
    // A beaten challenger pays through the duel result only.
    // Luận Kiếm's bosses drop nothing.
    if (m.rival != null || (dungeon?.isFair ?? false)) {
      _shake(10);
      return;
    }
    final xp = mobExpAt(m.level) *
        m.def.exp *
        (m.elite ? 12 : 1) *
        (m.nightborn ? nightMobExp : 1) *
        expLevelFactor(hero.level, m.level) *
        hero.expMul *
        // Tougher monsters of a field like Cửu U Ma Vực pay somewhat more.
        (dungeon == null ? math.sqrt(map.mul) * map.expMul : 1);
    // What the bar really gets: gainExp adds the rebirth bonus (+50% each),
    // which the number used to leave out (a cs6 hero saw a quarter of it).
    _text(m.x, m.y - 70, '+${(xp * (1 + rebirthExp * hero.rebirths)).round()} EXP', 0xFFB8E0FF, small: true);
    hero.onKill(m.def, rng);
    if (m.elite) {
      hero.onEliteKill(m.eliteKey!, rng);
      _eliteAgain[m.eliteKey!] = time + 20;
    }
    // Bí cảnh's ma đầu lang bạt: an Epic piece and a better gem on top.
    if (m.eliteKey == 'realm_hunter') {
      drops.add(Drop(m.x + 30, m.y,
          item: makeItem(
            slot: Slot.values[rng.nextInt(Slot.values.length)],
            level: math.min(maxLevel, m.level),
            rarity: Rarity.epic,
            sect: sect,
            rng: rng,
          )));
      drops.add(Drop(m.x - 30, m.y, gem: Gem(m.def.hanh, math.min(maxDropTier, dropTier(m.level, boss: true) + 1))));
      events.add(GameEvent(EvKind.wave, text: tr('Đã hạ Ma Đầu Lang Bạt!'), color: 0xFFFFD34A, big: true));
    }
    hero.gainExp(xp);
    if (m.def.boss) {
      final tamed = hero.rollPet(m.def.id, rng);
      if (tamed != null) {
        events.add(GameEvent(EvKind.notice,
            text: tr('Thu phục linh thú: {tamedName}!', {'tamedName': tr(tamed.name)}), color: 0xFFFFD34A, big: true));
        if (pet == null) _spawnPet();
      }
    }
    if (m.big && m.level >= bossShardLevel && dungeon?.isTower != true && rng.nextDouble() < bossShardChance) {
      hero.goldShards++;
      events.add(GameEvent(EvKind.loot, text: tr('Nhặt được 1 Mảnh Hoàng Kim'), color: goldItemColor));
    }
    // Cửu U Ma Vực: Thần Thiết from any kill now and then, the boss's always.
    if (dungeon == null && map.rebirths > 0) {
      final iron = m.def.boss ? bossIronOf(map.rebirths) : (rng.nextDouble() < ironChanceOf(map.rebirths) ? 1 : 0);
      if (iron > 0) {
        hero.divineIron += iron;
        events.add(GameEvent(EvKind.loot, text: tr('Nhặt được {iron} Thần Thiết', {'iron': iron}), color: 0xFF9FD8FF));
      }
      if (m.def.boss) {
        hero.unlockCostumes();
        hero.unlockMounts();
      }
    }
    // Côn Lôn: Thần Thiết and Tinh Hoa now and then, the boss's always.
    if (dungeon == null && map.id == conLonMap.id) {
      final iron = m.def.boss ? kunlunBossIron : (rng.nextDouble() < kunlunIronChance ? 1 : 0);
      if (iron > 0) {
        hero.divineIron += iron;
        events.add(GameEvent(EvKind.loot, text: tr('Nhặt được {iron} Thần Thiết', {'iron': iron}), color: 0xFF9FD8FF));
      }
      final ess = m.def.boss ? kunlunBossEssence : (rng.nextDouble() < kunlunEssenceChance ? 1 : 0);
      if (ess > 0) {
        hero.essence += ess;
        events.add(GameEvent(EvKind.loot, text: tr('Nhặt được {ess} Tinh Hoa', {'ess': ess}), color: 0xFFE8B8FF));
      }
    }
    // A side land's boss counts toward its mount.
    if (sideMaps.any((s) => s.boss == m.def.id)) hero.unlockMounts();
    // Lễ hội: the festival's coins.
    if (dungeon == null && isFestMap(map)) {
      final f = festOn(vnDayKey());
      final coins = hero.festKill(m.def, elite: m.elite, rng: rng);
      if (coins > 0 && f != null) {
        events.add(GameEvent(EvKind.loot, text: '+$coins ${tr(f.coin)}', color: 0xFFE8F4FF));
      }
    }
    if (m.big && hero.manualOpen && dungeon?.isTower != true &&
        rng.nextDouble() < (m.def.boss ? bossPageChance : elitePageChance)) {
      events.add(GameEvent(EvKind.loot, text: tr('Nhặt được {p0}', {'p0': hero.gainManualPage(rng)}), color: 0xFFC88CFF));
    }
    // Ma khí Bạo liệt: the body bursts a moment later.
    if (_has(NmAffix.volatile) && m != boss) {
      _newZones.add(Zone(
        fromHero: false,
        x: m.x,
        y: m.y,
        r: 85,
        delay: 1.0,
        ticks: 1,
        interval: 0,
        power: m.atk * 1.2,
        fx: 'bossSlam_${m.def.hanh.name}',
      ));
    }
    if (mode == WorldMode.field) {
      final ln = hero.rollPetSoul(m.level, m.big, rng);
      if (ln > 0) {
        events.add(GameEvent(EvKind.loot, text: tr('Nhặt được {n} Linh Nguyên', {'n': ln}), color: 0xFFB8F0C8));
      }
      final mh = hero.rollMountSoul(m.level, m.def.boss);
      if (mh > 0) {
        events.add(GameEvent(EvKind.loot, text: tr('Nhặt được {n} Mã Hồn', {'n': mh}), color: 0xFFFFB86A));
      }
      // Ghép chữ (1.31.0): letters while a run is on.
      final letters = hero.wordKill(big: m.big, boss: m.def.boss, rng: rng);
      if (letters.isNotEmpty) {
        events.add(GameEvent(EvKind.loot,
            text: tr('Nhặt được chữ {p0}', {'p0': letters.map((l) => '« ${tr(l)} »').join(' ')}), color: 0xFFFF9A5A));
      }
      if (hero.rollTreasureMap(vnDayKey(), m.big, rng)) {
        events.add(GameEvent(EvKind.loot, text: tr('Nhặt được Tàng Bảo Đồ ({tbdMaps})', {'tbdMaps': hero.tbdMaps}), color: 0xFFFFD34A));
      }
      if (!isFestMap(map) && m.eliteKey != kyMaDauKey && m.eliteKey != kyCaoThuKey) {
        final k = hero.rollKy(vnDayKey(), m.big, rng, force: debugKy);
        if (k != null) _kyNgo(k, m.x, m.y);
      }
      if (m.eliteKey == kyCaoThuKey || m.eliteKey == kyMaDauKey) _kyWon(m);
      if (m.eliteKey == 'tbd_guard') {
        _tbdChest(m.x, m.y, m.level);
        drops.add(Drop(m.x - 30, m.y, gem: Gem(m.def.hanh, math.min(maxDropTier, dropTier(m.level, boss: true) + 1))));
      }
      if (m == boss) {
        bossRespawnAt = time + (dungeon == null ? map.bossRespawn : fieldBossRespawnSec);
        if (dungeon == null) hero.fieldBossAt[map.id] = GameClock.nowMs();
      } else if (!m.elite && m.camp >= 0) {
        m.respawnAt = time + 9 + rng.nextDouble() * 6;
      }
    }
    _rollDrops(m);
    if (m.big) _shake(10);
  }

  void _rollDrops(Mob m) {
    double jx() => (rng.nextDouble() - 0.5) * 60;
    final goldChance = m.big || m.nightborn ? 1.0 : 0.5;
    if (rng.nextDouble() < goldChance) {
      final g = ((1 + m.level * 0.4) *
              (0.7 + rng.nextDouble() * 0.6) *
              (m.big ? 15 : 1) *
              (m.nightborn ? nightMobGold : 1) *
              // 1.11.1: like EXP, +50% a rebirth (endgame costs outgrew
              // what the fields paid).
              (1 + rebirthGold * hero.rebirths) *
              hero.goldMul)
          .round();
      drops.add(Drop(m.x + jx(), m.y + jx(), gold: g));
    }
    final items = m.big ? 2 : (rng.nextDouble() < 0.075 ? 1 : 0);
    for (var i = 0; i < items; i++) {
      final it = makeItem(
        slot: Slot.values[rng.nextInt(Slot.values.length)],
        level: math.min(maxLevel, m.level),
        rarity: rollRarity(rng, boss: m.big),
        sect: sect,
        rng: rng,
      );
      drops.add(Drop(m.x + jx(), m.y + jx(), item: it));
    }
    if (rng.nextDouble() < 0.04) {
      drops.add(Drop(m.x + jx(), m.y + jx(), potion: rng.nextBool() ? 1 : 2));
    }
    // Herbs of the region go straight to the bag.
    if (dungeon?.isTower != true && (m.big || rng.nextDouble() < herbDropChance)) {
      final tier = _herbTier;
      final n = m.big ? 2 : 1;
      hero.addHerb(tier, n);
      _text(m.x, m.y - 90, '+$n ${tr(herbNames[tier])}', herbColors[tier], small: true);
    }
    // Gems take the monster's phase; bosses always drop one, a tier up.
    if (m.big || m.nightborn || rng.nextDouble() < gemDropChance * EventBoost(vnDayKey()).gems) {
      drops.add(Drop(m.x + jx(), m.y + jx(),
          gem: Gem(m.def.hanh, dropTier(m.level, boss: m.big))));
    }
  }

  void _hurtHero(double raw, Hanh from, {Mob? by, bool near = false, String src = 'hit'}) {
    final p = player;
    if (!p.alive || p.dashT > 0) return;
    if (rng.nextDouble() < st.dodge) {
      _text(p.x, p.y - 60, tr('Né'), 0xFFB8E0FF);
      return;
    }
    if (time < p.bellUntil) _phanChan(by ?? (near ? _nearMob() : null));
    var dmg = raw * hanhFactor(from, hero.hanh);
    dmg *= 1 - mitigation(st.def, hero.level);
    if (time < p.guardUntil) dmg *= 1 - p.guardPct;
    if (_hoaGuard && !(dungeon?.isArena ?? false)) dmg *= 1 - hoaGuard;
    if (by != null && by.rival == null && _mocGuard && by.dots.any((d) => d.kind == Status.poison && d.until > time)) dmg *= 1 - mocPoisonGuard;
    if (dungeon == null || !(dungeon!.isArena || dungeon!.isTower)) dmg *= newbieDamageTaken(hero.level, hero.rebirths);
    dmg *= 0.9 + rng.nextDouble() * 0.2;
    if (p.shield > 0) {
      final take = math.min(p.shield, dmg);
      p.shield -= take;
      dmg -= take;
      if (p.shield <= 0 && p.shieldBoom > 0) _khienNo();
    }
    p.lastHurt = time;
    if (dmg <= 0) return;
    hurtProbe[src] = (hurtProbe[src] ?? 0) + dmg;
    p.hp -= dmg;
    p.hurt = 0.18;
    _text(p.x + (rng.nextDouble() - 0.5) * 16, p.y - 64, '-${dmg.round()}',
        0xFFFF5A4A);
    if (p.hp <= 0) {
      p.hp = 0;
      _sfx('heroDie');
      if (dungeon?.isWorldBoss ?? false) {
        // A knock-out just ends the run early; the damage still counts.
        _endWorldBoss();
      } else if (dungeon?.isArena ?? false) {
        _endArena(false);
      } else if (mode == WorldMode.dungeon && dungeonRevived) {
        finished = true;
        events.add(GameEvent(EvKind.failed, text: tr('Trọng thương!')));
      } else {
        // The screen offers a revive (an ad in dungeons) or a way out.
        hero.deaths++;
        events.add(GameEvent(EvKind.heroDied));
      }
    }
  }

  /// A dungeon run may be revived once.
  bool dungeonRevived = false;

  /// Back up where the hero fell, at full strength, with a moment of
  /// safety: monsters close by are knocked away and dazed.
  void reviveHere() {
    final p = player;
    p.hp = p.maxHp;
    p.mp = st.maxMp;
    p.dots.clear();
    p.stunUntil = 0;
    if (mode == WorldMode.dungeon) dungeonRevived = true;
    for (final m in mobs) {
      if (!m.alive) continue;
      final d = _dist(m.x, m.y, p.x, p.y);
      if (d < 260) {
        m.stunUntil = time + 2;
        if (!m.def.boss && d > 1) {
          m.kx = (m.x - p.x) / d * 500;
          m.ky = (m.y - p.y) / d * 500;
        }
      }
    }
    fx.add(Fx('buddha', p.x, p.y, life: 0.8, radius: 260));
    _text(p.x, p.y - 70, tr('Hồi sinh!'), 0xFFFFD34A, big: true);
  }

  /// Leaving a dungeon after falling: the run counts as failed.
  void giveUp() {
    if (finished) return;
    finished = true;
    events.add(GameEvent(EvKind.failed, text: tr('Trọng thương!')));
  }

  /// Field death: back on your feet at the map entrance, EXP docked.
  void revive() {
    final p = player;
    // A new hero loses nothing for a fall.
    if (hero.level >= newbieShieldLevel || hero.rebirths > 0) {
      final loss = (hero.expNeeded * 0.03).round();
      hero.exp = math.max(0, hero.exp - loss);
    }
    // ...and finds a few potions in their pack again.
    if (hero.level < newbieShieldLevel && hero.rebirths == 0 && hero.hpPots < newbieRevivePots) {
      hero.hpPots = newbieRevivePots;
    }
    p.hp = p.maxHp;
    p.mp = st.maxMp;
    p.x = 220;
    p.y = height / 2;
    p.dots.clear();
    p.stunUntil = 0;
    target = null;
    for (final m in mobs) {
      if (m.state == MobState.chase) m.state = MobState.leash;
    }
  }

  void _tickDots(Actor a, double dt, Mob? m) {
    // A finished battle's score is set: no ticks after (1.32.0, dots last
    // longer now that a weaker one stretches a stronger one).
    if (a.dots.isEmpty || finished) return;
    // A tick can kill, and killing clears the list.
    for (final d in List<Dot>.of(a.dots)) {
      if (time >= d.next && time <= d.until + 0.01) {
        d.next += 0.5;
        if (m != null && m.alive) {
          // A tick can crit at the hero's chance, for half the crit bonus.
          final crit = rng.nextDouble() < st.crit;
          final mul = crit ? 1 + (st.critDmg - 1) * dotCritShare : 1.0;
          final before = dmgDealt;
          _hitKind = 2;
          _damageMob(m, d.perTick * mul * (1 - mitigation(m.defense, hero.level)),
              d.kind == Status.poison
                  ? (crit ? 0xFFD4FF5A : 0xFF8CF05A)
                  : (crit ? 0xFFFFC85A : 0xFFFF8A3A),
              small: true, dot: true, dotCrit: crit);
          dotDealt += dmgDealt - before;
        }
      }
    }
    a.dots.removeWhere((d) => time > d.until);
  }

  // ------------------------------------------------------------ monsters

  void _updateMob(Mob m, double dt) {
    if (m.hurt > 0) m.hurt -= dt;
    if (!m.alive) return;
    if (m.attackAnim > 0) m.attackAnim = math.max(0, m.attackAnim - dt * 3);
    _tickDots(m, dt, m);
    if (!m.alive) return;
    // Ma khí Bất tử.
    if (_has(NmAffix.regen) && m.hp < m.maxHp) m.hp = math.min(m.maxHp, m.hp + m.maxHp * 0.02 * dt);
    // Knockback slides.
    if (m.kx.abs() + m.ky.abs() > 1) {
      m.x += m.kx * dt;
      m.y += m.ky * dt;
      m.kx *= math.pow(0.002, dt).toDouble();
      m.ky *= math.pow(0.002, dt).toDouble();
      _clamp(m);
    }
    if (time < m.stunUntil) {
      m.moving = false;
      return;
    }
    if (m.attackCd > 0) m.attackCd -= dt;
    final p = player;
    final dp = _dist(m.x, m.y, p.x, p.y);
    final home = _dist(m.x, m.y, m.homeX, m.homeY);

    switch (m.state) {
      case MobState.idle || MobState.wander:
        if (p.alive && dp < (m.def.boss ? 260 : 220)) {
          _aggro(m);
          break;
        }
        m.wanderT -= dt;
        if (m.wanderT <= 0) {
          m.wanderT = 2 + rng.nextDouble() * 4;
          if (rng.nextDouble() < 0.5) {
            m.state = MobState.idle;
          } else {
            m.state = MobState.wander;
            final a = rng.nextDouble() * math.pi * 2;
            final r = rng.nextDouble() * 110;
            m.tx = m.homeX + math.cos(a) * r;
            m.ty = m.homeY + math.sin(a) * r;
          }
        }
        if (m.state == MobState.wander) {
          _moveMob(m, m.tx, m.ty, m.def.speed * 0.4, dt);
        } else {
          m.moving = false;
        }
      case MobState.leash:
        _moveMob(m, m.homeX, m.homeY, m.def.speed * 1.4, dt);
        m.hp = math.min(m.maxHp, m.hp + m.maxHp * 0.3 * dt);
        if (home < 20) {
          m.state = MobState.idle;
          m.hp = m.maxHp;
        }
      case MobState.chase:
        if (!p.alive ||
            ((mode == WorldMode.field || realm != null) && home > 650 && dp > 200 && m.eliteKey != 'realm_hunter')) {
          m.state = MobState.leash;
          break;
        }
        if (m.rival != null) {
          if ((dungeon?.isTamMa ?? false) || (dungeon?.isKiep ?? false)) _tamMaTick(m, dt);
          _rivalSkills(m);
        } else if (m == boss && ((dungeon?.isBeast ?? false) || (dungeon?.isFair ?? false))) {
          _beastSkill(m, dt);
        } else if (m.def.boss) {
          _bossSkill(m, dt);
        }
        final reach = m.def.ranged
            ? m.def.range
            : m.radius + heroRadius + 14;
        if (dp > reach * 0.9) {
          _moveMob(m, p.x, p.y, m.def.speed, dt);
        } else {
          m.moving = false;
          if (p.x != m.x) m.face = (p.x - m.x).sign;
        }
        if (dp <= reach && m.attackCd <= 0) {
          m.attackCd = m.def.attackCd * (0.85 + rng.nextDouble() * 0.3);
          m.attackAnim = 1;
          if (m.def.ranged) {
            final a = math.atan2(p.y - m.y, p.x - m.x);
            projs.add(Proj(
              fromHero: false,
              x: m.x,
              y: m.y - 30 * m.def.size,
              vx: math.cos(a) * 320,
              vy: math.sin(a) * 320,
              maxDist: m.def.range + 80,
              radius: 12,
              fx: 'mob_${m.def.hanh.name}',
              power: m.atk,
              status: _has(NmAffix.chill) ? Status.slow : Status.none,
              statusPower: 0.3,
              statusTime: 2.5,
            ));
          } else {
            _hurtHero(m.atk, m.def.hanh, by: m);
            if (_has(NmAffix.chill)) _statusHero(Status.slow, 0.3, 2.5);
          }
        }
    }
  }

  /// Slows or stuns the hero from a monster's skill hit (lighter than on
  /// monsters, so a hero is never locked down).
  void _statusHero(Status s, double power, double t) {
    final p = player;
    switch (s) {
      case Status.slow:
        p.slowUntil = time + t * 0.6;
        p.slowPct = math.min(0.5, power);
      case Status.stun:
        p.stunUntil = time + math.min(0.8, t * 0.4);
      case Status.none || Status.poison || Status.burn:
        break;
    }
  }

  /// A Lôi đài challenger fights with their sect's own skills: attacks in
  /// reach, a heal or guard when hurt, and the tuyệt kỹ once below 60% HP.
  /// Ground skills show a red circle first so they can be dodged.
  void _rivalSkills(Mob m) {
    final r = m.rival!;
    final skills = sectOf(r.hanh).skills;
    if (m.rivalCd.isEmpty) m.rivalCd = List.filled(skills.length, 0);
    if (time < m.rivalNext || !player.alive) return;
    final p = player;
    final d = _dist(m.x, m.y, p.x, p.y);
    final hurt = m.hp / m.maxHp;
    final ready = <int>[];
    for (var i = 0; i < skills.length; i++) {
      final s = skills[i];
      if (time < m.rivalCd[i] || (r.level < s.unlock && r.rebirths == 0)) continue;
      final reach = math.max(s.range, s.radius) + heroRadius + 30;
      final ok = switch (s.kind) {
        SkillKind.passive => false,
        SkillKind.heal => hurt < 0.5,
        SkillKind.guard || SkillKind.shield => hurt < 0.85,
        _ => d < reach && (!s.ultimate || hurt < 0.6),
      };
      if (ok) ready.add(i);
    }
    if (ready.isEmpty) return;
    // The tuyệt kỹ first, then whatever else is up.
    final i = ready.firstWhere((k) => skills[k].ultimate, orElse: () => ready[rng.nextInt(ready.length)]);
    final s = skills[i];
    final lv = ((r.level - s.unlock) ~/ 6 + 1).clamp(1, maxSkillLevel);
    final pw = s.powerAt(lv);
    final dmg = m.atk * pw * arenaRivalSkillMul;
    m.rivalCd[i] = time + s.cooldown * arenaRivalSkillCd;
    m.rivalNext = time + 1.2 + rng.nextDouble() * 0.8;
    m.attackAnim = 1;
    if (p.x != m.x) m.face = (p.x - m.x).sign;
    final ang = math.atan2(p.y - m.y, p.x - m.x);
    _sfx(s.fx);
    if (s.ultimate) {
      events.add(GameEvent(EvKind.boss, text: '${r.bot ? tr(r.name) : r.name}: ${tr(s.name)}!', color: 0xFFFF6A4A, big: true));
    }
    void zone(double x, double y, double delay) {
      final ticks = math.max(1, s.ticks);
      final interval = ticks > 1 ? s.duration / ticks : 0.0;
      zones.add(Zone(fromHero: false, x: x, y: y, r: s.radius, delay: delay, ticks: ticks,
          interval: interval, power: dmg, fx: 'rival_${r.hanh.name}',
          status: s.status, statusPower: s.statusPower, statusTime: s.statusTime));
      zones.add(Zone(fromHero: true, x: x, y: y, r: s.radius, delay: delay, ticks: ticks,
          interval: interval, power: 0, fx: s.fx, visualOnly: true));
    }

    switch (s.kind) {
      case SkillKind.arc:
        fx.add(Fx(s.fx, m.x, m.y, life: 0.3, angle: ang, radius: s.range, spread: s.spread));
        if (d < s.range + heroRadius) _hitHeroBySkill(dmg, r, s, m);
      case SkillKind.nova || SkillKind.aura:
        final hits = s.kind == SkillKind.aura ? math.min(4, s.ticks) * 0.5 : 1.0;
        fx.add(Fx(s.fx, m.x, m.y, life: s.ultimate ? 1.0 : 0.55, radius: s.radius));
        if (d < s.radius + heroRadius) _hitHeroBySkill(dmg * hits, r, s, m);
      case SkillKind.projectile || SkillKind.radial:
        final n = math.max(1, s.count);
        final volley = <int, int>{};
        for (var k = 0; k < n; k++) {
          final a = s.kind == SkillKind.radial
              ? ang + math.pi * 2 * k / n
              : (n == 1 ? ang : ang - s.spread / 2 + s.spread * k / (n - 1));
          projs.add(Proj(
            fromHero: false,
            x: m.x,
            y: m.y - 30,
            vx: math.cos(a) * 520,
            vy: math.sin(a) * 520,
            maxDist: s.range + 60,
            radius: s.radius > 0 ? s.radius : 16,
            fx: s.fx,
            power: dmg,
            status: s.status,
            statusPower: s.statusPower,
            statusTime: s.statusTime,
            hanh: r.hanh,
            volley: volley,
          ));
        }
      case SkillKind.ground:
        zone(p.x, p.y, math.max(0.75, s.delay));
      case SkillKind.line:
        final n = math.max(1, s.count);
        for (var k = 0; k < n; k++) {
          final dd = s.range * (k + 1) / n;
          zone(m.x + math.cos(ang) * dd, m.y + math.sin(ang) * dd, 0.6 + k * 0.07);
        }
      case SkillKind.dash:
        final go = math.max(0.0, math.min(s.range, d - m.radius - heroRadius));
        fx.add(Fx(s.fx, m.x, m.y, life: 0.45, angle: ang, radius: go,
            x2: m.x + math.cos(ang) * go, y2: m.y + math.sin(ang) * go));
        m.x += math.cos(ang) * go;
        m.y += math.sin(ang) * go;
        _clamp(m);
        if (d <= s.range + heroRadius + m.radius) _hitHeroBySkill(dmg, r, s, m);
      case SkillKind.heal:
        final amount = m.maxHp * pw * 0.5;
        m.hp = math.min(m.maxHp, m.hp + amount);
        _text(m.x, m.y - 80, '+${amount.round()}', 0xFF7CF08A, big: true);
        fx.add(Fx(s.fx, m.x, m.y, life: 1.0));
      case SkillKind.guard || SkillKind.shield:
        m.guardUntil = time + s.duration;
        m.guardPct = s.kind == SkillKind.guard ? math.min(0.5, pw) : 0.35;
        fx.add(Fx(s.fx, m.x, m.y, life: math.min(2.0, s.duration)));
      case SkillKind.passive:
        break;
    }
  }

  void _hitHeroBySkill(double dmg, ArenaRival r, SkillDef s, Mob by) {
    _hurtHero(dmg, r.hanh, by: by);
    _statusHero(s.status, s.statusPower, s.statusTime);
  }

  void _bossSkill(Mob m, double dt) {
    m.bossCd -= dt;
    if (m.bossCd > 0) return;
    m.bossCd = 6.5 + rng.nextDouble() * 2;
    // A telegraphed slam on the hero's spot: walk out of the red circle.
    zones.add(Zone(
      fromHero: false,
      x: player.x,
      y: player.y,
      r: 120 + 20 * m.def.size,
      delay: 1.1,
      ticks: 1,
      interval: 0,
      power: m.atk * 2.2,
      fx: 'bossSlam_${m.def.hanh.name}',
    ));
  }

  void _moveMob(Mob m, double x, double y, double speed, double dt) {
    speed *= m.speedMul;
    final d = _dist(m.x, m.y, x, y);
    if (d < 3) {
      m.moving = false;
      return;
    }
    var vx = (x - m.x) / d, vy = (y - m.y) / d;
    // Keep a little apart from neighbours.
    for (final o in mobs) {
      if (o == m || !o.alive) continue;
      final dx = m.x - o.x, dy = m.y - o.y;
      final dd = dx * dx + dy * dy;
      final min = (m.radius + o.radius) * 0.9;
      if (dd < min * min && dd > 0.01) {
        final l = math.sqrt(dd);
        vx += dx / l * 0.8;
        vy += dy / l * 0.8;
      }
    }
    final l = math.sqrt(vx * vx + vy * vy);
    final sp = speed * _slowMul(m) * dt;
    m.x += vx / l * sp;
    m.y += vy / l * sp;
    if (vx.abs() > 0.1) m.face = vx.sign;
    m.walk += sp / 22;
    m.moving = true;
    _clamp(m);
  }

  // ------------------------------------------------------------ missiles

  void _updateProjs(double dt) {
    for (final pr in projs) {
      final sx = pr.vx * dt, sy = pr.vy * dt;
      pr.x += sx;
      pr.y += sy;
      pr.dist += math.sqrt(sx * sx + sy * sy);
      if (pr.dist >= pr.maxDist) pr.dead = true;
      if (pr.dead) continue;
      // Missiles fly at chest height; collide against feet + 26.
      final cy = pr.y + 26;
      if (pr.fromHero) {
        for (final m in mobs) {
          if (!m.alive || pr.hit.contains(m.uid)) continue;
          if (_d2(m.x, m.y, pr.x, cy) < _sq(m.radius + pr.radius)) {
            pr.hit.add(m.uid);
            final v = pr.volley;
            final n = v == null ? 1 : (v[m.uid] = (v[m.uid] ?? 0) + 1);
            _hitMob(m, pr.power * volleyShare(n),
                skill: pr.skill,
                status: pr.status,
                statusPower: pr.statusPower,
                statusTime: pr.statusTime,
                knock: pr.knock,
                as: pr.hanh);
            fx.add(Fx('spark_${pr.fx}', pr.x, pr.y, life: 0.25));
            if (!pr.pierce) {
              pr.dead = true;
              break;
            }
          }
        }
      } else if (player.alive &&
          _d2(player.x, player.y, pr.x, cy) <
              _sq(heroRadius + pr.radius)) {
        pr.dead = true;
        final v = pr.volley;
        final n = v == null ? 1 : (v[-1] = (v[-1] ?? 0) + 1);
        _hurtHero(pr.power * volleyShare(n), pr.hanh ?? _hanhOfFx(pr.fx), near: true, src: 'shot');
        _statusHero(pr.status, pr.statusPower, pr.statusTime);
        fx.add(Fx('spark_${pr.fx}', pr.x, pr.y, life: 0.25));
      }
    }
    projs.removeWhere((p) => p.dead);
  }

  Hanh _hanhOfFx(String fx) {
    for (final h in Hanh.values) {
      if (fx.endsWith(h.name)) return h;
    }
    return Hanh.kim;
  }

  void _updateZones(double dt) {
    for (final z in zones) {
      z.t += dt;
      if (z.visualOnly || z.ticks <= 0 || z.t < z.delay) continue;
      if (z.t - z.delay < z.next) continue;
      z.next += z.interval > 0 ? z.interval : 999;
      z.ticks--;
      if (z.fromHero) {
        // Only the big ones: auto-fight casts all the time, and a shake on
        // every skill kept the screen trembling.
        if (z.interval == 0 && z.r > 160) _shake(5);
        for (final m in mobs) {
          if (m.alive && _d2(m.x, m.y, z.x, z.y) < _sq(z.r + m.radius)) {
            _hitMob(m, z.power,
                skill: true,
                status: z.status,
                statusPower: z.statusPower,
                statusTime: z.statusTime,
                knock: z.knock,
                as: z.hanh);
            if (z.tran && m.alive) m.tranUntil = time + tranDiaTime;
          }
        }
      } else {
        _shake(6);
        if (_d2(player.x, player.y, z.x, z.y) < _sq(z.r + heroRadius)) {
          _hurtHero(z.power, _hanhOfFx(z.fx), near: true, src: 'zone');
          _statusHero(z.status, z.statusPower, z.statusTime);
        }
      }
    }
    zones.removeWhere((z) => z.t > z.life);

    // Hero aura ticks.
    final p = player;
    final a = p.aura;
    if (a != null && time <= p.auraUntil && time >= p.auraNext) {
      p.auraNext += p.auraInterval;
      for (final m in mobs) {
        if (m.alive && _d2(m.x, m.y, p.x, p.y) < _sq(a.radius + m.radius)) {
          _hitSkill(m, a, a.powerAt(p.auraLv));
        }
      }
    }
  }

  // ------------------------------------------------------------ loot

  void _updateDrops(double dt) {
    final p = player;
    for (final d in drops) {
      d.t += dt;
      if (d.taken) continue;
      final dd = _dist(d.x, d.y, p.x, p.y);
      if (!d.flying && d.t > 0.5 && dd < lootPull) d.flying = true;
      if (d.flying) {
        final sp = math.min(dd, (500 + d.t * 200) * dt);
        if (dd > 1) {
          d.x += (p.x - d.x) / dd * sp;
          d.y += (p.y - d.y) / dd * sp;
        }
        if (dd < 16) _take(d);
      }
    }
    drops.removeWhere((d) => d.taken || d.t > 90);
  }

  void _take(Drop d) {
    d.taken = true;
    if (d.gold > 0) {
      hero.gold += d.gold;
      _text(player.x, player.y - 80, tr('+{gold} lượng', {'gold': d.gold}), 0xFFFFD34A);
      _sfx('coin');
    }
    if (d.potion == 1) {
      hero.hpPots++;
      _text(player.x, player.y - 80, tr('+1 Kim Sang Dược'), 0xFFFF8A8A);
    }
    if (d.potion == 2) {
      hero.mpPots++;
      _text(player.x, player.y - 80, tr('+1 Ngưng Thần Đan'), 0xFF8AB8FF);
    }
    final gem = d.gem;
    if (gem != null) {
      hero.addGem(gem);
      events.add(GameEvent(EvKind.loot,
          text: tr('Nhặt được {gemName}', {'gemName': tr(gem.name)}), color: gem.hanh.color));
      _sfx('loot');
    }
    final it = d.item;
    if (it != null) {
      // Told once a battle: a piece auto-sell would have kept went for gold.
      final full = hero.bag.length >= bagSize && !hero.autoSells(it);
      final kept = hero.addItem(it);
      if (full && !_bagFullTold) {
        _bagFullTold = true;
        events.add(GameEvent(EvKind.bagFull,
            text: hero.lastEssence == 0
                ? tr('Túi đồ đầy! Đồ nhặt thêm sẽ tự bán. Bấm ba lô để dọn túi.')
                : tr('Túi đồ đầy! Đồ nhặt thêm sẽ tự phân giải (đổi ở Hành trang → Túi đầy). Bấm ba lô để dọn túi.'),
            color: 0xFFFF8A7A));
      }
      events.add(GameEvent(EvKind.loot,
          text: kept
              ? tr('Nhặt được {itName} [{rarityLabel}]', {'itName': tr(it.name), 'rarityLabel': it.rarityLabel})
              : hero.lastEssence > 0
                  ? tr('Đã phân giải {itName} (+{lastEssence} Tinh Hoa)', {'itName': tr(it.name), 'lastEssence': hero.lastEssence})
                  : tr('Đã bán {itName} (+{sellPrice} lượng)', {'itName': tr(it.name), 'sellPrice': it.sellPrice}),
          color: it.color));
      _sfx('loot');
      if (kept && hero.autoCfg.gear && hero.autoEquip() > 0) {
        hero.recompute();
        player.maxHp = st.maxHp;
        events.add(GameEvent(EvKind.loot, text: tr('Đã mặc {itName}', {'itName': tr(it.name)}), color: it.color));
      }
    }
  }

  // ------------------------------------------------------------ helpers

  /// Sound cue names the screen turns into audio.
  final List<String> sounds = [];
  void _sfx(String name) {
    if (sounds.length < 8) sounds.add(name);
  }

  void _shake(double v) => events.add(GameEvent(EvKind.shake, value: v));

  void _text(double x, double y, String s, int color,
      {bool big = false, bool small = false, bool dot = false}) {
    if (texts.length > 60) texts.removeAt(0);
    // Stagger so bursts of numbers do not print on top of each other.
    texts.add(FloatText(x + (rng.nextDouble() - 0.5) * 30,
        y - rng.nextDouble() * 18, s, color,
        big: big, small: small, dot: dot));
  }

  int get aliveMobs => mobs.where((m) => m.alive).length + _pending;

  double get timeLeft =>
      dungeon == null ? 0 : math.max(0, dungeon!.timeLimit - time);
}

class _Camp {
  _Camp(this.x, this.y, this.def, this.level, this.count);
  final double x, y;
  final MobDef def;
  final int level;
  final int count;
}

double _sq(double v) => v * v;
double _d2(double ax, double ay, double bx, double by) =>
    (ax - bx) * (ax - bx) + (ay - by) * (ay - by);
double _dist(double ax, double ay, double bx, double by) =>
    math.sqrt(_d2(ax, ay, bx, by));
