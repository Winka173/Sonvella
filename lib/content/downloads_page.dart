import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../controls.dart';
import '../downloaded_layers.dart';
import '../design.dart';
import '../scene/art.dart';
import '../ui/common.dart';
import '../session.dart';
import 'catalog.dart';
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
    _poll = Timer.periodic(
      const Duration(seconds: 1),
      (_) => unawaited(_refresh()),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refresh());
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

  Future<void> _remove(ContentPack pack) => _run(() async {
    if (!_canRemove(pack)) return;
    // Stop what plays from the pack and close its files before the store
    // deletes them; saved mixes keep the ids and ask for a download.
    await widget.session.releaseDownloads(_shelf.assetsNeeding(pack));
    await _provider.remove(pack.nativeId);
    unawaited(_shelf.refresh());
  }, 'contentPackInUse');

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
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'contentDownloads'))),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListenableBuilder(
              listenable: widget.session,
              builder: (context, _) => ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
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
                        tr(context, 'contentIntro'),
                        style: const TextStyle(color: soft, fontSize: 15),
                      ),
                      if (paid) ...[
                        const SizedBox(height: 8),
                        Text(
                          tr(context, 'contentPremiumNeedsSubscription'),
                          style: const TextStyle(color: soft, fontSize: 13),
                        ),
                      ],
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
                                        Expanded(
                                          child: Text(tr(context, message)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                      ),
                      if (store != null) ...[
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (paid)
                              OutlinedButton.icon(
                                onPressed: _busy ? null : () => _restore(store),
                                icon: const Icon(
                                  Icons.restore_rounded,
                                  size: 19,
                                ),
                                label: Text(
                                  tr(context, 'contentRestorePurchases'),
                                ),
                              ),
                            if (store.catalogUpdates)
                              OutlinedButton.icon(
                                onPressed:
                                    _busy ||
                                        widget.session.downloadedTrack != null
                                    ? null
                                    : () => _run(() async {
                                        final changed = await _delivery
                                            .updateCatalog();
                                        if (mounted) {
                                          setState(
                                            () => _message = changed
                                                ? 'contentCatalogUpdated'
                                                : 'contentCatalogCurrent',
                                          );
                                        }
                                      }, 'contentCatalogError'),
                                icon: const Icon(
                                  Icons.refresh_rounded,
                                  size: 19,
                                ),
                                label: Text(tr(context, 'contentRefresh')),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(
    BuildContext context,
    ContentPack pack,
    List<DownloadAsset> tracks,
  ) {
    final session = widget.session;
    final native = _provider;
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
    final state = progress?.state ?? _status(pack).state;
    final label = switch (state) {
      PackState.queued => 'contentQueued',
      PackState.waitingForNetwork => 'contentWaiting',
      PackState.paused => 'contentPaused',
      PackState.needsConfirmation => 'contentConfirmation',
      PackState.downloading => 'contentProgress',
      PackState.installing => 'contentInstalling',
      PackState.updateAvailable => 'contentUpdate',
      PackState.ready when ready => 'contentOfflineReady',
      PackState.failed when _status(pack).error == padInsufficientStorage =>
        'contentStorageLow',
      PackState.failed => 'contentDownloadError',
      PackState.cancelled => 'contentCancelled',
      PackState.unavailable => 'contentUnavailable',
      _ => null,
    };
    final ratio = progress != null && progress.total > 0
        ? (progress.received / progress.total).clamp(0.0, 1.0)
        : null;
    final problem = const {
      PackState.failed,
      PackState.unavailable,
      PackState.paused,
    }.contains(state);
    return Panel(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Cover(packCover(pack), size: 56),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pack.titleIn(languageOf(context)),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    PackBadge(pack),
                    const SizedBox(height: 6),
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
              ),
              if (ready && label != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2, left: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.offline_pin_rounded,
                        color: mint,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        tr(context, label),
                        style: const TextStyle(fontSize: 13, color: mint),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (label != null && !ready) ...[
            const SizedBox(height: 10),
            Semantics(
              liveRegion: true,
              child: Text(
                ratio == null
                    ? tr(context, label)
                    : '${tr(context, label)} · ${(ratio * 100).round()}%',
                style: TextStyle(
                  fontSize: 13,
                  color: problem ? negative : soft,
                  fontFeatures: figures,
                ),
              ),
            ),
          ],
          if (active.isNotEmpty && !confirmation)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: ratio == null
                    ? LinearProgressIndicator(
                        semanticsLabel: tr(context, 'contentProgress'),
                      )
                    : TweenAnimationBuilder<double>(
                        tween: Tween(end: ratio),
                        duration: timed(
                          context,
                          const Duration(milliseconds: 900),
                        ),
                        builder: (context, value, _) => LinearProgressIndicator(
                          value: value,
                          semanticsLabel: tr(context, 'contentProgress'),
                        ),
                      ),
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (!ready && active.isEmpty)
                FilledButton.icon(
                  onPressed: busy ? null : () => _download(pack),
                  icon: const Icon(Icons.download_rounded, size: 19),
                  label: Text(tr(context, 'contentDownload')),
                ),
              if (confirmation && _provider.canConfirm)
                FilledButton(
                  onPressed: busy
                      ? null
                      : () => _run(_provider.confirm, 'contentDownloadError'),
                  child: Text(tr(context, 'contentContinue')),
                ),
              if (pack.productId != null && native is StoreContentProvider)
                OutlinedButton(
                  onPressed: busy ? null : () => _subscribe(native, pack),
                  child: Text(tr(context, 'contentSubscription')),
                ),
              if (_status(pack).cancellable && _provider.canCancel)
                TextButton(
                  onPressed: busy
                      ? null
                      : () => _run(
                          () => _provider.cancel([pack.nativeId]),
                          'contentDownloadError',
                        ),
                  child: Text(tr(context, 'cancel')),
                ),
              if (ready && _canRemove(pack))
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: negative),
                  onPressed: busy ? null : () => _remove(pack),
                  child: Text(tr(context, 'contentRemove')),
                ),
            ],
          ),
          if (tracks.isNotEmpty) ...[
            const SizedBox(height: 4),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                onPressed: () => setState(
                  () =>
                      open ? _expanded.remove(pack.id) : _expanded.add(pack.id),
                ),
                icon: AnimatedRotation(
                  turns: open ? .5 : 0,
                  duration: timed(context, settle),
                  child: const Icon(Icons.expand_more_rounded, size: 20),
                ),
                label: Text(
                  tr(
                    context,
                    open ? 'contentHideRecordings' : 'contentShowRecordings',
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: timed(context, settle),
              curve: ease,
              alignment: Alignment.topCenter,
              child: !open
                  ? const SizedBox(width: double.infinity)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final track in tracks.take(count))
                          _TrackRow(
                            track: track,
                            playing:
                                session.downloadedTrack?.id == track.id &&
                                session.playing,
                            onPlay: ready && !busy ? () => _play(track) : null,
                            showPlay: ready,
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
          ],
        ],
      ),
    );
  }
}

