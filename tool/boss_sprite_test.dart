// flutter test tool/boss_sprite_test.dart → build/shots/boss_<id>.png for
// each boss with a painted sheet in assets/art/boss/: the code boss, then 4
// frames, for idle, run and attack; the hero stands by the first for size.
// Prints how tall every code boss is, in drawMob's units (BossSprites.fit).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/content.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/render/art_figures.dart';
import 'package:kiem_hiep/render/hero_sprites.dart';
import 'package:kiem_hiep/render/pet_sprites.dart';

void main() {
  testWidgets('boss sprite sheets', (t) async {
    await t.runAsync(() async {
      await HeroSprites.load(Hanh.hoa, false);
      final hero = HeroSprites.pick(Hanh.hoa, false, ride: false, gold: false);
      for (final d in [for (final m in mobById.values) if (m.boss) m]) {
        await _measure(d);
        await BossSprites.preload(d);
        if (BossSprites.of(d) != null) await _shot(d, hero);
      }
    });
  });
}

Future<void> _measure(MobDef d) async {
  BossSprites.off = true;
  final rec = ui.PictureRecorder();
  final c = Canvas(rec)
    ..translate(400, 600)
    ..scale(5);
  drawMob(c, d, t: 0.3);
  BossSprites.off = false;
  final img = await rec.endRecording().toImage(800, 800);
  final px = (await img.toByteData())!;
  var top = 800;
  for (var i = 0; i < 800 * 800; i++) {
    if (px.getUint8(i * 4 + 3) > 120) {
      top = i ~/ 800;
      break;
    }
  }
  // ignore: avoid_print
  print('${d.id} ${d.body.name} ${(600 - top) / 5} size ${d.size}');
}

Future<void> _shot(MobDef d, HeroSheet? hero) async {
  const sc = 1.5, cw = 210.0, ch = 210.0;
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.drawRect(const Rect.fromLTWH(0, 0, cw * 5 * sc, ch * 3 * sc), Paint()..color = const Color(0xFF6A8A4A));
  for (var r = 0; r < 3; r++) {
    for (var i = 0; i < 5; i++) {
      final k = i == 0 ? 1 : i - 1;
      BossSprites.off = i == 0;
      c.save();
      c.translate((i + 0.5) * cw * sc, (r + 1) * ch * sc - 24);
      c.scale(sc);
      if (i == 0) {
        c.save();
        c.translate(-75, 0);
        hero?.draw(c, t: 0.01);
        c.restore();
      }
      c.scale(d.size);
      drawShadow(c, 20);
      drawMob(c, d,
          t: k / 4 + 0.01,
          moving: r == 1,
          walk: (k + 0.5) / 4 * 2 * 3.14159 / 2.2,
          attack: r == 2 ? 1 - (k + 0.5) / 4 : 0);
      c.restore();
    }
  }
  BossSprites.off = false;
  final img = await rec.endRecording().toImage((cw * 5 * sc).round(), (ch * 3 * sc).round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory('build/shots').createSync(recursive: true);
  File('build/shots/${BossSprites.key(d)}.png').writeAsBytesSync(png!.buffer.asUint8List());
}
