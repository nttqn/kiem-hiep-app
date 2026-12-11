// flutter test tool/pet_sprite_test.dart → build/shots/beast_<look>[_n].png
// for each pet stage with a painted sheet in assets/art/pet/: the code pet,
// then 4 frames, for idle, run and attack, at the world's scale ×2.5.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/pets.dart';
import 'package:kiem_hiep/render/art_chibi.dart';
import 'package:kiem_hiep/render/art_figures.dart';
import 'package:kiem_hiep/render/pet_sprites.dart';

void main() {
  testWidgets('pet sprite sheets', (t) async {
    await t.runAsync(() async {
      for (final p in pets) {
        for (var st = 0; st < 3; st++) {
          await PetSprites.preload(p.look, st);
          if (PetSprites.of(p.look, st) == null) continue;
          await _shot(p.look, st);
        }
      }
    });
  });
}

Future<void> _shot(String look, int stage) async {
  const sc = 2.5, cw = 70.0, ch = 70.0;
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.drawRect(const Rect.fromLTWH(0, 0, cw * 5 * sc, ch * 3 * sc), Paint()..color = const Color(0xFF6A8A4A));
  for (var r = 0; r < 3; r++) {
    for (var i = 0; i < 5; i++) {
      final k = i == 0 ? 1 : i - 1;
      PetSprites.off = i == 0;
      c.save();
      c.translate((i + 0.5) * cw * sc, (r + 1) * ch * sc - 14);
      c.scale(sc);
      drawShadow(c, 11);
      final m = 0.7 * (1 + 0.14 * stage);
      c.scale(m);
      drawPetChibi(c, look,
          t: k / 4 + 0.01,
          moving: r == 1,
          walk: (k + 0.5) / 4 * 2 * 3.14159 / 2.2,
          attack: r == 2 ? 1 - (k + 0.5) / 4 : 0,
          stage: stage);
      c.restore();
    }
  }
  PetSprites.off = false;
  final img = await rec.endRecording().toImage((cw * 5 * sc).round(), (ch * 3 * sc).round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  Directory('build/shots').createSync(recursive: true);
  File('build/shots/${PetSprites.key(look, stage)}.png').writeAsBytesSync(png!.buffer.asUint8List());
}
