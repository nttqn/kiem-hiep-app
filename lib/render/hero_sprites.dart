import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/painting.dart' show RadialGradient;
import 'package:flutter/services.dart' show rootBundle;

import '../core/hanh.dart';
import 'art_figures.dart' show HumanLook, col, tintAlpha, tintFlash;
import 'quality.dart' show liteGraphics, softBlur;

/// Trial (branch sprite-hero): the hero drawn from a painted sprite sheet
/// (`assets/art/hero/hero_<hanh>_<m|f>.webp` + `.json`, made by
/// tool/hero_sheet.js) instead of the code-drawn chibi. A sect without a
/// sheet, or one that fails to load, keeps the chibi.
class HeroSprites {
  HeroSprites._();

  static final Map<String, HeroSheet?> _cache = {};

  /// Sheets [load] has asked for once: it does not ask again for one
  /// dropped by [_sweep] (only [pick], when it is drawn, brings it back).
  static final Set<String> _asked = {};

  /// When each loaded sheet was last drawn, in [_clock] milliseconds.
  static final Map<String, int> _used = {};
  static final Stopwatch _clock = Stopwatch()..start();
  static int _nextSweep = 0;

  /// Sheets kept decoded at most (each ~3 MB in memory: all 40 would be
  /// ~140 MB, too much for low-end Mali phones); beyond it the least
  /// recently drawn, unseen for [_idleMs], are let go.
  static const int maxLoaded = 14;
  static const int _idleMs = 8000;

  /// Painted sheets exist for every sect, man and woman: the wardrobe's
  /// "Ẩn mũ" (the chibi's hat) has nothing to hide on them.
  static bool painted(Hanh h, bool female) => true;

  static String key(Hanh h, bool female) => 'hero_${h.name}_${female ? 'f' : 'm'}';

  /// The standing and the seated sheet if in memory (tools and tests).
  static HeroSheet? of(Hanh h, bool female) => _cache[key(h, female)];
  static HeroSheet? ride(Hanh h, bool female) => _cache['${key(h, female)}_ride'];

  /// The sheet to draw: seated on a mount ([ride]), in the Hoàng Kim set
  /// ([gold], `_gold` sheets) when there is one, else the plain one. A
  /// sheet not in memory is loaded for a later frame.
  static HeroSheet? pick(Hanh h, bool female, {bool ride = false, bool gold = false}) {
    final k = key(h, female) + (ride ? '_ride' : '');
    final g = gold ? _get(ride ? '${key(h, female)}_gold_ride' : '${key(h, female)}_gold') : null;
    final s = g ?? _get(k);
    _sweep();
    return s;
  }

  /// The extra poses of a standing sheet (`<name>_act`: casting a skill,
  /// hit, falling), or null while there is none or it is loading.
  static HeroSheet? act(String name) => _get('${name}_act');

  static HeroSheet? _get(String k) {
    if (!_cache.containsKey(k)) {
      _load(k);
      return null;
    }
    final s = _cache[k];
    if (s != null) _used[k] = _clock.elapsedMilliseconds;
    return s;
  }

  /// Lets the least recently drawn sheets go while more than [maxLoaded]
  /// are in memory.
  static void _sweep() {
    final now = _clock.elapsedMilliseconds;
    if (now < _nextSweep) return;
    _nextSweep = now + 2000;
    final loaded = [for (final e in _cache.entries) if (e.value != null) e.key];
    if (loaded.length <= maxLoaded) return;
    loaded.sort((a, b) => (_used[a] ?? 0).compareTo(_used[b] ?? 0));
    for (final k in loaded.take(loaded.length - maxLoaded)) {
      if (now - (_used[k] ?? 0) < _idleMs) break;
      _cache.remove(k)?.dispose();
      _used.remove(k);
    }
  }

  static const _variants = ['', '_ride', '_gold', '_gold_ride'];

  static Future<void> load(Hanh h, bool female) {
    final k = key(h, female);
    // Called every frame for companions: nothing to do once asked.
    if (_variants.every((v) => _asked.contains('$k$v'))) return Future.value();
    return Future.wait([for (final v in _variants) if (_asked.add('$k$v')) _load('$k$v')]);
  }

  static Future<void> _load(String k) async {
    if (_cache.containsKey(k)) return;
    _cache[k] = null;
    _used[k] = _clock.elapsedMilliseconds;
    try {
      final meta = jsonDecode(await rootBundle.loadString('assets/art/hero/$k.json')) as Map<String, dynamic>;
      final data = await rootBundle.load('assets/art/hero/$k.webp');
      final codec = await instantiateImageCodec(Uint8List.sublistView(data));
      final img = (await codec.getNextFrame()).image;
      Image? robe;
      try {
        final rd = await rootBundle.load('assets/art/hero/${k}_robe.webp');
        robe = (await (await instantiateImageCodec(Uint8List.sublistView(rd))).getNextFrame()).image;
      } catch (_) {}
      _cache[k] = HeroSheet(img, meta, robe: robe, name: k);
    } catch (_) {}
  }
}

