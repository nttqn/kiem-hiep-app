import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/content.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/scenery.dart';
import 'package:kiem_hiep/core/world.dart';
import 'package:kiem_hiep/render/art_scenery.dart';
import 'package:kiem_hiep/render/prop_sprites.dart';
import 'package:kiem_hiep/render/quality.dart';
import 'package:kiem_hiep/render/world_renderer.dart';

import 'v130_realm_test.dart' show geared;

/// Chế độ máy yếu (1.32.0): heavy still scenery drawn from baked images.
class _Count implements Canvas {
  final Map<String, int> ops = {};
  int depth = 1;
  int of(String n) => ops[n] ?? 0;
  int get shapes => ['drawPath', 'drawLine', 'drawCircle', 'drawOval', 'drawArc', 'drawRect', 'drawRRect']
      .fold(0, (a, n) => a + of(n));

  @override
  dynamic noSuchMethod(Invocation i) {
    final n = i.memberName.toString().replaceAll('Symbol("', '').replaceAll('")', '');
    ops[n] = of(n) + 1;
    switch (n) {
      case 'getSaveCount':
        return depth;
      case 'save' || 'saveLayer':
        depth++;
        return null;
      case 'restore':
        depth--;
        return null;
      case 'getTransform':
        return Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);
      case 'getLocalClipBounds' || 'getDestinationClipBounds':
        return const Rect.fromLTWH(-1e5, -1e5, 2e5, 2e5);
    }
    return null;
  }
}

World _field(String id) {
  final h = geared(99, Hanh.thuy)..rebirths = 6;
  h.recompute();
  return World.field(h, mapById[id]!, seed: 3)..auto = true;
}

void main() {
  tearDown(() {
    liteGraphics = false;
    PropSprites.enabled = true;
  });

  test('each baked kind lies inside its box, every variant on the field maps', () async {
    final seen = <String, Set<int>>{};
    for (final m in fieldMaps) {
      for (final p in _field(m.id).scenery.props) {
        if (PropSprites.boxes.containsKey(p.kind)) (seen[p.kind] ??= {}).add(p.v % 8);
      }
    }
    expect(seen.keys, containsAll(['bamboo', 'plum', 'palm']));
    const size = 600, ox = 300, oy = 420;
    for (final e in seen.entries) {
      final box = PropSprites.boxes[e.key]!;
      for (final v in e.value) {
        final rec = ui.PictureRecorder();
        final c = Canvas(rec)..translate(ox.toDouble(), oy.toDouble());
        drawProp(c, Prop(e.key, 0, 0, 1, v), 0);
        final img = await rec.endRecording().toImage(size, size);
        final bd = (await img.toByteData())!;
        img.dispose();
        var out = 0, inside = 0;
        for (var y = 0; y < size; y++) {
          for (var x = 0; x < size; x++) {
            if (bd.getUint8((y * size + x) * 4 + 3) <= 8) continue;
            inside++;
            if (!box.inflate(1).contains(Offset((x - ox).toDouble(), (y - oy).toDouble()))) out++;
          }
        }
        expect(inside, greaterThan(200), reason: "${e.key} v$v drew nothing");
        expect(out, 0, reason: '${e.key} v$v spills out of its box');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('lite Tử Trúc Lâm lays bamboo as images, within budget, cleared on dispose', () {
    liteGraphics = true;
    final w = _field('truclam');
    for (var i = 0; i < 30; i++) {
      w.player
        ..maxHp = 1e15
        ..hp = 1e15;
      w.update(1 / 30);
      w.events.clear();
    }
    int shapes(WorldRenderer r) {
      final c = _Count();
      r.render(c, const Size(760, 344), w, 1, 1 / 30);
      return c.shapes;
    }

    PropSprites.enabled = false;
    final plain = WorldRenderer();
    final before = shapes(plain);

    PropSprites.enabled = true;
    final r = WorldRenderer();
    // A few bakes a frame: after enough frames every bamboo in view is ready.
    for (var i = 0; i < 40; i++) {
      final rec = ui.PictureRecorder();
      r.render(Canvas(rec), const Size(760, 344), w, 1, 1 / 30);
      rec.endRecording().dispose();
    }
    expect(r.props.count, greaterThan(5));
    expect(r.props.bytes, lessThanOrEqualTo(PropSprites.budgetBytes));
    final after = shapes(r);
    expect(after, lessThan(before * 0.6), reason: 'shapes $before -> $after');

    r.dispose();
    expect(r.props.count, 0);
    expect(r.props.bytes, 0);
    plain.dispose();
  });

  test('out of lite nothing is baked', () {
    final w = _field('truclam');
    final r = WorldRenderer();
    final rec = ui.PictureRecorder();
    r.render(Canvas(rec), const Size(760, 344), w, 1, 1 / 30);
    rec.endRecording().dispose();
    expect(r.props.count, 0);
    r.dispose();
  });
}
