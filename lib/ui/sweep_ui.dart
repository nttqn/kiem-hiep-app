import 'package:flutter/material.dart';

import '../core/i18n.dart';
import '../services/sound.dart';
import 'theme.dart';

/// Quét (1.32.2): the small button on a cleared dungeon's card; small
/// enough for the card's last row, next to the stars.
class SweepChip extends StatelessWidget {
  const SweepChip({super.key, required this.onTap, this.label});
  final VoidCallback onTap;
  final String? label;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: jade,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: goldLight.withValues(alpha: 0.8)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.fast_forward, size: 14, color: cream),
              const SizedBox(width: 3),
              Text(label ?? tr('Quét'), style: bold.copyWith(fontSize: 12)),
            ],
          ),
        ),
      );
}

/// What a sweep paid, in a dialog.
Future<void> showSweepResult(BuildContext context, String title, List<String> lines, {String? note}) {
  SoundService.instance.cue('quest');
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      backgroundColor: lacquer,
      title: Text(title, style: titleStyle(20)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final l in lines) Text('• $l', style: body),
          if (note != null) ...[
            const SizedBox(height: 6),
            Text(note, style: small),
          ],
        ],
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Nhận')))],
    ),
  );
}