class HeroSheet {
  HeroSheet(this.image, Map<String, dynamic> m, {this.robe, this.name = ''})
      : robeL = (m['robeL'] as num?)?.toDouble() ?? 128,
        cellW = (m['cellW'] as num).toDouble(),
        cellH = (m['cellH'] as num).toDouble(),
        anchorX = (m['anchorX'] as num).toDouble(),
        baseY = (m['baseY'] as num).toDouble(),
        bodyH = (m['bodyH'] as num).toDouble(),
        cols = (m['cols'] as num).toInt(),
        rows = [for (final r in m['rows'] as List) r as String];

  final Image image;

  /// The asset name, e.g. `hero_hoa_m_gold`.
  final String name;

  void dispose() {
    image.dispose();
    robe?.dispose();
  }

  /// The robe pixels (grey = luminance), recoloured for an outfit; and
  /// their median luminance, which maps to the outfit's robe colour.
  final Image? robe;
  final double robeL;
  final double cellW, cellH, anchorX, baseY, bodyH;
  final int cols;
  final List<String> rows;

  /// World units a standing hero is tall: a little over the chibi's head
  /// top, as the painted figure is slimmer and read smaller at 66.
  static const double height = 76;

  /// World units a seated rider is tall, foot to hair.
  static const double rideHeight = 67;

  /// How far a seated rider's lowest foot hangs below the saddle.
  static const double legDrop = 20;

  bool get isRide => rows.contains('ride');

  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;
  final Paint _robePaint = Paint()..filterQuality = FilterQuality.medium;
  final Paint _fx = Paint()..isAntiAlias = true;

  /// Draws the frame for this moment with the feet at the origin, facing
  /// right (the caller mirrors for left), honouring the hit flash and
  /// fade set by setTint. With [look], what the code-drawn hero would wear
  /// on top: an outfit's robe colour ([recolor]), weapon glow, drifting
  /// motes and the ★10 embers.
  ///
  /// From the standing sheet's `_act` poses when it has them: a [skill]
  /// cast (the running [attack] is a skill, not a basic blow), [hurt] (1
  /// right after a hit, falling to 0) and [dead] (falling, then lying).
  void draw(Canvas c,
      {double walk = 0,
      bool moving = false,
      double attack = 0,
      double t = 0,
      HumanLook? look,
      bool recolor = false,
      bool skill = false,
      double hurt = 0,
      bool dead = false}) {
    String row;
    int frame;
    var sh = this;
    final act = !isRide && (dead || hurt > 0 || (skill && attack > 0)) ? HeroSprites.act(name) : null;
    if (act != null && dead) {
      sh = act;
      row = 'hurt';
      frame = hurt > 0.3 ? 2 : 3;
    } else if (act != null && skill && attack > 0) {
      sh = act;
      row = 'cast';
      frame = ((1 - attack) * cols).floor().clamp(0, cols - 1);
    } else if (act != null && hurt > 0 && attack <= 0) {
      sh = act;
      row = 'hurt';
      frame = hurt > 0.5 ? 0 : 1;
    } else if (isRide) {
      // Seated: the saddle is at the origin, the feet hang below it.
      row = attack > 0 ? 'rideAttack' : 'ride';
      frame = attack > 0 ? ((1 - attack) * cols).floor().clamp(0, cols - 1) : (t * 4).floor() % cols;
    } else if (attack > 0) {
      row = 'attack';
      frame = ((1 - attack) * cols).floor().clamp(0, cols - 1);
    } else if (moving) {
      row = 'run';
      // One stride of the chibi (sin(walk * 1.7)) = one pass of the row.
      frame = (walk * 1.7 / (2 * math.pi) * cols).floor() % cols;
    } else {
      row = 'idle';
      frame = (t * 4).floor() % cols;
    }
    final r = math.max(0, sh.rows.indexOf(row));
    final src = Rect.fromLTWH(frame * sh.cellW, r * sh.cellH, sh.cellW, sh.cellH);
    final s = (isRide ? rideHeight : height) / sh.bodyH;
    final dy = isRide ? legDrop : 0.0;
    final dst = Rect.fromLTWH(-sh.anchorX * s, -sh.baseY * s + dy, sh.cellW * s, sh.cellH * s);
    final image = sh.image;
    final flash = tintFlash, alpha = tintAlpha;
    _paint
      ..color = Color.fromRGBO(255, 255, 255, alpha)
      ..colorFilter = flash > 0
          ? ColorFilter.mode(Color.fromRGBO(255, 255, 255, flash), BlendMode.srcATop)
          : null;
    final k = look;
    final mid = -height * (isRide ? 0.42 : 0.5) + dy;
    // Fallen: no glow or motes floating where the body stood.
    if (k != null && !dead) _back(c, k, t, mid);
    if (k != null && k.starBlade) _starGlow(c, image, src, dst, t, alpha);
    c.drawImageRect(image, src, dst, _paint);
    final rb = sh.robe, robeL = sh.robeL;
    if (k != null && recolor && rb != null && flash == 0) {
      final o = col(k.robe);
      final kr = o.r * 255 / robeL, kg = o.g * 255 / robeL, kb = o.b * 255 / robeL;
      _robePaint
        ..color = Color.fromRGBO(255, 255, 255, alpha)
        ..colorFilter = ColorFilter.matrix(<double>[
          kr, 0, 0, 0, 0, //
          0, kg, 0, 0, 0,
          0, 0, kb, 0, 0,
          0, 0, 0, 1, 0,
        ]);
      // The mask is stored smaller than the sheet (tool/hero_sheet.js).
      final rx = rb.width / image.width, ry = rb.height / image.height;
      c.drawImageRect(rb, Rect.fromLTWH(src.left * rx, src.top * ry, src.width * rx, src.height * ry), dst, _robePaint);
    }
    if (k != null && !dead) _front(c, k, t, mid);
  }

