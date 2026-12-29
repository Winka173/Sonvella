import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'delivery.dart';
import 'catalog.dart';

/// Collections on Windows. The Microsoft Store has no pack service, so the app
/// fetches the same recordings itself as plain files over HTTPS, checks each
/// one against the catalog's SHA-256 and keeps it for offline use. Purchases
/// go through the Microsoft Store (windows/runner/store_bridge.cpp).
class WindowsContentProvider extends StoreContentProvider {
  WindowsContentProvider({
    required this.catalog,
    required this.root,
    required this.source,
    HttpClient Function()? client,
    this.wait = _backoff,
    this.stall = const Duration(seconds: 30),
  }) : _client = client ?? HttpClient.new,
       super('windows');

  final ContentCatalog catalog;

  /// Where collections live: one folder each, inside the app's own data.
  final Directory root;

  /// The folder the files are served from; a file is `<sha256>.<extension>`.
  final Uri source;
  final HttpClient Function() _client;

  /// The pause before try number [n] of a file that got no further.
  final Duration Function(int n) wait;

  /// How long a silent connection is kept.
  final Duration stall;

  static Duration _backoff(int n) => Duration(seconds: 1 << n);
  static const _tries = 5;
  static const _parallel = 3;

  final _ready = <String>{};
  final _jobs = <String, _Job>{};
  bool _scanned = false;
  bool _running = false;

  late final _byNative = {
    for (final pack in catalog.packs.values) pack.nativeId: pack,
  };
  late final _files = () {
    final files = <String, List<DownloadAsset>>{};
    for (final asset in catalog.assets) {
      files.putIfAbsent(asset.pack, () => []).add(asset);
    }
    return files;
  }();

  /// The catalog and the address ship beside the program (see
  /// windows/CMakeLists.txt). Without them the app has its bundled sounds
  /// only and offers no collections.
  static Future<ContentDelivery?> open() async {
    final data = Directory(
      '${File(Platform.resolvedExecutable).parent.path}\\data\\content',
    );
    final list = File('${data.path}\\catalog.json');
    final address = File('${data.path}\\source.txt');
    final local = Platform.environment['LOCALAPPDATA'];
    if (local == null || !list.existsSync() || !address.existsSync()) {
      return null;
    }
    final source = Uri.tryParse((await address.readAsString()).trim());
    if (source == null || !source.isScheme('https') || source.host.isEmpty) {
      return null;
    }
    final catalog = await compute(
      (bytes) => ContentCatalog.parse(bytes, 'windows', kDebugMode),
      await list.readAsBytes(),
    );
    final provider = WindowsContentProvider(
      catalog: catalog,
      root: Directory('$local\\Sonvella\\packs'),
      source: source,
    );
    final delivery = ContentDelivery(catalog, provider);
    unawaited(
      provider.resume(delivery.allowed).catchError((Object error) {
        debugPrint('Sonvella downloads: $error');
      }),
    );
    return delivery;
  }

  Directory _folder(String native) => Directory('${root.path}/$native');
  File _file(String native, DownloadAsset asset) =>
      File('${_folder(native).path}/${asset.hash}.${asset.extension}');
  File _part(File file) => File('${file.path}.part');

  /// Names the exact files of a collection, so a later catalog with other
  /// recordings does not take an old folder for the new collection.
  String _key(ContentPack pack) => sha256
      .convert(
        utf8.encode([for (final a in _files[pack.id]!) a.hash].join('\n')),
      )
      .toString();
  File _marker(String native) => File('${_folder(native).path}/ready');
  File _wanted(String native) => File('${_folder(native).path}/wanted');

  /// Reads the disk once; afterwards the sets follow what this class does.
  Future<void> _scan() async {
    if (_scanned) return;
    _scanned = true;
    for (final pack in catalog.packs.values) {
      final marker = _marker(pack.nativeId);
      try {
        if (marker.existsSync() &&
            await marker.readAsString() == _key(pack) &&
            _files[pack.id]!.every((asset) {
              final file = _file(pack.nativeId, asset);
              return file.existsSync() && file.lengthSync() == asset.bytes;
            })) {
          _ready.add(pack.nativeId);
        }
      } on FileSystemException {
        // An unreadable folder counts as not downloaded.
      }
    }
  }

  /// Goes on with what was downloading when the app closed.
  Future<void> resume(Future<bool> Function(ContentPack pack) allowed) async {
    await _scan();
    for (final pack in catalog.packs.values) {
      if (!_ready.contains(pack.nativeId) &&
          _wanted(pack.nativeId).existsSync() &&
          await allowed(pack)) {
        await request([pack.nativeId]);
      }
    }
  }

