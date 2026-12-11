// flutter test tool/hero_outfit_test.dart → build/shots/hero_outfits.png:
// each sect's male and female sprite in its own robe, then recoloured for
// six outfits, with their glow and motes.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/costumes.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/render/art_figures.dart';
import 'package:kiem_hiep/render/hero_sprites.dart';

void main() {
  testWidgets('hero outfits', (t) async {
    await t.runAsync(() async {
      const outfits = ['', 'thanhsam', 'bachy', 'hacklong', 'tuvan', 'phuong', 'tuyetanh'];
      const sc = 2.0, cw = 80.0, ch = 90.0;
      // Then the Hoàng Kim sheets that exist, with a ★10 weapon.
      final rows = <(Hanh, bool, bool)>[
        for (final h in Hanh.values) for (final f in [false, true]) (h, f, false),
        for (final h in Hanh.values) for (final f in [false, true]) (h, f, true),
      ];
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      final w = cw * outfits.length * sc, hgt = ch * 20 * sc;
      c.drawRect(Rect.fromLTWH(0, 0, w, hgt), Paint()..color = const Color(0xFF6A8A4A));
      var ri = -1;
      for (final (h, f, gold) in rows) {
        await HeroSprites.load(h, f);
        final s = HeroSprites.pick(h, f, gold: gold);
        if (s == null || (gold && s == HeroSprites.of(h, f))) continue;
        ri++;
        for (final (i, id) in outfits.indexed) {
          final look = heroLook(h,
              female: f, costume: costumeById[id], gear: HeroGear(goldSet: gold, starBlade: gold));
          c.save();
          c.translate((i + 0.5) * cw * sc, (ri + 1) * ch * sc - 10);
          c.scale(sc);
          drawShadow(c, 16);
          s.draw(c, t: 0.3, look: look, recolor: id.isNotEmpty);
          c.restore();
        }
      }
      final img = await rec.endRecording().toImage(w.round(), hgt.round());
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory('build/shots').createSync(recursive: true);
      File('build/shots/hero_outfits.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}
