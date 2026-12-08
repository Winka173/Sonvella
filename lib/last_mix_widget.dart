import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'audio_transport.dart';
import 'rain_edition.dart';
import 'session.dart';
import 'strings.dart';

/// The launcher receives a title and playback flag. Mix settings stay in Dart.
class LastMixWidget {
  LastMixWidget._(this._session, this._history, this._en, this._vi);

  static const channel = MethodChannel('studio.sonvella/last-mix-widget');
  static const historyKey = 'sonvella.last-played-mix.v1';

  final ListeningSession _session;
  final SettingsStore _history;
  final Strings _en, _vi;
  _LastMix? _last;
  String? _saved;
  late bool _heard;
  (String?, bool)? _shown;
  bool _watchingLaunches = false;
  Future<void> _writes = Future.value();
  Future<void> get settled => _writes;

  static Future<LastMixWidget> attach(
    ListeningSession session,
    SettingsStore history, {
    required Strings en,
    required Strings vi,
  }) async {
    final widget = LastMixWidget._(session, history, en, vi);
    final saved = await history.read();
    widget._saved = saved ?? '';
    widget._heard = session.heard;
    if (saved == null && session.heard) {
      // Earlier versions stored the most recent listening settings only.
      widget._last = _LastMix.capture(session);
    } else if (saved != null && saved.isNotEmpty) {
      try {
        widget._last = _LastMix.parse(saved);
      } on FormatException {
        // A corrupt snapshot leaves the widget in its empty state.
      }
    }
    session.addListener(widget._sync);
    widget._sync();
    await widget.settled;
    return widget;
  }

  /// An intent can reach Android before the Flutter engine and router are ready.
  Future<void> watchLaunches(Future<void> Function(Uri) onLaunch) {
    Future<void> openPendingLink() async {
      try {
        final link = await channel.invokeMethod<String>('takeLaunchLink');
        if (_watchingLaunches && link != null) await onLaunch(Uri.parse(link));
      } on MissingPluginException {
        // A detached platform engine has no launch link to consume.
      } on PlatformException catch (error) {
        debugPrint('Sonvella widget launch: $error');
      }
    }

    _watchingLaunches = true;
    channel.setMethodCallHandler((call) async {
      if (call.method == 'launchAvailable') await openPendingLink();
      return null;
    });
    return openPendingLink();
  }

  void detach() {
    _session.removeListener(_sync);
    if (_watchingLaunches) channel.setMethodCallHandler(null);
    _watchingLaunches = false;
  }

  Future<bool> play() async {
    if (_session.playing || _session.wantsPlayback) return true;
    final last = _last;
    if (last == null) return false;
    if (_session.downloadedTrack == null &&
        _LastMix.capture(_session).encode() == last.encode()) {
      await _session.start();
    } else if (await _session.loadMix(last.mix)) {
      await _session.listenTo(last.layer);
    }
    return true;
  }

  void refresh() => _sync();

  void _sync() {
    final playing = _session.playing;
    if (_heard && !_session.heard) {
      _last = null;
    } else if (_session.heard &&
        playing &&
        _session.wantsPlayback &&
        _session.downloadedTrack == null) {
      _last = _LastMix.capture(_session);
    }
    _heard = _session.heard;
    final snapshot = _last?.encode() ?? '';
    final locale =
        _session.locale ?? PlatformDispatcher.instance.locale.languageCode;
    final state = (_last?.title(locale == 'vi' ? _vi : _en), playing);
    if (_saved == snapshot && _shown == state) return;

    final save = _saved != snapshot;
    final show = _shown != state;
    _saved = snapshot;
    _shown = state;
    _writes = _writes.then((_) async {
      if (save) {
        try {
          await _history.write(snapshot);
        } catch (error) {
          if (_saved == snapshot) _saved = null;
          debugPrint('Sonvella widget history: $error');
        }
      }
      if (show) {
        try {
          await channel.invokeMethod<void>('setState', {
            'mixName': state.$1,
            'playing': state.$2,
          });
        } on MissingPluginException {
          if (_shown == state) _shown = null;
        } on PlatformException catch (error) {
          if (_shown == state) _shown = null;
          debugPrint('Sonvella widget state: $error');
        }
      }
    });
  }
}

class _LastMix {
  const _LastMix(this.mix, this.layer);

  factory _LastMix.capture(ListeningSession session) {
    final layer = session.selectedLayer;
    final levels = session.audibleLevels;
    if (layer != null) levels[layer] = session.heardLevel(layer);
    return _LastMix(
      SavedMix(
        session.loadedMixName ?? '',
        levels,
        rain: session.rain,
        sheltered: session.sheltered,
      ),
      layer,
    );
  }

  factory _LastMix.parse(String value) {
    final data = jsonDecode(value);
    if (data is! Map<String, dynamic>) throw const FormatException();
    final name = data['name'];
    final layer = data['layer'];
    if (name is! String ||
        (layer != null &&
            (layer is! int || layer < 0 || layer >= layerFiles.length))) {
      throw const FormatException();
    }
    final parsed = SavedMix.parse({...data, if (name.isEmpty) 'name': 'world'});
    return _LastMix(
      SavedMix(
        name,
        parsed.levels,
        rain: parsed.rain,
        sheltered: parsed.sheltered,
      ),
      layer as int?,
    );
  }

  final SavedMix mix;
  final int? layer;

  String encode() => jsonEncode({...mix.toJson(), 'layer': layer});

  String title(Strings strings) => switch (layer) {
    0 => strings[(mix.rain ?? RainEdition.rainfall).title],
    1 => strings['air'],
    2 => strings['ariaTitle'],
    _ => mix.name.isEmpty ? strings['world'] : mix.name,
  };
}
