import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/content.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/ma_vuc.dart';
import 'package:kiem_hiep/core/world.dart';
import 'package:kiem_hiep/render/mob_sprites.dart';
import 'package:kiem_hiep/render/quality.dart';
import 'package:kiem_hiep/render/world_renderer.dart';

import 'v130_realm_test.dart' show geared;

/// Chế độ máy yếu (1.32.0): monsters drawn from baked images.
class _Count implements Canvas {
  final Map<String, int> ops = {};
  int depth = 1;
  int of(String n) => ops[n] ?? 0;
  int get shapes => ['drawPath', 'drawLine', 'drawCircle', 'drawOval', 'drawArc'].fold(0, (a, n) => a + of(n));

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

World _crowd() {
  final h = geared(99, Hanh.thuy)..rebirths = 6;
  h.recompute();
  final w = World.dungeon(h, maVucFloor(122, 2), seed: 3)..auto = true;
  for (var i = 0; i < 240; i++) {
    w.player
      ..maxHp = 1e15
      ..hp = 1e15;
    w.update(1 / 30);
    w.events.clear();
  }
  return w;
}

void _frame(WorldRenderer r, World w, double t) {
  final rec = ui.PictureRecorder();
  r.render(Canvas(rec), const Size(760, 344), w, t, 1 / 30);
  rec.endRecording().dispose();
}

void main() {
  tearDown(() {
    liteGraphics = false;
    MobSprites.enabled = true;
  });

  test('every body plan has a box that holds its shapes', () {
    for (final b in Body.values) {
      final box = MobSprites.boxOf(b);
      expect(box.left, lessThan(-20));
      expect(box.right, greaterThan(25));
      expect(box.bottom, greaterThan(0));
    }
    expect(MobSprites.baked(mobById['hhWolf']!), isTrue);
    expect(MobSprites.baked(mobById['hhLord']!), isFalse, reason: 'bosses stay vector');
  });

  test('a lite crowd is drawn from images, far fewer shapes', () {
    liteGraphics = true;
    final w = _crowd();
    final alive = w.mobs.where((m) => m.alive && MobSprites.baked(m.def)).length;
    expect(alive, greaterThan(10));
    final r = WorldRenderer();
    for (var i = 0; i < 80; i++) {
      _frame(r, w, 10 + i / 30);
    }
    expect(r.sprites.count, greaterThan(0));
    expect(r.sprites.bytes, lessThanOrEqualTo(MobSprites.budgetBytes));
    final on = _Count();
    r.render(on, const Size(760, 344), w, 10 + 80 / 30, 1 / 30);
    MobSprites.enabled = false;
    final off = _Count();
    WorldRenderer().render(off, const Size(760, 344), w, 10 + 80 / 30, 1 / 30);
    expect(on.of('drawImageRect'), greaterThan(5));
    expect(on.shapes, lessThan(off.shapes * 0.6));
    r.dispose();
    expect(r.sprites.count, 0);
    expect(r.sprites.bytes, 0);
  });

  test('full graphics keep vector monsters and no images', () {
    final w = _crowd();
    final r = WorldRenderer();
    for (var i = 0; i < 10; i++) {
      _frame(r, w, 10 + i / 30);
    }
    expect(r.sprites.count, 0);
  });

  test('a moving loop is 20 poses; a new scale drops them', () {
    liteGraphics = true;
    final s = MobSprites()..beginFrame(2);
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    for (var k = 0; k < 40; k++) {
      s.beginFrame(2);
      expect(s.draw(c, mobById['hhWolf']!, moving: true, attack: 0, t: k / 10, uid: 1), isTrue);
    }
    rec.endRecording().dispose();
    expect(s.count, MobSprites.loop * MobSprites.movingFps);
    s.beginFrame(3);
    expect(s.count, 0, reason: 'a new scale drops the old images');
  });
}
