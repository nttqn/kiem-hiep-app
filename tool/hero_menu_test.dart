// flutter test tool/hero_menu_test.dart → build/shots/hero_menu.png: the
// menu FigurePreview for every sect (with an outfit and on a horse too),
// inside its own box, to check the sprite fits where the chibi did.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/companions.dart';
import 'package:kiem_hiep/core/costumes.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/mounts.dart';
import 'package:kiem_hiep/render/art_figures.dart';
import 'package:kiem_hiep/render/hero_sprites.dart';
import 'package:kiem_hiep/ui/backdrop.dart';

void main() {
  testWidgets('menu figures', (t) async {
    t.view.physicalSize = const Size(1400, 720);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.runAsync(() async {
      for (final h in Hanh.values) {
        for (final f in [false, true]) {
          await HeroSprites.load(h, f);
        }
      }
    });
    final key = GlobalKey();
    Widget box(Widget w) => Container(
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(border: Border.all(color: Colors.white30)),
        child: w);
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        backgroundColor: const Color(0xFF3A2A20),
        body: RepaintBoundary(
          key: key,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final f in [false, true])
              Row(mainAxisSize: MainAxisSize.min, children: [
                for (final h in Hanh.values) box(FigurePreview(hanh: h, female: f, scale: 1.6)),
                box(FigurePreview(hanh: Hanh.hoa, female: f, scale: 1.6, costume: costumeById['tuvan'])),
                box(FigurePreview(hanh: Hanh.kim, female: f, scale: 1.2, mount: mountById['nau'])),
              ]),
            // A slot card's short box (title screen): must not cut the head.
            Row(mainAxisSize: MainAxisSize.min, children: [
              for (final h in Hanh.values)
                box(SizedBox(width: 110, height: 96, child: Center(child: FigurePreview(hanh: h, scale: 1.25)))),
            ]),
            // Hiệp khách as the battle draws them: their sect's sheet in their outfit.
            CustomPaint(size: const Size(700, 150), painter: _Companions()),
          ]),
        ),
      ),
    ));
    await t.pump(const Duration(milliseconds: 500));
    late ui.Image img;
    await t.runAsync(() async {
      img = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 1);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory('build/shots').createSync(recursive: true);
      File('build/shots/hero_menu.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  });
}

class _Companions extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    for (final (i, d) in companions.indexed) {
      final sheet = HeroSprites.of(d.hanh, d.female);
      if (sheet == null) continue;
      c.save();
      c.translate(70.0 + i * 130, 140);
      c.scale(1.6);
      drawShadow(c, 15);
      sheet.draw(c, t: 0.3, look: companionLook(d, 6), recolor: true);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_Companions old) => false;
}
