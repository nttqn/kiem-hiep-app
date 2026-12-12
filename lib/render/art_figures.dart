import 'dart:math' as math;
import 'dart:ui';

import '../core/arena.dart';
import '../core/companions.dart';
import '../core/content.dart';
import '../core/costumes.dart';
import '../core/divine.dart';
import '../core/gold_sets.dart' show fullGoldSet, goldPieces;
import '../core/hanh.dart';
import '../core/hero.dart';
import '../core/hero_look.dart';
import '../core/items.dart';
import 'art_chibi.dart';
import 'pet_sprites.dart' show BossSprites;
import 'quality.dart';

/// Figures are drawn in local units with the feet at (0, 0), facing right;
/// the caller flips and scales the canvas. A humanoid is about 64 tall.

enum Hair { bald, topknot, bun, long, hood, turban, zombieHat, crown, straw, nunCap }

enum Weapon { none, staff, saber, bigSaber, sword, darts, dagger, spear }

class HumanLook {
  const HumanLook({
    required this.skin,
    required this.robe,
    required this.trim,
    required this.pants,
    this.hairColor = 0xFF1E1A18,
    this.hair = Hair.topknot,
    this.weapon = Weapon.none,
    this.blade = 0xFFD8DEE4,
    this.female = false,
    this.mask = false,
    this.band = 0,
    this.cape = 0,
    this.longRobe = true,
    this.zombie = false,
    this.glow = 0,
    this.hat = 0,
    this.armor = 0,
    this.belt = 0,
    this.boots = 0,
    this.weaponTier = 0,
    this.pendant = 0,
    this.aura = 0,
    this.brightGlow = false,
    this.starBlade = false,
    this.plate = false,
    this.goldSet = false,
  });

  final int skin, robe, trim, pants, hairColor;
  final Hair hair;
  final Weapon weapon;
  final int blade;
  final bool female;
  final bool mask;

  /// Headband colour, 0 for none.
  final int band;

  /// Cape colour, 0 for none.
  final int cape;
  final bool longRobe;
  final bool zombie;

  /// Weapon glow colour (rare gear), 0 for none.
  final int glow;

  /// A wider, stronger weapon glow (Thần binh).
  final bool brightGlow;

  /// A ★10 weapon (1.32.1): a pulsing red glow and red sparks along it.
  final bool starBlade;

  /// Giáp vảy (1.32.1): a level-80+ armour turns the cloth chest into
  /// lamellar plates, the skirt keeping the sect's colour.
  final bool plate;

  /// A full Hoàng Kim set and no outfit: painted sprites switch sheet.
  final bool goldSet;

  /// Worn gear look tiers, 0..[maxGearTier]; 0 draws the plain sect outfit.
  final int hat, armor, belt, boots, weaponTier;

  /// Ngọc bội colour hanging from the belt, 0 for none.
  final int pendant;

  /// Colour of motes drifting up around the figure (outfits), 0 for none.
  final int aura;
}

const int maxGearTier = 4;

/// Mũ ni: the nun's brown cloth cap with ear flaps.
const int nunCapColor = 0xFF7A6250;
const int _nunCap = nunCapColor;

/// Look tier of a worn item: a new look every 20 levels.
int gearTier(Item? it) => it == null ? 0 : (it.level ~/ 20).clamp(0, maxGearTier);

/// Blade colours by weapon tier: the sect's own, bronze, jade, gold, celestial.
const _bladeByTier = [0, 0xFFD8A868, 0xFF8FE8C8, 0xFFFFD45A, 0xFFF2FBFF];

/// What the hero's worn items change on the figure.
class HeroGear {
  const HeroGear({
    this.weapon = 0,
    this.hat = 0,
    this.armor = 0,
    this.belt = 0,
    this.boots = 0,
    this.pendant = 0,
    this.glow = 0,
    this.cape = false,
    this.divine = 0,
    this.starBlade = false,
    this.plate = false,
    this.goldSet = false,
  });

  factory HeroGear.of(Map<Slot, Item> equip, {bool hideHat = false, int divine = 0}) {
    final w = equip[Slot.weapon];
    final a = equip[Slot.armor];
    final am = equip[Slot.amulet];
    return HeroGear(
      weapon: gearTier(w),
      hat: hideHat ? 0 : gearTier(equip[Slot.hat]),
      armor: gearTier(a),
      belt: gearTier(equip[Slot.belt]),
      boots: gearTier(equip[Slot.boots]),
      pendant: am == null ? 0 : (am.rarity == Rarity.common ? 0xFF8FCFA8 : am.color),
      glow: w != null && w.rarity.index >= Rarity.rare.index ? w.color : 0,
      cape: a != null && (gearTier(a) >= maxGearTier || a.rarity == Rarity.legend),
      divine: divine,
      starBlade: w != null && w.star >= maxStar,
      plate: gearTier(a) >= maxGearTier,
      goldSet: fullGoldSet(goldPieces(equip.values)) != null,
    );
  }

  static const none = HeroGear();

  final int weapon, hat, armor, belt, boots, pendant, glow;
  final bool cape;

  /// Thần binh level: the weapon glows in its stage colour, brighter, and
  /// from Thánh binh motes rise around the hero.
  final int divine;

  /// The weapon is at ★10 ([HumanLook.starBlade]).
  final bool starBlade;

  /// Level-80+ armour ([HumanLook.plate]).
  final bool plate;

  @override
  bool operator ==(Object other) =>
      other is HeroGear &&
      other.weapon == weapon &&
      other.hat == hat &&
      other.armor == armor &&
      other.belt == belt &&
      other.boots == boots &&
      other.pendant == pendant &&
      other.glow == glow &&
      other.cape == cape &&
      other.divine == divine &&
      other.starBlade == starBlade &&
      other.plate == plate &&
      other.goldSet == goldSet;

  @override
  int get hashCode =>
      Object.hash(weapon, hat, armor, belt, boots, pendant, glow, cape, divine, starBlade, plate, goldSet);

  /// All 7 pieces of one Hoàng Kim set: the painted sprite wears its
  /// Hoàng Kim sheet (`hero_<k>_gold`).
  final bool goldSet;
}

/// Current flash (0..1) toward white applied to every colour, for hits.
double _flash = 0;
double _alpha = 1;

Color col(int argb) {
  var c = Color(argb);
  if (_flash > 0) c = Color.lerp(c, const Color(0xFFFFFFFF), _flash)!;
  if (_alpha < 1) c = c.withValues(alpha: c.a * _alpha);
  return c;
}

double get tintFlash => _flash;
double get tintAlpha => _alpha;

void setTint({double flash = 0, double alpha = 1}) {
  _flash = flash.clamp(0, 1);
  _alpha = alpha.clamp(0, 1);
}

final Paint _fill = Paint()..isAntiAlias = true;
final Paint _line = Paint()
  ..isAntiAlias = true
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

