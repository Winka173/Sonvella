import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../content/catalog.dart';
import '../content/delivery.dart';
import '../content/downloads_page.dart';
import '../content/noise.dart';
import '../content/shelf.dart';
import '../content/sound_scenes.dart';
import '../controls.dart';
import '../design.dart';
import '../scene/art.dart';
import '../scene/living.dart';
import '../scene/places.dart';
import '../session.dart';
import 'common.dart';
import 'focus_ring.dart';
import 'motion.dart';

ArtChoice noiseCover(NoiseColor noise) =>
    ArtShelf.instance.resolveCatalog(noise.art, ArtSlot.world);

/// Plays [noise] at once, or pauses it when it is what sounds.
Future<void> toggleNoise(ListeningSession session, NoiseColor noise) async {
  if (session.busy) return;
  touch(strong: true);
  if (session.downloadedTrack?.id == noise.id) {
    return session.togglePlayback();
  }
  final track = await noise.load();
  await session.playDownload(track);
}

/// White, pink and brown noise as three large moons at the top of the
/// Library. One touch plays, the next pauses; nothing opens.
class NoiseShelf extends StatelessWidget {
  const NoiseShelf(this.session, {super.key});
  final ListeningSession session;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHead(tr(context, 'noiseShelf')),
      const SizedBox(height: 4),
      LayoutBuilder(
        builder: (context, box) {
          final moon = (box.maxWidth / 3 - 20).clamp(64.0, 104.0);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final noise in NoiseColor.values)
                Expanded(child: _NoiseMoon(session, noise, size: moon)),
            ],
          );
        },
      ),
    ],
  );
}

/// A noise as the place that sounds like it: a waterfall, rain in blossom, a
/// deep river. It moves while it plays.
class NoiseArt extends StatelessWidget {
  const NoiseArt(this.noise, {super.key, required this.size, this.live});
  final NoiseColor noise;
  final double size;
  final ListeningSession? live;

  @override
  Widget build(BuildContext context) {
    final cover = noiseCover(noise);
    final staging = stagingOf(cover, tall: true);
    return switch (live) {
      final session? => ClipOval(
        child: SizedBox.square(
          dimension: size,
          child: SessionMood(
            session,
            visual: ListeningVisual.world,
            builder: (context, mood) => LivingScene(
              art: (path: staging.path, crop: staging.crop),
              mood: mood,
            ),
          ),
        ),
      ),
      null => Cover((path: staging.path, crop: staging.crop), size: size),
    };
  }
}

class _NoiseMoon extends StatelessWidget {
  const _NoiseMoon(this.session, this.noise, {required this.size});
  final ListeningSession session;
  final NoiseColor noise;
  final double size;

