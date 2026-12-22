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
  if (download != null) {
    return (
      id: download.id,
      title: download.title,
      detail: download.author,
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

/// Whole minutes left on the sleep timer, rounded up; null when none runs.
int? sleepMinutesLeft(ListeningSession session) {
  if (session.sleepEnd == null) return null;
  final seconds = session.remaining.inSeconds;
  return (seconds + 59) ~/ 60;
}
