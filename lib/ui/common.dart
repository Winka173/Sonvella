import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../content/noise.dart';
import '../content/sound_scenes.dart';
import '../design.dart';
import '../downloaded_layers.dart';
import '../scene/art.dart';
import '../session.dart';
import 'focus_ring.dart';
import 'motion.dart';
import 'whole_words.dart';

/// The picture that was touched to open the stage: the place grows out of it.
class StageOrigin {
  StageOrigin._();
  static Rect? _next;

  static void mark(BuildContext picture) {
    final box = picture.findRenderObject();
    _next = box is RenderBox && box.attached && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
  }

  /// The mark, once.
  static Rect? take() {
    final from = _next;
    _next = null;
    return from;
  }
}

/// Rebuilds only when [select] returns a different value, so a session that
/// notifies every second (sleep timer) or on every fader event repaints just
/// the widgets whose data changed. Return records of primitives so equality
/// compares values.
class SessionSelect<T> extends StatefulWidget {
  const SessionSelect({
    super.key,
    required this.session,
    required this.select,
    required this.builder,
  });
  final ListeningSession session;
  final T Function(ListeningSession session) select;
  final Widget Function(BuildContext context, T value) builder;

  @override
  State<SessionSelect<T>> createState() => _SessionSelectState<T>();
}

class _SessionSelectState<T> extends State<SessionSelect<T>> {
  late T _value = widget.select(widget.session);

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_changed);
  }

  @override
  void didUpdateWidget(SessionSelect<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      oldWidget.session.removeListener(_changed);
      widget.session.addListener(_changed);
    }
    _value = widget.select(widget.session);
  }

  void _changed() {
    final next = widget.select(widget.session);
    if (next != _value) setState(() => _value = next);
  }

  @override
  void dispose() {
    widget.session.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _value);
}

String entryTitle(
  BuildContext context,
  ListeningVisual visual,
  ListeningSession session,
) => tr(context, switch (visual) {
  ListeningVisual.aria => 'ariaTitle',
  ListeningVisual.rain => session.rain.title,
  _ => visual.title,
});

String entryDetail(
  BuildContext context,
  ListeningVisual visual,
  ListeningSession session,
) => tr(context, switch (visual) {
  ListeningVisual.aria => 'ariaCredits',
  ListeningVisual.rain => session.rain.detail,
  _ => visual.subtitle,
});

/// What the player shows now: a downloaded recording played alone takes the
/// rain's place (it plays on that strand), otherwise the selected entry.
ListeningVisual playingVisual(ListeningSession session) =>
    session.downloadedTrack != null
    ? ListeningVisual.rain
    : ListeningVisual.forLayer(session.selectedLayer);

String playingTitle(BuildContext context, ListeningSession session) {
  if (session.downloadedTrack case final track?) {
    return trackTitle(context, track.id, track.title);
  }
  final scene = session.playingScene;
  return session.playingMix?.name ??
      (scene != null
          ? tr(context, scene.titleKey)
          : entryTitle(context, playingVisual(session), session));
}

String playingDetail(BuildContext context, ListeningSession session) {
  if (session.downloadedTrack case final track?) {
    final noise = NoiseColor.byId(track.id);
    return noise == null ? track.author : tr(context, noise.detailKey);
  }
  final scene = session.playingScene;
  return scene != null
      ? tr(context, scene.detailKey)
      : entryDetail(context, playingVisual(session), session);
}

String playingKind(BuildContext context, ListeningSession session) {
  if (session.downloadedTrack case final track?) {
    return tr(
      context,
      NoiseColor.byId(track.id) == null ? 'downloadedRecording' : 'noiseKind',
    );
  }
  return session.playingScene != null
      ? tr(context, 'sceneKind')
      : entryKind(context, playingVisual(session));
}

/// The favourite's id for what plays: a recording's or a scene's own, null
/// for a bundled entry.
String? playingFavorite(ListeningSession session) =>
    session.downloadedTrack?.id ?? session.playingScene?.entryId;

