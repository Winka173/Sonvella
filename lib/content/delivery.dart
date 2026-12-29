import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog.dart';
import 'subscription.dart';
import 'windows_packs.dart';

export 'subscription.dart';

enum PackState {
  missing,
  queued,
  waitingForNetwork,
  paused,
  needsConfirmation,
  downloading,
  installing,
  ready,
  updateAvailable,
  failed,
  cancelled,
  unavailable,
}

class PackStatus {
  const PackStatus(
    this.state, {
    this.received = 0,
    this.total = 0,
    this.error,
    this.cancellable = false,
  });
  final PackState state;
  final int received, total;
  final int? error;
  final bool cancellable;

  bool get ready =>
      state == PackState.ready || state == PackState.updateAvailable;
  bool get active => const {
    PackState.queued,
    PackState.waitingForNetwork,
    PackState.paused,
    PackState.needsConfirmation,
    PackState.downloading,
    PackState.installing,
  }.contains(state);

  static PackStatus parse(Map<Object?, Object?>? value) => PackStatus(
    PackState.values.firstWhere(
      (state) => state.name == value?['state'],
      orElse: () => PackState.unavailable,
    ),
    received: value?['received'] as int? ?? 0,
    total: value?['total'] as int? ?? 0,
    error: value?['error'] as int?,
    cancellable: value?['cancellable'] == true,
  );
}

abstract interface class ContentDeliveryProvider {
  bool get canCancel;
  bool get canConfirm;
  Future<Map<String, PackStatus>> status(
    List<String> ids, {
    bool online = false,
  });
  Future<void> request(List<String> ids);
  Future<void> cancel(List<String> ids);
  Future<void> confirm();
  Future<void> remove(String id);
  Future<Uint8List?> read(String pack, String path, int maxBytes);

  /// The pack file's absolute path when the store keeps packs as files
  /// (Play Asset Delivery does), so long audio streams without a copy.
  Future<String?> path(String pack, String path, int bytes);
  Future<bool> entitled(String productId);

  /// Free bytes where downloads land, or null when the store cannot say.
  Future<int?> availableBytes();
}

/// Play Asset Delivery's INSUFFICIENT_STORAGE error code.
const padInsufficientStorage = -10;

/// Whether a store failure means the device is out of space, so the listener
/// is told to free storage rather than to check the connection.
bool storageShortage(Object error) =>
    error is ContentStorageShort ||
    // The Android bridge passes the Play exception's text as the details,
    // for example "-10: Asset Pack Download Error(-10): ...".
    (error is PlatformException &&
        '${error.message} ${error.details}'.contains(
          'Error($padInsufficientStorage)',
        ));

/// The device lacks room for the requested packs.
class ContentStorageShort implements Exception {
  const ContentStorageShort();
}

/// A verified downloaded recording: a file to stream, or bytes in memory.
class LocalAudio {
  const LocalAudio.file(String this.path) : bytes = null;
  const LocalAudio.memory(Uint8List this.bytes) : path = null;
  final String? path;
  final Uint8List? bytes;
}

/// Size, header and SHA-256 of a pack file, streamed in chunks.
Future<bool> verifyAudioFile(DownloadAsset asset, String path) async {
  final file = File(path);
  if (!file.existsSync() || file.lengthSync() != asset.bytes) return false;
  if (asset.flac) {
    final handle = file.openSync();
    try {
      if (!asset.readableFlacHeader(handle.readSync(42))) return false;
    } finally {
      handle.closeSync();
    }
  }
  final digest = await sha256.bind(file.openRead()).first;
  return digest.toString() == asset.hash;
}

/// Maximum time since Play last verified an active subscription.
const playOfflineLeaseWindow = Duration(days: 7);

