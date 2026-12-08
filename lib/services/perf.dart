import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../render/quality.dart';

/// Chế độ máy yếu, for phones that stutter in battle: no soft glows, no
/// screen shake, fewer decorative effects. Remembered on the device.
class LiteMode {
  LiteMode._();
  static final LiteMode instance = LiteMode._();

  final ValueNotifier<bool> on = ValueNotifier(false);

  /// Whether the player was already offered it after a slow battle.
  bool offered = false;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _apply(prefs.getBool('lite_mode') ?? false);
      offered = prefs.getBool('lite_offered') ?? false;
    } catch (_) {}
  }

  /// Offered once per install, whatever the answer.
  bool get shouldOffer => !on.value && !offered;

  Future<void> markOffered() async {
    offered = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('lite_offered', true);
    } catch (_) {}
  }

  Future<void> toggle() async {
    _apply(!on.value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('lite_mode', on.value);
    } catch (_) {}
  }

  void _apply(bool v) {
    on.value = v;
    liteGraphics = v;
  }
}

/// Gợi ý Treo máy (1.31.1): after five untouched minutes on auto, a note
/// points at the battery button; shown on at most two battles per install.
class AfkHint {
  AfkHint._();
  static final AfkHint instance = AfkHint._();

  static const max = 2;
  int shown = 0;

  bool get canShow => shown < max;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      shown = prefs.getInt('afk_hint') ?? 0;
    } catch (_) {}
  }

  Future<void> mark() async {
    shown++;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('afk_hint', shown);
    } catch (_) {}
  }
}

/// Rung màn hình: a 1.24.2 review found the battle shaking too much.
/// Remembered on the device.
class ShakeSetting {
  ShakeSetting._();
  static final ShakeSetting instance = ShakeSetting._();

  final ValueNotifier<bool> on = ValueNotifier(true);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _apply(prefs.getBool('screen_shake') ?? true);
    } catch (_) {}
  }

  Future<void> toggle() async {
    _apply(!on.value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('screen_shake', on.value);
    } catch (_) {}
  }

  void _apply(bool v) {
    on.value = v;
    screenShake = v;
  }
}

/// Báo đồ tự bán (1.32.2): the line on the way back to town saying what a
/// full bag / Tự bán / Tự phân giải did. A review said it covered the
/// buttons each time a dungeon was left; it now sits at the top and can be
/// turned off.
class LootNoteSetting {
  LootNoteSetting._();
  static final LootNoteSetting instance = LootNoteSetting._();

  final ValueNotifier<bool> on = ValueNotifier(true);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      on.value = prefs.getBool('loot_note') ?? true;
    } catch (_) {}
  }

  Future<void> toggle() async {
    on.value = !on.value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('loot_note', on.value);
    } catch (_) {}
  }
}

/// Hiện tên chiêu (1.32.2): the name of a big skill written above the hero
/// as it is cast. On by default.
class SkillNameSetting {
  SkillNameSetting._();
  static final SkillNameSetting instance = SkillNameSetting._();

  final ValueNotifier<bool> on = ValueNotifier(true);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      on.value = prefs.getBool('skill_names') ?? true;
    } catch (_) {}
    skillNames = on.value;
  }

  Future<void> toggle() async {
    on.value = !on.value;
    skillNames = on.value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('skill_names', on.value);
    } catch (_) {}
  }
}

/// Tầm nhìn: how much of the map a battle shows. Gần was the only view
/// before 1.2.8; players on long screens found it narrow.
class ViewRange {
  ViewRange._();
  static final ViewRange instance = ViewRange._();

  static const names = ['Gần', 'Vừa', 'Xa'];
  static const spans = [400.0, 460.0, 520.0];

  final ValueNotifier<int> level = ValueNotifier(1);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _apply(prefs.getInt('view_range') ?? 1);
    } catch (_) {}
  }

  /// Gần → Vừa → Xa → Gần.
  Future<void> next() async {
    _apply((level.value + 1) % spans.length);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('view_range', level.value);
    } catch (_) {}
  }

  void _apply(int v) {
    level.value = v.clamp(0, spans.length - 1);
    viewSpan = spans[level.value];
  }
}
