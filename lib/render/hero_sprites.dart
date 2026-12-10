import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/services.dart' show rootBundle;

import '../core/hanh.dart';
import 'art_figures.dart' show tintAlpha, tintFlash;

/// Trial (branch sprite-hero): the hero drawn from a painted sprite sheet
/// (`assets/art/hero/hero_<hanh>_<m|f>.webp` + `.json`, made by
/// tool/hero_sheet.js) instead of the code-drawn chibi. A sect without a
/// sheet, or one that fails to load, keeps the chibi.
class HeroSprites {
  HeroSprites._();

  static final Map<String, HeroSheet?> _cache = {};

  static String key(Hanh h, bool female) => 'hero_${h.name}_${female ? 'f' : 'm'}';

  static HeroSheet? of(Hanh h, bool female) => _cache[key(h, female)];

  /// The seated sheet (`hero_<k>_ride`), used on a mount.
  static HeroSheet? ride(Hanh h, bool female) => _cache['${key(h, female)}_ride'];

  static Future<void> load(Hanh h, bool female) =>
      Future.wait([_load(key(h, female)), _load('${key(h, female)}_ride')]);

  static Future<void> _load(String k) async {
    if (_cache.containsKey(k)) return;
    _cache[k] = null;
    try {
      final meta = jsonDecode(await rootBundle.loadString('assets/art/hero/$k.json')) as Map<String, dynamic>;
      final data = await rootBundle.load('assets/art/hero/$k.webp');
      final codec = await instantiateImageCodec(Uint8List.sublistView(data));
      final img = (await codec.getNextFrame()).image;
      _cache[k] = HeroSheet(img, meta);
    } catch (_) {}
  }
}

class HeroSheet {
  HeroSheet(this.image, Map<String, dynamic> m)
      : cellW = (m['cellW'] as num).toDouble(),
        cellH = (m['cellH'] as num).toDouble(),
        anchorX = (m['anchorX'] as num).toDouble(),
        baseY = (m['baseY'] as num).toDouble(),
        bodyH = (m['bodyH'] as num).toDouble(),
        cols = (m['cols'] as num).toInt(),
        rows = [for (final r in m['rows'] as List) r as String];

  final Image image;
  final double cellW, cellH, anchorX, baseY, bodyH;
  final int cols;
  final List<String> rows;

  /// World units a standing hero is tall (the chibi is about this).
  static const double height = 66;

  /// World units a seated rider is tall, foot to hair.
  static const double rideHeight = 52;

  /// How far a seated rider's lowest foot hangs below the saddle.
  static const double legDrop = 13;

  bool get isRide => rows.contains('ride');

  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;

  /// Draws the frame for this moment with the feet at the origin, facing
  /// right (the caller mirrors for left), honouring the hit flash and
  /// fade set by setTint.
  void draw(Canvas c, {double walk = 0, bool moving = false, double attack = 0, double t = 0}) {
    final String row;
    final int frame;
    if (isRide) {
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
    final r = math.max(0, rows.indexOf(row));
    final src = Rect.fromLTWH(frame * cellW, r * cellH, cellW, cellH);
    final s = (isRide ? rideHeight : height) / bodyH;
    final dy = isRide ? legDrop : 0.0;
    final dst = Rect.fromLTWH(-anchorX * s, -baseY * s + dy, cellW * s, cellH * s);
    final flash = tintFlash, alpha = tintAlpha;
    _paint
      ..color = Color.fromRGBO(255, 255, 255, alpha)
      ..colorFilter = flash > 0
          ? ColorFilter.mode(Color.fromRGBO(255, 255, 255, flash), BlendMode.srcATop)
          : null;
    c.drawImageRect(image, src, dst, _paint);
  }
}
