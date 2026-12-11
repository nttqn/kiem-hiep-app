// Renders Google Play's 1024 x 500 feature graphic to
// store/feature-graphic.png: the painted art_in/store_feature.png with the
// title on top.
//
// Run with: flutter test tool/gen_feature_test.dart
// The 繁體中文 version goes to store/zh_Hant/feature-graphic.png and needs
// Windows' Microsoft JhengHei Bold (C:/Windows/Fonts/msjhbd.ttc); the Korean
// one goes to store/ko/feature-graphic.png with Malgun Gothic Bold.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<ui.Image> _image(String file) async {
  final codec = await ui.instantiateImageCodec(File(file).readAsBytesSync());
  return (await codec.getNextFrame()).image;
}

Future<void> _font(String family, String file) async {
  final bytes = File(file).readAsBytesSync();
  final loader = FontLoader(family)..addFont(Future.value(ByteData.view(bytes.buffer)));
  await loader.load();
}

void _text(
  Canvas c,
  String s,
  Offset centre,
  double size,
  Color color, {
  String family = 'Playfair',
  double outline = 0,
  FontWeight weight = FontWeight.w800,
}) {
  TextPainter make(Paint? fg, Color? fill) => TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        fontFamily: family,
        fontSize: size,
        height: 1,
        fontWeight: weight,
        fontVariations: [FontVariation('wght', weight == FontWeight.w800 ? 850 : 500)],
        color: fill,
        foreground: fg,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final shadow = make(null, const Color(0xAA000000));
  final at = centre - Offset(shadow.width / 2, shadow.height / 2);
  shadow.paint(c, at + const Offset(4, 5));
  if (outline > 0) {
    make(
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = outline
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF2A1810),
      null,
    ).paint(c, at);
  }
  make(null, color).paint(c, at);
}

void main() {
  for (final lang in ['vi', 'zh_Hant', 'ko', 'en']) {
    final zh = lang == 'zh_Hant', ko = lang == 'ko';
    test(lang == 'vi' ? 'feature graphic' : 'feature graphic $lang', () async {
      await _font('Playfair', 'assets/fonts/PlayfairDisplay.ttf');
      await _font('BeVietnam', 'assets/fonts/BeVietnamPro-Bold.ttf');
      if (zh) await _font('JhengHei', 'C:/Windows/Fonts/msjhbd.ttc');
      if (ko) await _font('Malgun', 'C:/Windows/Fonts/malgunbd.ttf');
      const w = 1024.0, h = 500.0;
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      const box = Rect.fromLTWH(0, 0, w, h);
      // The painted banner (art_in/store_feature.png, see
      // tool/art_prompts_store.md: five heroes, the fire qilin, an empty
      // sky band on top), then a dark wash behind the title.
      final art = await _image('art_in/store_feature.png');
      c.drawImageRect(
        art,
        Rect.fromLTWH(0, 0, art.width.toDouble(), art.height.toDouble()),
        box,
        Paint()..filterQuality = FilterQuality.high,
      );
      const top = Rect.fromLTWH(0, 0, w, 170);
      c.drawRect(
        top,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x99140A18), Color(0x00140A18)],
          ).createShader(top),
      );

      if (ko) {
        _text(c, '검 협 오 행', const Offset(w / 2, 54), 76, const Color(0xFFF3D27A), family: 'Malgun', outline: 9);
        _text(
          c,
          '5대 문파 · 오행상극 · 오프라인 플레이',
          const Offset(w / 2, 106),
          27,
          const Color(0xFFFFF3C4),
          family: 'Malgun',
          outline: 5,
          weight: FontWeight.w700,
        );
      } else if (zh) {
        _text(c, '劍 俠 五 行', const Offset(w / 2, 54), 78, const Color(0xFFF3D27A), family: 'JhengHei', outline: 9);
        _text(
          c,
          '五大門派 · 五行相剋 · 離線暢玩',
          const Offset(w / 2, 106),
          28,
          const Color(0xFFFFF3C4),
          family: 'JhengHei',
          outline: 5,
          weight: FontWeight.w700,
        );
      } else if (lang == 'en') {
        _text(c, 'KIEM HIEP', const Offset(w / 2, 54), 70, const Color(0xFFF3D27A), outline: 8);
        _text(
          c,
          'Five sects · Five elements · Wuxia action RPG',
          const Offset(w / 2, 106),
          24,
          const Color(0xFFFFF3C4),
          family: 'BeVietnam',
          outline: 5,
          weight: FontWeight.w700,
        );
      } else {
        _text(c, 'KIẾM HIỆP NGŨ HÀNH', const Offset(w / 2, 54), 64, const Color(0xFFF3D27A), outline: 8);
        _text(
          c,
          'Ngũ phái · Ngũ hành tương khắc · Chơi offline',
          const Offset(w / 2, 106),
          24,
          const Color(0xFFFFF3C4),
          family: 'BeVietnam',
          outline: 5,
          weight: FontWeight.w700,
        );
      }

      final img = await rec.endRecording().toImage(w.toInt(), h.toInt());
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      final dir = lang == 'vi' ? 'store' : 'store/$lang';
      Directory(dir).createSync(recursive: true);
      File('$dir/feature-graphic.png').writeAsBytesSync(png!.buffer.asUint8List());
    });
  }
}
