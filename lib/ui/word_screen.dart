import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/festival.dart' show dayAfter, dayLabel;
import '../core/hero.dart';
import '../core/i18n.dart';
import '../core/word_event.dart';
import '../core/world_boss.dart';
import '../services/save.dart';
import 'sub_screen.dart';
import 'theme.dart';

/// Sự kiện Ghép chữ (1.31.0): the letters held, Luyện chữ, and the phrases
/// to trade.
class WordScreen extends StatefulWidget {
  const WordScreen({super.key});

  @override
  State<WordScreen> createState() => _WordScreenState();
}

class _WordScreenState extends State<WordScreen> {
  HeroData get h => SaveService.instance.hero;
  final _rng = math.Random();

  static const _ink = Color(0xFFFF9A5A);

  @override
  void initState() {
    super.initState();
    final day = vnDayKey();
    final run = wordShopOn(day);
    if (run != null) h.wordRoll(run.$1.id, day);
  }

  void _say(String s) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(s), duration: const Duration(seconds: 3)));

  Future<void> _trade(WordPhrase p) async {
    final lines = h.wordTrade(p, _rng);
    if (lines.isEmpty) return;
    await SaveService.instance.save();
    if (!mounted) return;
    setState(() {});
    _say(tr('Đổi « {p0} »: {p1}', {'p0': _phrase(p), 'p1': lines.join(' · ')}));
  }

  Future<void> _melt(String letter) async {
    final got = h.wordMelt(letter, _rng);
    if (got == null) return;
    await SaveService.instance.save();
    if (!mounted) return;
    setState(() {});
    _say(tr('Luyện {n} chữ « {a} » được 1 chữ « {b} »', {'n': wordMeltCost, 'a': tr(letter), 'b': tr(got)}));
  }

  String _phrase(WordPhrase p) => p.letters.map(tr).join(currentLang == Lang.zhHant ? '' : ' ');

  @override
  Widget build(BuildContext context) {
    final day = vnDayKey();
    final run = wordShopOn(day);
    if (run == null) {
      return SubScreen(
        title: tr('Ghép chữ'),
        child: Center(child: Text(tr('Hiện chưa có sự kiện ghép chữ. Hẹn gặp lại!'), style: body)),
      );
    }
    final (e, w) = run;
    final dropping = wordRunOn(day) != null;
    return SubScreen(
      title: tr(w.name),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(width: 260, child: _left(e.until, w, dropping)),
          const SizedBox(width: 10),
          Expanded(
            child: ListView(
              children: [for (final p in w.phrases) _phraseRow(e.id, p)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _left(String until, WordSet w, bool dropping) {
    final letters = w.letters.keys.toList();
    return Panel(
      border: _ink,
      padding: const EdgeInsets.all(10),
      child: ListView(
        children: [
          Text(tr(w.desc), style: small.copyWith(fontSize: 11)),
          const SizedBox(height: 4),
          Text(
            dropping
                ? (until.isEmpty
                    ? tr('Đang rơi chữ · hôm nay {a}/{b}', {'a': h.wordToday, 'b': wordDayCap})
                    : tr('Rơi chữ đến hết {d} · hôm nay {a}/{b}', {'d': dayLabel(until), 'a': h.wordToday, 'b': wordDayCap}))
                : tr('Đã hết rơi chữ, đổi quà đến hết {d}', {'d': dayLabel(dayAfter(until, wordShopDays))}),
            style: bold.copyWith(fontSize: 11.5, color: dropping ? const Color(0xFF8CE07A) : goldLight),
          ),
          const Divider(color: gold),
          Text(tr('Chữ đang có'), style: bold.copyWith(color: goldLight, fontSize: 12.5)),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [for (final l in letters) _letterTile(l, h.wordHave(l), rare: w.letters[l]! <= 6)],
          ),
          const Divider(color: gold),
          Text(tr('Luyện chữ'), style: bold.copyWith(color: goldLight, fontSize: 12.5)),
          Text(tr('Đổi {n} chữ cùng loại lấy 1 chữ khác ngẫu nhiên. Chạm chữ có từ {n} trở lên.', {'n': wordMeltCost}),
              style: small.copyWith(fontSize: 11)),
          const SizedBox(height: 4),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (final l in letters)
                if (h.wordHave(l) >= wordMeltCost)
                  LButton(label: tr('Luyện {l}', {'l': tr(l)}), small: true, color: const Color(0xFF8A4A1A), onTap: () => _melt(l)),
            ],
          ),
          const Divider(color: gold),
          Text(
            tr('Chữ rơi từ quái ngoài bản đồ (từ cấp {lv}): tinh anh và boss dễ rơi hơn, boss bản đồ rơi {b} chữ. Tối đa {cap} chữ một ngày.',
                {'lv': wordOpenLevel, 'b': wordBossLetters, 'cap': wordDayCap}),
            style: small.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _letterTile(String l, int n, {bool rare = false, bool need = false, bool ok = true}) {
    final c = rare ? const Color(0xFFFFD34A) : _ink;
    return Container(
      constraints: const BoxConstraints(minWidth: 52),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: lacquerDeep,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: need ? (ok ? const Color(0xFF8CE07A) : seal) : c, width: 1.4),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tr(l), style: titleStyle(14, color: c), maxLines: 1),
          Text(need ? '$n' : 'x$n', style: small.copyWith(fontSize: 10.5, color: n > 0 ? cream : creamDim)),
        ],
      ),
    );
  }

  Widget _phraseRow(String runId, WordPhrase p) {
    final need = h.wordNeed(p);
    final used = h.wordTradedOf(p);
    final can = h.wordCanTrade(runId, p);
    final left = p.limit - used;
    return Panel(
      padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
      border: can ? goldLight : gold,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    for (final l in p.letters)
                      _letterTile(l, h.wordHave(l), need: true, ok: h.wordHave(l) >= need[l]!, rare: l == 'ĐỆ' || l == 'NHẤT'),
                  ],
                ),
                const SizedBox(height: 4),
                Text(p.rewards.map((r) => wordRewardLabel(p, r, h)).join(' · '),
                    style: bold.copyWith(fontSize: 11.5, color: cream), maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(tr('Còn {n}/{m} lần', {'n': left, 'm': p.limit}), style: small.copyWith(fontSize: 10.5)),
              const SizedBox(height: 4),
              LButton(label: tr('Đổi'), small: true, color: jade, enabled: can, onTap: () => _trade(p)),
            ],
          ),
        ],
      ),
    );
  }
}
