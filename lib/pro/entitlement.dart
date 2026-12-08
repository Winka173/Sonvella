import 'package:flutter/foundation.dart';

import '../content/catalog.dart';
import '../content/delivery.dart';

/// Subscription features layered on top of Sonvella's free offline experience.
enum ProFeature { unlimitedMixes, sleepPrograms }

/// Verified subscription entitlement backed solely by the platform store bridge
/// ([ContentDelivery] -> StoreKit 2 on Apple / Play Billing on Android).
///
/// Obeys `docs/SUBSCRIPTION_ARCHITECTURE.md`: no device-local fake flags,
/// no invented active switches, and no placeholder prices.
class SubscriptionEntitlement extends ChangeNotifier {
  SubscriptionEntitlement([this._delivery]);

  /// Free-only entitlement for platforms without a configured store bridge.
  SubscriptionEntitlement.none() : _delivery = null;

  final ContentDelivery? _delivery;
  bool _active = false;
  bool _loading = false;
  bool _disposed = false;

  bool get active => _active;
  bool get loading => _loading;

  /// All distinct subscription product IDs referenced by the current catalog.
  List<ContentPack> get paidPacks {
    final delivery = _delivery;
    if (delivery == null) return const [];
    final seen = <String>{};
    return [
      for (final pack in delivery.catalog.packs.values)
        if (pack.productId != null && seen.add(pack.productId!)) pack,
    ];
  }

  /// The primary paid pack used to request localized offers and initiate
  /// native store purchase flows when configured.
  ContentPack? get primaryPaidPack => paidPacks.firstOrNull;

  StoreContentProvider? get _store {
    final provider = _delivery?.provider;
    return provider is StoreContentProvider ? provider : null;
  }

  /// Whether this device's store bridge is Apple's App Store.
  bool get isApple => _store?.platform == 'apple';

  /// Whether a native store bridge and at least one commercial product exist.
  bool get canSubscribe => _store != null && primaryPaidPack != null;

  /// Refreshes verified subscription status from the store bridge.
  Future<bool> refresh() async {
    final delivery = _delivery;
    final packs = paidPacks;
    if (delivery == null || packs.isEmpty) {
      if (_active) {
        _active = false;
        _notify();
      }
      return false;
    }
    _loading = true;
    _notify();
    var entitled = false;
    try {
      for (final pack in packs) {
        if (await delivery.allowed(pack)) {
          entitled = true;
          break;
        }
      }
    } catch (_) {
      // Preserve last verified state on transient bridge failure without
      // crashing playback.
      entitled = _active;
    } finally {
      _active = entitled;
      _loading = false;
      _notify();
    }
    return _active;
  }

  /// Triggers an explicit platform restore (StoreKit `AppStore.sync()` on
  /// Apple, `queryPurchasesAsync` on Android) and refreshes entitlement.
  Future<bool> restore() async {
    final store = _store;
    if (store == null || paidPacks.isEmpty) return false;
    _loading = true;
    _notify();
    try {
      await store.syncPurchases();
    } catch (_) {
      // Refresh will surface verified status.
    }
    return refresh();
  }

  /// Queries the store for every localized plan of [primaryPaidPack].
  Future<SubscriptionOffer?> fetchOffer() async {
    final store = _store;
    final pack = primaryPaidPack;
    if (store == null || pack == null) return null;
    return store.offer(pack);
  }

  /// Starts the native store purchase sheet for [primaryPaidPack] and [plan].
  Future<String?> purchase({String? plan}) async {
    final store = _store;
    final pack = primaryPaidPack;
    if (store == null || pack == null) return null;
    final status = await store.purchase(pack, plan: plan);
    if (status == 'active') {
      await refresh();
    }
    return status;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
