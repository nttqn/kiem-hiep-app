import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/services.dart' show rootBundle;

import '../core/mounts.dart';
import 'art_figures.dart' show tintAlpha, tintFlash;

/// Trial (branch sprite-hero): a mount drawn from a painted sprite sheet
/// (`assets/art/mount/ride_<id>.webp` + `.json`, made by
/// tool/mount_sheet.js) instead of code. A dressed mount looks for its own
/// sheet (`ride_<skin id>`): the base mount's colours would be wrong, so
/// without one it keeps the code drawing, as does a mount with no sheet.
class MountSprites {
  MountSprites._();

  static final Map<String, MountSheet?> _cache = {};
  static final Map<String, int> _used = {};
  static final Stopwatch _clock = Stopwatch()..start();
  static int _nextSweep = 0;

  /// Sheets kept decoded at most; beyond it the least recently drawn,
  /// unseen for [_idleMs], are let go.
  static const int maxLoaded = 8;
  static const int _idleMs = 8000;

  static String key(MountDef d) => 'ride_${d.skin.isNotEmpty ? d.skin : d.id}';

  /// The sheet to draw [d] with, or null (no sheet, or still loading: it
  /// is asked for and comes on a later frame).
  static MountSheet? of(MountDef d) {
    if (d.look == 'sword') return null;
    final k = key(d);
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
      final meta = jsonDecode(await rootBundle.loadString('assets/art/mount/$k.json')) as Map<String, dynamic>;
      final data = await rootBundle.load('assets/art/mount/$k.webp');
      final codec = await instantiateImageCodec(Uint8List.sublistView(data));
      _cache[k] = MountSheet((await codec.getNextFrame()).image, meta);
    } catch (_) {}
  }

  /// Loads [d]'s sheet now (tools and tests).
  static Future<void> preload(MountDef d) => _load(key(d));
}

class MountSheet {
  MountSheet(this.image, Map<String, dynamic> m)
      : cellW = (m['cellW'] as num).toDouble(),
        cellH = (m['cellH'] as num).toDouble(),
        anchorX = (m['anchorX'] as num).toDouble(),
        baseY = (m['baseY'] as num).toDouble(),
        cols = (m['cols'] as num).toInt(),
        rows = [for (final r in m['rows'] as List) r as String],
        seat = [for (final s in m['seat'] as List) (s as num).toDouble()],
        size = (m['size'] as num?)?.toDouble() ?? 1 {
    final idle = seat.take(cols).toList()..sort();
    seat0 = idle[idle.length >> 1];
  }

  final Image image;
  final double cellW, cellH, anchorX, baseY;
  final int cols;
  final List<String> rows;

  /// Each frame's saddle height above the feet, sheet pixels; [seat0] that
  /// of a standing mount.
  final List<double> seat;
  late final double seat0;

  /// Drawn this much bigger than its seat alone says (a camel, whose humps
  /// put the seat high for the body).
  final double size;

  final Paint _paint = Paint()..filterQuality = FilterQuality.medium;

  /// Draws the frame for this moment, feet at the origin and the saddle top
  /// [seatH] world units above them, facing right; honours setTint's flash
  /// and fade. Leaves the canvas moved by the frame's bob (as the flying
  /// sword does), so the rider drawn next rises and falls with the run.
  void draw(Canvas c, double seatH, {double walk = 0, bool moving = false, double t = 0}) {
    final row = moving ? 'run' : 'idle';
    // One stride of the code mount (sin(walk * 2.2)) = one pass of the row.
    final frame = moving ? (walk * 2.2 / (2 * math.pi) * cols).floor() % cols : (t * 4).floor() % cols;
    final r = math.max(0, rows.indexOf(row));
    final s = seatH / seat0;
    final src = Rect.fromLTWH(frame * cellW, r * cellH, cellW, cellH);
    final dst = Rect.fromLTWH(-anchorX * s, -baseY * s, cellW * s, cellH * s);
    final flash = tintFlash;
    _paint
      ..color = Color.fromRGBO(255, 255, 255, tintAlpha)
      ..colorFilter = flash > 0 ? ColorFilter.mode(Color.fromRGBO(255, 255, 255, flash), BlendMode.srcATop) : null;
    c.drawImageRect(image, src, dst, _paint);
    final i = r * cols + frame;
    if (i < seat.length) c.translate(0, -(seat[i] - seat0) * s);
  }
}
