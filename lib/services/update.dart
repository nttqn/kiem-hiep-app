import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app_version.dart';
import '../core/version.dart';
import '../core/world_boss.dart' show vnDayKey;
import '../ui/theme.dart';
import 'analytics.dart';
import 'cloud.dart';
import 'save.dart';
import '../core/i18n.dart';

/// Cập nhật trong game (Android): asks Google Play whether a newer build
/// is out and offers it, downloading in the background. The oldest version
/// still allowed to play is `min` in the Firestore document `config/app`
/// (written by hand in the console); below it the update is required.
class UpdateService {
  UpdateService._();
  static final UpdateService instance = UpdateService._();

  bool _checked = false;
  bool _busy = false;

  /// The last `min` read from the server, kept so that a phone that is slow
  /// or offline at start is still held back.
  static const _minKey = 'app_min';

  /// Called whenever the title screen opens. The required-update check runs
  /// every time, the offer of a newer build once a start.
  Future<void> check(BuildContext context) async {
    if (_busy || kIsWeb || !Platform.isAndroid) return;
    _busy = true;
    try {
      await _check(context);
    } finally {
      _busy = false;
    }
  }

  Future<void> _check(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    if (!context.mounted) return;
    // The remembered `min` blocks at once, before a hero can be opened; the
    // server's answer lifts it if the developer has lowered `min` since.
    if (mustUpdate(appVersion, prefs.getString(_minKey))) {
      final min = _fetchMin(prefs);
      await _block(context, null, lift: min.then((m) => m != null && !mustUpdate(appVersion, m)));
      return;
    }
    // Read first and on its own (1.16.2): before, `min` was only read once
    // Play said a newer build was out, which lags a day or more, and the
    // Play sheet could be closed to keep playing.
    final min = await _fetchMin(prefs);
    if (mustUpdate(appVersion, min)) {
      // Already in a hero: the remembered `min` blocks the next title screen.
      if (context.mounted) await _block(context, null);
      return;
    }
    if (_checked) return;
    _checked = true;
    AppUpdateInfo? info;
    try {
      info = await InAppUpdate.checkForUpdate().timeout(const Duration(seconds: 8));
    } catch (e) {
      // Not installed from Play (a sideloaded or debug build), or offline.
      debugPrint('update check: $e');
    }
    if (info == null) return;
    final available = info.updateAvailability == UpdateAvailability.updateAvailable;
    if (!available) return;
    final today = vnDayKey();
    final plan = updatePlan(
      available: true,
      current: appVersion,
      min: min,
      snoozedToday: prefs.getString('update_snooze') == today,
    );
    if (plan == UpdatePlan.none || !context.mounted) return;
    Analytics.instance.log('update_prompt', {'force': plan == UpdatePlan.force ? 1 : 0});
    if (plan == UpdatePlan.force && info.immediateUpdateAllowed) {
      await SaveService.instance.save();
      try {
        await InAppUpdate.performImmediateUpdate();
      } catch (e) {
        debugPrint('immediate update: $e');
      }
      return;
    }
    if (!info.flexibleUpdateAllowed && !info.immediateUpdateAllowed) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: lacquer,
        title: Text(tr('Có bản cập nhật mới'), style: titleStyle(20)),
        content: Text(
          tr('Bản mới có thêm tính năng và sửa lỗi (bảng xếp hạng, lưu trữ đám mây). '
          'Tải ngầm, vẫn chơi được trong lúc tải; xong sẽ khởi động lại game, nhân vật được giữ nguyên.'),
          style: body,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Để mai'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('Cập nhật'))),
        ],
      ),
    );
    if (yes != true) {
      await prefs.setString('update_snooze', today);
      return;
    }
    try {
      if (info.flexibleUpdateAllowed) {
        final r = await InAppUpdate.startFlexibleUpdate();
        if (r != AppUpdateResult.success) return;
        // Downloaded: save, then let Play install and restart the game.
        await SaveService.instance.save();
        await InAppUpdate.completeFlexibleUpdate();
      } else {
        await SaveService.instance.save();
        await InAppUpdate.performImmediateUpdate();
      }
    } catch (e) {
      debugPrint('update: $e');
    }
  }

  static const _store = MethodChannel('kh/screen');

  /// Bắt buộc cập nhật (1.16.2): this version is below `min`, so the title
  /// screen is covered by a dialog that Back and taps outside cannot close.
  /// "Cập nhật" runs Play's update when Play already knows of it, otherwise
  /// opens the game's Play page; coming back without updating stays here.
  ///
  /// [lift] answering true takes the dialog down again.
  Future<void> _block(BuildContext context, AppUpdateInfo? info, {Future<bool>? lift}) async {
    Analytics.instance.log('update_prompt', {'force': 1, 'hard': 1});
    final nav = Navigator.of(context, rootNavigator: true);
    ModalRoute<void>? mine;
    // Its own route, not a pop: a sync choice may have opened above it.
    lift?.then((ok) {
      final r = mine;
      if (ok && r != null && r.isActive && nav.mounted) nav.removeRoute(r);
    });
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        mine = ModalRoute.of(ctx);
        return PopScope(
          canPop: false,
          child: AlertDialog(
            backgroundColor: lacquer,
            title: Text(tr('Cần cập nhật'), style: titleStyle(20)),
            content: Text(
              tr('Phiên bản {appVersion} đã cũ. Hãy cập nhật bản mới trên Google Play để tiếp tục chơi. '
              'Nhân vật và đồ đạc được giữ nguyên.', {'appVersion': appVersion}),
              style: body,
            ),
            actions: [
              TextButton(onPressed: () => _updateNow(info), child: Text(tr('Cập nhật'))),
            ],
          ),
        );
      },
    );
  }

  Future<void> _updateNow(AppUpdateInfo? first) async {
    var info = first;
    try {
      // Play may have learned of the build since the game started.
      info = await InAppUpdate.checkForUpdate().timeout(const Duration(seconds: 8));
    } catch (_) {}
    if (info != null &&
        info.updateAvailability == UpdateAvailability.updateAvailable &&
        info.immediateUpdateAllowed) {
      try {
        // Restarts the game when done; closing Play's sheet returns here.
        await InAppUpdate.performImmediateUpdate();
        return;
      } catch (e) {
        debugPrint('immediate update: $e');
      }
    }
    try {
      await _store.invokeMethod<bool>('openStore');
    } catch (e) {
      debugPrint('open store: $e');
    }
  }

  /// `min` from the server, remembered; null when it can't be read. Waits
  /// for Firebase first: until 1.30.0 this ran in the title screen's first
  /// frame, before Firebase was up, so a cold start never saw `min`.
  Future<String?> _fetchMin(SharedPreferences prefs) async {
    await CloudSave.instance.ready;
    if (!CloudSave.instance.available) return null;
    for (var i = 0; i < 2; i++) {
      try {
        final doc = await FirebaseFirestore.instance
            .doc('config/app')
            .get(const GetOptions(source: Source.server))
            .timeout(const Duration(seconds: 10));
        final v = doc.data()?['min'];
        final min = v is String ? v.trim() : '';
        await prefs.setString(_minKey, min);
        return min;
      } catch (e) {
        debugPrint('min version: $e');
      }
    }
    return null;
  }
}