Paint fillOf(int argb) => _fill..color = col(argb);
Paint lineOf(int argb, double w) => _line
  ..color = col(argb)
  ..strokeWidth = w;

int shade(int argb, double f) {
  final c = Color(argb);
  int ch(double v) =>
      (f < 0 ? v * (1 + f) : v + (1 - v) * f).clamp(0.0, 1.0) * 255 ~/ 1;
  return (c.a * 255).round() << 24 |
      ch(c.r) << 16 |
      ch(c.g) << 8 |
      ch(c.b);
}

void drawShadow(Canvas c, double rx, {double alpha = 0.28}) {
  c.drawOval(Rect.fromCenter(center: Offset.zero, width: rx * 2, height: rx * 0.7),
      Paint()..color = Color.fromRGBO(0, 0, 0, alpha * _alpha));
}

// ------------------------------------------------------------------ human

/// [attack] runs 1 → 0 after a strike; [cast] true poses a ranged throw.
void drawHuman(Canvas c, HumanLook k,
    {double walk = 0,
    bool moving = false,
    double attack = 0,
    bool cast = false,
    double t = 0}) {
  final step = moving ? math.sin(walk * 1.7) : 0.0;
  final bob = moving ? (math.cos(walk * 3.4) * 1.2).abs() : math.sin(t * 2) * 0.4;
  var lift = 0.0;
  if (k.zombie) {
    // Cương thi hop with stiff legs.
    lift = moving ? (math.sin(walk * 1.7)).abs() * 7 : 0;
  }
  c.save();
  c.translate(0, -lift - bob);
  final legs = k.zombie ? 0.0 : step * 6;

  if (k.cape != 0) {
    final sway = math.sin(t * 3 + walk) * 2;
    final p = Path()
      ..moveTo(-6, -44)
      ..lineTo(6, -44)
      ..lineTo(4 - 6 + sway, -10)
      ..quadraticBezierTo(-10 + sway, -6, -16 + sway, -12)
      ..close();
    c.drawPath(p, fillOf(k.cape));
  }

  // Legs.
  c.drawLine(Offset(-3, -20), Offset(-3 - legs, -2), lineOf(k.pants, 6));
  c.drawLine(Offset(3, -20), Offset(3 + legs, -2), lineOf(shade(k.pants, 0.12), 6));
  c.drawOval(Rect.fromCenter(center: Offset(-3 - legs + 1.5, -1), width: 8, height: 4),
      fillOf(0xFF1A1410));
  c.drawOval(Rect.fromCenter(center: Offset(3 + legs + 1.5, -1), width: 8, height: 4),
      fillOf(0xFF1A1410));

  // Back arm.
  final armSwing = moving && !k.zombie ? -step * 5 : 0.0;
  if (k.zombie) {
    c.drawLine(Offset(-4, -41), Offset(12, -40), lineOf(shade(k.robe, -0.2), 5));
  } else {
    c.drawLine(Offset(-5, -41), Offset(-7 + armSwing, -27),
        lineOf(shade(k.robe, -0.2), 5));
    c.drawCircle(Offset(-7 + armSwing, -26), 2.6, fillOf(k.skin));
  }

  // Robe.
  final hem = k.longRobe ? -9.0 : -19.0;
  final flare = k.longRobe ? 12.0 : 10.0;
  final sway = moving ? step * 1.5 : 0.0;
  final waist = k.female ? 6.5 : 8.0;
  final robe = Path()
    ..moveTo(-8, -45)
    ..quadraticBezierTo(0, -48, 8, -45)
    ..lineTo(waist, -30)
    ..lineTo(flare + sway, hem)
    ..quadraticBezierTo(0 + sway, hem + 3, -flare + sway, hem)
    ..lineTo(-waist, -30)
    ..close();
  c.drawPath(robe, fillOf(k.robe));
  // Lapel and hem trim.
  c.drawLine(Offset(-3, -46), Offset(4, -32), lineOf(k.trim, 2.4));
  c.drawLine(Offset(-flare + sway + 1, hem - 1), Offset(flare + sway - 1, hem - 1),
      lineOf(k.trim, 2.2));
  // Sash.
  c.drawRect(Rect.fromLTRB(-waist - 0.5, -32, waist + 0.5, -28), fillOf(k.trim));
  c.drawLine(Offset(-2, -29), Offset(-4 + sway, -20), lineOf(k.trim, 2));

  // Head.
  const hy = -54.0;
  if (k.hair == Hair.long) {
    final p = Path()
      ..moveTo(-8, hy - 2)
      ..quadraticBezierTo(-11, hy + 14, -6 + sway, hy + 20)
      ..lineTo(0, hy + 6)
      ..close();
    c.drawPath(p, fillOf(k.hairColor));
  }
  c.drawRect(Rect.fromLTRB(-2.5, hy + 5, 3.5, hy + 9), fillOf(shade(k.skin, -0.1)));
  c.drawCircle(const Offset(1, hy), 8, fillOf(k.zombie ? 0xFF9FB89A : k.skin));
  _hair(c, k, hy);
  // Eye.
  if (k.hair != Hair.hood || !k.mask) {
    c.drawCircle(Offset(5, hy - 0.5), 1.3, fillOf(0xFF1A1410));
  }
  if (k.female) {
    c.drawCircle(Offset(6.2, hy + 3.4), 0.9, fillOf(0xFFC0584A));
  }
  if (k.mask) {
    final p = Path()
      ..moveTo(-1, hy + 1)
      ..lineTo(9.4, hy + 0.5)
      ..lineTo(7, hy + 7)
      ..lineTo(0, hy + 8)
      ..close();
    c.drawPath(p, fillOf(shade(k.robe, -0.35)));
  }
  if (k.zombie) {
    // Talisman on the forehead.
    c.drawRect(Rect.fromLTRB(4, hy - 7, 8, hy + 5), fillOf(0xFFE8D24A));
    c.drawLine(Offset(6, hy - 5), Offset(6, hy + 3), lineOf(0xFFB3261E, 0.9));
  }

  // Front arm + weapon.
  double hx, hyH, wAng;
  if (k.zombie) {
    hx = 15;
    hyH = -41;
    wAng = 0;
  } else if (cast && attack > 0) {
    hx = 9 + 8 * attack;
    hyH = -40;
    wAng = -0.3;
  } else if (attack > 0) {
    // Raised behind the head, then down across the body.
    final a = 1 - attack;
    final swing = -2.3 + 3.0 * Curves.easeOut(a);
    hx = 4 + math.cos(swing) * 12;
    hyH = -42 + math.sin(swing) * 12;
    wAng = swing;
  } else {
    hx = 7 + (moving ? step * 4 : 0);
    hyH = -28;
    wAng = _idleAngle(k.weapon);
  }
  _weapon(c, k, hx, hyH, wAng, attack, behind: true);
  c.drawLine(Offset(4, -41), Offset(hx, hyH), lineOf(k.robe, 5));
  c.drawCircle(Offset(hx, hyH), 2.8, fillOf(k.skin));
  _weapon(c, k, hx, hyH, wAng, attack, behind: false);
  c.restore();
}

