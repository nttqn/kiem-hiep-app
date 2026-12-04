import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/festival.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/live_event.dart';

import 'v130_realm_test.dart' show geared;

HeroData _roundTrip(HeroData h) => HeroData.fromJson(jsonDecode(jsonEncode(h.toJson())) as Map<String, dynamic>);

void main() {
  setUp(() => liveEvents = const [LiveEvent(id: 't', fest: 'dongchi')]);
  tearDown(() => liveEvents = const []);

  test('Điểm danh lễ hội: once a day, milestones on days 7, 14 and 21', () {
    final h = geared(60, Hanh.tho);
    expect(h.festCanSign, isTrue);
    expect(h.festTasksReady, greaterThanOrEqualTo(1), reason: 'the town banner says Nhận');
    final stones0 = h.starStones, souls0 = h.beastSouls;
    for (var d = 1; d <= 21; d++) {
      expect(h.festSign(), isNotEmpty, reason: 'day $d');
      expect(h.festSign(), isEmpty, reason: 'twice on day $d');
      if (d < 21) h.festSignDay = ''; // the next day
    }
    expect(h.festSignN, 21);
    expect(h.festCoins, 21 * festSignCoins + festSign7Coins);
    expect(h.starStones, stones0 + festSign14Stones);
    expect(h.beastSouls, souls0 + festSign21Souls);

    final back = _roundTrip(h);
    expect((back.festSignDay, back.festSignN), (h.festSignDay, 21));
    expect(back.festCanSign, isFalse);
  });

  test('a new festival starts the count over; too low a hero cannot sign', () {
    final h = geared(60, Hanh.kim)..festSign();
    h.festId = 'cu';
    expect(h.festCanSign, isTrue);
    expect(h.festSignN, 0);
    final low = HeroData(name: 'T', hanh: Hanh.moc);
    expect(low.festCanSign, isFalse);
    expect(low.festSign(), isEmpty);
  });

  test('a save without fsg loads with nothing signed', () {
    final h = geared(30, Hanh.thuy);
    expect(h.toJson().containsKey('fsg'), isFalse);
    expect(_roundTrip(h).festSignN, 0);
  });
}
