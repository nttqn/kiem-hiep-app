import 'package:flutter/material.dart';

import '../core/i18n.dart';
import '../core/stronger.dart';
import '../services/analytics.dart';
import '../services/save.dart';
import 'character_screen.dart';
import 'pet_screen.dart';
import 'theme.dart';

/// Gợi ý mạnh hơn (1.30.0): the best things to do right now for lực chiến,
/// what each gives, and a door to where it is done. [onTab]: already on the
/// character screen, so its tabs are switched to instead of a second one
/// being opened over it (1.30.1: that froze or crashed a phone).
Future<void> showStrongerDialog(BuildContext context, {void Function(int tab, bool forge)? onTab}) async {
  final h = SaveService.instance.hero;
  Analytics.instance.log('stronger_open', {'level': h.level, 'cs': h.rebirths});
  final tips = strongTips(h);
  final pick = await showDialog<StrongTip>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: lacquer,
      title: Text(tr('Gợi ý mạnh hơn'), style: titleStyle(20)),
      content: SizedBox(
        width: 470,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  tips.isEmpty
                      ? tr('Chưa có gì nâng được ngay với đồ đang có. Hãy kiếm thêm lượng và nguyên liệu.')
                      : tr('Làm được ngay với đồ và nguyên liệu đang có:'),
                  style: body),
              const SizedBox(height: 6),
              for (final t in tips)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t.title, style: bold.copyWith(fontSize: 13, color: goldLight)),
                            Text([t.text, strongCost(t)].where((s) => s.isNotEmpty).join(' · '),
                                style: small.copyWith(fontSize: 11.5, color: cream)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text('+${fmt(t.gain)}', style: bold.copyWith(fontSize: 14, color: const Color(0xFF8CE07A))),
                      const SizedBox(width: 8),
                      LButton(label: tr('Đi'), small: true, color: jade, onTap: () => Navigator.pop(ctx, t)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Đóng')))],
    ),
  );
  if (pick == null || !context.mounted) return;
  if (pick.kind == StrongKind.equip) {
    final n = h.autoEquip();
    await SaveService.instance.save();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(tr('Đã mặc {n} món tốt hơn. Lực chiến {p0}', {'n': n, 'p0': fmt(h.power)})),
      duration: const Duration(seconds: 2),
    ));
    return;
  }
  // The dialog is gone before anything opens, and a new page does not fade:
  // the dialog, the screen under it and the page were all blended at once.
  await Future<void>.delayed(const Duration(milliseconds: 220));
  if (!context.mounted || ModalRoute.of(context)?.isCurrent == false) return;
  final Widget page = switch (pick.kind) {
    StrongKind.points || StrongKind.equip => const CharacterScreen(tab: 0),
    StrongKind.skills || StrongKind.branch => const CharacterScreen(tab: 1),
    StrongKind.enhance || StrongKind.star => const CharacterScreen(tab: 2, forge: true),
    StrongKind.gems => const CharacterScreen(tab: 3, forge: true),
    StrongKind.glow => const CharacterScreen(tab: 6, forge: true),
    StrongKind.divine => const CharacterScreen(tab: 7, forge: true),
    StrongKind.body => const CharacterScreen(tab: 8),
    StrongKind.pet => const PetScreen(),
    StrongKind.mount => const PetScreen(tab: 1),
  };
  if (page is CharacterScreen && onTab != null) {
    onTab(page.tab, page.forge);
    return;
  }
  await Navigator.of(context).push(plainRoute(page));
}