class Curves {
  static double easeOut(double t) => 1 - (1 - t) * (1 - t);
  static double easeIn(double t) => t * t;
}

double _idleAngle(Weapon w) => switch (w) {
      Weapon.staff => -1.35,
      Weapon.spear => -1.3,
      Weapon.saber || Weapon.bigSaber => -0.9,
      Weapon.sword => 0.9,
      Weapon.dagger => 1.2,
      _ => 0.0,
    };

void _hair(Canvas c, HumanLook k, double hy) {
  final hc = k.hairColor;
  switch (k.hair) {
    case Hair.bald:
      // Monk: ordination dots.
      c.drawCircle(Offset(-1, hy - 5), 0.9, fillOf(0xFFB07040));
      c.drawCircle(Offset(2, hy - 6.5), 0.9, fillOf(0xFFB07040));
    case Hair.topknot:
      c.drawArc(Rect.fromCircle(center: Offset(1, hy), radius: 8.4), math.pi,
          math.pi, true, fillOf(hc));
      c.drawRect(Rect.fromLTRB(-7.4, hy - 2, -2, hy + 4), fillOf(hc));
      c.drawCircle(Offset(-1, hy - 9.5), 3.4, fillOf(hc));
      c.drawLine(Offset(-5, hy - 9.5), Offset(3, hy - 9.5), lineOf(0xFFD8C090, 1));
    case Hair.bun:
      c.drawArc(Rect.fromCircle(center: Offset(1, hy), radius: 8.4), math.pi,
          math.pi, true, fillOf(hc));
      c.drawRect(Rect.fromLTRB(-7.4, hy - 2, -2, hy + 5), fillOf(hc));
      c.drawCircle(Offset(-2, hy - 10), 4.2, fillOf(hc));
      c.drawLine(Offset(-8, hy - 12), Offset(4, hy - 8), lineOf(0xFFE8C547, 1.2));
    case Hair.long:
      c.drawArc(Rect.fromCircle(center: Offset(1, hy), radius: 8.5), math.pi * 0.95,
          math.pi * 1.1, true, fillOf(hc));
      c.drawRect(Rect.fromLTRB(-7.6, hy - 2, -1, hy + 6), fillOf(hc));
      c.drawCircle(Offset(-1, hy - 9), 3, fillOf(hc));
      c.drawCircle(Offset(-1, hy - 9), 1.4, fillOf(0xFF7FDBFF));
    case Hair.hood:
      final p = Path()
        ..moveTo(-9, hy + 7)
        ..quadraticBezierTo(-11, hy - 12, 2, hy - 10.5)
        ..quadraticBezierTo(11, hy - 9, 9.5, hy - 1)
        ..lineTo(4, hy - 3)
        ..lineTo(-2, hy + 8)
        ..close();
      c.drawPath(p, fillOf(shade(k.robe, -0.25)));
    case Hair.turban:
      c.drawOval(Rect.fromLTRB(-8.5, hy - 12, 9.5, hy - 2), fillOf(k.trim));
      c.drawLine(Offset(-8, hy - 4), Offset(9, hy - 6), lineOf(shade(k.trim, -0.3), 1.2));
    case Hair.zombieHat:
      c.drawRect(Rect.fromLTRB(-9, hy - 9, 11, hy - 6), fillOf(0xFF1A1A22));
      c.drawRect(Rect.fromLTRB(-6, hy - 15, 8, hy - 8), fillOf(0xFF2A2A3A));
      c.drawCircle(Offset(1, hy - 16), 2, fillOf(0xFFB3261E));
    case Hair.crown:
      c.drawArc(Rect.fromCircle(center: Offset(1, hy), radius: 8.4), math.pi,
          math.pi, true, fillOf(hc));
      final p = Path()
        ..moveTo(-6, hy - 7)
        ..lineTo(-4, hy - 15)
        ..lineTo(-1, hy - 9)
        ..lineTo(2, hy - 17)
        ..lineTo(4, hy - 9)
        ..lineTo(7, hy - 15)
        ..lineTo(8, hy - 7)
        ..close();
      c.drawPath(p, fillOf(0xFFE8C547));
      c.drawCircle(Offset(2, hy - 10), 1.5, fillOf(0xFFB3261E));
    case Hair.nunCap:
      c.drawArc(Rect.fromCircle(center: Offset(1, hy), radius: 8.8), math.pi * 0.9,
          math.pi * 1.15, true, fillOf(_nunCap));
      c.drawRect(Rect.fromLTRB(-8.2, hy - 2, -2, hy + 7), fillOf(_nunCap));
    case Hair.straw:
      final p = Path()
        ..moveTo(-13, hy - 3)
        ..lineTo(1, hy - 15)
        ..lineTo(15, hy - 3)
        ..close();
      c.drawPath(p, fillOf(0xFFCDAE6A));
      c.drawLine(Offset(-13, hy - 3), Offset(15, hy - 3), lineOf(0xFF8A6A3A, 1.2));
  }
  if (k.band != 0) {
    c.drawLine(Offset(-7.5, hy - 3), Offset(8.6, hy - 3.5), lineOf(k.band, 2.4));
    c.drawLine(Offset(-7.5, hy - 3), Offset(-12, hy + 1 + math.sin(_t) * 1.5),
        lineOf(k.band, 1.6));
  }
}

double _t = 0;
void setClock(double t) => _t = t;