/// A recording's title, in the listener's language when it is the app's own
/// noise.
String trackTitle(BuildContext context, String id, String title) {
  final noise = NoiseColor.byId(id);
  return noise == null ? title : tr(context, noise.titleKey);
}

/// A mixer strand's name: plain words where the app has them, otherwise the
/// archive's title.
String layerTitle(
  BuildContext context,
  ListeningSession session,
  DownloadLayer layer,
) {
  final key = NoiseColor.byId(layer.id)?.titleKey ?? sceneSoundKey(layer.id);
  return key == null ? session.downloadTitle(layer) : tr(context, key);
}

String entryKind(BuildContext context, ListeningVisual visual) =>
    tr(context, switch (visual) {
      ListeningVisual.world => 'kindSoundscape',
      ListeningVisual.aria => 'ariaRelease',
      _ => 'fieldRecording',
    });

/// One picture as a small moon, decoded at its display size. Pass [radius]
/// for a rounded square instead.
class Cover extends StatelessWidget {
  const Cover(this.art, {super.key, required this.size, this.radius});
  final ArtChoice art;
  final double size;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    Widget image(String path) => Image.asset(
      path,
      width: size,
      height: size,
      // Decode a thumbnail rather than the full painting.
      cacheHeight: (size * ratio * 1.2).round(),
      fit: BoxFit.cover,
      gaplessPlayback: true,
      alignment: Alignment(art.crop, 0),
      excludeFromSemantics: true,
      errorBuilder: (context, error, stack) =>
          path == artPath ? SizedBox.square(dimension: size) : image(artPath),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius ?? size / 2),
      child: AnimatedSwitcher(
        duration: timed(context, settle),
        child: KeyedSubtree(key: ValueKey(art), child: image(art.path)),
      ),
    );
  }
}

/// The one primary control: an inverted paper pill (or circle in a bar).
class PlayControl extends StatelessWidget {
  const PlayControl(
    this.session, {
    super.key,
    this.entry,
    this.round = false,
    this.diameter = 48,
    this.expand = false,
  });
  final ListeningSession session;
  final ListeningVisual? entry;
  final bool round;
  final double diameter;
  final bool expand;

