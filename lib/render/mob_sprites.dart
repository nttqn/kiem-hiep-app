import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../core/content.dart';
import 'art_figures.dart';

/// Chế độ máy yếu (1.32.0): monsters drawn from baked pictures instead of
/// their vector shapes. A monster is 30 to 75 path and stroke calls a
/// frame (about 40 on average); a crowd of 20 in Ma Vực made ~800 of them
/// and weak phones (a Xiaomi, lite on) stuttered as monsters were pulled
/// together. Here each kind is drawn once per pose into an image, and a
/// frame is one image call per monster.
///
/// Poses: a 2 s loop at [movingFps] while moving, at [idleFps] while still,
/// and [attackFrames] for a strike. Bosses and large monsters stay vector
/// (one on screen; a sharp image of them would be big). Images are kept
/// under [budgetBytes], least recently used dropped first, and only a few
/// are made a frame ([bakesPerFrame]); a monster whose pose is not ready
/// is drawn as before.
class MobSprites {
  static const double loop = 2;
  static const int movingFps = 10, idleFps = 5, attackFrames = 3;
  static const int bakesPerFrame = 4;
  static const int budgetBytes = 40 << 20;

  /// Monsters of up to this size are baked.
  static const double maxSize = 1.4;

  final LinkedHashMap<String, _Sprite> _cache = LinkedHashMap();
  int _bytes = 0;
  int _bakedThisFrame = 0;

  /// Pixels per world unit the last frame drew at (zoom x device pixels).
  double _px = 0;

  int get bytes => _bytes;
  int get count => _cache.length;

  /// Start of a frame at [pxPerUnit]; a new scale (Tầm nhìn changed, a
  /// rotation) drops every image made for the old one.
  void beginFrame(double pxPerUnit) {
    _bakedThisFrame = 0;
    final px = (pxPerUnit * 8).roundToDouble() / 8;
    if (px != _px) {
      clear();
      _px = px;
    }
  }

  void clear() {
    for (final s in _cache.values) {
      s.image.dispose();
    }
    _cache.clear();
    _bytes = 0;
  }

  /// Off to draw vector monsters even in lite (comparisons, tests).
  static bool enabled = true;

  static bool baked(MobDef d) => enabled && !d.boss && d.size <= maxSize;

  /// Draws [d] at the canvas origin, already scaled by the monster's size
  /// and facing, as [drawMob] would; false when no image is ready, so the
  /// caller draws the vector shapes.
  bool draw(Canvas c, MobDef d, {required bool moving, required double attack, required double t, required int uid,
      double flash = 0, double alpha = 1}) {
    if (_px <= 0) return false;
    final String key;
    final double walk, pt;
    final double atk;
    final ph = (t + uid * 0.37) % loop;
    if (attack > 0) {
      final k = math.min(attackFrames - 1, ((1 - attack) * attackFrames).floor());
      key = '${d.id}|a$k';
      atk = 1 - (k + 0.5) / attackFrames;
      walk = 0;
      pt = 0;
    } else if (moving) {
      final k = (ph * movingFps).floor() % (loop * movingFps).round();
      key = '${d.id}|m$k';
      pt = k / movingFps;
      // Three strides a loop, so the step closes on itself.
      walk = pt / loop * 3 * 2 * math.pi / 2.2;
      atk = 0;
    } else {
      final k = (ph * idleFps).floor() % (loop * idleFps).round();
      key = '${d.id}|i$k';
      pt = k / idleFps;
      walk = 0;
      atk = 0;
    }
    var s = _cache.remove(key);
    if (s == null) {
      if (_bakedThisFrame >= bakesPerFrame) return false;
      _bakedThisFrame++;
      s = _bake(d, moving: moving && attack <= 0, attack: atk, walk: walk, t: pt);
      _bytes += s.bytes;
      while (_bytes > budgetBytes && _cache.isNotEmpty) {
        final old = _cache.remove(_cache.keys.first)!;
        _bytes -= old.bytes;
        old.image.dispose();
      }
    }
    _cache[key] = s;
    final p = Paint()
      ..filterQuality = FilterQuality.low
      ..color = Color.fromRGBO(0, 0, 0, alpha.clamp(0, 1));
    if (flash > 0.02) p.colorFilter = _flashFilter(flash);
    c.drawImageRect(s.image, Rect.fromLTWH(0, 0, s.image.width.toDouble(), s.image.height.toDouble()), s.box, p);
    return true;
  }

  _Sprite _bake(MobDef d, {required bool moving, required double attack, required double walk, required double t}) {
    final box = boxOf(d.body);
    final scale = _px * d.size;
    final w = math.max(1, (box.width * scale).ceil()), h = math.max(1, (box.height * scale).ceil());
    final rec = ui.PictureRecorder();
    final c = Canvas(rec)
      ..scale(scale)
      ..translate(-box.left, -box.top);
    setTint();
    drawMob(c, d, walk: walk, moving: moving, attack: attack, t: t);
    final pic = rec.endRecording();
    final img = pic.toImageSync(w, h);
    pic.dispose();
    // The image covers [box] in the monster's own (size-scaled) units.
    return _Sprite(img, box, w * h * 4);
  }

  /// Where each body plan's shapes fall, in drawMob's units, measured over
  /// every monster, pose and strike (tool: bounds over mobById) plus room.
  static Rect boxOf(Body b) => switch (b) {
        Body.quad => const Rect.fromLTRB(-39, -54, 47, 7),
        Body.human => const Rect.fromLTRB(-33, -100, 69, 18),
        Body.serpent => const Rect.fromLTRB(-36, -72, 42, 8),
        Body.brute => const Rect.fromLTRB(-29, -80, 34, 7),
        Body.flyer => const Rect.fromLTRB(-35, -81, 34, 6),
        Body.bug => const Rect.fromLTRB(-36, -48, 35, 8),
      };

  static final Map<int, ColorFilter> _flashes = {};

  /// [col]'s hit flash (every colour toward white) as a filter, in steps.
  static ColorFilter _flashFilter(double f) {
    final k = (f.clamp(0, 1) * 8).round();
    return _flashes.putIfAbsent(k, () {
      final a = k / 8;
      return ColorFilter.matrix(<double>[
        1 - a, 0, 0, 0, 255 * a, //
        0, 1 - a, 0, 0, 255 * a, //
        0, 0, 1 - a, 0, 255 * a, //
        0, 0, 0, 1, 0,
      ]);
    });
  }
}

class _Sprite {
  _Sprite(this.image, this.box, this.bytes);
  final ui.Image image;
  final Rect box;
  final int bytes;
}