void _weapon(Canvas c, HumanLook k, double x, double y, double ang, double attack,
    {required bool behind}) {
  final w = k.weapon;
  // Long weapons pass behind the hand; small ones in front.
  final isBehind = w == Weapon.staff || w == Weapon.spear;
  if (behind != isBehind) return;
  c.save();
  c.translate(x, y);
  c.rotate(ang);
  if (k.glow != 0) {
    final g = Paint()
      ..color = col(k.glow).withValues(alpha: 0.45 * _alpha)
      ..maskFilter = softBlur(4);
    c.drawRect(const Rect.fromLTRB(-2, -3, 30, 3), g);
  }
  if (k.starBlade) drawStarBlade(c, w, _t, front: false);
  switch (w) {
    case Weapon.staff:
      c.drawLine(const Offset(-18, 0), const Offset(34, 0), lineOf(0xFF8A5A2A, 3.4));
      c.drawLine(const Offset(30, 0), const Offset(35, 0), lineOf(0xFFE8C547, 4));
      c.drawLine(const Offset(-19, 0), const Offset(-14, 0), lineOf(0xFFE8C547, 4));
    case Weapon.spear:
      c.drawLine(const Offset(-16, 0), const Offset(36, 0), lineOf(0xFF6A4A2A, 2.6));
      final p = Path()
        ..moveTo(36, -3.4)
        ..lineTo(46, 0)
        ..lineTo(36, 3.4)
        ..close();
      c.drawPath(p, fillOf(k.blade));
      c.drawCircle(const Offset(35, 0), 2.2, fillOf(0xFFB3261E));
    case Weapon.saber || Weapon.bigSaber:
      final big = w == Weapon.bigSaber ? 1.35 : 1.0;
      c.drawLine(const Offset(-4, 0), const Offset(3, 0), lineOf(0xFF3A2A1A, 3));
      c.drawLine(const Offset(3, -3.5), const Offset(3, 3.5), lineOf(0xFFB08A3A, 2));
      final p = Path()
        ..moveTo(4, -2.4 * big)
        ..lineTo(24 * big, -3.2 * big)
        ..quadraticBezierTo(29 * big, -1.5 * big, 27 * big, 3 * big)
        ..lineTo(4, 2.6 * big)
        ..close();
      c.drawPath(p, fillOf(k.blade));
      c.drawLine(Offset(5, -1.2 * big), Offset(23 * big, -1.8 * big),
          lineOf(shade(k.blade, 0.4), 0.8));
    case Weapon.sword:
      c.drawLine(const Offset(-5, 0), const Offset(2, 0), lineOf(0xFF3A2A1A, 2.6));
      c.drawLine(const Offset(2, -4), const Offset(2, 4), lineOf(0xFFB08A3A, 2));
      final p = Path()
        ..moveTo(3, -1.6)
        ..lineTo(29, -1.1)
        ..lineTo(33, 0)
        ..lineTo(29, 1.1)
        ..lineTo(3, 1.6)
        ..close();
      c.drawPath(p, fillOf(k.blade));
      c.drawLine(const Offset(-5, 0), const Offset(-9, 4), lineOf(0xFFB3261E, 1.2));
    case Weapon.dagger:
      final p = Path()
        ..moveTo(1, -1.8)
        ..lineTo(14, 0)
        ..lineTo(1, 1.8)
        ..close();
      c.drawPath(p, fillOf(k.blade));
      c.drawLine(const Offset(-3, 0), const Offset(1, 0), lineOf(0xFF2A1A10, 2.4));
    case Weapon.darts:
      for (var i = 0; i < 3; i++) {
        c.save();
        c.rotate(-0.4 + i * 0.4);
        final p = Path()
          ..moveTo(3, -1)
          ..lineTo(11, 0)
          ..lineTo(3, 1)
          ..close();
        c.drawPath(p, fillOf(k.blade));
        c.restore();
      }
    case Weapon.none:
      break;
  }
  if (k.starBlade) drawStarBlade(c, w, _t, front: true);
  c.restore();
}

// ------------------------------------------------------------------ mobs

/// Draws any monster at local origin (feet), facing right, unscaled
/// (the caller applies [MobDef.size]).
/// [chibi] picks the new outlined style where a body plan has one.
void drawMob(Canvas c, MobDef d,
    {double walk = 0,
    bool moving = false,
    double attack = 0,
    double t = 0,
    bool chibi = true}) {
  final sheet = chibi && d.boss ? BossSprites.of(d) : null;
  if (sheet != null) {
    // A painted boss (tool/pet_sheet.js) where there is one.
    final (tall, lift) = BossSprites.fit(d, moving: moving && attack <= 0);
    sheet.draw(c, tall, lift, walk: walk, moving: moving, attack: attack, t: t);
    return;
  }
  if (chibi && d.boss && BossSprites.loading(d)) return;
  switch (d.body) {
    case Body.quad:
      if (chibi) {
        drawQuadChibi(c, d, walk: walk, moving: moving, attack: attack, t: t);
      } else {
        _quad(c, d, walk, moving, attack, t);
      }
    case Body.human:
      (chibi ? drawChibi : drawHuman)(c, _humanFor(d),
          walk: walk, moving: moving, attack: attack, cast: d.ranged, t: t);
    case Body.serpent:
      chibi
          ? drawSerpentChibi(c, d, walk: walk, moving: moving, attack: attack, t: t)
          : _serpent(c, d, walk, moving, attack, t);
    case Body.bug:
      if (d.variant == 'crab') {
        drawCrabChibi(c, d, walk: walk, moving: moving, attack: attack, t: t);
      } else if (d.variant == 'scorpion') {
        chibi
            ? drawScorpionChibi(c, d, walk: walk, moving: moving, attack: attack, t: t)
            : _scorpion(c, d, walk, moving, attack, t);
      } else {
        chibi
            ? drawSpiderChibi(c, d, walk: walk, moving: moving, attack: attack, t: t)
            : _spider(c, d, walk, moving, attack, t);
      }
    case Body.flyer:
      chibi
          ? drawFlyerChibi(c, d, walk: walk, moving: moving, attack: attack, t: t)
          : _flyer(c, d, walk, moving, attack, t);
    case Body.brute:
      chibi
          ? drawBruteChibi(c, d, walk: walk, moving: moving, attack: attack, t: t)
          : _brute(c, d, walk, moving, attack, t);
  }
}

final Map<String, HumanLook> _humanCache = {};