  /// Bytes of a collection that are already here, whole or in part.
  int _held(ContentPack pack) => _files[pack.id]!.fold(0, (sum, asset) {
    final file = _file(pack.nativeId, asset);
    if (file.existsSync()) return sum + file.lengthSync();
    final part = _part(file);
    return sum + (part.existsSync() ? part.lengthSync() : 0);
  });

  @override
  Future<Map<String, PackStatus>> status(
    List<String> ids, {
    bool online = false,
  }) async {
    await _scan();
    return {
      for (final id in ids)
        id: switch ((_byNative[id], _jobs[id])) {
          (null, _) => const PackStatus(PackState.unavailable),
          (_, final job?) => job.status,
          (_, _) when _ready.contains(id) => const PackStatus(PackState.ready),
          (final pack?, _) => PackStatus(
            PackState.missing,
            total: online ? (pack.bytes - _held(pack)).clamp(0, pack.bytes) : 0,
          ),
        },
    };
  }

  @override
  Future<void> request(List<String> ids) async {
    await _scan();
    for (final id in ids) {
      final pack = _byNative[id];
      if (pack == null) throw StateError('Unknown collection');
      if (_ready.contains(id) || (_jobs[id]?.status.active ?? false)) continue;
      try {
        await _folder(id).create(recursive: true);
        await _wanted(id).writeAsString('');
      } on FileSystemException catch (error) {
        if (_diskFull(error)) throw const ContentStorageShort();
        rethrow;
      }
      _jobs[id] = _Job(pack);
    }
    if (!_running) unawaited(_run());
  }

  /// One collection at a time, in the order asked.
  Future<void> _run() async {
    _running = true;
    try {
      while (true) {
        final job = _jobs.values
            .where((job) => job.state == PackState.queued)
            .firstOrNull;
        if (job == null) return;
        await _download(job);
      }
    } finally {
      _running = false;
    }
  }

  Future<void> _download(_Job job) async {
    final pack = job.pack;
    final id = pack.nativeId;
    final client = job.client = _client()
      ..userAgent = 'Sonvella'
      ..connectionTimeout = stall;
    job
      ..state = PackState.downloading
      ..received = 0;
    try {
      final left = [..._files[pack.id]!];
      Future<void> worker() async {
        while (left.isNotEmpty && !job.stopped) {
          await _fetch(job, client, left.removeAt(0));
        }
      }

      await Future.wait([
        for (var i = 0; i < _parallel; i++)
          worker().catchError((Object error) {
            // One file that cannot be had ends the collection's download.
            job.stopped = true;
            throw error;
          }),
      ]);
      if (job.cancelled) return;
      await _marker(id).writeAsString(_key(pack), flush: true);
      final wanted = _wanted(id);
      if (wanted.existsSync()) await wanted.delete();
      _ready.add(id);
      if (identical(_jobs[id], job)) _jobs.remove(id);
    } catch (error) {
      if (job.cancelled) return;
      debugPrint('Sonvella download $id: $error');
      job
        ..state = PackState.failed
        ..error = error is FileSystemException && _diskFull(error)
            ? padInsufficientStorage
            : null;
    } finally {
      client.close(force: true);
      job.finished.complete();
    }
  }

  static bool _diskFull(FileSystemException error) =>
      // ERROR_DISK_FULL, ERROR_HANDLE_DISK_FULL; ENOSPC elsewhere (tests).
      const {112, 39, 28}.contains(error.osError?.errorCode);

  /// Checked on another isolate; nothing of the download may go along.
  static Future<bool> _intact(DownloadAsset asset, String path) =>
      compute((path) => verifyAudioFile(asset, path), path);

  /// Brings one file here whole and checked, going on from what is there.
  Future<void> _fetch(_Job job, HttpClient client, DownloadAsset asset) async {
    final file = _file(job.pack.nativeId, asset);
    if (file.existsSync()) {
      // Only checked files carry the final name.
      if (file.lengthSync() == asset.bytes) {
        job.received += asset.bytes;
        return;
      }
      await file.delete();
    }
    final part = _part(file);
    var counted = 0;
    void count(int bytes) {
      job.received += bytes - counted;
      counted = bytes;
    }

    var failures = 0;
    while (true) {
      final before = part.existsSync() ? part.lengthSync() : 0;
      Object failure;
      try {
        await _transfer(job, client, asset, part, count);
        if (job.stopped) return;
        if (part.lengthSync() == asset.bytes &&
            await _intact(asset, part.path)) {
          if (job.stopped) return;
          await part.rename(file.path);
          return;
        }
        await part.delete();
        count(0);
        failure = const HttpException('The file did not match its checksum');
      } on FileSystemException {
        rethrow;
      } catch (error) {
        failure = error;
      }
      if (job.stopped) return;
      // A connection that keeps bringing something may drop any number of
      // times; one that brings nothing gets a few tries.
      final now = part.existsSync() ? part.lengthSync() : 0;
      failures = now > before ? 1 : failures + 1;
      if (failures >= _tries) throw failure;
      await Future.any([
        Future<void>.delayed(wait(failures)),
        job.cancel.future,
      ]);
      if (job.stopped) return;
    }
  }

