import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Asks for a store rating with the platform's own sheet (Google Play in-app
/// review, Apple's review request, the Microsoft Store's rating dialog) right
/// after the app has just been useful: a mix saved or played again, back in
/// the app after a night's listening. Never from a button, never on the first
/// day, never often, never for a reward, and with no question of our own.
///
/// An app calls [moment] each time something good happened; this counts them
/// and asks only when [due]. The store keeps its own quota and says nothing
/// about whether the sheet showed, so this never waits on it. The web and a
/// Mac do nothing.
class ReviewPrompt {
  ReviewPrompt({this._review, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  /// The one the apps share.
  static final ReviewPrompt instance = ReviewPrompt();

  InAppReview? _review;
  final DateTime Function() _clock;

  /// Days after the first good moment before the first ask.
  static const minDays = 2;

  /// Good moments before the first ask: someone who really uses the app.
  static const minMoments = 3;

  /// Days between two asks.
  static const gapDays = 120;

  /// Days before asking again when the Microsoft Store could not be reached.
  static const offlineDays = 7;
  static const _store = MethodChannel('studio.sonvella/store-content');

  static const _firstKey = 'sonvella.review.first';
  static const _countKey = 'sonvella.review.moments';
  static const _lastKey = 'sonvella.review.lastAsk';

  /// Whether now is a fair moment to ask.
  @visibleForTesting
  static bool due({
    required DateTime now,
    required DateTime? first,
    required int moments,
    required DateTime? lastAsk,
  }) {
    if (first == null || moments < minMoments) return false;
    if (now.difference(first).inDays < minDays) return false;
    return lastAsk == null || now.difference(lastAsk).inDays >= gapDays;
  }

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.windows);

  /// Records one good moment and asks when [due]. Safe to call without
  /// awaiting; it quietly does nothing anywhere the store cannot.
  Future<void> moment() async {
    if (!_supported) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = _clock();
      final first = DateTime.tryParse(prefs.getString(_firstKey) ?? '') ?? now;
      if (!prefs.containsKey(_firstKey)) {
        await prefs.setString(_firstKey, first.toIso8601String());
      }
      final count = (prefs.getInt(_countKey) ?? 0) + 1;
      await prefs.setInt(_countKey, count);
      final last = DateTime.tryParse(prefs.getString(_lastKey) ?? '');
      if (!due(now: now, first: first, moments: count, lastAsk: last)) return;
      // Counted as asked even if the store holds the sheet back, so the app
      // never tries again on every good moment.
      await prefs.setString(_lastKey, now.toIso8601String());
      if (defaultTargetPlatform == TargetPlatform.windows) {
        if (await _store.invokeMethod<String>('review') == 'offline') {
          await prefs.setString(
            _lastKey,
            now
                .subtract(const Duration(days: gapDays - offlineDays))
                .toIso8601String(),
          );
        }
        return;
      }
      final review = _review ??= InAppReview.instance;
      if (await review.isAvailable()) await review.requestReview();
    } catch (e) {
      debugPrint('In-app review unavailable: $e');
    }
  }
}