HumanLook _humanFor(MobDef d) => _humanCache.putIfAbsent(d.id, () {
      switch (d.variant) {
        case 'pirate':
          return HumanLook(
              skin: 0xFFC08A5A, robe: d.c1, trim: d.c2, pants: 0xFF3A2A1A,
              hair: Hair.turban, band: d.c2, weapon: Weapon.saber,
              blade: d.c3, longRobe: false);
        case 'zombie':
          return HumanLook(
              skin: 0xFF9FB89A, robe: d.c1, trim: 0xFFB3261E, pants: 0xFF1A1A22,
              hair: Hair.zombieHat, zombie: true);
        case 'darts':
          return HumanLook(
              skin: 0xFFE0B48A, robe: d.c1, trim: d.c3, pants: d.c2,
              hair: Hair.hood, mask: true, weapon: Weapon.darts, longRobe: false);
        case 'dagger':
          return HumanLook(
              skin: 0xFFD8A880, robe: d.c1, trim: d.c3, pants: d.c2,
              hair: Hair.hood, mask: true, weapon: Weapon.dagger, longRobe: false);
        case 'spear':
          return HumanLook(
              skin: 0xFFC08A5A, robe: d.c1, trim: d.c2, pants: 0xFF4A3420,
              hair: Hair.turban, weapon: Weapon.spear, blade: d.c3, longRobe: false);
        case 'bigSaber':
          return HumanLook(
              skin: 0xFFC8946A, robe: d.c1, trim: d.c2, pants: 0xFF2A2018,
              hair: Hair.topknot, band: d.c2, weapon: Weapon.bigSaber,
              blade: d.c3, cape: 0xFF5A1A14, longRobe: false);
        case 'swordsman':
          return HumanLook(
              skin: 0xFFE0B48A, robe: d.c1, trim: d.c3, pants: d.c2,
              hair: Hair.long, band: d.c3, weapon: Weapon.sword,
              blade: 0xFFE8EEF4);
        case 'ancient':
          return HumanLook(
              skin: 0xFFD8C8C0, robe: d.c1, trim: d.c3, pants: d.c2,
              hairColor: 0xFFF2F2F6, hair: Hair.long, weapon: Weapon.sword,
              blade: d.c3, cape: 0xFF120A18, glow: d.c3);
        // Boss Hoàng Kim (1.12.0).
        case 'gbSpear':
          return HumanLook(
              skin: 0xFFD8A880, robe: d.c1, trim: d.c2, pants: 0xFF3A2418,
              hair: Hair.crown, hairColor: 0xFF1E1A18, weapon: Weapon.spear,
              blade: d.c3, cape: d.c2, armor: d.c1, glow: 0xFFFFD34A, longRobe: false);
        case 'gbBandit':
          return HumanLook(
              skin: 0xFFB8845A, robe: d.c1, trim: d.c3, pants: 0xFF1E1610,
              hair: Hair.topknot, band: d.c2, weapon: Weapon.bigSaber,
              blade: 0xFFE8EEF4, cape: d.c2, glow: 0xFFFF6A3A, longRobe: false);
        case 'gbLady':
          return HumanLook(
              skin: 0xFFF2D8C8, robe: d.c1, trim: d.c2, pants: d.c2,
              hair: Hair.bun, hairColor: 0xFF1A1A2A, female: true, weapon: Weapon.sword,
              blade: d.c3, cape: 0xFFBFE0FF, glow: d.c3);
        // Boss Hoàng Kim Mộc and Hỏa (1.28.0).
        case 'gbWood':
          return HumanLook(
              skin: 0xFFC8A880, robe: d.c1, trim: d.c2, pants: d.c2,
              hair: Hair.long, hairColor: 0xFFE8E8DC, band: d.c3, weapon: Weapon.staff,
              blade: d.c3, cape: 0xFF1E4A22, glow: d.c3);
        case 'gbFire':
          return HumanLook(
              skin: 0xFFD8A078, robe: d.c1, trim: d.c3, pants: d.c2,
              hair: Hair.crown, hairColor: 0xFF2A0E0A, weapon: Weapon.saber,
              blade: d.c3, cape: d.c2, armor: d.c1, glow: 0xFFFF6A1A, longRobe: false);
        case 'demonLord':
          return HumanLook(
              skin: 0xFFE0C0B0, robe: d.c1, trim: d.c3, pants: d.c2,
              hairColor: 0xFFE8E8F0, hair: Hair.crown, weapon: Weapon.sword,
              blade: 0xFFFF4A4A, cape: 0xFF1A0A0A, glow: 0xFFFF2A2A);
        default:
          return HumanLook(
              skin: 0xFFC8946A, robe: d.c1, trim: d.c2, pants: 0xFF2A2018,
              hair: d.id == 'cultist' ? Hair.hood : Hair.topknot,
              band: d.id == 'cultist' ? 0 : 0xFF3A2A1A, weapon: Weapon.saber,
              blade: d.c3, longRobe: false);
      }
    });

void _quad(Canvas c, MobDef d, double walk, bool moving, double attack, double t) {
  final v = d.variant;
  final boar = v == 'boar';
  final kylin = v == 'kylin';
  final fire = v == 'fireWolf' || kylin;
  final legLen = boar ? 9.0 : 13.0;
  final step = moving ? math.sin(walk * 2.2) * 5 : 0.0;
  final lunge = attack > 0 ? math.sin(attack * math.pi) * 6 : 0.0;
  final by = -legLen - 8;
  c.save();
  c.translate(lunge, 0);
  // Tail.
  final tail = Path()
    ..moveTo(-18, by - 2)
    ..quadraticBezierTo(-30, by - 10 + math.sin(t * 6) * 3, -32, by + 2);
  c.drawPath(tail, lineOf(boar ? d.c2 : d.c1, boar ? 2 : 5));
  if (fire) {
    c.drawCircle(Offset(-32, by), 4 + math.sin(t * 12), fillOf(0xFFFFB03A));
  }
  // Far legs.
  final legC = shade(d.c1, -0.25);
  c.drawLine(Offset(-12, by + 4), Offset(-12 - step, -1), lineOf(legC, 4.5));
  c.drawLine(Offset(12, by + 4), Offset(12 + step, -1), lineOf(legC, 4.5));
  // Body.
  c.drawOval(Rect.fromCenter(center: Offset(0, by), width: 40, height: boar ? 24 : 18),
      fillOf(d.c1));
  c.drawOval(Rect.fromCenter(center: Offset(2, by + 4), width: 28, height: 8),
      fillOf(d.c2));
  if (boar) {
    for (var i = 0; i < 5; i++) {
      c.drawLine(Offset(-10 + i * 5.0, by - 11), Offset(-12 + i * 5.0, by - 15),
          lineOf(d.c2, 1.6));
    }
  }
  if (kylin) {
    for (var i = 0; i < 4; i++) {
      c.drawCircle(Offset(-10 + i * 6.0, by - 2), 3, fillOf(shade(d.c1, 0.25)));
    }
  }
  // Near legs.
  c.drawLine(Offset(-8, by + 4), Offset(-8 + step, -1), lineOf(d.c1, 5));
  c.drawLine(Offset(15, by + 4), Offset(15 - step, -1), lineOf(d.c1, 5));
  // Head.
  final hx = 21.0, hy = by - (boar ? 2 : 6);
  if (fire || v == 'wolf') {
    // Mane / ruff.
    c.drawCircle(Offset(hx - 6, hy + 1), 9,
        fillOf(fire ? (kylin ? d.c3 : d.c2) : d.c2));
  }
  c.drawCircle(Offset(hx, hy), 8, fillOf(d.c1));
  final snout = Path()
    ..moveTo(hx + 3, hy - 3)
    ..lineTo(hx + (boar ? 13 : 14), hy + 1)
    ..lineTo(hx + 3, hy + 5)
    ..close();
  c.drawPath(snout, fillOf(boar ? shade(d.c1, 0.15) : d.c1));
  c.drawCircle(Offset(hx + (boar ? 12.5 : 13.5), hy + 1), 1.8, fillOf(0xFF1A1410));
  if (boar) {
    c.drawLine(Offset(hx + 9, hy + 4), Offset(hx + 12, hy - 1), lineOf(d.c3, 2));
  } else {
    // Ears.
    final ear = Path()
      ..moveTo(hx - 4, hy - 5)
      ..lineTo(hx - 2, hy - 14)
      ..lineTo(hx + 2, hy - 6)
      ..close();
    c.drawPath(ear, fillOf(shade(d.c1, -0.15)));
  }
  if (kylin) {
    c.drawLine(Offset(hx, hy - 7), Offset(hx + 4, hy - 17), lineOf(0xFFE8C547, 2.6));
  }
  // Eye.
  c.drawCircle(Offset(hx + 3, hy - 2), 1.6,
      fillOf(fire ? 0xFFFFE04A : (d.hanh == Hanh.thuy ? 0xFF3FA7E0 : 0xFF1A1410)));
  if (fire) {
    for (var i = 0; i < 3; i++) {
      final fx = -8.0 + i * 8, fy = by - 10 - math.sin(t * 10 + i) * 2;
      c.drawCircle(Offset(fx, fy), 3, fillOf(0xCCFF8A3D));
    }
  }
  c.restore();
}