class StoreContentProvider implements ContentDeliveryProvider {
  StoreContentProvider(
    this.platform, {
    this.catalogUpdates = false,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const channel = MethodChannel('studio.sonvella/store-content');
  final String platform;
  final bool catalogUpdates;
  final DateTime Function() _clock;
  late final _prefs = SharedPreferencesAsync();
  Future<void> _playUpdate = Future.value();

  @override
  bool get canCancel => true;
  @override
  bool get canConfirm => platform == 'android';

  static Future<ContentDelivery?> open() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
      return WindowsContentProvider.open();
    }
    if (kIsWeb ||
        !const {
          TargetPlatform.android,
          TargetPlatform.iOS,
          TargetPlatform.macOS,
        }.contains(defaultTargetPlatform)) {
      return null;
    }
    try {
      final response = await channel.invokeMapMethod<String, Object?>(
        'catalog',
      );
      final platform = response?['platform'];
      final bytes = response?['bytes'];
      if (platform is! String || bytes is! Uint8List) return null;
      var catalog = await compute(
        (data) => ContentCatalog.parse(data, platform, kDebugMode),
        bytes,
      );
      final updates = platform == 'apple' && response?['updates'] == true;
      final cached = response?['cached'];
      if (updates && cached is Uint8List) {
        try {
          final candidate = await compute(
            (data) => ContentCatalog.parse(data, platform, kDebugMode),
            cached,
          );
          if (candidate.extendsCatalog(catalog)) catalog = candidate;
        } on FormatException {
          // An invalid optional catalog leaves the bundled catalog available.
        }
      }
      return ContentDelivery(
        catalog,
        StoreContentProvider(platform, catalogUpdates: updates),
      );
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<Map<String, PackStatus>> status(
    List<String> ids, {
    bool online = false,
  }) async {
    if (ids.isEmpty) return const {};
    final data = await channel.invokeMapMethod<String, Object?>('status', {
      'packs': ids,
      'online': online,
    });
    return {
      for (final id in ids)
        id: PackStatus.parse(data?[id] as Map<Object?, Object?>?),
    };
  }

  @override
  Future<void> request(List<String> ids) =>
      channel.invokeMethod('request', ids);
  @override
  Future<void> cancel(List<String> ids) => channel.invokeMethod('cancel', ids);
  @override
  Future<void> confirm() => channel.invokeMethod('confirm');
  @override
  Future<void> remove(String id) => channel.invokeMethod('remove', id);

  @override
  Future<Uint8List?> read(String pack, String path, int maxBytes) => channel
      .invokeMethod('read', {'pack': pack, 'path': path, 'maxBytes': maxBytes});

  @override
  Future<String?> path(String pack, String path, int bytes) async {
    try {
      return await channel.invokeMethod<String>('path', {
        'pack': pack,
        'path': path,
        'bytes': bytes,
      });
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<bool> entitled(String productId) async =>
      (await subscriptionAccess(productId)).active;

  /// Restore needs to distinguish store verification from offline access.
  Future<({bool active, bool storeReached})> subscriptionAccess(
    String productId,
  ) async {
    if (platform != 'android') {
      final active = await channel.invokeMethod<bool>('entitled', productId);
      return (active: active == true, storeReached: active != null);
    }
    return _updatePlayLease(() async {
      bool? active;
      try {
        active = await channel.invokeMethod<bool>('entitled', productId);
      } on PlatformException {
        // A failed query cannot revoke or renew a verified lease.
      }
      final key = _playLeaseKey(productId);
      if (active == false) {
        await _prefs.remove(key);
        return (active: false, storeReached: true);
      }

      final lease = await _readPlayLease(productId);
      if (active == true) {
        // Play's ownership query supplies the product ID. The base plan is
        // known only if this installation completed the purchase flow.
        await _savePlayLease(productId, lease?['plan'] as String?);
        return (active: true, storeReached: true);
      }

      final verifiedAt = lease?['verifiedAt'] as int?;
      if (verifiedAt == null) return (active: false, storeReached: false);
      final age = Duration(
        milliseconds: _clock().millisecondsSinceEpoch - verifiedAt,
      );
      final valid = !age.isNegative && age < playOfflineLeaseWindow;
      if (!valid) await _prefs.remove(key);
      return (active: valid, storeReached: false);
    });
  }

  // Keep overlapping foreground, Restore and playback checks in order.
  Future<T> _updatePlayLease<T>(Future<T> Function() action) {
    final result = _playUpdate.then((_) => action());
    _playUpdate = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  String _playLeaseKey(String productId) => 'play_entitlement_lease.$productId';

  Future<Map<String, Object?>?> _readPlayLease(String productId) async {
    final raw = await _prefs.getString(_playLeaseKey(productId));
    if (raw == null) return null;
    try {
      final data = jsonDecode(raw);
      if (data is Map<String, Object?> &&
          data['productId'] == productId &&
          data['verifiedAt'] is int &&
          (data['plan'] == null || data['plan'] is String)) {
        return data;
      }
    } on FormatException {
      // Ignore malformed preferences.
    }
    return null;
  }

  Future<void> _savePlayLease(String productId, String? plan) =>
      _prefs.setString(
        _playLeaseKey(productId),
        jsonEncode({
          'verifiedAt': _clock().millisecondsSinceEpoch,
          'productId': productId,
          'plan': plan,
        }),
      );

  @override
  Future<int?> availableBytes() => channel.invokeMethod<int>('disk');

  Future<void> syncPurchases() async {
    if (platform == 'apple') await channel.invokeMethod<void>('restore');
  }

  Map<String, String?> _plan(ContentPack pack) => {
    'product': pack.productId,
    'basePlan': pack.basePlanId,
  };

  /// Every plan of the pack's subscription with the store's prices.
  Future<SubscriptionOffer?> offer(ContentPack pack) async =>
      SubscriptionOffer.fromMap(
        await channel.invokeMapMethod<String, Object?>('offer', _plan(pack)),
      );

  /// Buys [plan] (a base plan id) of the pack's subscription; the pack's
  /// own base plan when none is named.
  Future<String?> purchase(ContentPack pack, {String? plan}) async {
    final selected = plan ?? pack.basePlanId;
    final status = await channel.invokeMethod<String>('purchase', {
      ..._plan(pack),
      'basePlan': selected,
    });
    final productId = pack.productId;
    if (status == 'active' && platform == 'android' && productId != null) {
      await _updatePlayLease(() => _savePlayLease(productId, selected));
    }
    return status;
  }

  Future<Uint8List?> updateCandidate() =>
      channel.invokeMethod<Uint8List>('updateCandidate');

  Future<void> activateCandidate(
    Uint8List bytes,
    Iterable<ContentPack> packs,
  ) => channel.invokeMethod<void>('activateCandidate', {
    'bytes': bytes,
    'packs': packs.map((pack) => pack.nativeId).toList(),
  });
}

class ContentDelivery {
  ContentDelivery(this._catalog, this.provider);
  ContentCatalog _catalog;
  ContentCatalog get catalog => _catalog;
  final ContentDeliveryProvider provider;
  List<DownloadAsset> get assets => catalog.assets;

  Future<bool> updateCatalog() async {
    final store = provider;
    if (store is! StoreContentProvider || !store.catalogUpdates) return false;
    final bytes = await store.updateCandidate();
    if (bytes == null) return false;
    final candidate = await compute(
      (data) => ContentCatalog.parse(data, store.platform, kDebugMode),
      bytes,
    );
    if (candidate.version == catalog.version) return false;
    if (!candidate.extendsCatalog(catalog)) {
      throw const FormatException('Incompatible independent catalog update');
    }
    await store.activateCandidate(bytes, candidate.packs.values);
    _catalog = candidate;
    return true;
  }

  Future<bool> allowed(ContentPack pack) async {
    final product = pack.productId;
    if (product == null) return true;
    try {
      return await provider.entitled(product);
    } on PlatformException {
      return false;
    }
  }

  final _verified = <String>{};

  Future<LocalAudio?> local(DownloadAsset asset) async {
    final packs = catalog.requiredPacks(asset.pack);
    if (!await allowed(packs.last)) throw const ContentLocked();
    final states = await provider.status(
      packs.map((pack) => pack.nativeId).toList(),
    );
    if (states.values.any((status) => !status.ready)) return null;
    final file = await provider.path(
      packs.last.nativeId,
      asset.path,
      asset.bytes,
    );
    if (file != null) {
      // Pack locations can move after updates, so the cache keys the path.
      final key = '$file|${asset.hash}';
      if (_verified.contains(key) &&
          File(file).existsSync() &&
          File(file).lengthSync() == asset.bytes) {
        return LocalAudio.file(file);
      }
      if (!await compute((path) => verifyAudioFile(asset, path), file)) {
        return null;
      }
      _verified.add(key);
      return LocalAudio.file(file);
    }
    if (asset.bytes > maxAudioBytes) return null;
    final data = await provider.read(
      packs.last.nativeId,
      asset.path,
      asset.bytes,
    );
    if (data == null ||
        data.length != asset.bytes ||
        !await compute(
          (bytes) =>
              asset.readable(bytes) &&
              sha256.convert(bytes).toString() == asset.hash,
          data,
        )) {
      return null;
    }
    return LocalAudio.memory(data);
  }

  Future<void> request(List<ContentPack> packs) async {
    for (final pack in packs) {
      if (!await allowed(pack)) throw const ContentLocked();
    }
    await provider.request(packs.map((pack) => pack.nativeId).toList());
  }
}

class ContentLocked implements Exception {
  const ContentLocked();
}