  @override
  Widget build(BuildContext context) => SessionSelect(
    session: session,
    select: (s) {
      // A downloaded recording playing alone is no bundled entry's turn.
      final current =
          entry == null ||
          (s.downloadedTrack == null &&
              s.selectedLayer == entry!.layer &&
              (entry!.layer != null || s.playingScene == null));
      return (
        current: current,
        playing: current && (s.playing || s.playPending),
        sounding: current && s.playing,
        loading: current && s.busy,
        busy: s.busy,
        heard: s.heard,
      );
    },
    builder: (context, v) {
      final label = tr(
        context,
        v.loading
            ? 'loading'
            : v.playing
            ? 'pause'
            : v.current && v.heard
            ? 'resume'
            : 'listen',
      );
      final toggle = entry == null
          ? session.togglePlayback
          : () => session.toggleEntry(entry!.layer);
      // While the sound starts or stops the control waits but stays enabled:
      // disabled, it dropped the keyboard focus (LAN34-sonvella-02).
      void action() {
        if (v.busy) return;
        touch(strong: true);
        toggle();
      }

      final glyph = v.loading
          ? SizedBox.square(
              dimension: diameter * .38,
              child: const CircularProgressIndicator(
                strokeWidth: 2,
                color: background,
              ),
            )
          : _PlayGlyph(playing: v.playing, size: diameter * .5);
      if (round) {
        return Tooltip(
          message: label,
          child: KeyRing(
            circle: true,
            child: Semantics(
              button: true,
              label: label,
              // The note spreads in rings as the sound starts.
              child: SoundRings(
                on: v.sounding,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: action,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Ink(
                          width: diameter,
                          height: diameter,
                          decoration: const ShapeDecoration(
                            color: paper,
                            shape: CircleBorder(),
                          ),
                          child: Center(child: ExcludeSemantics(child: glyph)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }
      final button = FilledButton.icon(
        onPressed: action,
        style: FilledButton.styleFrom(
          minimumSize: Size(expand ? double.infinity : 148, 54),
          backgroundColor: v.busy ? paper.withValues(alpha: .7) : null,
        ),
        icon: glyph,
        label: AwakeSwitcher(
          duration: timed(context, quick),
          child: Text(label, key: ValueKey(label)),
        ),
      );
      return KeyRing(radius: 27, child: button);
    },
  );
}

/// Play and pause morph into each other instead of swapping.
class _PlayGlyph extends StatelessWidget {
  const _PlayGlyph({required this.playing, required this.size});
  final bool playing;
  final double size;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: playing ? 1 : 0),
    duration: timed(context, settle),
    curve: ease,
    builder: (context, t, _) => AnimatedIcon(
      icon: AnimatedIcons.play_pause,
      progress: AlwaysStoppedAnimation(t),
      size: size,
      color: background,
    ),
  );
}

class FavoriteToggle extends StatelessWidget {
  const FavoriteToggle(
    this.session, {
    super.key,
    required this.entry,
    this.download,
  });
  final ListeningSession session;
  final ListeningVisual entry;

  /// A downloaded recording's catalog id; the heart is then its own.
  final String? download;
  @override
  Widget build(BuildContext context) => SessionSelect(
    session: session,
    select: (s) => download == null
        ? s.isFavorite(entry.layer)
        : s.isFavoriteDownload(download!),
    builder: (context, saved) => IconButton(
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      tooltip: tr(context, saved ? 'unfavorite' : 'favorite'),
      isSelected: saved,
      onPressed: () {
        touch();
        download == null
            ? session.toggleFavorite(entry.layer)
            : session.toggleFavoriteDownload(download!);
      },
      // A kept favourite scatters a few stars of its scene's colour.
      icon: StarBurst(
        on: saved,
        color: entry.accent,
        child: AnimatedSwitcher(
          duration: timed(context, quick),
          transitionBuilder: (child, a) =>
              ScaleTransition(scale: a, child: child),
          child: Icon(
            saved ? Icons.favorite_rounded : Icons.favorite_outline_rounded,
            key: ValueKey(saved),
            color: saved ? entry.accent : soft,
            size: 22,
          ),
        ),
      ),
    ),
  );
}

/// A section heading in the display face, with an optional trailing action.
class SectionHead extends StatelessWidget {
  const SectionHead(this.title, {super.key, this.trailing, this.size = 22});
  final String title;
  final Widget? trailing;
  final double size;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Beside(
      Semantics(header: true, child: Text(title, style: display(size))),
      trailing,
    ),
  );
}

/// Words with a control at their end, or under them when the control would
/// leave a word too little room to stay whole (large text, long languages).
class Beside extends MultiChildRenderObjectWidget {
  Beside(Widget words, Widget? control, {super.key, this.share = 0})
    : super(children: [words, ?control]);

  /// A sentence that needs more than one line also goes over its control when
  /// it would be left with less than this part of the width.
  final double share;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBeside(Directionality.of(context), share);

  @override
  void updateRenderObject(BuildContext context, _RenderBeside renderObject) =>
      renderObject
        ..direction = Directionality.of(context)
        ..share = share;
}

class _BesideData extends ContainerBoxParentData<RenderBox> {}

class _RenderBeside extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _BesideData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _BesideData> {
  _RenderBeside(this._direction, this._share);

  double _share;
  set share(double value) {
    if (value == _share) return;
    _share = value;
    markNeedsLayout();
  }

  TextDirection _direction;
  set direction(TextDirection value) {
    if (value == _direction) return;
    _direction = value;
    markNeedsLayout();
  }

  RenderBox get _words => firstChild!;
  RenderBox? get _control => childAfter(_words);

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _BesideData) child.parentData = _BesideData();
  }

  double _sum(double Function(RenderBox) of) =>
      of(_words) + (_control == null ? 0 : of(_control!));

  @override
  double computeMinIntrinsicWidth(double height) => math.max(
    _words.getMinIntrinsicWidth(height),
    _control?.getMinIntrinsicWidth(height) ?? 0,
  );

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _sum((child) => child.getMaxIntrinsicWidth(height));

  @override
  double computeMinIntrinsicHeight(double width) =>
      computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      getDryLayout(BoxConstraints(maxWidth: width)).height;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _place(constraints, ChildLayoutHelper.dryLayoutChild, (_, _) {});

  @override
  void performLayout() => size = _place(
    constraints,
    ChildLayoutHelper.layoutChild,
    (child, at) => (child.parentData! as _BesideData).offset = at,
  );

  Size _place(
    BoxConstraints constraints,
    ChildLayouter layout,
    void Function(RenderBox child, Offset at) put,
  ) {
    final words = _words, control = _control;
    final width = constraints.hasBoundedWidth
        ? constraints.maxWidth
        : computeMaxIntrinsicWidth(double.infinity);
    final end = control == null
        ? Size.zero
        : layout(control, BoxConstraints(maxWidth: width));
    final under =
        control != null &&
        (words.getMinIntrinsicWidth(double.infinity) > width - end.width ||
            width - end.width < width * _share &&
                words.getMaxIntrinsicWidth(double.infinity) >
                    width - end.width);
    final room = under ? width : width - end.width;
    final start = layout(words, BoxConstraints.tightFor(width: room));
    final height = under
        ? start.height + end.height
        : math.max(start.height, end.height);
    final ltr = _direction == TextDirection.ltr;
    put(
      words,
      Offset(ltr ? 0 : width - room, under ? 0 : (height - start.height) / 2),
    );
    if (control != null) {
      put(
        control,
        Offset(
          ltr ? width - end.width : 0,
          under ? start.height : (height - end.height) / 2,
        ),
      );
    }
    return constraints.constrain(Size(width, height));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}

/// A surface panel: elevation by lightness, no border, no shadow.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = surface,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: padding, child: child),
  );
}