void _serpent(Canvas c, MobDef d, double walk, bool moving, double attack, double t) {
  final wave = walk * 2.5 + t * 2;
  final rise = attack > 0 ? math.sin(attack * math.pi) * 8 : 0.0;
  // Coils from tail to head.
  for (var i = 0; i < 9; i++) {
    final f = i / 8;
    final x = -26 + f * 40;
    final y = -6 + math.sin(wave + f * 5) * 4 * (1 - f * 0.6) - f * f * (14 + rise);
    final r = 3 + f * 4;
    c.drawCircle(Offset(x, y), r, fillOf(i.isEven ? d.c1 : shade(d.c1, 0.12)));
    if (i % 2 == 1) {
      c.drawCircle(Offset(x, y + r * 0.4), r * 0.5, fillOf(d.c2));
    }
  }
  final hy = -20.0 - rise, hx = 17.0;
  c.drawOval(Rect.fromCenter(center: Offset(hx, hy), width: 16, height: 10), fillOf(d.c1));
  c.drawCircle(Offset(hx + 3, hy - 2), 1.6, fillOf(d.boss ? d.c3 : 0xFFFFE04A));
  if ((t * 3).floor().isEven) {
    c.drawLine(Offset(hx + 8, hy + 1), Offset(hx + 14, hy + 1), lineOf(0xFFE84B3A, 1.2));
  }
  if (d.boss) {
    // Hood.
    final p = Path()
      ..moveTo(hx - 6, hy - 4)
      ..quadraticBezierTo(hx - 14, hy + 8, hx - 4, hy + 10)
      ..lineTo(hx, hy)
      ..close();
    c.drawPath(p, fillOf(d.c2));
  }
}

void _spider(Canvas c, MobDef d, double walk, bool moving, double attack, double t) {
  final step = moving ? walk * 3 : 0.0;
  for (var side = 0; side < 2; side++) {
    for (var i = 0; i < 4; i++) {
      final ph = math.sin(step + i * 1.4 + side * math.pi) * 3;
      final bx = -4.0 + i * 4, by = -12.0;
      final kx = bx + (i - 1.5) * 7 + ph, ky = by - 9;
      final fx = bx + (i - 1.5) * 11 + ph, fy = -1.0;
      final colr = side == 0 ? shade(d.c1, -0.2) : d.c1;
      c.drawLine(Offset(bx, by), Offset(kx, ky), lineOf(colr, 2.2));
      c.drawLine(Offset(kx, ky), Offset(fx, fy), lineOf(colr, 2));
    }
  }
  c.drawOval(Rect.fromCenter(center: const Offset(-8, -15), width: 20, height: 16),
      fillOf(d.c1));
  c.drawOval(Rect.fromCenter(center: const Offset(-9, -17), width: 8, height: 6),
      fillOf(d.c2));
  c.drawCircle(const Offset(5, -13), 6, fillOf(shade(d.c1, 0.1)));
  for (var i = 0; i < 3; i++) {
    c.drawCircle(Offset(7 + i * 1.6, -15 + (i == 1 ? -1 : 0)), 1.1, fillOf(0xFFE84B3A));
  }
  if (attack > 0) {
    c.drawLine(const Offset(9, -11), Offset(13 + attack * 3, -8), lineOf(0xFFEEEEEE, 1.4));
  }
}

void _scorpion(Canvas c, MobDef d, double walk, bool moving, double attack, double t) {
  final step = moving ? walk * 3 : 0.0;
  for (var i = 0; i < 3; i++) {
    final ph = math.sin(step + i * 1.7) * 3;
    c.drawLine(Offset(-6.0 + i * 6, -8), Offset(-10.0 + i * 7 + ph, -1),
        lineOf(shade(d.c1, -0.25), 2.2));
  }
  // Segmented body.
  for (var i = 0; i < 4; i++) {
    c.drawOval(Rect.fromCenter(center: Offset(-8.0 + i * 6, -10), width: 10, height: 9),
        fillOf(i.isEven ? d.c1 : shade(d.c1, -0.1)));
  }
  // Tail arching over the back; strikes forward on attack.
  final strike = attack > 0 ? math.sin(attack * math.pi) : 0.0;
  var px = -12.0, py = -12.0;
  for (var i = 0; i < 5; i++) {
    final a = -math.pi * 0.55 - i * 0.42 + strike * 0.6;
    final nx = px + math.cos(a) * -6, ny = py + math.sin(a) * 6;
    c.drawCircle(Offset(nx, ny), 3.6 - i * 0.3, fillOf(i.isEven ? d.c1 : d.c2));
    px = nx;
    py = ny;
  }
  c.drawCircle(Offset(px + 3, py + 1), 2.6, fillOf(d.boss ? d.c3 : 0xFF2A1A0A));
  // Claws.
  final open = math.sin(t * 5) * 0.2 + 0.3;
  for (final s in [-1.0, 1.0]) {
    c.drawLine(Offset(12, -10 + s * 2), Offset(18, -12 + s * 3), lineOf(d.c1, 2.6));
    c.save();
    c.translate(18, -12 + s * 3);
    c.rotate(s * open);
    c.drawOval(const Rect.fromLTRB(0, -3, 8, 3), fillOf(shade(d.c1, 0.1)));
    c.restore();
  }
  c.drawCircle(const Offset(13, -12), 1.2, fillOf(0xFF1A0A0A));
}

