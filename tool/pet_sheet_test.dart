// Renders every pet at evolution 0, 1 and 2, still and walking, to
// build/shots/pets.png (1.32.2), to compare with assets/art/pet_<id>_<n>.webp.
// Run with: flutter test tool/pet_sheet_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/pets.dart';
import 'package:kiem_hiep/render/art_chibi.dart';
import 'package:kiem_hiep/render/art_figures.dart';

void main() {
  test('pet sheet', () async {
    const cell = 200.0, rowH = 170.0;
    final w = cell * 6, h = rowH * pets.length;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    for (var r = 0; r < pets.length; r++) {
      final p = pets[r];
      c.drawRect(Rect.fromLTWH(0, r * rowH, w, rowH), Paint()..color = Color(r.isEven ? 0xFF7E9A8C : 0xFF6E8A7C));
      for (var i = 0; i < 6; i++) {
        final stage = i ~/ 2;
        c.save();
        c.translate(cell * i + cell / 2, r * rowH + rowH * 0.85);
        final k = 2.2 * (1 + 0.14 * stage);
        c.scale(k);
        drawShadow(c, 11);
        drawPetChibi(c, p.look, walk: i * 0.7, moving: i.isOdd, t: 0.35 + i * 0.3, stage: stage);
        c.restore();
      }
    }
    final img = await rec.endRecording().toImage(w.toInt(), h.toInt());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    Directory('build/shots').createSync(recursive: true);
    File('build/shots/pets.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}