  Future<void> _transfer(
    _Job job,
    HttpClient client,
    DownloadAsset asset,
    File part,
    void Function(int bytes) count,
  ) async {
    var held = part.existsSync() ? part.lengthSync() : 0;
    if (held > asset.bytes) {
      await part.delete();
      held = 0;
    }
    count(held);
    if (held == asset.bytes) return;
    final name = '${asset.hash}.${asset.extension}';
    final address = source.replace(
      path: '${source.path}${source.path.endsWith('/') ? '' : '/'}$name',
    );
    final request = await client.getUrl(address).timeout(stall);
    request.followRedirects = false;
    if (held > 0) {
      request.headers.set(HttpHeaders.rangeHeader, 'bytes=$held-');
    }
    final response = await request.close().timeout(stall);
    final range = response.headers.value(HttpHeaders.contentRangeHeader);
    final whole = response.statusCode == HttpStatus.ok;
    if (!whole &&
        !(response.statusCode == HttpStatus.partialContent &&
            range != null &&
            range.startsWith('bytes $held-'))) {
      if (response.statusCode == HttpStatus.requestedRangeNotSatisfiable) {
        await part.delete();
      }
      throw HttpException('Status ${response.statusCode}');
    }
    if (whole) held = 0;
    final out = await part.open(mode: whole ? FileMode.write : FileMode.append);
    try {
      count(held);
      await for (final chunk in response.timeout(stall)) {
        if (job.stopped) return;
        held += chunk.length;
        if (held > asset.bytes) {
          throw const HttpException('The file is longer than listed');
        }
        await out.writeFrom(chunk);
        count(held);
      }
    } finally {
      await out.close();
    }
    if (held != asset.bytes) throw const HttpException('Connection ended');
  }

  @override
  Future<void> cancel(List<String> ids) async {
    for (final id in ids) {
      final job = _jobs[id];
      if (job == null || !job.status.active) continue;
      final started = job.state != PackState.queued;
      job.stop();
      if (started) await job.finished.future;
      await _delete(id);
    }
  }

  @override
  Future<void> remove(String id) async {
    if (!_byNative.containsKey(id)) return;
    await cancel([id]);
    await _delete(id);
    _jobs.remove(id);
  }

  /// The folder leaves in one step: Windows refuses the rename while a file
  /// in it still plays, and then nothing is lost.
  Future<void> _delete(String id) async {
    final folder = _folder(id);
    if (folder.existsSync()) {
      final leaving = Directory('${folder.path}.removed');
      if (leaving.existsSync()) await leaving.delete(recursive: true);
      await folder.rename(leaving.path);
      _ready.remove(id);
      await leaving.delete(recursive: true);
    }
    _ready.remove(id);
  }

  @override
  Future<Uint8List?> read(String pack, String path, int maxBytes) async => null;

  @override
  Future<String?> path(String pack, String path, int bytes) async {
    final name = path.split('/').last;
    final file = File('${_folder(pack).path}/$name');
    if (file.existsSync() && file.lengthSync() == bytes) return file.path;
    // Deleted behind the app's back: offer the download again.
    _ready.remove(pack);
    return null;
  }

  @override
  Future<void> confirm() async {}

  /// Free space where collections land, asked for the nearest folder that
  /// already exists.
  @override
  Future<int?> availableBytes() async {
    var folder = root;
    while (!folder.existsSync() && folder.parent.path != folder.path) {
      folder = folder.parent;
    }
    try {
      return await StoreContentProvider.channel.invokeMethod<int>(
        'disk',
        folder.path,
      );
    } on MissingPluginException {
      return null;
    }
  }
}

class _Job {
  _Job(this.pack);
  final ContentPack pack;
  PackState state = PackState.queued;
  int received = 0;
  int? error;
  bool cancelled = false;

  /// No worker starts or goes on with a file.
  bool stopped = false;
  HttpClient? client;
  final finished = Completer<void>();
  final cancel = Completer<void>();

  PackStatus get status => PackStatus(
    state,
    received: received,
    total: pack.bytes,
    error: error,
    cancellable: state == PackState.queued || state == PackState.downloading,
  );

  void stop() {
    cancelled = stopped = true;
    state = PackState.cancelled;
    if (!cancel.isCompleted) cancel.complete();
    client?.close(force: true);
  }
}
