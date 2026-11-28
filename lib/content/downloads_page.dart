import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../controls.dart';
import '../downloaded_layers.dart';
import '../design.dart';
import '../scene/art.dart';
import '../ui/common.dart';
import '../session.dart';
import 'catalog.dart';
import 'credit.dart';
import 'delivery.dart';
import 'shelf.dart';

const _families = [
  'natural',
  'cozy',
  'immersive',
  'noise-frequency',
  'asmr',
  'music',
];

/// The library family's label; unknown or missing families share one group.
String familyLabel(BuildContext context, String? family) =>
    tr(context, switch (family) {
      'natural' => 'contentFamilyNatural',
      'cozy' => 'contentFamilyCozy',
      'immersive' => 'contentFamilyImmersive',
      'noise-frequency' => 'contentFamilyNoise',
      'asmr' => 'contentFamilyAsmr',
      'music' => 'contentFamilyMusic',
      _ => 'contentFamilyOther',
    });

/// Packs in library order: by family, free before premium, then by title.
List<ContentPack> orderedPacks(ContentCatalog catalog, String language) {
  int family(ContentPack pack) {
    final index = _families.indexOf(pack.family ?? '');
    return index < 0 ? _families.length : index;
  }

  return catalog.packs.values.toList()..sort(
    (a, b) => family(a) != family(b)
        ? family(a) - family(b)
        : a.premium != b.premium
        ? (a.premium ? 1 : 0) - (b.premium ? 1 : 0)
        : a.titleIn(language).compareTo(b.titleIn(language)),
  );
}

String languageOf(BuildContext context) =>
    Localizations.localeOf(context).languageCode;

/// A size such as "126.8 MB"; the no-break space keeps the unit beside its
/// number when a narrow card wraps the line.
String formatBytes(int bytes) => bytes >= 1000000000
    ? '${(bytes / 1000000000).toStringAsFixed(2)} GB'
    : '${(bytes / 1000000).toStringAsFixed(1)} MB';

String formatDuration(Duration value) {
  final minutes = value.inMinutes;
  final seconds = (value.inSeconds % 60).toString().padLeft(2, '0');
  return minutes >= 60
      ? '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}:$seconds'
      : '$minutes:$seconds';
}

/// The pack's cover painting (`assets/art/pack_<slot>.webp`), or the
/// shared fallback while a pack has none.
ArtChoice packCover(ContentPack pack) =>
    ArtShelf.instance.resolveCatalog(pack.art, ArtSlot.world);

/// Free or Premium, said in words and colour so it never relies on hue alone.
class PackBadge extends StatelessWidget {
  const PackBadge(this.pack, {super.key});
  final ContentPack pack;

  @override
  Widget build(BuildContext context) {
    final color = pack.premium ? amber : mint;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: .7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pack.premium) ...[
            Icon(Icons.workspace_premium_outlined, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            tr(context, pack.premium ? 'contentPremium' : 'contentFree'),
            style: TextStyle(fontSize: 12, color: color, height: 1.3),
          ),
        ],
      ),
    );
  }
}

class ContentDownloadsPage extends StatefulWidget {
  const ContentDownloadsPage(
    this.delivery,
    this.session, {
    super.key,
    this.focus,
    this.shelf,
  });
  final ContentDelivery delivery;
  final ListeningSession session;

  /// The app's shelf, so the Library sees what changed here.
  final DownloadShelf? shelf;

  /// A pack opened from the Library: shown first with its recordings open.
  final String? focus;

  @override
  State<ContentDownloadsPage> createState() => _ContentDownloadsPageState();
}

