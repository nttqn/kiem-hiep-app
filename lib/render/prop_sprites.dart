import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../core/scenery.dart';
import 'art_scenery.dart';

/// Chế độ máy yếu (1.32.0): the heavy still scenery drawn from baked
/// images. Most props are 3 to 9 shapes (a tree is seven circles), not
/// worth an image. Bamboo (33 a clump; Trúc Lâm 1,305 shapes a frame ->
/// ~300), plum (23), palm (17), coral and the still landmarks (17-50) are.
/// Interleaved raster probe (medians): no slower anywhere (Trúc Lâm 10.2
/// -> 9.7 ms, Đông Hải 8.6 -> 8.8, Hoa Sơn 11.8 -> 11.9), while the GPU
/// is spared the shapes. The misty pine was left out: its big half-clear
/// picture made Vân Vụ slower (11.2 -> 13.4 ms). Props with moving fire or
/// smoke (braziers, lanterns, the shrine, the Buddha, the wreck) stay
/// drawn. Each one in view is drawn once, at rest (lite drops the sway),
/// then laid as one image. Kept under [budgetBytes], least recently used
/// dropped first; [bakesPerFrame] a frame, the rest drawn as shapes until
/// their turn.
class PropSprites {
  static const int bakesPerFrame = 3;
  static const int budgetBytes = 16 << 20;

  /// Off to draw every prop as shapes even in lite (comparisons, tests).
  static bool enabled = true;

  /// Where each baked kind's shapes fall at scale 1, measured over the
  /// field maps' props and poses, plus room.
  static const Map<String, Rect> boxes = {
    'bamboo': Rect.fromLTRB(-24, -130, 36, 12),
    'plum': Rect.fromLTRB(-40, -84, 38, 14),
    'palm': Rect.fromLTRB(-58, -96, 56, 14),
    'coral': Rect.fromLTRB(-24, -46, 22, 12),
    'lm_gate': Rect.fromLTRB(-122, -174, 120, 22),
    'lm_stele': Rect.fromLTRB(-60, -124, 60, 22),
    'lm_pavilion': Rect.fromLTRB(-94, -134, 92, 26),
    'lm_ruin': Rect.fromLTRB(-116, -124, 116, 26),
    'lm_pagoda': Rect.fromLTRB(-80, -232, 80, 24),
  };

  static bool baked(Prop p) => enabled && boxes.containsKey(p.kind);

  final LinkedHashMap<Prop, _Img> _cache = LinkedHashMap.identity();
  int _bytes = 0;
  int _baked = 0;
  double _px = 0;

  int get bytes => _bytes;
  int get count => _cache.length;

  void beginFrame(double pxPerUnit) {
    _baked = 0;
    final px = (pxPerUnit * 8).roundToDouble() / 8;
    if (px != _px) {
      clear();
      _px = px;
    }
  }

  void clear() {
    for (final i in _cache.values) {
      i.image.dispose();
    }
    _cache.clear();
    _bytes = 0;
  }

  /// Draws [p] where it stands; false when its image is not ready (the
  /// caller draws the shapes).
  bool draw(Canvas c, Prop p) {
    final box = boxes[p.kind];
    if (box == null || _px <= 0) return false;
    var img = _cache.remove(p);
    if (img == null) {
      if (_baked >= bakesPerFrame) return false;
      _baked++;
      img = _bake(p, box);
      _bytes += img.bytes;
      while (_bytes > budgetBytes && _cache.isNotEmpty) {
        final old = _cache.remove(_cache.keys.first)!;
        _bytes -= old.bytes;
        old.image.dispose();
      }
    }
    _cache[p] = img;
    final dst = Rect.fromLTRB(p.x + box.left * p.s, p.y + box.top * p.s, p.x + box.right * p.s, p.y + box.bottom * p.s);
    c.drawImageRect(img.image, Rect.fromLTWH(0, 0, img.image.width.toDouble(), img.image.height.toDouble()), dst,
        Paint()..filterQuality = FilterQuality.low);
    return true;
  }

  _Img _bake(Prop p, Rect box) {
    final scale = _px * p.s;
    final w = math.max(1, (box.width * scale).ceil()), h = math.max(1, (box.height * scale).ceil());
    final rec = ui.PictureRecorder();
    final c = Canvas(rec)
      ..scale(w / box.width, h / box.height)
      ..translate(-box.left, -box.top);
    // At rest: the prop at the origin, scale 1, no sway.
    drawProp(c, Prop(p.kind, 0, 0, 1, p.v), 0);
    final pic = rec.endRecording();
    final img = pic.toImageSync(w, h);
    pic.dispose();
    return _Img(img, w * h * 4);
  }
}

class _Img {
  _Img(this.image, this.bytes);
  final ui.Image image;
  final int bytes;
}
