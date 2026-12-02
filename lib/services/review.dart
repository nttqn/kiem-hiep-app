// Store rating (1.31.0): the system's own in-app review card (Google Play
// In-App Review, SKStoreReviewController on iOS) at a happy moment, the walk
// back to town after a 3-star ải or realm, plus a Cài đặt row that opens the
// store page.
//
// The stores never say whether the card showed or what was given, and both
// cap how often it may show, so asks are rare: from cấp 15 (or any rebirth),
// two days after this phone was first seen, then 45 days apart, three times
// in all. No "do you like the game?" question first: Play forbids steering
// who gets asked.

import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'analytics.dart';

class ReviewService {
  ReviewService._();
  static final ReviewService instance = ReviewService._();

  static const appStoreId = '6823526989';
  static const minLevel = 15, maxAsks = 3;
  static const firstWait = Duration(days: 2), between = Duration(days: 45);

  static const _kFirst = 'rv_first', _kAsks = 'rv_asks', _kLast = 'rv_last';

  final _review = InAppReview.instance;
  bool _busy = false;

  /// Whether the store card may be asked for now.
  @visibleForTesting
  static bool due({
    required int level,
    required int rebirths,
    required int now,
    required int first,
    required int asks,
    required int last,
  }) {
    if ((level < minLevel && rebirths == 0) || asks >= maxAsks) return false;
    if (now - first < firstWait.inMilliseconds) return false;
    return asks == 0 || now - last >= between.inMilliseconds;
  }

  /// Called once the town is up: starts the two-day wait on this phone.
  Future<void> init() async {
    if (kIsWeb) return;
    try {
      final p = await SharedPreferences.getInstance();
      if (!p.containsKey(_kFirst)) await p.setInt(_kFirst, DateTime.now().millisecondsSinceEpoch);
    } catch (_) {}
  }

  /// On the way back to town after a 3-star clear. True when the card was
  /// asked for, so the caller skips its full-screen ad this time.
  Future<bool> maybeAsk(int level, int rebirths) async {
    if (kIsWeb || _busy) return false;
    _busy = true;
    try {
      final p = await SharedPreferences.getInstance();
      final now = DateTime.now().millisecondsSinceEpoch;
      final first = p.getInt(_kFirst);
      if (first == null) {
        await p.setInt(_kFirst, now);
        return false;
      }
      final asks = p.getInt(_kAsks) ?? 0;
      if (!due(level: level, rebirths: rebirths, now: now, first: first, asks: asks, last: p.getInt(_kLast) ?? 0)) {
        return false;
      }
      if (!await _review.isAvailable()) return false;
      // Counted before asking: the card may not show (store quota) and
      // there is no way to tell.
      await p.setInt(_kAsks, asks + 1);
      await p.setInt(_kLast, now);
      Analytics.instance.log('review_ask', {'level': level, 'cs': rebirths, 'n': asks + 1});
      await _review.requestReview();
      return true;
    } catch (e) {
      debugPrint('review ask failed: $e');
      return false;
    } finally {
      _busy = false;
    }
  }

  /// The Cài đặt row: the game's store page, where the stars and the review
  /// are written.
  Future<void> openStore() async {
    Analytics.instance.log('review_open');
    try {
      await _review.openStoreListing(appStoreId: appStoreId);
    } catch (e) {
      debugPrint('store page failed: $e');
    }
  }
}
