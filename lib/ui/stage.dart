import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show Drag;
import 'package:material_ui/material_ui.dart';

import '../content/downloads_page.dart';
import '../content/noise.dart';
import '../content/shelf.dart';
import '../controls.dart';
import '../design.dart';
import '../downloaded_layers.dart';
import '../listening.dart';
import '../rain_edition.dart';
import '../scene/sleep_moon.dart';
import '../scene/stage_scene.dart';
import '../session.dart';
import '../strings.dart';
import 'bed_clock.dart';
import 'common.dart';
import 'focus_ring.dart';
import 'motion.dart';
import 'library.dart';
import 'strands.dart';

/// Callbacks the stage needs from the panel that hosts it.
class StageHost {
  const StageHost({
    required this.collapse,
    required this.dragBy,
    required this.dragEnd,
    required this.immersive,
    required this.toggleImmersive,
    required this.scroll,
  });

  /// The scrolling part of the stage. The panel returns it to the top once
  /// the stage is closed, so it opens on the title and the transport.
  final ScrollController scroll;
  final VoidCallback collapse;
  final ValueChanged<double> dragBy;
  final ValueChanged<double> dragEnd;
  final ValueListenable<bool> immersive;
  final VoidCallback toggleImmersive;
}

/// The expanded player: the artwork, what is playing, and how it sounds.
class Stage extends StatefulWidget {
  const Stage(
    this.session, {
    super.key,
    required this.host,
    required this.artKey,
    required this.showArt,
    required this.wide,
  });
  final ListeningSession session;
  final StageHost host;
  final GlobalKey artKey;
  final ValueListenable<bool> showArt;
  final bool wide;

  @override
  State<Stage> createState() => _StageState();
}

class _StageState extends State<Stage> {
  bool _pulling = false;

  ListeningSession get session => widget.session;