  @override
  Widget build(BuildContext context) => SessionSelect(
    session: session,
    select: (s) =>
        s.downloadedTrack?.id == noise.id && (s.playing || s.playPending),
    builder: (context, playing) {
      final name = tr(context, noise.titleKey);
      return Semantics(
        button: true,
        label: '$name, ${tr(context, playing ? 'pause' : 'widgetPlay')}',
        hint: tr(context, noise.detailKey),
        excludeSemantics: true,
        onTap: () => unawaited(toggleNoise(session, noise)),
        child: InkWell(
          key: ValueKey('noise-${noise.name}'),
          borderRadius: BorderRadius.circular(16),
          onTap: () => unawaited(toggleNoise(session, noise)),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Column(
              children: [
                SoundRings(
                  on: playing,
                  child: SizedBox.square(
                    dimension: size,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        NoiseArt(
                          noise,
                          size: size,
                          live: playing ? session : null,
                        ),
                        // A disc under the glyph keeps it readable on the
                        // palest of the three paintings.
                        AnimatedContainer(
                          duration: timed(context, settle),
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: playing
                                ? paper
                                : background.withValues(alpha: .62),
                          ),
                          child: Icon(
                            playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: playing ? background : paper,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// The scenes this device can ever play: without store packs (Windows, Web)
/// only those made from the sounds in the app.
List<SoundScene> scenesFor(DownloadShelf? shelf) => [
  for (final scene in soundScenes)
    if (scene.downloads.every(
      (d) => NoiseColor.byId(d.id) != null || shelf?.asset(d.id) != null,
    ))
      scene,
];

/// The packs [scene] still needs here, in the order of its sounds.
List<ContentPack> missingPacks(SoundScene scene, DownloadShelf? shelf) => {
  if (shelf != null)
    for (final sound in scene.downloads)
      if (shelf.asset(sound.id) case final asset?)
        for (final pack in shelf.catalog.requiredPacks(asset.pack))
          if (!shelf.status(pack).ready) pack,
}.toList();

/// Plays [scene], or opens its sheet when a sound is not on this device.
Future<void> openSoundScene(
  BuildContext context,
  ListeningSession session,
  SoundScene scene, {
  required VoidCallback onStarted,
}) async {
  if (session.busy) return;
  touch(strong: true);
  if (session.playingScene == scene) {
    if (!session.playing) await session.start();
    if (context.mounted) onStarted();
    return;
  }
  final scope = DownloadsScope.maybeOf(context);
  if (missingPacks(scene, scope?.shelf).isEmpty &&
      await session.sceneReady(scene)) {
    if (!await session.openScene(scene)) return;
    // The place opens at once; its sounds come in as they are ready.
    final sounds = session.playing ? null : session.start();
    if (context.mounted) onStarted();
    await sounds;
    return;
  }
  if (!context.mounted || scope == null) return;
  final play = await modal<bool>(context, SceneSheet(scene, scope: scope));
  if (play == true && context.mounted) {
    await openSoundScene(context, session, scene, onStarted: onStarted);
  }
}

/// The scenes as tall pictures, side by side; all of them on their own page.
class SceneShelf extends StatelessWidget {
  const SceneShelf(this.session, {super.key, required this.onOpenStage});
  final ListeningSession session;
  final VoidCallback onOpenStage;

  /// Wider with large text, so a name keeps its words.
  static double cardWidth(BuildContext context) =>
      136 * (MediaQuery.textScalerOf(context).scale(16) / 16).clamp(1.0, 1.6);

  /// The picture and two lines of name at the listener's text size.
  static double cardHeight(BuildContext context, double width) =>
      width * 4 / 3 + 12 + MediaQuery.textScalerOf(context).scale(14.5) * 2.7;

  @override
  Widget build(BuildContext context) {
    final scenes = scenesFor(DownloadsScope.maybeOf(context)?.shelf);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHead(
          tr(context, 'scenes'),
          trailing: scenes.length < 3
              ? null
              : EdgeWords(
                  child: TextButton(
                    key: const ValueKey('all-scenes'),
                    onPressed: () => openPage<void>(
                      context,
                      (_) => ScenesPage(
                        session,
                        scope: DownloadsScope.maybeOf(context),
                        onOpenStage: onOpenStage,
                      ),
                    ),
                    child: Text(tr(context, 'showAll')),
                  ),
                ),
        ),
        SizedBox(
          height: cardHeight(context, cardWidth(context)),
          child: _SceneRow(session, scenes, onOpenStage: onOpenStage),
        ),
      ],
    );
  }
}

/// The row itself. The place nearest the middle wakes up for a while, and
/// each painting moves a little less than its card, as a window does.
class _SceneRow extends StatefulWidget {
  const _SceneRow(this.session, this.scenes, {required this.onOpenStage});
  final ListeningSession session;
  final List<SoundScene> scenes;
  final VoidCallback onOpenStage;

  @override
  State<_SceneRow> createState() => _SceneRowState();
}

class _SceneRowState extends State<_SceneRow> {
  static const _gap = 12.0;
  final _scroll = ScrollController();
  final _awake = ValueNotifier(0);

  @override
  void dispose() {
    _scroll.dispose();
    _awake.dispose();
    super.dispose();
  }

  /// How far card [i] stands from the middle of the row: -1 at its left edge,
  /// 1 at its right one.
  double _place(int i, double card) {
    if (!_scroll.hasClients || !_scroll.position.hasViewportDimension) {
      return 0;
    }
    final view = _scroll.position.viewportDimension;
    final middle = i * (card + _gap) + card / 2 - _scroll.offset;
    return ((middle - view / 2) / (view / 2)).clamp(-1.4, 1.4);
  }

  void _settle(double card) {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    // At both ends the outermost card is the one being looked at.
    final share = position.maxScrollExtent <= 0
        ? 0.0
        : (position.pixels / position.maxScrollExtent).clamp(0.0, 1.0);
    final at = position.pixels + share * position.viewportDimension;
    _awake.value = (at / (card + _gap)).floor().clamp(
      0,
      widget.scenes.length - 1,
    );
  }

  @override
  Widget build(BuildContext context) {
    final card = SceneShelf.cardWidth(context);
    return NotificationListener<ScrollEndNotification>(
      onNotification: (_) {
        _settle(card);
        return false;
      },
      child: ListView.separated(
        key: const PageStorageKey<String>('scene-shelf'),
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        // A phone lets the cards run to the edge of the screen; beside
        // the saved mixes they stop at their own column.
        clipBehavior: MediaQuery.sizeOf(context).width < 600
            ? Clip.none
            : Clip.hardEdge,
        itemCount: widget.scenes.length,
        separatorBuilder: (_, _) => const SizedBox(width: _gap),
        itemBuilder: (context, i) => SizedBox(
          width: card,
          child: ValueListenableBuilder(
            valueListenable: _awake,
            builder: (context, awake, _) => SceneCard(
              widget.session,
              widget.scenes[i],
              onOpenStage: widget.onOpenStage,
              awake: awake == i,
              drift: motionOf(context) ? _scroll : null,
              place: () => _place(i, card),
            ),
          ),
        ),
      ),
    );
  }
}

/// One scene: its picture, its name, and in words whether it is Premium.
class SceneCard extends StatefulWidget {
  const SceneCard(
    this.session,
    this.scene, {
    super.key,
    required this.onOpenStage,
    this.awake = false,
    this.drift,
    this.place,
  });
  final ListeningSession session;
  final SoundScene scene;
  final VoidCallback onOpenStage;

  /// Its weather plays for a moment, without a sound.
  final bool awake;

  /// Moves the painting behind its frame, by [place] (-1 to 1).
  final Listenable? drift;
  final double Function()? place;

  @override
  State<SceneCard> createState() => _SceneCardState();
}

class _SceneCardState extends State<SceneCard> {
  bool _opening = false;
  final _picture = GlobalKey();

  Future<void> _open() async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      await openSoundScene(
        context,
        widget.session,
        widget.scene,
        onStarted: () {
          if (_picture.currentContext case final picture?) {
            StageOrigin.mark(picture);
          }
          widget.onOpenStage();
        },
      );
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scene = widget.scene;
    final name = tr(context, scene.titleKey);
    final shelf = DownloadsScope.maybeOf(context)?.shelf;
    return ListenableBuilder(
      listenable: Listenable.merge([shelf]),
      builder: (context, _) {
        final waiting = missingPacks(scene, shelf).isNotEmpty;
        return SessionSelect(
          session: widget.session,
          select: (s) =>
              s.playingScene == scene && (s.playing || s.playPending),
          builder: (context, playing) => Semantics(
            button: true,
            label: [
              name,
              tr(context, scene.detailKey),
              if (scene.premium) tr(context, 'contentPremium'),
              if (playing) tr(context, 'nowPlaying'),
            ].join(', '),
            excludeSemantics: true,
            onTap: _open,
            child: KeyRing(
              radius: 16,
              child: InkWell(
                key: ValueKey('scene-${scene.id}'),
                borderRadius: BorderRadius.circular(16),
                onTap: _open,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AspectRatio(
                      aspectRatio: 3 / 4,
                      child: ClipRRect(
                        key: _picture,
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            _Drift(
                              drift: widget.drift,
                              place: widget.place,
                              child: SceneArt(
                                scene,
                                live: playing ? widget.session : null,
                                awake: widget.awake,
                              ),
                            ),
                            if (scene.premium)
                              const PositionedDirectional(
                                top: 8,
                                start: 8,
                                child: _PremiumTag(),
                              ),
                            PositionedDirectional(
                              end: 8,
                              bottom: 8,
                              child: _State(
                                playing: playing,
                                opening: _opening,
                                waiting: waiting,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.25,
                        fontWeight: FontWeight.w600,
                        color: playing ? mint : paper,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Moves [child] a little against its frame as the row goes by.
class _Drift extends StatelessWidget {
  const _Drift({required this.drift, required this.place, required this.child});
  final Listenable? drift;
  final double Function()? place;
  final Widget child;

  @override
  Widget build(BuildContext context) => switch ((drift, place)) {
    (final drift?, final place?) => LayoutBuilder(
      builder: (context, box) => AnimatedBuilder(
        animation: drift,
        child: child,
        builder: (context, child) => Transform.translate(
          offset: Offset(-place() * box.maxWidth * .07, 0),
          child: Transform.scale(scale: 1.2, child: child),
        ),
      ),
    ),
    _ => child,
  };
}

/// The weather of a scene for a few seconds, then the still painting again.
class _Glimpse extends StatefulWidget {
  const _Glimpse(this.scene, this.art);
  final SoundScene scene;
  final ArtChoice art;

  @override
  State<_Glimpse> createState() => _GlimpseState();
}

class _GlimpseState extends State<_Glimpse> {
  late final _mood = ValueNotifier(
    SceneMood(
      playing: true,
      rain: widget.scene.rain == null ? 0 : widget.scene.rainLevel,
      wind: widget.scene.wind,
      piano: widget.scene.piano,
    ),
  );
  late final Timer _end;

  @override
  void initState() {
    super.initState();
    _end = Timer(
      const Duration(seconds: 8),
      () => _mood.value = SceneMood.still,
    );
  }

  @override
  void dispose() {
    _end.cancel();
    _mood.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      LivingScene(art: widget.art, mood: _mood);
}

/// A scene's painting, tall as the card is, decoded at the size shown. The
/// one that plays is alive on its card too.
class SceneArt extends StatelessWidget {
  const SceneArt(this.scene, {super.key, this.live, this.awake = false});
  final SoundScene scene;

  /// The session while this scene plays.
  final ListeningSession? live;

  /// Alive for a moment, though nothing plays.
  final bool awake;

  @override
  Widget build(BuildContext context) {
    final art = sceneCover(scene.art);
    return LayoutBuilder(
      builder: (context, box) {
        final staging = stagingOf(
          art,
          tall: box.maxHeight >= box.maxWidth * 1.05,
        );
        final still = Image.asset(
          staging.path,
          fit: BoxFit.cover,
          alignment: Alignment(staging.crop, 0),
          cacheHeight:
              (box.maxHeight * MediaQuery.devicePixelRatioOf(context) * 1.1)
                  .round()
                  .clamp(1, 1536),
          gaplessPlayback: true,
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => const ColoredBox(color: raised),
        );
        return AnimatedSwitcher(
          duration: timed(context, crossfade),
          layoutBuilder: (current, previous) =>
              Stack(fit: StackFit.expand, children: [...previous, ?current]),
          child: switch (live) {
            final session? => SessionMood(
              session,
              visual: ListeningVisual.world,
              builder: (context, mood) => LivingScene(art: art, mood: mood),
            ),
            null when awake && motionOf(context) => _Glimpse(scene, art),
            null => still,
          },
        );
      },
    );
  }
}

class _PremiumTag extends StatelessWidget {
  const _PremiumTag();
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: background.withValues(alpha: .78),
      shape: const StadiumBorder(),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      child: Text(
        tr(context, 'contentPremium'),
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
        style: const TextStyle(fontSize: 11.5, height: 1.35, color: amber),
      ),
    ),
  );
}

/// Play, playing, opening or "comes with a download", on one quiet disc.
class _State extends StatelessWidget {
  const _State({
    required this.playing,
    required this.opening,
    required this.waiting,
  });
  final bool playing, opening, waiting;
  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 34,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: playing ? paper : background.withValues(alpha: .7),
    ),
    child: opening
        ? const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: paper),
          )
        : Icon(
            playing
                ? Icons.graphic_eq_rounded
                : waiting
                ? Icons.download_rounded
                : Icons.play_arrow_rounded,
            size: 20,
            color: playing ? background : paper,
          ),
  );
}

/// Every scene, as many across as the window holds.
class ScenesPage extends StatelessWidget {
  const ScenesPage(
    this.session, {
    super.key,
    required this.scope,
    required this.onOpenStage,
  });
  final ListeningSession session;
  final DownloadsScope? scope;
  final VoidCallback onOpenStage;

  @override
  Widget build(BuildContext context) {
    final scope = this.scope;
    final scenes = scenesFor(scope?.shelf);
    final page = Scaffold(
      body: Column(
        children: [
          PageHeader(tr(context, 'scenes'), maxWidth: 1120),
          Expanded(
            child: SafeArea(
              top: false,
              child: LayoutBuilder(
                builder: (context, box) {
                  final side = box.maxWidth > 1120
                      ? (box.maxWidth - 1088) / 2
                      : 16.0;
                  final width = box.maxWidth - side * 2;
                  final across = (width / 172).floor().clamp(2, 6);
                  final card = (width - 16 * (across - 1)) / across;
                  return GridView.builder(
                    padding: EdgeInsets.fromLTRB(side, 12, side, 32),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: across,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 20,
                      mainAxisExtent: SceneShelf.cardHeight(context, card),
                    ),
                    itemCount: scenes.length,
                    itemBuilder: (context, i) => SceneCard(
                      session,
                      scenes[i],
                      onOpenStage: () {
                        Navigator.of(context).pop();
                        onOpenStage();
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
    // On a phone the page sits beside the shell, outside its downloads.
    return scope == null
        ? page
        : DownloadsScope(
            shelf: scope.shelf,
            openPack: scope.openPack,
            child: page,
          );
  }
}

/// A scene that needs its recordings: what it is, what it takes on this
/// device, and the one step that gets it. Pops true to play.
class SceneSheet extends StatefulWidget {
  const SceneSheet(this.scene, {super.key, required this.scope});
  final SoundScene scene;
  final DownloadsScope scope;

  @override
  State<SceneSheet> createState() => _SceneSheetState();
}

class _SceneSheetState extends State<SceneSheet> {
  late final Timer _poll;
  ContentPack? _locked;
  bool _checked = false, _busy = false;
  String? _message;

  DownloadShelf get _shelf => widget.scope.shelf;
  ContentDelivery get _delivery => _shelf.delivery;

  @override
  void initState() {
    super.initState();
    _shelf.addListener(_changed);
    unawaited(_access());
    unawaited(_shelf.refresh());
    _poll = Timer.periodic(
      const Duration(seconds: 1),
      (_) => unawaited(_shelf.refresh()),
    );
  }

  @override
  void dispose() {
    _poll.cancel();
    _shelf.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  /// The first Premium pack this listener has no subscription for.
  Future<void> _access() async {
    ContentPack? locked;
    for (final sound in widget.scene.downloads) {
      final asset = _shelf.asset(sound.id);
      if (asset == null) continue;
      final pack = _shelf.catalog.packs[asset.pack]!;
      if (!await _delivery.allowed(pack)) {
        locked = pack;
        break;
      }
    }
    if (!mounted) return;
    setState(() {
      _locked = locked;
      _checked = true;
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
    } on ContentLocked {
      await _access();
    } catch (error) {
      debugPrint('Sonvella scene download: $error');
      _message = storageShortage(error)
          ? 'contentStorageLow'
          : 'contentDownloadError';
    } finally {
      await _shelf.refresh();
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _download(List<ContentPack> packs) => _run(() async {
    final wanted = [
      for (final pack in packs)
        if (!_shelf.status(pack).active) pack,
    ];
    final free = await _delivery.provider.availableBytes();
    if (free != null && free < wanted.fold(0, (sum, p) => sum + p.bytes)) {
      throw const ContentStorageShort();
    }
    await _delivery.request(wanted);
  });

  @override
  Widget build(BuildContext context) {
    final scene = widget.scene;
    final language = languageOf(context);
    final missing = missingPacks(scene, _shelf);
    final states = {for (final p in missing) p: _shelf.status(p)};
    final active = states.values.where((s) => s.active).toList();
    final confirm =
        _delivery.provider.canConfirm &&
        active.any(
          (s) => const {
            PackState.needsConfirmation,
            PackState.waitingForNetwork,
          }.contains(s.state),
        );
    final received = active.fold(0, (sum, s) => sum + s.received);
    final total = active.fold(0, (sum, s) => sum + s.total);
    final failed = states.values
        .where((s) => s.state == PackState.failed)
        .firstOrNull;
    final message =
        _message ??
        (failed == null || active.isNotEmpty
            ? null
            : failed.error == padInsufficientStorage
            ? 'contentStorageLow'
            : 'contentDownloadError');
    final size = formatBytes(missing.fold(0, (sum, p) => sum + p.bytes));
    final locked = _locked;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: (MediaQuery.sizeOf(context).height * .26).clamp(96, 220),
            child: SceneArt(scene),
          ),
        ),
        const SizedBox(height: 18),
        Semantics(
          header: true,
          child: Text(tr(context, scene.titleKey), style: display(28)),
        ),
        const SizedBox(height: 4),
        Text(tr(context, scene.detailKey), style: const TextStyle(color: soft)),
        const SizedBox(height: 18),
        for (final id in {
          for (final sound in scene.downloads) ?_shelf.asset(sound.id)?.pack,
        })
          _PackLine(
            pack: _shelf.catalog.packs[id]!,
            language: language,
            ready: _shelf.status(_shelf.catalog.packs[id]!).ready,
          ),
        const SizedBox(height: 6),
        Text(
          tr(context, 'sceneDownloadOnce'),
          style: const TextStyle(fontSize: 13, color: soft),
        ),
        AnimatedSize(
          duration: timed(context, settle),
          curve: ease,
          child: message == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      tr(context, message),
                      style: const TextStyle(color: negative),
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 18),
        if (!_checked)
          const LinearProgressIndicator()
        else if (locked != null)
          FilledButton.icon(
            key: const ValueKey('scene-unlock'),
            onPressed: () {
              Navigator.pop(context);
              widget.scope.openPack(locked.id);
            },
            icon: const Icon(Icons.workspace_premium_outlined, size: 20),
            label: Text(tr(context, 'scenePremium')),
          )
        else if (missing.isEmpty)
          FilledButton.icon(
            key: const ValueKey('scene-play'),
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(tr(context, 'listen')),
          )
        else if (confirm)
          FilledButton(
            onPressed: _busy ? null : () => _run(_delivery.provider.confirm),
            child: Text(tr(context, 'contentContinue')),
          )
        else if (active.isNotEmpty) ...[
          LinearProgressIndicator(
            value: total > 0 ? (received / total).clamp(0.0, 1.0) : null,
            semanticsLabel: tr(context, 'contentDownloading'),
          ),
          const SizedBox(height: 8),
          Text(
            total > 0
                ? '${tr(context, 'contentDownloading')} · ${formatBytes(received)} / ${formatBytes(total)}'
                : tr(context, 'contentDownloading'),
            style: const TextStyle(
              fontSize: 13,
              color: soft,
              fontFeatures: figures,
            ),
          ),
        ] else
          FilledButton.icon(
            key: const ValueKey('scene-download'),
            onPressed: _busy ? null : () => _download(missing),
            icon: const Icon(Icons.download_rounded, size: 20),
            label: Text(
              tr(context, 'contentDownloadSize').replaceAll('{size}', size),
            ),
          ),
      ],
    );
  }
}

class _PackLine extends StatelessWidget {
  const _PackLine({
    required this.pack,
    required this.language,
    required this.ready,
  });
  final ContentPack pack;
  final String language;
  final bool ready;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Cover(packCover(pack), size: 36),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            '${pack.titleIn(language)} · ${formatBytes(pack.bytes)}',
            style: const TextStyle(fontSize: 14, fontFeatures: figures),
          ),
        ),
        const SizedBox(width: 8),
        if (ready)
          Icon(
            Icons.check_rounded,
            size: 20,
            color: mint,
            semanticLabel: tr(context, 'contentOffline'),
          )
        else
          PackBadge(pack),
      ],
    ),
  );
}

/// A scene or a noise as a list row, for search and favourites.
class SoundRow extends StatelessWidget {
  const SoundRow({
    super.key,
    required this.session,
    required this.id,
    required this.title,
    required this.detail,
    required this.art,
    required this.playing,
    required this.onTap,
    this.premium = false,
  });

  SoundRow.scene(
    BuildContext context,
    this.session,
    SoundScene scene, {
    super.key,
    required VoidCallback onOpenStage,
  }) : id = scene.entryId,
       title = tr(context, scene.titleKey),
       detail = tr(context, scene.detailKey),
       art = sceneCover(scene.art),
       premium = scene.premium,
       playing = ((s) => s.playingScene == scene),
       onTap = (() => unawaited(
         openSoundScene(context, session, scene, onStarted: onOpenStage),
       ));

  SoundRow.noise(
    BuildContext context,
    this.session,
    NoiseColor noise, {
    super.key,
  }) : id = noise.id,
       title = tr(context, noise.titleKey),
       detail = tr(context, noise.detailKey),
       art = noiseCover(noise),
       premium = false,
       playing = ((s) => s.downloadedTrack?.id == noise.id),
       onTap = (() => unawaited(toggleNoise(session, noise)));

  final ListeningSession session;
  final String id, title, detail;
  final ArtChoice art;
  final bool premium;
  final bool Function(ListeningSession session) playing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SessionSelect(
    session: session,
    select: (s) => playing(s) && (s.playing || s.playPending),
    builder: (context, on) => InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Cover(art, size: 56),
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
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    on
                        ? tr(context, 'nowPlaying')
                        : premium
                        ? '${tr(context, 'contentPremium')} · $detail'
                        : detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: on ? mint : soft),
                  ),
                ],
              ),
            ),
            FavoriteToggle(session, entry: ListeningVisual.world, download: id),
          ],
        ),
      ),
    ),
  );
}