  /// A soft glow behind the body in the weapon's glow colour.
  void _back(Canvas c, HumanLook k, double t, double mid) {
    if (k.glow != 0) {
      // A radial fade, not a blur: the same soft edge in Chế độ máy yếu
      // (no blurs there) and cheap on every phone.
      final pulse = 0.8 + 0.2 * math.sin(t * 3);
      final g = col(k.glow);
      final r = Rect.fromCenter(center: Offset(4, mid), width: 56, height: height * 0.95);
      c.drawOval(
          r,
          Paint()
            ..shader = RadialGradient(colors: [
              g.withValues(alpha: (k.brightGlow ? 0.5 : 0.32) * pulse * tintAlpha),
              g.withValues(alpha: 0),
            ]).createShader(r));
    }
    if (k.aura != 0) _motes(c, k.aura, t, mid, behind: true);
  }

  /// ★10 weapon: the painted weapon moves frame to frame and sect to sect,
  /// so the chibi's glow along the blade becomes a pulsing red rim round
  /// the whole figure (its silhouette, blurred) plus sparkles in [_front].
  void _starGlow(Canvas c, Image image, Rect src, Rect dst, double t, double alpha) {
    final pulse = 0.5 + 0.5 * math.sin(t * 4);
    final red = const Color(0xFFFF2A1A).withValues(alpha: (0.55 + 0.35 * pulse) * alpha);
    _glowPaint.colorFilter = ColorFilter.mode(red, BlendMode.srcIn);
    if (liteGraphics) {
      // No blur in Chế độ máy yếu: the silhouette a little larger.
      c.drawImageRect(image, src, dst.inflate(1.6), _glowPaint);
      return;
    }
    c.saveLayer(dst.inflate(12), _blurLayer);
    c.drawImageRect(image, src, dst.inflate(1.2), _glowPaint);
    c.restore();
  }

  final Paint _glowPaint = Paint()..filterQuality = FilterQuality.low;
  final Paint _blurLayer = Paint()..imageFilter = ImageFilter.blur(sigmaX: 3.2, sigmaY: 3.2);

  void _front(Canvas c, HumanLook k, double t, double mid) {
    if (k.aura != 0) _motes(c, k.aura, t, mid, behind: false);
    if (k.starBlade) {
      // ★10 weapon: red-white star sparkles twinkling round the body, as
      // the chibi's run along its blade.
      final glow = Paint()..maskFilter = softBlur(1.6);
      for (var i = 0; i < 4; i++) {
        final ph = (t * 0.9 + i / 4) % 1;
        final al = math.sin(ph * math.pi) * tintAlpha;
        final s = math.sin(ph * math.pi) * 2.8 + 0.6;
        final x = math.sin(i * 2.4 + 1) * 20 + (ph - 0.5) * 10;
        final y = mid + math.cos(i * 1.7) * height * 0.3 - ph * 10;
        glow.color = const Color(0xFFFF3A2A).withValues(alpha: 0.9 * al);
        c.drawCircle(Offset(x, y), s * 1.3, glow);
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
        _fx.color = const Color(0xFFFFE8E0).withValues(alpha: al);
        c.drawPath(star, _fx);
      }
    }
  }

  void _motes(Canvas c, int argb, double t, double mid, {required bool behind}) {
    _fx.maskFilter = softBlur(1.2);
    for (var i = behind ? 0 : 1; i < 8; i += 2) {
      final ph = (t * 0.45 + i / 8) % 1;
      final x = math.sin(i * 2.3 + t * 1.3) * (10 + i);
      final y = mid + height * 0.45 - ph * height * 0.95;
      _fx.color = col(argb).withValues(alpha: math.sin(ph * math.pi) * 0.9 * col(argb).a);
      c.drawCircle(Offset(x, y), 1.4 + (i % 3) * 0.4, _fx);
    }
    _fx.maskFilter = null;
  }
}