class _TrackRow extends StatelessWidget {
  const _TrackRow({
    required this.track,
    required this.playing,
    required this.onPlay,
    required this.showPlay,
    required this.favorite,
    required this.onFavorite,
    required this.inMix,
    required this.onAdd,
  });
  final DownloadAsset track;
  final bool playing, showPlay, favorite, inMix;
  final VoidCallback? onPlay, onAdd;
  final VoidCallback onFavorite;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                track.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 15, color: playing ? mint : paper),
              ),
              Text(
                '${formatDuration(track.duration)} · ${track.credit} · ${track.license}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, color: soft),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: tr(context, favorite ? 'unfavorite' : 'favorite'),
          isSelected: favorite,
          onPressed: onFavorite,
          icon: Icon(
            favorite ? Icons.favorite_rounded : Icons.favorite_outline_rounded,
            color: favorite ? mint : soft,
            size: 21,
          ),
        ),
        if (showPlay)
          IconButton(
            tooltip: tr(context, inMix ? 'layerInMix' : 'addToMix'),
            onPressed: inMix ? null : onAdd,
            icon: Icon(
              inMix ? Icons.playlist_add_check_rounded : Icons.playlist_add,
              size: 22,
            ),
          ),
        if (showPlay)
          IconButton(
            tooltip: tr(context, playing ? 'pause' : 'contentPlayOffline'),
            onPressed: onPlay,
            icon: Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            ),
          ),
      ],
    ),
  );
}
