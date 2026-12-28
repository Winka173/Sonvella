import 'package:flutter/widgets.dart';

import '../audio_transport.dart';
import '../downloaded_layers.dart';
import 'catalog.dart';
import 'delivery.dart';

/// The downloaded recordings this device can play: pack states for the
/// Library and the mixer, and the lookup the session uses at play time.
class DownloadShelf extends ChangeNotifier
    implements DownloadResolver, SiblingResolver {
  DownloadShelf(this.delivery);
  final ContentDelivery delivery;
  Map<String, PackStatus> _status = const {};
  ContentCatalog? _indexed;
  Map<String, DownloadAsset> _byId = const {};

  ContentCatalog get catalog => delivery.catalog;

  DownloadAsset? asset(String id) {
    if (!identical(_indexed, catalog)) {
      _indexed = catalog;
      _byId = {for (final asset in catalog.assets) asset.id: asset};
    }
    return _byId[id];
  }

  /// Every pack this recording needs is installed (the files are checked
  /// again when it plays).
  bool ready(DownloadAsset asset) => catalog
      .requiredPacks(asset.pack)
      .every((pack) => _status[pack.nativeId]?.ready ?? false);

  /// Recordings whose packs are installed, in catalog order.
  Iterable<DownloadAsset> get downloaded => catalog.assets.where(ready);

  PackStatus status(ContentPack pack) =>
      _status[pack.nativeId] ?? const PackStatus(PackState.missing);

  /// The rest of [id]'s collection, from the one after it. Short effects are
  /// left out: nobody falls asleep to a door.
  @override
  List<String> after(String id) {
    final from = asset(id);
    if (from == null || !ready(from)) return const [];
    final pack = [
      for (final item in catalog.assets)
        if (item.pack == from.pack && (item == from || item.role != 'event'))
          item.id,
    ];
    final at = pack.indexOf(id);
    return [...pack.skip(at + 1), ...pack.take(at)];
  }

  Future<void> refresh() async {
    try {
      _status = await delivery.provider.status(
        catalog.packs.values.map((pack) => pack.nativeId).toList(),
      );
      notifyListeners();
    } catch (error) {
      // Keep the last known states until the store bridge answers.
      debugPrint('Sonvella pack states: $error');
    }
  }

  @override
  String? title(String id) => asset(id)?.title;

  @override
  Future<DownloadLookup> lookup(String id) async {
    final found = asset(id);
    if (found == null) {
      return const DownloadLookup(DownloadAvailability.unknown);
    }
    try {
      return await lookupAsset(found);
    } on ContentLocked {
      return DownloadLookup(DownloadAvailability.locked, title: found.title);
    }
  }

  /// Throws [ContentLocked] for a premium recording without an active
  /// subscription; otherwise ready (verified) or missing.
  Future<DownloadLookup> lookupAsset(DownloadAsset asset) async {
    final data = await delivery.local(asset);
    if (data == null) {
      return DownloadLookup(DownloadAvailability.missing, title: asset.title);
    }
    final pack = catalog.packs[asset.pack]!;
    return DownloadLookup(
      DownloadAvailability.ready,
      title: asset.title,
      track: DownloadedTrack(
        asset.id,
        asset.hash,
        asset.title,
        asset.author,
        data.bytes,
        path: data.path,
        extension: asset.extension,
        art: asset.artIn(catalog),
        canPlay: pack.productId == null ? null : () => delivery.allowed(pack),
      ),
    );
  }

  /// Whether any Premium collection is open to this listener.
  Future<bool> premium() async {
    for (final pack in catalog.packs.values) {
      if (pack.premium && await delivery.allowed(pack)) return true;
    }
    return false;
  }

  /// What Premium opens: its collections and their recordings.
  ({int collections, int recordings}) get premiumContents =>
      premiumContentsOf(catalog);

  /// Recordings that stop being playable when [pack] is removed.
  Set<String> assetsNeeding(ContentPack pack) => {
    for (final asset in catalog.assets)
      if (catalog.requiredPacks(asset.pack).contains(pack)) asset.id,
  };
}

/// Gives the Library, the stage and Downloads the shelf and a way to open a
/// collection in Downloads.
class DownloadsScope extends InheritedWidget {
  const DownloadsScope({
    super.key,
    required this.shelf,
    required this.openPack,
    required super.child,
  });
  final DownloadShelf shelf;

  /// Opens Downloads, on one collection when given.
  final ValueChanged<String?> openPack;

  static DownloadsScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DownloadsScope>();

  @override
  bool updateShouldNotify(DownloadsScope old) =>
      old.shelf != shelf || old.openPack != openPack;
}

/// What Premium opens in [catalog]: its collections and their recordings.
({int collections, int recordings}) premiumContentsOf(ContentCatalog catalog) {
  final packs = {
    for (final p in catalog.packs.values)
      if (p.premium) p.id,
  };
  return (
    collections: packs.length,
    recordings: catalog.assets.where((a) => packs.contains(a.pack)).length,
  );
}
