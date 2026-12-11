// flutter test tool/mount_sprite_test.dart → build/shots/mount_<id>.png for
// each mount (or ngoại hình) with a painted sheet in assets/art/mount/:
// row 1 the code mount, then the 4 standing frames; row 2 the code mount
// running, then the 4 run frames; a seated rider on every one.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/mount_skins.dart';
import 'package:kiem_hiep/core/mounts.dart';
import 'package:kiem_hiep/render/art_chibi.dart';
import 'package:kiem_hiep/render/art_figures.dart';
import 'package:kiem_hiep/render/hero_sprites.dart';
import 'package:kiem_hiep/render/mount_sprites.dart';

void main() {
  testWidgets('mount sprite sheets', (t) async {
    await t.runAsync(() async {
      await HeroSprites.load(Hanh.hoa, false);
      final rider = HeroSprites.ride(Hanh.hoa, false);
      final all = [
        ...mounts,
        for (final s in mountSkins)
          mountById[s.mount]!.skinned(s.c1, s.c2, s.c3, s.aura, skin: s.id),
      ];
      for (final m in all) {
        await MountSprites.preload(m);
        if (MountSprites.of(m) == null) continue;
        await _shot(m, rider);
      }
    });
  });
}

Future<void> _shot(MountDef m, HeroSheet? rider) async {
  const sc = 2.2, cw = 130.0, ch = 130.0;
  // The code drawing: a skin id with no sheet.
  final code = m.skinned(m.c1, m.c2, m.c3, m.aura, skin: '_code');
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.drawRect(const Rect.fromLTWH(0, 0, cw * 5 * sc, ch * 2 * sc), Paint()..color = const Color(0xFF6A8A4A));
  for (var r = 0; r < 2; r++) {
    for (var i = 0; i < 5; i++) {
      c.save();
      c.translate((i + 0.5) * cw * sc, (r + 1) * ch * sc - 16);
      c.scale(sc);
      drawShadow(c, 16);
      final k = i == 0 ? 1 : i - 1;
      drawMount(c, i == 0 ? code : m,
          t: k / 4 + 0.01, moving: r == 1, walk: (k + 0.5) / 4 * 2 * 3.14159 / 2.2);
      c.translate(0, -mountSeatOf(m));
      rider?.draw(c, t: 0.01);
      c.restore();
    }
  }
  final img = await rec.endRecording().toImage((cw * 5 * sc).round(), (ch * 2 * sc).round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory('build/shots').createSync(recursive: true);
  File('build/shots/${MountSprites.key(m)}.png').writeAsBytesSync(png!.buffer.asUint8List());
}