void _flyer(Canvas c, MobDef d, double walk, bool moving, double attack, double t) {
  final hover = -38 + math.sin(t * 3 + walk * 0.3) * 4;
  switch (d.variant) {
    case 'bat':
      final flap = math.sin(t * 16) * 0.8;
      c.save();
      c.translate(0, hover);
      for (final s in [-1.0, 1.0]) {
        final p = Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(s * 10, -10 - flap * 8, s * 22, -4 - flap * 10)
          ..lineTo(s * 17, 1)
          ..lineTo(s * 12, -1)
          ..lineTo(s * 8, 3)
          ..close();
        c.drawPath(p, fillOf(s < 0 ? shade(d.c1, -0.2) : d.c1));
      }
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: 10, height: 12), fillOf(d.c1));
      c.drawCircle(const Offset(2, -2), 1.3, fillOf(d.c2));
      c.drawCircle(const Offset(-2, -2), 1.3, fillOf(d.c2));
      c.restore();
    case 'ghost':
      c.save();
      c.translate(0, hover);
      final sway = math.sin(t * 4) * 3;
      final p = Path()
        ..moveTo(-9, 0)
        ..quadraticBezierTo(-10, -18, 0, -18)
        ..quadraticBezierTo(10, -18, 9, 0)
        ..quadraticBezierTo(6 + sway, 16, -2 + sway * 2, 22)
        ..quadraticBezierTo(-4, 10, -9, 0)
        ..close();
      c.drawPath(p, fillOf(0xAA000000 | (d.c1 & 0xFFFFFF)));
      c.drawCircle(const Offset(3, -9), 2, fillOf(d.c2));
      c.drawCircle(const Offset(-2, -9), 2, fillOf(d.c2));
      c.restore();
    default:
      // Wisp: a flame-ish spirit.
      c.save();
      c.translate(0, hover);
      final glow = Paint()
        ..color = col(d.c1).withValues(alpha: 0.35 * _alpha)
        ..maskFilter = softBlur(8);
      c.drawCircle(Offset.zero, 16, glow);
      final f = Path()
        ..moveTo(-9, 2)
        ..quadraticBezierTo(-10, -12, -2, -22 + math.sin(t * 9) * 3)
        ..quadraticBezierTo(2, -12, 5, -16 + math.cos(t * 7) * 2)
        ..quadraticBezierTo(11, -6, 9, 2)
        ..quadraticBezierTo(0, 12, -9, 2)
        ..close();
      c.drawPath(f, fillOf(d.c1));
      c.drawCircle(const Offset(0, -2), 5, fillOf(d.c2));
      c.drawCircle(const Offset(2, -3), 1.2, fillOf(0xFF1A1A2A));
      c.drawCircle(const Offset(-2, -3), 1.2, fillOf(0xFF1A1A2A));
      c.restore();
  }
}

void _brute(Canvas c, MobDef d, double walk, bool moving, double attack, double t) {
  final step = moving ? math.sin(walk * 1.6) * 4 : 0.0;
  final golem = d.variant == 'golem';
  final smash = attack > 0 ? math.sin(attack * math.pi) : 0.0;
  // Legs.
  c.drawLine(Offset(-6, -18), Offset(-6 - step, -2), lineOf(shade(d.c1, -0.2), 8));
  c.drawLine(Offset(6, -18), Offset(6 + step, -2), lineOf(d.c1, 8));
  // Back arm.
  c.drawLine(Offset(-10, -40), Offset(-14, -16 + step), lineOf(shade(d.c1, -0.2), 8));
  // Torso.
  if (golem) {
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-15, -48, 15, -16),
        const Radius.circular(5)), fillOf(d.c1));
    final crack = lineOf(d.c2, 2);
    c.drawLine(const Offset(-8, -44), const Offset(-2, -34), crack);
    c.drawLine(const Offset(-2, -34), const Offset(-6, -24), crack);
    c.drawLine(const Offset(6, -42), const Offset(9, -30), crack);
    final g = Paint()
      ..color = col(d.c2).withValues(alpha: 0.5 * _alpha)
      ..maskFilter = softBlur(5);
    c.drawCircle(const Offset(0, -34), 6, g);
  } else {
    c.drawOval(const Rect.fromLTRB(-16, -50, 16, -14), fillOf(d.c1));
    c.drawOval(const Rect.fromLTRB(-9, -42, 11, -20), fillOf(d.c2));
  }
  // Head.
  final hy = -52.0;
  c.drawCircle(Offset(4, hy), golem ? 8 : 9, fillOf(golem ? shade(d.c1, 0.1) : d.c1));
  if (!golem) {
    c.drawOval(Rect.fromCenter(center: Offset(8, hy + 2), width: 9, height: 7),
        fillOf(d.c2));
  }
  c.drawCircle(Offset(8, hy - 2), 1.6,
      fillOf(golem ? d.c2 : (d.variant == 'yeti' ? 0xFF3FA7E0 : 0xFFE84B3A)));
  if (d.boss) {
    for (var i = 0; i < 3; i++) {
      c.drawLine(Offset(-2.0 + i * 5, hy - 8), Offset(-3.0 + i * 5, hy - 15),
          lineOf(d.c3, 2.2));
    }
  }
  // Front arm, raised for the smash.
  final ax = 12 + smash * 8, ay = -16 - smash * 30;
  c.drawLine(const Offset(10, -42), Offset(ax, ay), lineOf(d.c1, 9));
  c.drawCircle(Offset(ax, ay), 6, fillOf(shade(d.c1, golem ? 0.1 : -0.1)));
}

/// The hero as they appear: sect, worn gear and outfit.
HumanLook lookOfHero(HeroData h) => heroLook(h.hanh,
    female: h.female,
    gear: HeroGear.of(h.equip, hideHat: h.hideHat, divine: h.divine),
    costume: costumeById[h.costume]);

/// A Lôi đài challenger's gear look: what they wear when their board row
/// says (1.12.1+), else every piece fitting their level.
HeroGear rivalGear(ArenaRival r) => lookGear(r.look, r.level, r.rebirths);

/// Gear look from a board row's [look], or level-fitting gear without one.
HeroGear lookGear(Map<String, dynamic>? look, int level, int rebirths) {
  if (look != null) {
    return HeroGear.of({for (final it in lookItems(look)) it.slot: it},
        hideHat: look['hh'] == true, divine: (look['dv'] as num?)?.toInt() ?? 0);
  }
  final tier = (level ~/ 20).clamp(0, maxGearTier);
  return HeroGear(weapon: tier, hat: tier, armor: tier, belt: tier, boots: tier, cape: rebirths > 0);
}

HumanLook rivalLook(ArenaRival r) =>
    heroLook(r.hanh, female: r.female, gear: rivalGear(r), costume: costumeById[r.look?['c'] as String? ?? '']);

/// A hiệp khách's gear look grows with hảo cảm: the weapon, belt, boots and
/// a cape. No helmet or armour plates (1.11.0), so they stay the people of
/// their painted portraits.
HeroGear companionGear(int bond) {
  final t = companionGearTier(bond);
  return HeroGear(weapon: t, belt: t, boots: t, cape: t >= 3);
}

/// Hair and headband as their portraits show them (null keeps the sect's).
const _companionHead = <String, (Hair?, int?, int?)>{
  'lamdiep': (Hair.bun, null, null),
  'macliet': (null, null, 0xFFC8342A),
  'truongphong': (null, 0xFFEDEDF0, null),
};

HumanLook companionLook(CompanionDef c, int bond) {
  final (hair, hairColor, band) = _companionHead[c.id] ?? (null, null, null);
  return heroLook(c.hanh,
      female: c.female, gear: companionGear(bond), costume: c.look, hair: hair, hairColor: hairColor, band: band);
}

