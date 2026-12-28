import 'package:flutter/widgets.dart';

import 'content/noise.dart';
import 'design.dart';
import 'scene/art.dart';
import 'session.dart';
import 'strings.dart';

/// What the system surfaces (media notification, Now Playing, widgets) name
/// as playing: a stable id, the title, one detail line and the picture.
typedef NowPlaying = ({String id, String title, String detail, ArtChoice art});

NowPlaying nowPlaying(ListeningSession session, Strings strings) {
  final visual = ListeningVisual.forLayer(session.selectedLayer);
  final art = sceneArt(visual, session);
  final download = session.downloadedTrack;
  if (NoiseColor.byId(download?.id) case final noise?) {
    return (
      id: noise.id,
      title: strings[noise.titleKey],
      detail: strings[noise.detailKey],
      art: art,
    );
  }
  if (download != null) {
    return (
      id: download.id,
      title: download.title,
      detail: download.author,
      art: art,
    );
  }
  if (session.playingScene case final scene?) {
    return (
      id: scene.entryId,
      title: session.playingMix?.name ?? strings[scene.titleKey],
      detail: strings[scene.detailKey],
      art: art,
    );
  }
  final (id, title, detail) = switch (session.selectedLayer) {
    0 => (session.rain.asset, session.rain.title, session.rain.detail),
    1 => ('mountain_air', 'air', 'airSub'),
    2 => ('goldberg_aria', 'ariaTitle', 'ariaCredits'),
    _ => ('rain-observatory', 'world', session.rain.title),
  };
  return (
    id: id,
    title: session.playingMix?.name ?? strings[title],
    detail: strings[detail],
    art: art,
  );
}

/// The app's text for what the system shows outside its window (widgets,
/// media notification, lock screen): it runs without one, so it keeps the
/// strings of the app's language itself. Notifies when they changed.
class SystemStrings extends ChangeNotifier with WidgetsBindingObserver {
  SystemStrings(this.session, {Future<Strings> Function(Locale)? load})
    : _load = load ?? Strings.delegate.load;

  final ListeningSession session;
  final Future<Strings> Function(Locale) _load;
  String? _code;
  bool _disposed = false;

  Strings get current => _current;
  late Strings _current;

  /// The language reads from right to left.
  bool get rtl => _rtl;
  bool _rtl = false;

  Future<void> start() async {
    await _refresh();
    session.addListener(_refresh);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeLocales(List<Locale>? locales) => _refresh();

  Future<void> _refresh() async {
    final locale = shownLocale(session.locale);
    final code = languageFile(locale);
    if (code == _code) return;
    _code = code;
    final strings = await _load(locale);
    // Another language may have been picked while this one loaded.
    if (_disposed || code != _code) return;
    _current = strings;
    _rtl = const {'ar', 'ur'}.contains(code);
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    session.removeListener(_refresh);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

/// Whole minutes left on the sleep timer, rounded up; null when none runs.
int? sleepMinutesLeft(ListeningSession session) {
  if (session.sleepEnd == null) return null;
  final seconds = session.remaining.inSeconds;
  return (seconds + 59) ~/ 60;
}
