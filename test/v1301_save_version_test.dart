import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/app_version.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/version.dart';
import 'package:kiem_hiep/services/sync_plan.dart';

SlotInfo s(int at, String data, int ver) => SlotInfo(savedAt: at, data: data, ver: ver);

void main() {
  final now = saveVersionOf(appVersion);

  test('save number: major and minor, patches alike', () {
    expect(saveVersionOf('1.30.1'), 130);
    expect(saveVersionOf('1.30.9'), 130);
    expect(saveVersionOf('1.31.0'), 131);
    expect(saveVersionOf('2.0.0'), 200);
    expect(now, greaterThanOrEqualTo(130));
  });

  test('a copy from an older game than the cloud one asks, also when saved later', () {
    expect(planSync([s(20, 'clipped', 0)], [s(10, 'whole', now)]), [SlotAction.ask]);
    expect(planSync([s(20, 'b', now)], [s(10, 'a', now)]), [SlotAction.upload]);
    // First start after the update: neither side has a number yet.
    expect(planSync([s(20, 'b', 0)], [s(10, 'a', 0)]), [SlotAction.upload]);
  });

  test('a cloud copy from a newer game than this one is not written over', () {
    expect(planSync([s(20, 'b', now)], [s(10, 'a', now + 1)]), [SlotAction.none]);
    expect(planSync([null], [s(10, 'a', now + 1)]), [SlotAction.restore]);
  });

  test('the number survives saving, is gone after an old game, never exceeds this game', () {
    final h = HeroData(name: 'A', hanh: Hanh.kim)..saveVer = now;
    Map<String, dynamic> j(HeroData h) => jsonDecode(jsonEncode(h.toJson())) as Map<String, dynamic>;
    expect(HeroData.fromJson(j(h)).saveVer, now);
    expect(HeroData.fromJson(j(h)..remove('av')).saveVer, 0);
    expect(HeroData.fromJson(j(h)..['av'] = now + 5).saveVer, now);
  });
}
