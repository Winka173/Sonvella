import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../audio_transport.dart';
import '../design.dart';
import '../session.dart';
import 'catalog.dart';
import 'delivery.dart';

class ContentDownloadsPage extends StatefulWidget {
  const ContentDownloadsPage(this.delivery, this.session, {super.key});
  final ContentDelivery delivery;
  final ListeningSession session;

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
  final _tracks = <String, List<DownloadAsset>>{};
  List<DownloadAsset>? _shownAssets;

  ContentDelivery get _delivery => widget.delivery;
  ContentDeliveryProvider get _provider => _delivery.provider;
  ContentCatalog get _catalog => _delivery.catalog;
  PackStatus _status(ContentPack pack) =>
      _statuses[pack.nativeId] ?? const PackStatus(PackState.missing);
  List<ContentPack> _required(ContentPack pack) =>
      _catalog.requiredPacks(pack.id);

  @override
  void initState() {
    super.initState();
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
      if (mounted) setState(() => _message = failure);
    } finally {
      await _refresh();
      if (mounted) setState(() => _busy = false);
    }
  }

  String _size(int bytes) => '${(bytes / 1000000).toStringAsFixed(1)} MB';

  Future<void> _download(ContentPack pack) => _run(() async {
    if (!await _delivery.allowed(pack)) throw const ContentLocked();
    final missing = _required(pack)
        .where((item) => !_status(item).ready && !_status(item).active)
        .toList();
    if (missing.isEmpty) return;
    final details = await _provider.status(
      missing.map((item) => item.nativeId).toList(),
      online: true,
    );
    if (!mounted) return;
    final transfer = missing.fold(
      0,
      (sum, item) => sum + (details[item.nativeId]?.total ?? 0),
    );
    final installed = missing.fold(0, (sum, item) => sum + item.bytes);
    final provider = _provider;
    final available = provider is StoreContentProvider
        ? await provider.availableBytes()
        : null;
    if (!mounted) return;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(pack.title),
        content: Text(
          '${missing.map((item) => item.title).join(', ')}\n\n'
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
    final data = await _delivery.local(asset);
    final pack = _catalog.packs[asset.pack]!;
    if (data == null ||
        !await session.playDownload(
          DownloadedTrack(
            asset.id,
            asset.hash,
            asset.title,
            asset.author,
            data,
            canPlay: pack.productId == null
                ? null
                : () => _delivery.allowed(pack),
          ),
        )) {
      throw StateError('Local recording unavailable');
    }
  }, 'contentPlaybackError');

  bool _canRemove(ContentPack pack) => !_catalog.packs.values.any(
    (other) =>
        other != pack &&
        (_status(other).ready || _status(other).active) &&
        _required(other).contains(pack),
  );

  bool _inPreview(ContentPack pack) {
    final track = widget.session.downloadedTrack;
    return track != null &&
        _delivery.assets.any(
          (asset) =>
              asset.id == track.id &&
              _required(_catalog.packs[asset.pack]!).contains(pack),
        );
  }

  Future<void> _remove(ContentPack pack) => _run(() async {
    final session = widget.session;
    if (_inPreview(pack)) {
      if (session.playing) return;
      await session.closeDownloadPreview();
    }
    if (!_canRemove(pack)) return;
    await _provider.remove(pack.nativeId);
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
            content: Text(
              '${offer.price}\n${tr(context, 'contentSubscriptionTerms')}',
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
    final packs = _catalog.packs.values.toList();
    final provider = _provider;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'contentDownloads')),
        actions: [
          if (provider is StoreContentProvider && provider.catalogUpdates)
            IconButton(
              onPressed: _busy || widget.session.downloadedTrack != null
                  ? null
                  : () => _run(() async {
                      final changed = await _delivery.updateCatalog();
                      if (mounted) {
                        setState(
                          () => _message = changed
                              ? 'contentCatalogUpdated'
                              : 'contentCatalogCurrent',
                        );
                      }
                    }, 'contentCatalogError'),
              tooltip: tr(context, 'contentRefresh'),
              icon: const Icon(Icons.refresh_rounded),
            ),
          if (provider is StoreContentProvider &&
              packs.any((pack) => pack.productId != null))
            IconButton(
              onPressed: _busy ? null : () => _restore(provider),
              tooltip: tr(context, 'contentRestorePurchases'),
              icon: const Icon(Icons.restore_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: ListenableBuilder(
              listenable: widget.session,
              builder: (context, _) => ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
                itemCount: packs.length + 1,
                itemBuilder: (context, index) {
                  if (index > 0) {
                    final pack = packs[index - 1];
                    return _card(context, pack, _tracks[pack.id]!);
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(context, 'contentIntro'),
                        style: const TextStyle(color: soft),
                      ),
                      if (_message case final message?)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(tr(context, message)),
                          ),
                        ),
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
    final label = switch (progress?.state ?? _status(pack).state) {
      PackState.queued => 'contentQueued',
      PackState.waitingForNetwork => 'contentWaiting',
      PackState.paused => 'contentPaused',
      PackState.needsConfirmation => 'contentConfirmation',
      PackState.downloading => 'contentProgress',
      PackState.installing => 'contentInstalling',
      PackState.updateAvailable => 'contentUpdate',
      PackState.ready when ready => 'contentOfflineReady',
      PackState.failed => 'contentDownloadError',
      PackState.cancelled => 'contentCancelled',
      PackState.unavailable => 'contentUnavailable',
      _ => null,
    };
    return Card(
      margin: const EdgeInsets.only(top: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(pack.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              '${tr(context, tracks.length == 1 ? 'contentOneRecording' : 'contentRecordings').replaceAll('{count}', tracks.length.toString())} · ${_size(pack.bytes)}',
              style: const TextStyle(color: soft),
            ),
            for (final track in tracks.take(count))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(track.title),
                subtitle: Text('${track.credit} · ${track.license}'),
                trailing: ready
                    ? IconButton(
                        tooltip: tr(
                          context,
                          session.downloadedTrack?.id == track.id &&
                                  session.playing
                              ? 'pause'
                              : 'contentPlayOffline',
                        ),
                        icon: Icon(
                          session.downloadedTrack?.id == track.id &&
                                  session.playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                        onPressed: busy ? null : () => _play(track),
                      )
                    : null,
              ),
            if (tracks.length > count)
              TextButton(
                onPressed: () =>
                    setState(() => _trackLimit[pack.id] = count + 12),
                child: Text(tr(context, 'contentShowMore')),
              ),
            if (label != null)
              Semantics(liveRegion: true, child: Text(tr(context, label))),
            if (active.isNotEmpty && !confirmation)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: LinearProgressIndicator(
                  value: progress != null && progress.total > 0
                      ? (progress.received / progress.total).clamp(0.0, 1.0)
                      : null,
                  semanticsLabel: tr(context, 'contentProgress'),
                ),
              ),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (pack.productId != null && native is StoreContentProvider)
                  TextButton(
                    onPressed: busy ? null : () => _subscribe(native, pack),
                    child: Text(tr(context, 'contentSubscription')),
                  ),
                if (confirmation && _provider.canConfirm)
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () => _run(_provider.confirm, 'contentDownloadError'),
                    child: Text(tr(context, 'contentContinue')),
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
                if (!ready && active.isEmpty)
                  FilledButton.tonalIcon(
                    onPressed: busy ? null : () => _download(pack),
                    icon: const Icon(Icons.download_rounded),
                    label: Text(tr(context, 'contentDownload')),
                  ),
                if (ready &&
                    _canRemove(pack) &&
                    !(session.playing && _inPreview(pack)))
                  TextButton(
                    onPressed: busy ? null : () => _remove(pack),
                    child: Text(tr(context, 'contentRemove')),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
