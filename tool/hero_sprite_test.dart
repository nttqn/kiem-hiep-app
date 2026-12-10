// flutter test tool/hero_sprite_test.dart → build/shots/hero_sprite.png:
// the chibi beside each sprite frame (needs a sheet in assets/art/hero/).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/render/art_chibi.dart';
import 'package:kiem_hiep/render/art_figures.dart';
import 'package:kiem_hiep/render/hero_sprites.dart';

void main() {
  testWidgets('hero sprite sheet', (t) async {
    await t.runAsync(() async {
      for (final h in Hanh.values) {
        for (final f in [false, true]) {
          await HeroSprites.load(h, f);
          final s = HeroSprites.of(h, f);
          if (s == null) continue;
          const sc = 2.5, cw = 90.0;
          final rec = ui.PictureRecorder();
          final c = Canvas(rec);
          c.drawRect(const Rect.fromLTWH(0, 0, cw * 5 * sc, 3 * 90 * sc), Paint()..color = const Color(0xFF6A8A4A));
          for (var r = 0; r < 3; r++) {
            for (var i = 0; i < 5; i++) {
              c.save();
              c.translate((i + 0.5) * cw * sc, (r + 1) * 90 * sc - 10);
              c.scale(sc);
              drawShadow(c, 16);
              if (i == 0) {
                drawChibi(c, heroLook(h, female: f), moving: r == 1, walk: 1, attack: r == 2 ? 0.5 : 0);
              } else {
                final k = i - 1;
                s.draw(c,
                    t: k / 4 + 0.01,
                    moving: r == 1,
                    walk: (k + 0.5) / 4 * 2 * 3.14159 / 1.7,
                    attack: r == 2 ? 1 - (k + 0.5) / 4 : 0);
              }
              c.restore();
            }
          }
          final img = await rec.endRecording().toImage((cw * 5 * sc).round(), (3 * 90 * sc).round());
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          Directory('build/shots').createSync(recursive: true);
          File('build/shots/${HeroSprites.key(h, f)}.png').writeAsBytesSync(png!.buffer.asUint8List());
        }
      }
    });
  });
}