  /// At the top of the stage, pulling down keeps going: the panel follows.
  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0) return false;
    if (n is OverscrollNotification &&
        n.overscroll < 0 &&
        n.dragDetails != null) {
      _pulling = true;
      widget.host.dragBy(-n.overscroll);
    } else if (n is ScrollUpdateNotification &&
        _pulling &&
        n.dragDetails != null &&
        (n.scrollDelta ?? 0) > 0) {
      widget.host.dragBy(-(n.scrollDelta ?? 0));
    } else if (n is ScrollEndNotification && _pulling) {
      _pulling = false;
      widget.host.dragEnd(n.dragDetails?.primaryVelocity ?? 0);
    }
    return false;
  }

  /// The painting of what plays. It takes no drag of its own, so a swipe on
  /// it scrolls the page like a swipe anywhere else (LAN34-sonvella-01).
  Widget _scene(
    ListeningVisual visual, {
    double radius = 0,
    bool full = false,
  }) => ValueListenableBuilder<bool>(
    valueListenable: widget.host.immersive,
    // Behind the full picture this one would only draw for nobody.
    builder: (context, hidden, child) =>
        TickerMode(enabled: !hidden, child: child!),
    child: KeyedSubtree(
      key: widget.artKey,
      child: ValueListenableBuilder<bool>(
        valueListenable: widget.showArt,
        builder: (context, show, child) =>
            Opacity(opacity: show ? 1 : 0, child: child),
        child: StageScene(session, visual: visual, radius: radius, full: full),
      ),
    ),
  );

  Drag? _skyDrag;

  /// A picture beside the scrolling column scrolls it: up reaches the mixer, down
  /// at the top closes the stage, as on the column itself.
  Widget _scrollsBeside(Widget sky) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onVerticalDragStart: (d) {
      final scroll = widget.host.scroll;
      if (scroll.hasClients) {
        _skyDrag = scroll.position.drag(d, () => _skyDrag = null);
      }
    },
    onVerticalDragUpdate: (d) => _skyDrag?.update(d),
    onVerticalDragEnd: (d) => _skyDrag?.end(d),
    onVerticalDragCancel: () => _skyDrag?.cancel(),
    child: sky,
  );

  Widget _header(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onVerticalDragUpdate: (d) => widget.host.dragBy(d.delta.dy),
    onVerticalDragEnd: (d) => widget.host.dragEnd(d.primaryVelocity ?? 0),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      child: Row(
        children: [
          KeyRing(
            circle: true,
            child: IconButton(
              tooltip: tr(context, 'closePlayer'),
              onPressed: widget.host.collapse,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
            ),
          ),
          // Says what is true: "Now playing" only while sound plays,
          // "Paused" after it stopped, nothing before the first play.
          Expanded(
            child: ListenableBuilder(
              listenable: session,
              builder: (context, _) => Text(
                session.sleepFinished
                    ? tr(context, 'timerFinished')
                    : session.playing
                    ? tr(context, 'nowPlaying')
                    : session.heard
                    ? tr(context, 'playerPaused')
                    : '',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: soft),
              ),
            ),
          ),
          KeyRing(circle: true, child: TimerButton(session)),
          // Where the header has no room (320 px, large text) the clock is
          // opened from the timer's sheet.
          if (MediaQuery.sizeOf(context).width >= 360 &&
              MediaQuery.textScalerOf(context).scale(16) <= 22)
            KeyRing(
              circle: true,
              child: IconButton(
                tooltip: tr(context, 'bedClock'),
                onPressed: () => openBedClock(context, session),
                icon: const Icon(Icons.nightlight_outlined),
              ),
            ),
          KeyRing(
            circle: true,
            child: IconButton(
              tooltip: tr(context, 'hideControls'),
              onPressed: widget.host.toggleImmersive,
              icon: const Icon(Icons.fullscreen_rounded),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => SessionSelect(
    session: session,
    select: (s) => (
      visual: playingVisual(s),
      download: s.downloadedTrack?.id,
      scene: s.playingScene?.id,
    ),
    builder: (context, v) {
      final visual = v.visual;
      final scaled = MediaQuery.textScalerOf(context).scale(16) > 22;
      final screen = MediaQuery.sizeOf(context);
      final body = screen.height < 480 && screen.width > screen.height
          ? _short(context, visual)
          : widget.wide && !scaled
          ? _wide(context, visual)
          : _narrow(context, visual);
      return Stack(
        fit: StackFit.expand,
        children: [
          // Hidden controls take no key and are not read out: Enter worked on
          // whatever Tab had reached behind the artwork (MINH33-sonvella-01).
          ValueListenableBuilder<bool>(
            valueListenable: widget.host.immersive,
            builder: (context, hidden, child) => ExcludeFocus(
              excluding: hidden,
              child: ExcludeSemantics(excluding: hidden, child: child),
            ),
            // A scrolled slider can be physically above the fixed header.
            child: FocusTraversalGroup(
              policy: WidgetOrderTraversalPolicy(),
              child: body,
            ),
          ),
          _Immersive(session, visual: visual, host: widget.host),
          // The screen darkens with the sleep timer as the sound fades.
          SleepWatch(session, builder: (context, phase) => SleepDim(phase)),
        ],
      );
    },
  );

  /// How much of the screen the painting takes on a phone held upright.
  static double paintingHeight(Size screen) =>
      (screen.height * .62).clamp(300.0, screen.width * 1.5).toDouble();

  Widget _narrow(BuildContext context, ListeningVisual visual) {
    final media = MediaQuery.of(context);
    final painting = math.max(300.0, paintingHeight(media.size));
    // The title rises into the painting's quiet foreground.
    final open = math.max(
      140.0,
      painting - media.padding.top - 56 - math.min(128, painting * .27),
    );
    Widget inset(Widget child) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: child,
        ),
      ),
    );
    return Stack(
      children: [
        // Scrolled, the painting sinks slower than the page and gives way.
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: painting,
          child: AnimatedBuilder(
            animation: widget.host.scroll,
            builder: (context, child) {
              final scroll = widget.host.scroll;
              final past = scroll.hasClients && scroll.position.hasPixels
                  ? math.max(0.0, scroll.position.pixels)
                  : 0.0;
              return Transform.translate(
                offset: Offset(0, -past * .5),
                child: Opacity(
                  opacity: (1 - past / (open * .9)).clamp(0.0, 1.0),
                  child: child,
                ),
              );
            },
            child: _scene(visual),
          ),
        ),
        SafeArea(
          child: Column(
            children: [
              _header(context),
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: _onScroll,
                  child: SingleChildScrollView(
                    controller: widget.host.scroll,
                    physics: _physics,
                    padding: const EdgeInsets.only(bottom: 28),
                    child: _InReadingOrder(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: open),
                          inset(_Details(session, visual: visual)),
                          const SizedBox(height: 32),
                          inset(_MixSection(session)),
                          const SizedBox(height: 32),
                          inset(_Others(session, visual: visual)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Always scrollable, so a pull down closes the stage on a short page too.
  static const _physics = AlwaysScrollableScrollPhysics(
    parent: ClampingScrollPhysics(),
  );

  /// A phone on its side: the painting and the transport stay on the left, the
  /// name and the mixer scroll on the right. Pause never leaves the screen.
  Widget _short(BuildContext context, ListeningVisual visual) => SafeArea(
    child: Column(
      children: [
        _header(context),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _scrollsBeside(
                            SizedBox.expand(
                              child: _scene(visual, radius: 16, full: true),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _Transport(session, visual: visual),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    flex: 6,
                    child: SingleChildScrollView(
                      controller: widget.host.scroll,
                      physics: _physics,
                      padding: const EdgeInsets.only(top: 4, bottom: 12),
                      child: _InReadingOrder(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _Details(
                              session,
                              visual: visual,
                              centre: false,
                              transport: false,
                            ),
                            const SizedBox(height: 24),
                            _MixSection(session),
                            const SizedBox(height: 28),
                            _Others(session, visual: visual),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _wide(BuildContext context, ListeningVisual visual) => SafeArea(
    child: Column(
      children: [
        _header(context),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _scrollsBeside(
                      Stack(
                        fit: StackFit.expand,
                        children: [
                          _scene(visual, radius: 20),
                          Align(
                            alignment: AlignmentDirectional.bottomStart,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                28,
                                12,
                                28,
                                24,
                              ),
                              child: _Details(
                                session,
                                visual: visual,
                                large: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 32),
                  // The mixer column widens on a 1200 px window and up.
                  SizedBox(
                    width: MediaQuery.sizeOf(context).width >= 1200 ? 440 : 400,
                    child: SingleChildScrollView(
                      controller: widget.host.scroll,
                      physics: _physics,
                      padding: const EdgeInsets.only(bottom: 12, top: 8),
                      child: _InReadingOrder(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _MixSection(session),
                            const SizedBox(height: 28),
                            _Others(session, visual: visual),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// The scrolled part takes Tab from top to bottom. In the header's widget
/// order the mixer strands came last, because their rows are built during
/// layout: Tab reached Mute scrolled out of view.
class _InReadingOrder extends StatelessWidget {
  const _InReadingOrder({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      FocusTraversalGroup(policy: ReadingOrderTraversalPolicy(), child: child);
}

/// What is playing: kind, name, credit, progress for a recording, transport.
class _Details extends StatelessWidget {
  const _Details(
    this.session, {
    required this.visual,
    this.large = false,
    this.centre = true,
    this.transport = true,
  });
  final ListeningSession session;
  final ListeningVisual visual;
  final bool large, centre;

  /// False where the stage keeps the transport in view elsewhere.
  final bool transport;

  @override
  Widget build(BuildContext context) {
    // On the phone the title block sits centred at the foot of the painting;
    // on the wide stage it reads from the painting's left edge.
    final centre = this.centre && !large;
    final align = centre ? CrossAxisAlignment.center : CrossAxisAlignment.start;
    final textAlign = centre ? TextAlign.center : TextAlign.start;
    final names = SessionSelect(
      session: session,
      select: (s) => (
        s.rain,
        s.downloadedTrack?.id,
        s.playingMix?.name,
        s.playingScene?.id,
      ),
      builder: (context, _) => Column(
        crossAxisAlignment: align,
        children: [
          Text(
            playingKind(context, session),
            textAlign: textAlign,
            style: TextStyle(fontSize: 13, color: visual.accent),
          ),
          const SizedBox(height: 4),
          Semantics(
            header: true,
            child: AwakeSwitcher(
              duration: timed(context, settle),
              layoutBuilder: (current, previous) => Stack(
                alignment: centre
                    ? Alignment.topCenter
                    : AlignmentDirectional.topStart,
                children: [...previous, ?current],
              ),
              child: Text(
                playingTitle(context, session),
                key: ValueKey(
                  '$visual${session.rain}${session.downloadedTrack?.id}'
                  '${session.playingMix?.name}${session.playingScene?.id}',
                ),
                textAlign: textAlign,
                // A display title already reads at a distance: past 1.4x it
                // broke mid-word ("Rain Obs / ervatory", Mac session T11).
                textScaler: MediaQuery.textScalerOf(context)
                    .clamp(maxScaleFactor: 1.4),
                style: display(large ? 40 : 32),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            playingDetail(context, session),
            textAlign: textAlign,
            style: const TextStyle(fontSize: 15, color: soft),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        names,
        if (visual.layer != null &&
            NoiseColor.byId(session.downloadedTrack?.id) == null) ...[
          const SizedBox(height: 10),
          TrackProgress(session, key: ValueKey(visual), accent: visual.accent),
        ],
        if (transport) ...[
          const SizedBox(height: 16),
          _Transport(session, visual: visual, expand: !large),
        ],
        _Issue(session),
      ],
    );
  }
}

/// Play or pause, the heart, and Start again for a recording.
class _Transport extends StatelessWidget {
  const _Transport(this.session, {required this.visual, this.expand = true});
  final ListeningSession session;
  final ListeningVisual visual;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    // A recording alone or a scene is no bundled entry: the control resumes
    // it as it is.
    final own = playingFavorite(session);
    final entry = own == null ? visual : null;
    return Row(
      children: [
        // Phone: the pill takes the width. Wide: the heart sits beside it.
        if (!expand)
          PlayControl(session, entry: entry)
        else
          Expanded(child: PlayControl(session, entry: entry, expand: true)),
        const SizedBox(width: 4),
        KeyRing(
          circle: true,
          child: FavoriteToggle(session, entry: visual, download: own),
        ),
        if (visual.layer != null && NoiseColor.byId(own) == null)
          SessionSelect(
            session: session,
            select: (s) => s.busy || s.duration == Duration.zero,
            builder: (context, off) => IconButton(
              tooltip: tr(context, 'restartTrack'),
              onPressed: off ? null : () => session.seek(Duration.zero),
              icon: const Icon(Icons.replay_rounded),
            ),
          ),
      ],
    );
  }
}

/// A transport or storage problem, in place, with its one recovery; or that
/// the sound waits for a call to end.
class _Issue extends StatelessWidget {
  const _Issue(this.session);
  final ListeningSession session;
  @override
  Widget build(BuildContext context) => SessionSelect(
    session: session,
    select: (s) => (
      issue: s.issue ?? (s.waitingToResume ? 'playWaiting' : null),
      waiting: s.issue == null,
      busy: s.busy,
    ),
    builder: (context, v) => AnimatedSize(
      duration: timed(context, settle),
      curve: ease,
      child: v.issue == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Semantics(
                liveRegion: true,
                child: Row(
                  children: [
                    Icon(
                      v.waiting
                          ? Icons.hourglass_empty_rounded
                          : Icons.error_outline_rounded,
                      size: 18,
                      color: v.waiting ? soft : negative,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: session.playbackFailed
                          ? Beside(
                              Text(tr(context, v.issue!)),
                              TextButton(
                                onPressed: v.busy ? null : session.start,
                                child: Text(tr(context, 'retry')),
                              ),
                            )
                          : Text(tr(context, v.issue!)),
                    ),
                  ],
                ),
              ),
            ),
    ),
  );
}

class _MixSection extends StatelessWidget {
  const _MixSection(this.session);
  final ListeningSession session;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHead(
        tr(context, 'mix'),
        trailing: KeyRing(
          radius: 20,
          child: EdgeWords(
            child: TextButton(
              onPressed: session.resetMix,
              child: Text(tr(context, 'reset')),
            ),
          ),
        ),
      ),
      SessionSelect(
        session: session,
        select: (s) => s.downloadedTrack == null ? s.selectedLayer : -1,
        builder: (context, layer) => AnimatedSize(
          duration: timed(context, settle),
          curve: ease,
          child: layer == null
              ? const SizedBox(width: double.infinity)
              : layer < 0
              ? _AloneDownload(session)
              : Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Panel(
                    padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                    child: Beside(
                      Text(
                        tr(context, 'playingAlone').replaceAll(
                          '{name}',
                          entryTitle(
                            context,
                            ListeningVisual.forLayer(layer),
                            session,
                          ),
                        ),
                        style: const TextStyle(fontSize: 14, color: soft),
                      ),
                      TextButton(
                        onPressed: session.selectMix,
                        child: Text(tr(context, 'returnToMix')),
                      ),
                      share: .4,
                    ),
                  ),
                ),
        ),
      ),
      StrandMixer(session),
      const SizedBox(height: 4),
      _AddRecording(session),
      const SizedBox(height: 20),
      _RainChoice(session),
      const SizedBox(height: 20),
      _Perspective(session),
      const SizedBox(height: 24),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: () async {
              final saved = await modal<bool>(context, SaveSheet(session));
              if (context.mounted && saved == true) {
                touch();
                strandsTied.value++;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(tr(context, 'saved'))));
              }
            },
            icon: const Icon(Icons.bookmark_add_outlined, size: 19),
            label: Text(tr(context, 'saveMix')),
          ),
        ],
      ),
    ],
  );
}

/// A downloaded recording plays alone: say so, add it to the mix, or return.
class _AloneDownload extends StatelessWidget {
  const _AloneDownload(this.session);
  final ListeningSession session;

  @override
  Widget build(BuildContext context) {
    final track = session.downloadedTrack;
    if (track == null) return const SizedBox(width: double.infinity);
    final inMix = session.downloadLayers.any((layer) => layer.id == track.id);
    final canAdd =
        DownloadsScope.maybeOf(context) != null ||
        NoiseColor.byId(track.id) != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Panel(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 6, right: 8),
              child: Text(
                tr(context, 'playingAlone').replaceAll(
                  '{name}',
                  trackTitle(context, track.id, track.title),
                ),
                style: const TextStyle(fontSize: 14, color: soft),
              ),
            ),
            Wrap(
              alignment: WrapAlignment.end,
              children: [
                if (canAdd && !inMix)
                  TextButton.icon(
                    onPressed: () => addRecording(context, session, track.id),
                    icon: const Icon(Icons.playlist_add, size: 19),
                    label: Text(tr(context, 'addToMix')),
                  ),
                EdgeWords(
                  child: TextButton(
                    onPressed: session.selectMix,
                    child: Text(tr(context, 'returnToMix')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Adds a downloaded recording to the mix and says what happened.
Future<void> addRecording(
  BuildContext context,
  ListeningSession session,
  String id,
) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final scope = DownloadsScope.maybeOf(context);
  final strings = Strings.of(context);
  final asset = scope?.shelf.asset(id);
  final result = await session.addDownloadLayer(id);
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(strings[layerResultKey(result)]),
        action: result == LayerResult.missing && scope != null && asset != null
            ? SnackBarAction(
                label: strings['layerOpenDownloads'],
                onPressed: () => scope.openPack(asset.pack),
              )
            : null,
      ),
    );
}

/// Opens the list of downloaded recordings that can join the mix.
class _AddRecording extends StatelessWidget {
  const _AddRecording(this.session);
  final ListeningSession session;

  @override
  Widget build(BuildContext context) {
    final scope = DownloadsScope.maybeOf(context);
    if (scope == null) return const SizedBox.shrink();
    return SessionSelect(
      session: session,
      select: (s) => s.canAddDownloadLayer,
      builder: (context, room) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: EdgeWords(
          start: true,
          by: 4,
          child: TextButton.icon(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
            onPressed: room
                ? () => modal(context, RecordingPicker(session, scope: scope))
                : null,
            icon: const Icon(Icons.add_rounded, size: 20),
            label: Text(tr(context, room ? 'addRecording' : 'layerFull')),
          ),
        ),
      ),
    );
  }
}

/// Downloaded recordings, favourites first, searchable. A tap adds one.
class RecordingPicker extends StatefulWidget {
  const RecordingPicker(this.session, {super.key, required this.scope});
  final ListeningSession session;
  final DownloadsScope scope;

  @override
  State<RecordingPicker> createState() => _RecordingPickerState();
}

class _RecordingPickerState extends State<RecordingPicker> {
  final _search = TextEditingController();
  int _limit = 30;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shelf = widget.scope.shelf;
    final session = widget.session;
    return ListenableBuilder(
      listenable: Listenable.merge([shelf, session]),
      builder: (context, _) {
        final words = fold(_search.text).split(RegExp(r'\s+'));
        final language = languageOf(context);
        final favorites = session.favoriteDownloads.toSet();
        final inMix = {for (final l in session.downloadLayers) l.id};
        final found =
            [
              for (final asset in shelf.downloaded)
                if (words.every(
                  fold(
                    '${asset.title} ${asset.author} ${shelf.catalog.packs[asset.pack]?.titleIn(language) ?? ''}',
                  ).contains,
                ))
                  asset,
            ]..sort(
              (a, b) =>
                  (favorites.contains(a.id) ? 0 : 1) -
                  (favorites.contains(b.id) ? 0 : 1),
            );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(tr(context, 'addRecording'), style: display(28)),
            const SizedBox(height: 6),
            Text(
              tr(
                context,
                'addRecordingInfo',
              ).replaceAll('{n}', '$maxDownloadLayers'),
              style: const TextStyle(color: soft),
            ),
            const SizedBox(height: 16),
            if (shelf.downloaded.isEmpty) ...[
              Text(
                tr(context, 'noDownloadedRecordings'),
                style: const TextStyle(color: soft),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    widget.scope.openPack(null);
                  },
                  icon: const Icon(Icons.download_rounded, size: 19),
                  label: Text(tr(context, 'layerOpenDownloads')),
                ),
              ),
            ] else ...[
              TextField(
                controller: _search,
                onChanged: (_) => setState(() => _limit = 30),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: tr(context, 'search'),
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 8),
              if (found.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    tr(context, 'noResults'),
                    style: const TextStyle(color: soft),
                  ),
                ),
              for (final asset in found.take(_limit))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Cover(
                    packCover(shelf.catalog.packs[asset.pack]!),
                    size: 40,
                  ),
                  title: Text(
                    asset.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${shelf.catalog.packs[asset.pack]!.titleIn(language)} · ${formatDuration(asset.duration)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: soft,
                      fontSize: 12.5,
                      fontFeatures: figures,
                    ),
                  ),
                  trailing: Icon(
                    inMix.contains(asset.id)
                        ? Icons.playlist_add_check_rounded
                        : favorites.contains(asset.id)
                        ? Icons.favorite_rounded
                        : Icons.playlist_add,
                    color: inMix.contains(asset.id) ? mint : soft,
                  ),
                  enabled: !inMix.contains(asset.id) && !session.busy,
                  onTap: () async {
                    final navigator = Navigator.of(context);
                    await addRecording(context, session, asset.id);
                    if (navigator.mounted) navigator.pop();
                  },
                ),
              if (found.length > _limit)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: EdgeWords(
                    start: true,
                    child: TextButton(
                      onPressed: () => setState(() => _limit += 30),
                      child: Text(tr(context, 'contentShowMore')),
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _RainChoice extends StatelessWidget {
  const _RainChoice(this.session);
  final ListeningSession session;
  @override
  Widget build(BuildContext context) => SessionSelect(
    session: session,
    select: (s) => (rain: s.rain, busy: s.busy),
    builder: (context, v) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(context, 'rainEdition'),
          style: const TextStyle(fontSize: 13, color: soft),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final edition in RainEdition.values)
              ChoiceChip(
                label: Text(tr(context, edition.title)),
                selected: v.rain == edition,
                onSelected: v.busy
                    ? null
                    : (_) => unawaited(session.chooseRain(edition)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: timed(context, quick),
          child: Text(
            tr(context, v.rain.detail),
            key: ValueKey(v.rain),
            style: const TextStyle(fontSize: 13, color: faint),
          ),
        ),
      ],
    ),
  );
}

class _Perspective extends StatelessWidget {
  const _Perspective(this.session);
  final ListeningSession session;
  @override
  Widget build(BuildContext context) => SessionSelect(
    session: session,
    select: (s) => (sheltered: s.sheltered, busy: s.busy),
    builder: (context, v) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(context, 'perspective'),
          style: const TextStyle(fontSize: 13, color: soft),
        ),
        const SizedBox(height: 8),
        Segmented<bool>(
          value: v.sheltered,
          enabled: !v.busy,
          options: [
            (true, tr(context, 'sheltered')),
            (false, tr(context, 'openAir')),
          ],
          onChanged: session.choosePerspective,
        ),
      ],
    ),
  );
}

/// The rest of the bundled collection, playable without leaving the stage.
class _Others extends StatelessWidget {
  const _Others(this.session, {required this.visual});
  final ListeningSession session;
  final ListeningVisual visual;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHead(tr(context, 'alsoHere')),
      for (final other in ListeningVisual.values)
        if (other != visual || playingFavorite(session) != null)
          EntryRow(
            session,
            other,
            coverSize: 48,
            onOpen: (entry, _) => unawaited(session.listenTo(entry.layer)),
          ),
    ],
  );
}

/// Controls hidden: only the moving artwork, the name, and a way back.
class _Immersive extends StatelessWidget {
  const _Immersive(this.session, {required this.visual, required this.host});
  final ListeningSession session;
  final ListeningVisual visual;
  final StageHost host;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: host.immersive,
    builder: (context, on, _) => IgnorePointer(
      ignoring: !on,
      child: AnimatedOpacity(
        opacity: on ? 1 : 0,
        duration: timed(context, travel),
        curve: ease,
        child: Semantics(
          container: true,
          button: true,
          label: tr(context, 'showControls'),
          onTap: host.toggleImmersive,
          excludeSemantics: true,
          child: GestureDetector(
            onTap: host.toggleImmersive,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: background),
                // The strongest moment: the place alone, edge to edge.
                TickerMode(
                  enabled: on,
                  child: StageScene(session, visual: visual, full: true),
                ),
                SafeArea(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TimerMoon(session, size: 64),
                          const SizedBox(height: 14),
                          SessionSelect(
                            session: session,
                            select: (s) =>
                                (s.playingMix?.name, s.playingScene?.id),
                            builder: (context, _) => Text(
                              playingTitle(context, session),
                              textAlign: TextAlign.center,
                              textScaler: MediaQuery.textScalerOf(context)
                                  .clamp(maxScaleFactor: 1.4),
                              style: display(30),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