class _ContentDownloadsPageState extends State<ContentDownloadsPage>
    with WidgetsBindingObserver {
  Map<String, PackStatus> _statuses = const {};
  Timer? _poll;
  bool _polling = false;
  bool _busy = false;
  String? _message;
  final _trackLimit = <String, int>{};
  final _expanded = <String>{};
  final _tracks = <String, List<DownloadAsset>>{};
  List<DownloadAsset>? _shownAssets;

  /// Whether the store account holds each premium product; absent until the
  /// first check, so an unknown pack offers Download and the store decides.
  final _entitled = <String, bool>{};

  /// The pack whose files are being removed.
  String? _removing;

  ContentDelivery get _delivery => widget.delivery;
  late final _shelf = widget.shelf ?? DownloadShelf(widget.delivery);
  ContentDeliveryProvider get _provider => _delivery.provider;
  ContentCatalog get _catalog => _delivery.catalog;
  PackStatus _status(ContentPack pack) =>
      _statuses[pack.nativeId] ?? const PackStatus(PackState.missing);
  List<ContentPack> _required(ContentPack pack) =>
      _catalog.requiredPacks(pack.id);

  @override
  void initState() {
    super.initState();
    final focus = widget.focus;
    if (focus != null) _expanded.add(focus);
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refresh());
    unawaited(_checkAccess());
    _poll = Timer.periodic(
      const Duration(seconds: 1),
      (_) => unawaited(_refresh()),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refresh());
      unawaited(_checkAccess());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_polling || !mounted) return;
    _polling = true;
    try {
      final result = await _provider.status(
        _catalog.packs.values.map((pack) => pack.nativeId).toList(),
      );
      if (mounted) setState(() => _statuses = result);
    } catch (_) {
      // Preserve the last observed store state until the bridge is reachable.
    } finally {
      _polling = false;
    }
  }

  /// One store question per product, not per poll: on open, on resume and
  /// after each action.
  Future<void> _checkAccess() async {
    final seen = <String>{};
    for (final pack in _catalog.packs.values) {
      final product = pack.productId;
      if (product == null || !seen.add(product)) continue;
      final allowed = await _delivery.allowed(pack);
      if (!mounted) return;
      if (_entitled[product] != allowed) {
        setState(() => _entitled[product] = allowed);
      }
    }
  }

  Future<void> _run(Future<void> Function() action, String failure) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
    } on ContentLocked {
      if (mounted) setState(() => _message = 'contentLocked');
    } catch (error) {
      debugPrint('Sonvella store content: $error');
      final key = storageShortage(error) ? 'contentStorageLow' : failure;
      if (mounted) setState(() => _message = key);
    } finally {
      await _refresh();
      await _checkAccess();
      if (mounted) setState(() => _busy = false);
    }
  }

  String _size(int bytes) => formatBytes(bytes);

  String? _announced;

  /// The result line sits above the list, out of sight once the listener has
  /// scrolled to a pack, so each new result is also shown in a snack bar.
  void _announce(String? message) {
    if (message == _announced) return;
    _announced = message;
    if (message == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _message != message) return;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(tr(context, message))));
    });
  }

  Future<void> _download(ContentPack pack) => _run(() async {
    if (!await _delivery.allowed(pack)) throw const ContentLocked();
    final missing = _required(pack)
        .where((item) => !_status(item).ready && !_status(item).active)
        .toList();
    if (missing.isEmpty) return;
    final installed = missing.fold(0, (sum, item) => sum + item.bytes);
    // Say "free up storage" before asking the store: with a full disk Play
    // refuses even the size query, which used to read as a network error.
    final available = await _provider.availableBytes();
    if (available != null && available < installed) {
      throw const ContentStorageShort();
    }
    final details = await _provider.status(
      missing.map((item) => item.nativeId).toList(),
      online: true,
    );
    if (!mounted) return;
    final transfer = missing.fold(
      0,
      (sum, item) => sum + (details[item.nativeId]?.total ?? 0),
    );
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(pack.titleIn(languageOf(context))),
        content: Text(
          '${missing.map((item) => item.titleIn(languageOf(context))).join(', ')}\n\n'
          '${tr(context, 'contentInstalledSize')} ${_size(installed)}'
          '${transfer > 0 ? "\n${tr(context, 'contentTransferSize')} ${_size(transfer)}" : ""}'
          '${available != null ? "\n${tr(context, 'contentDiskFree')} ${_size(available)}" : ""}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(context, 'cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr(context, 'contentDownload')),
          ),
        ],
      ),
    );
    if (accepted == true && mounted) await _delivery.request(missing);
  }, 'contentDownloadError');

  Future<void> _play(DownloadAsset asset) => _run(() async {
    final session = widget.session;
    if (session.downloadedTrack?.id == asset.id && session.playing) {
      await session.pause();
      return;
    }
    final track = (await _shelf.lookupAsset(asset)).track;
    if (track == null || !await session.playDownload(track)) {
      throw StateError('Local recording unavailable');
    }
  }, 'contentPlaybackError');

  Future<void> _addToMix(DownloadAsset asset) => _run(() async {
    final result = await widget.session.addDownloadLayer(asset.id);
    if (result == LayerResult.locked) throw const ContentLocked();
    if (mounted) setState(() => _message = layerResultKey(result));
  }, 'contentPlaybackError');

  bool _canRemove(ContentPack pack) => !_catalog.packs.values.any(
    (other) =>
        other != pack &&
        (_status(other).ready || _status(other).active) &&
        _required(other).contains(pack),
  );

  Future<void> _remove(ContentPack pack) async {
    if (!_canRemove(pack) || _busy) return;
    final title = pack.titleIn(languageOf(context));
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          tr(context, 'contentRemoveQuestion').replaceAll('{pack}', title),
        ),
        content: Text(tr(context, 'contentRemoveDetail')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(context, 'cancel')),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: negative),
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr(context, 'remove')),
          ),
        ],
      ),
    );
    if (accepted != true || !mounted) return;
    setState(() => _removing = pack.id);
    await _run(() async {
      // Stop what plays from the pack and close its files before the store
      // deletes them; saved mixes keep the ids and ask for a download.
      await widget.session.releaseDownloads(_shelf.assetsNeeding(pack));
      await _provider.remove(pack.nativeId);
      unawaited(_shelf.refresh());
    }, 'contentPackInUse');
    if (mounted) setState(() => _removing = null);
  }

  Future<void> _subscribe(StoreContentProvider provider, ContentPack pack) =>
      _run(() async {
        if (await _delivery.allowed(pack)) {
          if (mounted) setState(() => _message = 'contentSubscriptionActive');
          return;
        }
        final offer = await provider.offer(pack);
        if (offer == null) throw StateError('No store offer available');
        if (!mounted) return;
        final accepted = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(offer.title),
            // App Store 3.1.2 and Play: price, period, auto-renewal, how to
            // cancel and the legal links, all before the store sheet opens.
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(
                    context,
                    'contentSubscriptionPrice',
                  ).replaceAll('{price}', offer.price),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    context,
                    // Each store names only itself (App Store 2.3.10).
                    provider.platform == 'apple'
                        ? 'contentSubscriptionTermsApple'
                        : 'contentSubscriptionTerms',
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 4,
                  children: [
                    for (final (label, asset) in const [
                      ('termsOfService', 'docs/TERMS_OF_SERVICE.md'),
                      ('privacyPolicy', 'docs/PRIVACY_POLICY.md'),
                    ])
                      TextButton(
                        onPressed: () => Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                            builder: (_) => LegalPage(label, asset),
                          ),
                        ),
                        child: Text(tr(context, label)),
                      ),
                  ],
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(tr(context, 'cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(tr(context, 'contentSubscriptionContinue')),
              ),
            ],
          ),
        );
        if (accepted != true || !mounted) return;
        final status = await provider.purchase(pack);
        if (!mounted || status == 'cancelled') return;
        setState(
          () => _message = switch (status) {
            'active' => 'contentSubscriptionActive',
            'pending' => 'contentSubscriptionPending',
            _ => 'contentSubscriptionUnavailable',
          },
        );
      }, 'contentSubscriptionUnavailable');

  Future<void> _restore(StoreContentProvider provider) => _run(() async {
    final packs = _catalog.packs.values.where((pack) => pack.productId != null);
    final seen = <String>{};
    await provider.syncPurchases();
    var active = false;
    for (final pack in packs) {
      if (seen.add(pack.productId!)) {
        active = await _delivery.allowed(pack) || active;
      }
    }
    if (mounted) {
      setState(
        () => _message = active
            ? 'contentSubscriptionActive'
            : 'contentSubscriptionMissing',
      );
    }
  }, 'contentSubscriptionUnavailable');

  @override
  Widget build(BuildContext context) {
    final assets = _delivery.assets;
    if (!identical(_shownAssets, assets)) {
      _shownAssets = assets;
      _tracks.clear();
      for (final track in assets) {
        _tracks.putIfAbsent(track.pack, () => []).add(track);
      }
    }
    final language = languageOf(context);
    final packs = orderedPacks(_catalog, language);
    final focus = _catalog.packs[widget.focus];
    if (focus != null) {
      packs
        ..remove(focus)
        ..insert(0, focus);
    }
    // Family headers between packs; the focused pack leads without one.
    final entries = <Object>[];
    String? group = '';
    for (final (index, pack) in packs.indexed) {
      if (!(index == 0 && focus != null) && pack.family != group) {
        group = pack.family;
        entries.add(familyLabel(context, group));
      }
      entries.add(pack);
    }
    final provider = _provider;
    final store = provider is StoreContentProvider ? provider : null;
    final paid = store != null && packs.any((pack) => pack.productId != null);
    final message = _message;
    _announce(message);
    final good = const {
      'contentSubscriptionActive',
      'contentCatalogUpdated',
      'contentCatalogCurrent',
      'layerAdded',
      'layerPresent',
    }.contains(message);
    final pending = message == 'contentSubscriptionPending';
    final refreshing = _busy || widget.session.downloadedTrack != null;
    // Restore and refresh are rare: they live in the header's menu, by name,
    // so the collections start right under one line of intro.
    final menu = store == null || (!paid && !store.catalogUpdates)
        ? null
        : PopupMenuButton<String>(
            key: const ValueKey('downloads-menu'),
            tooltip: tr(context, 'contentMoreOptions'),
            icon: const Icon(Icons.more_vert_rounded),
            onSelected: (value) => value == 'restore'
                ? _restore(store)
                : _run(() async {
                    final changed = await _delivery.updateCatalog();
                    if (mounted) {
                      setState(
                        () => _message = changed
                            ? 'contentCatalogUpdated'
                            : 'contentCatalogCurrent',
                      );
                    }
                  }, 'contentCatalogError'),
            itemBuilder: (context) => [
              if (paid)
                PopupMenuItem(
                  value: 'restore',
                  enabled: !_busy,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.restore_rounded),
                    title: Text(tr(context, 'contentRestorePurchases')),
                  ),
                ),
              if (store.catalogUpdates)
                PopupMenuItem(
                  value: 'refresh',
                  enabled: !refreshing,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.refresh_rounded),
                    title: Text(tr(context, 'contentRefresh')),
                  ),
                ),
            ],
          );
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            tr(context, 'contentDownloads'),
            maxWidth: _column,
            actions: [?menu],
          ),
          Expanded(
            child: _list(context, entries, paid, message, good, pending),
          ),
        ],
      ),
    );
  }

  /// One readable column at every width (cards stay about 600 px wide).
  static const _column = 640.0;

  Widget _list(
    BuildContext context,
    List<Object> entries,
    bool paid,
    String? message,
    bool good,
    bool pending,
  ) => SafeArea(
    top: false,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _column),
        child: ListenableBuilder(
          listenable: widget.session,
          builder: (context, _) => ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
            itemCount: entries.length + 1,
            itemBuilder: (context, index) {
              if (index > 0) {
                final entry = entries[index - 1];
                if (entry is String) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 28, bottom: 2),
                    child: Semantics(
                      header: true,
                      child: Text(
                        entry,
                        style: const TextStyle(
                          fontSize: 13,
                          letterSpacing: .4,
                          color: soft,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }
                final pack = entry as ContentPack;
                return Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: _card(context, pack, _tracks[pack.id] ?? const []),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    tr(context, paid ? 'contentIntroPremium' : 'contentIntro'),
                    style: const TextStyle(color: soft, fontSize: 15),
                  ),
                  AnimatedSize(
                    duration: timed(context, settle),
                    curve: ease,
                    child: message == null
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Semantics(
                              liveRegion: true,
                              child: Panel(
                                color: raised,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      good
                                          ? Icons.check_circle_outline
                                          : pending
                                          ? Icons.schedule_rounded
                                          : Icons.info_outline_rounded,
                                      size: 20,
                                      color: good
                                          ? mint
                                          : pending
                                          ? amber
                                          : negative,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(child: Text(tr(context, message))),
                                  ],
                                ),
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(height: 4),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );

  Widget _card(
    BuildContext context,
    ContentPack pack,
    List<DownloadAsset> tracks,
  ) {
    final session = widget.session;
    final native = _provider;
    final title = pack.titleIn(languageOf(context));
    final count = _trackLimit[pack.id] ?? 6;
    final open = _expanded.contains(pack.id);
    final required = _required(pack);
    final pending = required.where((item) => !_status(item).ready).toList();
    final ready = pending.isEmpty;
    final active = pending.where((item) => _status(item).active).toList();
    final progress = active.length == 1 ? _status(active.single) : null;
    final confirmation = active.any(
      (item) => const {
        PackState.needsConfirmation,
        PackState.waitingForNetwork,
      }.contains(_status(item).state),
    );
    final busy = _busy || session.busy;
    final removing = _removing == pack.id;
    final state = progress?.state ?? _status(pack).state;
    final ratio = progress != null && progress.total > 0
        ? (progress.received / progress.total).clamp(0.0, 1.0)
        : null;
    final label = removing
        ? 'contentRemoving'
        : switch (state) {
            PackState.queued => 'contentQueued',
            PackState.waitingForNetwork => 'contentWaiting',
            PackState.paused => 'contentPaused',
            PackState.needsConfirmation => 'contentConfirmation',
            PackState.downloading => 'contentDownloading',
            PackState.installing => 'contentInstalling',
            PackState.updateAvailable => 'contentUpdate',
            PackState.failed
                when _status(pack).error == padInsufficientStorage =>
              'contentStorageLow',
            PackState.failed => 'contentDownloadError',
            PackState.cancelled => 'contentCancelled',
            PackState.unavailable => 'contentUnavailable',
            _ => null,
          };
    // A ready pack says so on the right; only an update adds a line.
    final status = ready && !removing && label != 'contentUpdate'
        ? null
        : label;
    // A download that brings a required collection says so, so the pill's
    // size (what the tap adds) and the meta size (this pack) agree.
    final extras = required
        .where(
          (item) =>
              item != pack && !_status(item).ready && !_status(item).active,
        )
        .toList();
    final problem = const {
      PackState.failed,
      PackState.unavailable,
      PackState.paused,
    }.contains(state);
    final product = pack.productId;
    final locked =
        product != null &&
        _entitled[product] == false &&
        !ready &&
        active.isEmpty;
    final adds = required
        .where((item) => !_status(item).ready && !_status(item).active)
        .fold(0, (sum, item) => sum + item.bytes);
    final store = native is StoreContentProvider ? native : null;
    final canRemove = ready && !removing && _canRemove(pack);
    final subscription = product != null && store != null;

    Widget action(bool compact, bool stacked) {
      if (removing) return const PackRing(value: null);
      if (ready) return PackOffline(flush: stacked);
      if (confirmation && _provider.canConfirm) {
        return PackButton(
          label: tr(context, 'contentContinue'),
          onPressed: busy
              ? null
              : () => _run(_provider.confirm, 'contentDownloadError'),
        );
      }
      if (active.isNotEmpty) {
        final cancellable = _status(pack).cancellable && _provider.canCancel;
        return PackRing(
          value: ratio,
          label: tr(context, 'contentProgress'),
          cancelLabel: tr(
            context,
            'contentCancelDownload',
          ).replaceAll('{pack}', title),
          onCancel: cancellable && !busy
              ? () => _run(
                  () => _provider.cancel([pack.nativeId]),
                  'contentDownloadError',
                )
              : null,
        );
      }
      if (locked) {
        return PackButton(
          key: ValueKey('premium-${pack.id}'),
          icon: Icons.lock_outline_rounded,
          // The badge already says Premium; the button says what it does.
          label: tr(context, 'contentUnlock'),
          semantics: tr(
            context,
            'contentGetPremium',
          ).replaceAll('{pack}', title),
          color: amber,
          onPressed: busy
              ? null
              : store != null
              ? () => _subscribe(store, pack)
              : () => setState(() => _message = 'contentLocked'),
        );
      }
      final size = _size(adds > 0 ? adds : pack.bytes);
      return PackButton(
        key: ValueKey('download-${pack.id}'),
        icon: Icons.download_rounded,
        label: compact
            ? size
            : tr(context, 'contentDownloadSize').replaceAll('{size}', size),
        semantics: tr(
          context,
          'contentDownloadPack',
        ).replaceAll('{pack}', title).replaceAll('{size}', size),
        onPressed: busy ? null : () => _download(pack),
      );
    }

    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 380;
          // Below 300 px (a 320 px phone, larger text) the action moves under
          // the name so the name keeps its width.
          final stacked = constraints.maxWidth < 300;
          final switcher = AnimatedSwitcher(
            duration: timed(context, settle),
            layoutBuilder: (current, previous) => Stack(
              alignment: stacked
                  ? AlignmentDirectional.centerStart
                  : AlignmentDirectional.center,
              children: [...previous, ?current],
            ),
            child: KeyedSubtree(
              key: ValueKey((ready, removing, locked, active.isEmpty)),
              child: action(compact, stacked),
            ),
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Row(
                  children: [
                    Cover(packCover(pack), size: 56),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 17,
                              height: 1.3,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              PackBadge(pack),
                              Text(
                                '${tr(context, tracks.length == 1 ? 'contentOneRecording' : 'contentRecordings').replaceAll('{count}', tracks.length.toString())} · ${_size(pack.bytes)}',
                                style: const TextStyle(
                                  color: soft,
                                  fontSize: 13,
                                  fontFeatures: figures,
                                ),
                              ),
                            ],
                          ),
                          if (stacked) ...[const SizedBox(height: 8), switcher],
                        ],
                      ),
                    ),
                    if (!stacked) ...[const SizedBox(width: 8), switcher],
                  ],
                ),
              ),
              if (status == null &&
                  extras.isNotEmpty &&
                  !locked &&
                  active.isEmpty &&
                  !ready)
                Padding(
                  padding: const EdgeInsets.fromLTRB(70, 10, 8, 0),
                  child: Text(
                    tr(context, 'contentIncludes').replaceAll(
                      '{packs}',
                      extras
                          .map(
                            (item) =>
                                '${item.titleIn(languageOf(context))} (${_size(item.bytes)})',
                          )
                          .join(', '),
                    ),
                    style: const TextStyle(
                      fontSize: 13,
                      color: soft,
                      fontFeatures: figures,
                    ),
                  ),
                ),
              if (status != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(70, 10, 8, 0),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      ratio == null || ready
                          ? tr(context, status)
                          : '${tr(context, status)} · ${(ratio * 100).round()}%',
                      style: TextStyle(
                        fontSize: 13,
                        color: problem ? negative : soft,
                        fontFeatures: figures,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              Row(
                children: [
                  if (tracks.isNotEmpty)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: soft,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: () => setState(
                        () => open
                            ? _expanded.remove(pack.id)
                            : _expanded.add(pack.id),
                      ),
                      icon: AnimatedRotation(
                        turns: open ? .5 : 0,
                        duration: timed(context, settle),
                        child: const Icon(Icons.expand_more_rounded, size: 20),
                      ),
                      label: Text(
                        tr(
                          context,
                          open
                              ? 'contentHideRecordings'
                              : 'contentShowRecordings',
                        ),
                      ),
                    ),
                  const Spacer(),
                  if (subscription || canRemove)
                    PopupMenuButton<String>(
                      key: ValueKey('more-${pack.id}'),
                      enabled: !busy,
                      tooltip: tr(
                        context,
                        'contentMoreFor',
                      ).replaceAll('{pack}', title),
                      icon: const Icon(Icons.more_horiz_rounded, color: soft),
                      onSelected: (value) => value == 'subscription'
                          ? _subscribe(store!, pack)
                          : _remove(pack),
                      itemBuilder: (context) => [
                        if (subscription)
                          PopupMenuItem(
                            value: 'subscription',
                            child: Text(tr(context, 'contentSubscription')),
                          ),
                        if (canRemove)
                          PopupMenuItem(
                            value: 'remove',
                            child: Text(
                              tr(context, 'contentRemove'),
                              style: const TextStyle(color: negative),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
              AnimatedSize(
                duration: timed(context, settle),
                curve: ease,
                alignment: Alignment.topCenter,
                child: !open || tracks.isEmpty
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(right: 4, bottom: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final track in tracks.take(count))
                              TrackRow(
                                track: track,
                                playing:
                                    session.downloadedTrack?.id == track.id &&
                                    session.playing,
                                onPlay: ready && !busy
                                    ? () => _play(track)
                                    : null,
                                showActions: ready,
                                favorite: session.isFavoriteDownload(track.id),
                                onFavorite: () =>
                                    session.toggleFavoriteDownload(track.id),
                                inMix: session.downloadLayers.any(
                                  (layer) => layer.id == track.id,
                                ),
                                onAdd: ready && !busy
                                    ? () => _addToMix(track)
                                    : null,
                              ),
                            if (tracks.length > count)
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: TextButton(
                                  onPressed: () => setState(
                                    () => _trackLimit[pack.id] = count + 12,
                                  ),
                                  child: Text(tr(context, 'contentShowMore')),
                                ),
                              ),
                          ],
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The card's one coloured control: a tonal pill in the accent (mint) or in
/// amber for Premium, never the paper fill of the stage's play pill.
class PackButton extends StatelessWidget {
  const PackButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.semantics,
    this.color = mint,
  });
  final String label;
  final String? semantics;
  final IconData? icon;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      backgroundColor: color.withValues(alpha: .16),
      foregroundColor: color,
      disabledBackgroundColor: raised,
      disabledForegroundColor: faint,
      minimumSize: const Size(48, 40),
      tapTargetSize: MaterialTapTargetSize.padded,
      padding: EdgeInsets.fromLTRB(icon == null ? 16 : 12, 0, 16, 0),
      textStyle: const TextStyle(
        fontFamily: sans,
        fontWeight: FontWeight.w600,
        fontSize: 14,
        fontFeatures: figures,
      ),
    );
    final text = Text(label, maxLines: 1, softWrap: false);
    final button = icon == null
        ? FilledButton(style: style, onPressed: onPressed, child: text)
        : FilledButton.icon(
            style: style,
            onPressed: onPressed,
            icon: Icon(icon, size: 18),
            label: text,
          );
    if (semantics == null) return button;
    return Semantics(
      label: semantics,
      button: true,
      enabled: onPressed != null,
      onTap: onPressed,
      container: true,
      excludeSemantics: true,
      child: button,
    );
  }
}

/// Download progress as a ring; the × inside cancels when the store can.
class PackRing extends StatelessWidget {
  const PackRing({
    super.key,
    required this.value,
    this.label,
    this.cancelLabel,
    this.onCancel,
  });
  final double? value;
  final String? label, cancelLabel;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    Widget ring(double? value) => CircularProgressIndicator(
      value: value,
      strokeWidth: 3,
      color: mint,
      backgroundColor: raised,
      semanticsLabel: label,
      semanticsValue: value == null ? null : '${(value * 100).round()}%',
    );
    return SizedBox.square(
      dimension: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.square(
            dimension: 36,
            child: value == null
                ? ring(null)
                : TweenAnimationBuilder<double>(
                    tween: Tween(end: value),
                    duration: timed(context, const Duration(milliseconds: 900)),
                    builder: (context, value, _) => ring(value),
                  ),
          ),
          if (onCancel != null)
            IconButton(
              key: const ValueKey('cancel-download'),
              tooltip: cancelLabel,
              onPressed: onCancel,
              icon: const Icon(Icons.close_rounded, size: 18, color: soft),
            ),
        ],
      ),
    );
  }
}

