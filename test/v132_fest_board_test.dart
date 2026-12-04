import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/content.dart' show mobById;
import 'package:kiem_hiep/core/festival.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/live_event.dart';
import 'package:kiem_hiep/core/world_boss.dart' show vnDayKey;
import 'package:kiem_hiep/services/leaderboard.dart';
import 'package:kiem_hiep/services/save.dart';
import 'package:kiem_hiep/ui/fest_board.dart';
import 'package:kiem_hiep/ui/fest_screen.dart';
import 'package:kiem_hiep/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'v130_realm_test.dart' show geared;

HeroData _roundTrip(HeroData h) => HeroData.fromJson(jsonDecode(jsonEncode(h.toJson())) as Map<String, dynamic>);

final _dc = festById['dongchi']!;

Future<void> _fonts() async {
  Future<void> load(String family, List<String> files) async {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(Future.value(ByteData.sublistView(File('assets/fonts/$f').readAsBytesSync())));
    }
    await l.load();
  }

  await load('BeVietnam', ['BeVietnamPro-Regular.ttf', 'BeVietnamPro-Bold.ttf', 'BeVietnamPro-ExtraBold.ttf']);
  await load('Playfair', ['PlayfairDisplay.ttf']);
}

void main() {
  setUp(() => liveEvents = const [LiveEvent(id: 't', fest: 'dongchi')]);
  tearDown(() => liveEvents = const []);

  test('festival bosses add up over the festival and are saved', () {
    final h = geared(60, Hanh.hoa);
    final boss = mobById[_dc.boss]!;
    for (var i = 0; i < 5; i++) {
      h.festKill(boss, rng: _Rng());
    }
    expect((h.festBoss, h.festBossAll), (5, 5));
    h.festDay = 'hôm qua'; // a new day starts festBoss over, not festBossAll
    h.festKill(boss, rng: _Rng());
    expect((h.festBoss, h.festBossAll), (1, 6));
    final back = _roundTrip(h);
    expect(back.festBossAll, 6);
    h.festId = 'khác';
    h.festRoll(_dc, vnDayKey());
    expect(h.festBossAll, 0, reason: 'a new festival starts the board count over');
  });

  test('the place pays once after the land closes', () {
    final h = geared(80, Hanh.kim)..festBossAll = 40;
    h.festRoll(_dc, '20261220');
    h.festBossAll = 40;
    expect(h.festRankDue(_dc, '20261220'), isFalse, reason: 'the land is still open');
    liveEvents = const [];
    expect(h.festRankDue(_dc, '20270106'), isTrue, reason: 'land closed, shop open');
    expect(h.festRankDue(_dc, '20270110'), isFalse, reason: 'shop closed too');
    final souls = h.beastSouls;
    final lines = h.payFestRank(_dc, 1);
    expect(lines, isNotEmpty);
    expect(h.beastSouls, souls + festRanks[0].souls);
    expect(h.seasonTitles, contains(festRanks[0].title));
    expect(h.payFestRank(_dc, 1), isEmpty, reason: 'once');
    expect(h.festRankDue(_dc, '20270106'), isFalse);
    expect(_roundTrip(h).festRankPaid, festBoardId(_dc));
    expect(festRankOf(10)!.title, festRanks[1].title);
    expect(festRankOf(51), isNull);
    expect(festBoardId(_dc), 'dongchi20261215', reason: 'firestore.rules names this board');
  });

  for (final size in const [Size(700, 330), Size(760, 344)]) {
    final at = '${size.width.round()}x${size.height.round()}';
    testWidgets('Lễ hội with check-in and the boss board fit $at', (t) async {
      SharedPreferences.setMockInitialValues({});
      await t.runAsync(_fonts);
      final h = geared(99, Hanh.moc)..rebirths = 3;
      h.festRoll(_dc, vnDayKey());
      h
        ..festCoins = 12345
        ..festBossAll = 321
        ..festSignN = 6;
      SaveService.instance.slots[0] = h;
      SaveService.instance.active = 0;
      Leaderboard.instance.debugEntries = const [];
      Leaderboard.instance.debugFb = [
        for (var i = 0; i < 12; i++)
          LbEntry(id: 'u${i}_0', name: 'Người chơi có tên khá dài $i', hanh: i % 5, level: 99, rebirths: 6, power: 9000 - i * 77, tower: 0),
      ];
      addTearDown(() {
        Leaderboard.instance.debugFb = null;
        Leaderboard.instance.debugEntries = null;
      });
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        theme: buildTheme(),
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.1)),
          child: child!,
        ),
        home: const FestScreen(),
      ));
      await t.pump(const Duration(milliseconds: 400));
      expect(t.takeException(), isNull);
      expect(find.textContaining('Điểm danh lễ hội'), findsOneWidget);
      showFestBoard(t.element(find.byType(FestScreen)), _dc);
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
      expect(t.takeException(), isNull);
      expect(find.textContaining('Người chơi có tên khá dài 0'), findsOneWidget);
      expect(find.textContaining('hạng #'), findsOneWidget);
    });
  }
}

class _Rng implements math.Random {
  @override
  bool nextBool() => false;
  @override
  double nextDouble() => 0.5;
  @override
  int nextInt(int max) => 0;
}
