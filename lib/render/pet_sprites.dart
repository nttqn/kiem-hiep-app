import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/services.dart' show rootBundle;

import 'art_figures.dart' show tintAlpha, tintFlash;

/// A pet drawn from a painted sprite sheet
/// (`assets/art/pet/beast_<look>[_<stage>].webp` + `.json`, made by
/// tool/pet_sheet.js) instead of code. An evolution looks for its own
/// sheet; without one it keeps the code drawing (its colours are its own).
class PetSprites {
  PetSprites._();

  static final Map<String, PetSheet?> _cache = {};
  static final Map<String, int> _used = {};
  static final Stopwatch _clock = Stopwatch()..start();
  static int _nextSweep = 0;

  /// Sheets kept decoded at most; beyond it the least recently drawn,
  /// unseen for [_idleMs], are let go (the pet screen shows them all).
  static const int maxLoaded = 8;
  static const int _idleMs = 8000;

  /// Tests: draw the code pets.
  static bool off = false;

  static String key(String look, int stage) => stage <= 0 ? 'beast_$look' : 'beast_${look}_$stage';

  /// Standing height in the pet's own drawing units (as the code pets are
  /// drawn, before the world's scale), and how far above the ground its
  /// lowest point floats (the crane stands, and flies when [moving]).
  static (double, double) fit(String look, {bool moving = false}) => switch (look) {
        'crane' => (58, moving ? 10 : 0),
        'dragon' => (54, 8),
        'turtle' => (38, 0),
        'kylin' => (50, 0),
        _ => (48, 0),
      };

  /// The sheet to draw [look] at [stage] with, or null (no sheet, or still
  /// loading: it is asked for and comes on a later frame).
  static PetSheet? of(String look, int stage) {
    if (off) return null;
    final k = key(look, stage);
    if (!_cache.containsKey(k)) {
      _load(k);
      return null;
    }
    final s = _cache[k];
    if (s != null) _used[k] = _clock.elapsedMilliseconds;
    _sweep();
    return s;
  }

  static void _sweep() {
    final now = _clock.elapsedMilliseconds;
    if (now < _nextSweep) return;
    _nextSweep = now + 2000;
    final loaded = [for (final e in _cache.entries) if (e.value != null) e.key];
    if (loaded.length <= maxLoaded) return;
    loaded.sort((a, b) => (_used[a] ?? 0).compareTo(_used[b] ?? 0));
    for (final k in loaded.take(loaded.length - maxLoaded)) {
      if (now - (_used[k] ?? 0) < _idleMs) break;
      _cache.remove(k)?.image.dispose();
      _used.remove(k);
    }
  }

  static Future<void> _load(String k) async {
    if (_cache.containsKey(k)) return;
    _cache[k] = null;
    _used[k] = _clock.elapsedMilliseconds;
    try {
      final meta = jsonDecode(await rootBundle.loadString('assets/art/pet/$k.json')) as Map<String, dynamic>;
      final data = await rootBundle.load('assets/art/pet/$k.webp');
      final codec = await instantiateImageCodec(Uint8List.sublistView(data));
      _cache[k] = PetSheet((await codec.getNextFrame()).image, meta);
    } catch (_) {}
  }

  /// Loads a sheet now (tools and tests).
  static Future<void> preload(String look, int stage) => _load(key(look, stage));
}

class PetSheet {
  PetSheet(this.image, Map<String, dynamic> m)
      : cellW = (m['cellW'] as num).toDouble(),
        cellH = (m['cellH'] as num).toDouble(),
        anchorX = (m['anchorX'] as num).toDouble(),
        baseY = (m['baseY'] as num).toDouble(),
        height = (m['height'] as num).toDouble(),
        cols = (m['cols'] as num).toInt(),
        rows = [for (final r in m['rows'] as List) r as String],
        idle = [for (final i in m['idle'] as List? ?? const [0, 1, 2, 3]) (i as num).toInt()];

  final Image image;
  final double cellW, cellH, anchorX, baseY, height;
  final int cols;
  final List<String> rows;

  /// The order the standing frames are played in, four a second (a blink
  /// drawn in two of the four would look sleepy played straight).
  final List<int> idle;
  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;

  /// Draws the frame for this moment at the local origin, facing right,
  /// [tall] units high, its lowest point [lift] above the origin; honours
  /// setTint's flash and fade. [attack] runs 1 → 0 over a strike.
  void draw(Canvas c, double tall, double lift,
      {double walk = 0, bool moving = false, double attack = 0, double t = 0}) {
    final String row;
    final int frame;
    if (attack > 0 && rows.contains('attack')) {
      row = 'attack';
      frame = ((1 - attack) * cols).floor().clamp(0, cols - 1);
    } else if (moving) {
      row = 'run';
      // One stride of the code pets (sin(walk * 2.2)) = one pass of the row.
      frame = (walk * 2.2 / (2 * math.pi) * cols).floor() % cols;
    } else {
      row = 'idle';
      frame = idle[(t * 4).floor() % idle.length];
    }
    final r = math.max(0, rows.indexOf(row));
    final s = tall / height;
    final src = Rect.fromLTWH(frame * cellW, r * cellH, cellW, cellH);
    final dst = Rect.fromLTWH(-anchorX * s, -baseY * s - lift, cellW * s, cellH * s);
    final flash = tintFlash;
    _paint
      ..color = Color.fromRGBO(255, 255, 255, tintAlpha)
      ..colorFilter = flash > 0 ? ColorFilter.mode(Color.fromRGBO(255, 255, 255, flash), BlendMode.srcATop) : null;
    c.drawImageRect(image, src, dst, _paint);
  }
}