/// A collection that plays without a connection: a quiet check, not a button.
class PackOffline extends StatelessWidget {
  const PackOffline({super.key, this.flush = false});

  /// Under the name (narrow cards) the check lines up with the text.
  final bool flush;

  @override
  Widget build(BuildContext context) => Semantics(
    label: tr(context, 'contentOfflineReady'),
    excludeSemantics: true,
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: flush ? 0 : 8, vertical: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_rounded, color: mint, size: 18),
          const SizedBox(width: 6),
          Text(
            tr(context, 'contentOffline'),
            style: const TextStyle(
              fontSize: 14,
              color: mint,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}

/// One recording: a round play control, title, duration and a short credit
/// that opens the full credit and licence.
class TrackRow extends StatelessWidget {
  const TrackRow({
    super.key,
    required this.track,
    required this.playing,
    required this.onPlay,
    required this.showActions,
    required this.favorite,
    required this.onFavorite,
    required this.inMix,
    required this.onAdd,
  });
  final DownloadAsset track;
  final bool playing, showActions, favorite, inMix;
  final VoidCallback? onPlay, onAdd;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) {
    final credit =
        '${shortCredit(track.credit, track.license)} · ${shortLicense(context, track.license)}';
    final creditLabel = tr(
      context,
      'contentCreditFor',
    ).replaceAll('{title}', track.title);
    void openCredit() => showCredit(context, track);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          IconButton(
            key: ValueKey('play-${track.id}'),
            tooltip: playing
                ? tr(context, 'pause')
                : tr(
                    context,
                    'contentPlayTrack',
                  ).replaceAll('{title}', track.title),
            onPressed: onPlay,
            style: IconButton.styleFrom(
              fixedSize: const Size.square(40),
              minimumSize: const Size.square(40),
              tapTargetSize: MaterialTapTargetSize.padded,
              backgroundColor: playing ? mint : raised,
              foregroundColor: playing ? background : paper,
              disabledBackgroundColor: raised.withValues(alpha: .5),
              disabledForegroundColor: faint.withValues(alpha: .6),
            ),
            icon: Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 22,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Semantics(
              customSemanticsActions: {
                CustomSemanticsAction(label: creditLabel): openCredit,
              },
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: openCredit,
                onLongPress: openCredit,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          color: playing ? mint : paper,
                        ),
                      ),
                      Text(
                        '${formatDuration(track.duration)} · $credit',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: faint,
                          fontFeatures: figures,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: tr(context, favorite ? 'unfavorite' : 'favorite'),
            isSelected: favorite,
            onPressed: onFavorite,
            icon: Icon(
              favorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_outline_rounded,
              color: favorite ? mint : soft,
              size: 21,
            ),
          ),
          if (showActions)
            IconButton(
              tooltip: tr(context, inMix ? 'layerInMix' : 'addToMix'),
              onPressed: inMix ? null : onAdd,
              icon: Icon(
                inMix ? Icons.playlist_add_check_rounded : Icons.playlist_add,
                size: 22,
                color: soft,
              ),
            ),
        ],
      ),
    );
  }
}
