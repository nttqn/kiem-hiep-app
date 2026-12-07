import 'package:flutter_test/flutter_test.dart';
import 'package:kiem_hiep/core/mail.dart';
import 'package:kiem_hiep/services/mail.dart';
import 'package:kiem_hiep/services/save.dart';

/// 1.32.1: a mail's `uid` may be a whole leaderboard row id, `<uid>_<slot>`,
/// to reach one character of an account.
void main() {
  test('a row id splits into the account and the slot', () {
    final m = MailDef.fromMap('m', {'uid': ' 2tB7QWnREtS6Dw6sPH0b6WJVovE3_2 ', 'gold': 50000000})!;
    expect((m.uid, m.slot, m.gold), ('2tB7QWnREtS6Dw6sPH0b6WJVovE3', 2, 50000000));
    final whole = MailDef.fromMap('w', {'uid': '2tB7QWnREtS6Dw6sPH0b6WJVovE3'})!;
    expect((whole.uid, whole.slot), ('2tB7QWnREtS6Dw6sPH0b6WJVovE3', -1));
    expect(MailDef.fromMap('e', {'gold': 1})!.slot, -1);
  });

  test('a slot mail shows only while that slot plays; a code never takes a slot', () {
    final svc = MailService.instance;
    svc.debugMails = [
      MailDef.fromMap('all', {'gold': 1})!,
      MailDef.fromMap('one', {'uid': 'abc_1', 'gold': 2})!,
    ];
    svc.refresh();
    SaveService.instance.active = 0;
    expect(svc.mails.map((m) => m.id), ['all']);
    SaveService.instance.active = 1;
    expect(svc.mails.map((m) => m.id), ['all', 'one']);
    svc.debugMails = null;
    expect(giftCodeFromMap('ABC', {'uid': 'abc_1', 'gold': 5})!.slot, -1);
  });
}
