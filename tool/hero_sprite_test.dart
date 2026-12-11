// flutter test tool/hero_sprite_test.dart → build/shots/hero_sprite.png:
// the chibi beside each sprite frame (needs a sheet in assets/art/hero/).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/costumes.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/mounts.dart';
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
          await _standShot(HeroSprites.key(h, f), s, h, f);
          final g = HeroSprites.pick(h, f, gold: true);
          if (g != null && g != s) await _standShot('${HeroSprites.key(h, f)}_gold', g, h, f);
          final ride = HeroSprites.ride(h, f);
          if (ride != null) await _rideShot(HeroSprites.key(h, f), ride, f, h);
          final gr = HeroSprites.pick(h, f, ride: true, gold: true);
          if (gr != null && gr != ride) await _rideShot('${HeroSprites.key(h, f)}_gold', gr, f, h);
          for (final sh in [s, if (g != null && g != s) g]) {
            // The _act poses load on first ask.
            for (var i = 0; i < 40 && HeroSprites.act(sh.name) == null; i++) {
              await Future<void>.delayed(const Duration(milliseconds: 50));
            }
            if (HeroSprites.act(sh.name) != null) await _actShot(sh, h, f);
          }
        }
      }
    });
  });
}

Future<void> _standShot(String name, HeroSheet s, Hanh h, bool f) async {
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
  File('build/shots/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
}

/// The _act poses beside the idle one, at game scale: idle + 4 cast
/// frames, then idle + hit, hit, falling, lying; then both again in an
/// outfit (Hắc Long Bào's robe colour).
Future<void> _actShot(HeroSheet s, Hanh h, bool f) async {
  const sc = 2.5, cw = 100.0;
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.drawRect(const Rect.fromLTWH(0, 0, cw * 5 * sc, 4 * 90 * sc), Paint()..color = const Color(0xFF6A8A4A));
  final dressed = heroLook(h, female: f, costume: costumes.firstWhere((c) => c.id == 'huyetma'));
  for (var r = 0; r < 4; r++) {
    final lk = r >= 2 ? dressed : null;
    for (var i = 0; i < 5; i++) {
      c.save();
      c.translate((i + 0.5) * cw * sc, (r + 1) * 90 * sc - 10);
      c.scale(sc);
      drawShadow(c, 16);
      final k = i - 1;
      if (i == 0) {
        s.draw(c, t: 0.01, look: lk, recolor: lk != null);
      } else if (r.isEven) {
        s.draw(c, skill: true, attack: 1 - (k + 0.5) / 4, look: lk, recolor: lk != null);
      } else {
        s.draw(c, hurt: const [0.9, 0.3, 0.6, 0.0][k], dead: k >= 2, look: lk, recolor: lk != null);
      }
      c.restore();
    }
  }
  final img = await rec.endRecording().toImage((cw * 5 * sc).round(), (4 * 90 * sc).round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('build/shots/${s.name}_act.png').writeAsBytesSync(png!.buffer.asUint8List());
}

/// The seated sheet on five kinds of mount: chibi on a horse first, then
/// idle frames 0/2 and attack frames 1/2 on horse, tiger, deer, camel, crane.
Future<void> _rideShot(String key, HeroSheet ride, bool female, Hanh h) async {
  const sc = 2.2, cw = 120.0, ch = 130.0;
  final looks = ['nau', 'bachho', 'thanloc', 'bachda', 'tienhac'];
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.drawRect(const Rect.fromLTWH(0, 0, cw * 5 * sc, ch * 2 * sc), Paint()..color = const Color(0xFF6A8A4A));
  for (var r = 0; r < 2; r++) {
    for (var i = 0; i < 5; i++) {
      final m = mountById[looks[i]]!;
      c.save();
      c.translate((i + 0.5) * cw * sc, (r + 1) * ch * sc - 16);
      c.scale(sc);
      drawShadow(c, 16);
      drawMount(c, m, t: 0);
      c.translate(0, -mountSeatOf(m));
      if (r == 0 && i == 0) {
        drawChibi(c, heroLook(h, female: female), t: 0);
      } else {
        ride.draw(c, t: (i % 2) * 0.5 + 0.01, attack: r == 1 ? 1 - (i % 4 + 0.5) / 4 : 0);
      }
      c.restore();
    }
  }
  final img = await rec.endRecording().toImage((cw * 5 * sc).round(), (ch * 2 * sc).round());
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('build/shots/${key}_ride.png').writeAsBytesSync(png!.buffer.asUint8List());
}