/// Hero look for a sect wearing [gear] and, over it, [costume]; female
/// variants swap the hair. [hair], [hairColor] and [band] override the
/// sect's (a hiệp khách's own head).
HumanLook heroLook(Hanh h,
    {bool female = false,
    int glow = 0,
    HeroGear gear = HeroGear.none,
    CostumeDef? costume,
    Hair? hair,
    int? hairColor,
    int? band}) {
  final base = _sectLook(h, female, glow == 0 ? gear.glow : glow);
  final o = costume;
  final wt = gear.weapon;
  var blade = wt == 0 ? base.blade : _bladeByTier[wt];
  if (o != null && o.blade != 0) blade = o.blade;
  final trim = o?.trim ?? base.trim;
  var cape = gear.cape ? shade(trim, trim == 0xFF2A1A1A ? 0.25 : 0) : base.cape;
  if (o != null && o.cape != 0) cape = o.cape;
  var glowCol = base.glow != 0 ? base.glow : (wt >= maxGearTier ? blade : 0);
  if (o != null && o.glow != 0) glowCol = o.glow;
  if (gear.divine > 0) glowCol = divineColor(gear.divine);
  return HumanLook(
    skin: base.skin,
    robe: o?.robe ?? base.robe,
    trim: trim,
    pants: o?.pants ?? base.pants,
    hairColor: hairColor ?? base.hairColor,
    hair: hair ?? base.hair,
    weapon: base.weapon,
    blade: blade,
    female: base.female,
    mask: base.mask,
    band: band ?? base.band,
    cape: cape,
    longRobe: base.longRobe,
    glow: glowCol,
    hat: gear.hat,
    armor: o == null ? gear.armor : math.max(gear.armor, o.armor),
    belt: gear.belt,
    boots: gear.boots,
    weaponTier: wt,
    pendant: gear.pendant,
    aura: o != null && o.aura != 0 ? o.aura : (gear.divine >= 7 ? divineColor(gear.divine) : 0),
    brightGlow: gear.divine > 0,
    starBlade: gear.starBlade,
    // Over an outfit too: its colours stay on the skirt and trim.
    plate: gear.plate,
    // An outfit shows over the set, as it does over any gear.
    // An outfit over a Hoàng Kim set recolours only its cloth.
    goldSet: gear.goldSet,
  );
}

HumanLook _sectLook(Hanh h, bool female, int glow) {
  switch (h) {
    case Hanh.kim:
      return HumanLook(
          skin: 0xFFE8B888, robe: 0xFFE08A2E, trim: 0xFF9A2A1A, pants: 0xFF6A3A1A,
          hair: female ? Hair.nunCap : Hair.bald, weapon: Weapon.staff, female: female, glow: glow);
    case Hanh.moc:
      return HumanLook(
          skin: 0xFFE8BC92, robe: 0xFF2F5D3A, trim: 0xFF7A3A8A, pants: 0xFF1E2A22,
          hair: female ? Hair.long : Hair.topknot, mask: !female,
          weapon: Weapon.darts, blade: 0xFFB8E0A0, female: female,
          longRobe: false, glow: glow);
    case Hanh.thuy:
      return HumanLook(
          skin: 0xFFF2CCA8, robe: 0xFFDDEEF8, trim: 0xFF3F8FC8, pants: 0xFFE8F2F8,
          hair: female ? Hair.long : Hair.topknot, weapon: Weapon.sword,
          blade: 0xFFBFE8FF, female: female, glow: glow == 0 ? 0xFF7FDBFF : glow);
    case Hanh.hoa:
      return HumanLook(
          skin: 0xFFDCA47A, robe: 0xFFB3261E, trim: 0xFF2A1A1A, pants: 0xFF3A2A20,
          hair: female ? Hair.bun : Hair.topknot, band: 0xFFFFB03A,
          weapon: Weapon.saber, blade: 0xFFE8E0D8, female: female,
          longRobe: false, glow: glow);
    case Hanh.tho:
      return HumanLook(
          skin: 0xFFE8B888, robe: 0xFFC9A15A, trim: 0xFF2A3A5A, pants: 0xFF5A4A3A,
          hair: Hair.bun, weapon: Weapon.sword, blade: 0xFFF0E8C8,
          female: female, glow: glow);
  }
}

/// Where a weapon's glow runs along its local x axis (hand at 0).
(double, double) _bladeSpan(Weapon w) => switch (w) {
      Weapon.staff => (-20, 40),
      Weapon.spear => (-16, 48),
      Weapon.saber => (4, 32),
      Weapon.bigSaber => (4, 42),
      Weapon.sword => (3, 36),
      Weapon.dagger || Weapon.darts => (0, 16),
      Weapon.none => (0, 0),
    };

/// A ★10 weapon (1.32.1), in the weapon's own frame: [front] false draws a
/// pulsing red glow under the blade, true red sparks running along it.
void drawStarBlade(Canvas c, Weapon w, double t, {required bool front}) {
  if (w == Weapon.none) return;
  final (a, b) = _bladeSpan(w);
  const red = starHighColor;
  if (!front) {
    final pulse = 0.5 + 0.5 * math.sin(t * 4);
    c.drawRect(
        Rect.fromLTRB(a - 4, -7, b + 4, 7),
        Paint()
          ..color = col(red).withValues(alpha: (0.35 + 0.25 * pulse) * _alpha)
          ..maskFilter = softBlur(7));
    c.drawRect(
        Rect.fromLTRB(a, -2.6, b, 2.6),
        Paint()
          ..color = col(0xFFFF9A8A).withValues(alpha: (0.35 + 0.3 * pulse) * _alpha)
          ..maskFilter = softBlur(2.5));
    return;
  }
  final glow = Paint()..maskFilter = softBlur(1.6);
  final core = Paint();
  for (var i = 0; i < 3; i++) {
    final ph = (t * 0.9 + i / 3) % 1;
    final x = a + (b - a) * ph;
    final y = math.sin(ph * math.pi * 2 + i) * 2.2;
    final s = math.sin(ph * math.pi) * 2.6 + 0.6;
    final al = math.sin(ph * math.pi) * _alpha;
    glow.color = col(red).withValues(alpha: 0.9 * al);
    c.drawCircle(Offset(x, y), s * 1.2, glow);
    final star = Path()
      ..moveTo(x, y - s)
      ..lineTo(x + s * 0.3, y - s * 0.3)
      ..lineTo(x + s, y)
      ..lineTo(x + s * 0.3, y + s * 0.3)
      ..lineTo(x, y + s)
      ..lineTo(x - s * 0.3, y + s * 0.3)
      ..lineTo(x - s, y)
      ..lineTo(x - s * 0.3, y - s * 0.3)
      ..close();
    core.color = col(0xFFFFE8E0).withValues(alpha: al);
    c.drawPath(star, core);
  }
}
