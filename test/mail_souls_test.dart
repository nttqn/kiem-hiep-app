import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/hanh.dart';
import 'package:kiem_hiep/core/hero.dart';
import 'package:kiem_hiep/core/mail.dart';

/// `souls` (1.28.1): a mail or code can give Hung Thú Tinh Phách, capped.
void main() {
  test('a personal mail gives Tinh Phách and Tiên Ngọc once', () {
    final m = MailDef.fromMap('m1', {'uid': 'abc', 'jade': 30, 'souls': 2})!;
    expect([m.uid, m.jade, m.souls], ['abc', 30, 2]);
    expect(m.rewards, hasLength(2));
    final h = HeroData(name: 'Thử', hanh: Hanh.kim);
    final lines = h.claimMail(m, '20261129', math.Random(1));
    expect(lines, hasLength(2));
    expect([h.beastSouls, h.tienJade], [2, 30]);
    expect(h.claimMail(m, '20261129', math.Random(1)), isEmpty);
    expect(h.beastSouls, 2);
  });

  test('a typo cannot give a fortune; codes carry souls too', () {
    expect(MailDef.fromMap('m2', {'souls': 5000})!.souls, 20);
    expect(giftCodeFromMap('X1', {'souls': 3})!.souls, 3);
  });
}