/// One playable entry as a row: cover, name, detail, favourite and play.
class EntryRow extends StatefulWidget {
  const EntryRow(
    this.session,
    this.visual, {
    super.key,
    required this.onOpen,
    this.coverSize = 56,
  });
  final ListeningSession session;
  final ListeningVisual visual;
  final void Function(ListeningVisual visual, Rect? from) onOpen;
  final double coverSize;

  @override
  State<EntryRow> createState() => _EntryRowState();
}

class _EntryRowState extends State<EntryRow> {
  final coverKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final session = widget.session, visual = widget.visual;
    return SessionSelect(
      session: session,
      select: (s) => (
        current:
            s.downloadedTrack == null &&
            s.selectedLayer == visual.layer &&
            (visual.layer != null || s.playingScene == null) &&
            s.playing,
        busy: s.busy,
        rain: s.rain,
        // A row keeps its own picture while a download plays alone or a
        // scene has taken the world's place.
        art: s.downloadedTrack == null && s.playingScene == null
            ? sceneArt(visual, s)
            : ArtShelf.instance.resolve(slotFor(visual, s.rain)),
      ),
      builder: (context, v) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: v.busy
              ? null
              : () {
                  final box =
                      coverKey.currentContext?.findRenderObject() as RenderBox?;
                  widget.onOpen(
                    visual,
                    box == null
                        ? null
                        : box.localToGlobal(Offset.zero) & box.size,
                  );
                },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Builder(
              builder: (context) {
                final words = LayoutBuilder(
                  builder: (context, box) {
                    // A long word that had to be drawn smaller takes the line
                    // under it along: the title stays the larger of the two.
                    final title = entryTitle(context, visual, session);
                    const style = TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                    );
                    final scaler = WholeWords.scalerFor(
                      context,
                      title,
                      style,
                      box.maxWidth,
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textScaler: scaler,
                          style: style,
                        ),
                        const SizedBox(height: 2),
                        AnimatedSwitcher(
                          duration: timed(context, quick),
                          child: Text(
                            v.current
                                ? tr(context, 'nowPlaying')
                                : entryDetail(context, visual, session),
                            key: ValueKey(v.current),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textScaler: scaler,
                            style: TextStyle(
                              fontSize: 13,
                              color: v.current ? visual.accent : soft,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
                final cover = Cover(
                  v.art,
                  key: coverKey,
                  size: widget.coverSize,
                );
                final controls = [
                  FavoriteToggle(session, entry: visual),
                  PlayControl(
                    session,
                    entry: visual,
                    round: true,
                    diameter: 40,
                  ),
                ];
                // Large text needs the row's whole width: beside the picture
                // and the buttons a long name had to be drawn small again.
                if (MediaQuery.sizeOf(context).width < 600 &&
                    MediaQuery.textScalerOf(context).scale(16) > 22) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(children: [cover, const Spacer(), ...controls]),
                      const SizedBox(height: 6),
                      words,
                    ],
                  );
                }
                return Row(
                  children: [
                    cover,
                    const SizedBox(width: 14),
                    Expanded(child: words),
                    ...controls,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Saved mixes drawn as three tiny strands, one per layer, at their levels.
class MixGlyph extends StatelessWidget {
  const MixGlyph(this.levels, {super.key, this.size = const Size(44, 32)});
  final List<double> levels;
  final Size size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: size, painter: _MixGlyphPainter(levels)),
  );
}

class _MixGlyphPainter extends CustomPainter {
  _MixGlyphPainter(this.levels);
  final List<double> levels;
  @override
  void paint(Canvas canvas, Size s) {
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < levels.length && i < 3; i++) {
      final y = s.height * (i + 1) / 4;
      final level = levels[i].clamp(0.0, 1.0);
      final end = 2 + (s.width - 4) * level;
      pen.color = layerColors[i];
      final path = Path()..moveTo(2, y);
      for (var x = 2.0; x <= end; x += 1) {
        path.lineTo(x, y + _wave(x, level));
      }
      if (level > 0) canvas.drawPath(path, pen);
      canvas.drawLine(
        Offset(end, y),
        Offset(s.width - 2, y),
        Paint()
          ..strokeWidth = 1
          ..color = line,
      );
    }
  }

  double _wave(double x, double level) => (1 + 2.4 * level) * math.sin(x / 5.5);

  @override
  bool shouldRepaint(_MixGlyphPainter old) => old.levels != levels;
}

/// A two-to-four option switch whose selected pill slides between options.
class Segmented<T> extends StatelessWidget {
  const Segmented({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    this.enabled = true,
  });
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;
  final bool enabled;

  static TextStyle get _label => TextStyle(
    fontFamily: sans,
    fontFamilyFallback: scriptFallback,
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );
  static const _inset = 3.0, _pad = 8.0;

  @override
  Widget build(BuildContext context) {
    final index = options.indexWhere((o) => o.$1 == value);
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    final style = DefaultTextStyle.of(context).style.merge(_label);
    var line = 0.0;
    final needs = [
      for (final option in options)
        () {
          painter
            ..text = TextSpan(
              text: option.$2,
              style: MediaQuery.boldTextOf(context)
                  ? style.copyWith(fontWeight: FontWeight.bold)
                  : style,
            )
            ..layout();
          line = math.max(line, painter.height);
          return painter.width.ceilToDouble() + 2 * _pad;
        }(),
    ];
    painter.dispose();
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth - 2 * _inset;
        final equal = width / options.length;
        final spare = width - needs.fold(0.0, (a, b) => a + b);
        // Equal shares while every label fits its share; with large text each
        // takes what it needs; past that they stand one under another.
        final stacked = spare < 0;
        final row = stacked ? math.max(48.0, line + 8) : math.max(38.0, line);
        final widths = [
          for (final need in needs)
            stacked
                ? width
                : needs.every((n) => n <= equal)
                ? equal
                : need + spare / options.length,
        ];
        final at = math.max(0, index);
        final start = stacked
            ? 0.0
            : widths.take(at).fold(0.0, (a, b) => a + b);
        final cells = [
          for (final (i, option) in options.indexed)
            SizedBox(
              width: widths[i],
              height: row,
              child: _segment(context, option, i == index),
            ),
        ];
        return Container(
          padding: const EdgeInsets.all(_inset),
          decoration: ShapeDecoration(
            color: raised,
            shape: stacked
                ? RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(row / 2 + _inset),
                  )
                : const StadiumBorder(),
          ),
          child: SizedBox(
            height: stacked ? row * options.length : row,
            child: Stack(
              children: [
                AnimatedPositionedDirectional(
                  duration: timed(context, settle),
                  curve: ease,
                  start: start,
                  top: stacked ? row * at : 0,
                  width: widths[at],
                  height: row,
                  child: const DecoratedBox(
                    decoration: ShapeDecoration(
                      color: paper,
                      shape: StadiumBorder(),
                    ),
                  ),
                ),
                if (stacked) Column(children: cells) else Row(children: cells),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _segment(BuildContext context, (T, String) option, bool selected) =>
      Semantics(
        button: true,
        selected: selected,
        excludeSemantics: true,
        label: option.$2,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: enabled
              ? () {
                  touch();
                  onChanged(option.$1);
                }
              : null,
          child: Center(
            child: AnimatedDefaultTextStyle(
              duration: timed(context, quick),
              style: _label.copyWith(
                color: selected
                    ? background
                    : enabled
                    ? paper
                    : faint,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(option.$2, maxLines: 1, softWrap: false),
              ),
            ),
          ),
        ),
      );
}

/// Opens a pushed page (Downloads, credits, legal text). On a tablet or a
/// desktop it opens in the shell's page navigator, beside the rail or the
/// sidebar and above the player bar; on a phone it covers the screen. Each
/// page keeps its own snack bars.
Future<T?> openPage<T>(BuildContext context, WidgetBuilder builder) {
  final phone = MediaQuery.sizeOf(context).width < 600;
  return Navigator.of(context, rootNavigator: phone).push<T>(
    MaterialPageRoute<T>(
      builder: (context) => ScaffoldMessenger(child: builder(context)),
    ),
  );
}

/// The header of a pushed page: back, the title in the display face and an
/// optional menu, aligned with the page's centred column. Desktop and tablet
/// pages are titled at the size of the shell's sections.
class PageHeader extends StatelessWidget {
  const PageHeader(
    this.title, {
    super.key,
    this.actions = const [],
    this.maxWidth = 760,
  });
  final String title;
  final List<Widget> actions;
  final double maxWidth;

  static bool wideOf(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 600;

  @override
  Widget build(BuildContext context) {
    final wide = wideOf(context);
    return Material(
      color: background,
      child: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Padding(
              // The back glyph sits on the column's left edge (16 px inset,
              // less the icon button's own 12 px).
              padding: EdgeInsets.fromLTRB(4, wide ? 20 : 4, 4, 4),
              child: Row(
                children: [
                  const BackButton(),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: display(wide ? 34 : 24),
                      ),
                    ),
                  ),
                  ...actions,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A small picture above an empty list (Search found nothing, no
/// favourites, no saved mixes): moonlit spot art, decorative only, and
/// nothing at all if the file is missing.
class EmptyArt extends StatelessWidget {
  const EmptyArt(this.name, {super.key, this.height = 104});

  /// File name in `assets/art/`, without the extension.
  final String name;
  final double height;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Image.asset(
        'assets/art/$name.webp',
        height: height,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    ),
  );
}

/// Puts the words of a text button on the page's margin: the button's
/// invisible side padding ([by]) hangs outside, so the words line up with
/// the column above and below. At the end edge unless [start].
class EdgeWords extends StatelessWidget {
  const EdgeWords({
    super.key,
    required this.child,
    this.start = false,
    this.by = 12,
  });

  final Widget child;
  final bool start;
  final double by;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // Material narrows that padding as the text grows.
    final large = MediaQuery.textScalerOf(context).scale(14) / 14 - 1;
    final out = by < 12 ? by : (by - 4 * large).clamp(4.0, 16.0);
    return Transform.translate(
      offset: Offset(start == rtl ? out : -out, 0),
      child: child,
    );
  }
}
