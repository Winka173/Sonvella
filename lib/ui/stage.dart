import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../controls.dart';
import '../design.dart';
import '../listening.dart';
import '../mix_code_sheet.dart';
import '../rain_edition.dart';
import '../session.dart';
import 'common.dart';
import 'mixer.dart';
import 'sky.dart';

/// Callbacks the stage needs from the panel that hosts it.
class StageHost {
  const StageHost({
    required this.collapse,
    required this.dragBy,
    required this.dragEnd,
    required this.immersive,
    required this.toggleImmersive,
  });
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

  /// The sky with the moon. In the scene variant it is also the mixer: the
  /// drag lands on the sky instead of moving the panel.
  Widget _sky(
    ListeningVisual visual, {
    required double moonDiameter,
    required double moonY,
  }) {
    final sky = NightSky(
      session,
      visual: visual,
      moonDiameter: moonDiameter,
      moonY: moonY,
      artKey: widget.artKey,
      showMoon: widget.showArt,
    );
    return ValueListenableBuilder<MixerVariant>(
      valueListenable: mixerVariant,
      builder: (context, variant, _) => variant == MixerVariant.scene
          ? SceneDrag(
              session,
              moonDiameter: moonDiameter,
              moonY: moonY,
              child: sky,
            )
          : GestureDetector(
              onVerticalDragUpdate: (d) => widget.host.dragBy(d.delta.dy),
              onVerticalDragEnd: (d) =>
                  widget.host.dragEnd(d.primaryVelocity ?? 0),
              child: sky,
            ),
    );
  }

  Widget _header(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onVerticalDragUpdate: (d) => widget.host.dragBy(d.delta.dy),
    onVerticalDragEnd: (d) => widget.host.dragEnd(d.primaryVelocity ?? 0),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      child: Row(
        children: [
          IconButton(
            tooltip: tr(context, 'closePlayer'),
            onPressed: widget.host.collapse,
            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
          ),
          Expanded(
            child: Text(
              tr(context, 'nowPlaying'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: soft),
            ),
          ),
          TimerButton(session),
          IconButton(
            tooltip: tr(context, 'hideControls'),
            onPressed: widget.host.toggleImmersive,
            icon: const Icon(Icons.fullscreen_rounded),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => SessionSelect(
    session: session,
    select: (s) => ListeningVisual.forLayer(s.selectedLayer),
    builder: (context, visual) {
      final scaled = MediaQuery.textScalerOf(context).scale(16) > 22;
      final body = widget.wide && !scaled
          ? _wide(context, visual)
          : _narrow(context, visual);
      return Stack(
        fit: StackFit.expand,
        children: [
          body,
          _Immersive(session, visual: visual, host: widget.host),
        ],
      );
    },
  );

  Widget _narrow(BuildContext context, ListeningVisual visual) {
    final height = MediaQuery.sizeOf(context).height;
    final width = MediaQuery.sizeOf(context).width;
    final skyHeight = (width * .92)
        .clamp(240.0, math.max(240.0, height * .46))
        .toDouble();
    final moon = math.min(math.min(width * .62, skyHeight * .7), 300.0);
    Widget inset(Widget child) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: child,
        ),
      ),
    );
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          _header(context),
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.only(
                  bottom: 28 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: skyHeight,
                      child: _sky(visual, moonDiameter: moon, moonY: .5),
                    ),
                    const SizedBox(height: 8),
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
        ],
      ),
    );
  }

  Widget _wide(BuildContext context, ListeningVisual visual) => SafeArea(
    child: Column(
      children: [
        _header(context),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, box) => _sky(
                            visual,
                            moonDiameter: math.min(
                              math.min(box.maxWidth * .5, box.maxHeight * .64),
                              420.0,
                            ),
                            moonY: .48,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
                        child: _Details(session, visual: visual, large: true),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 32),
                SizedBox(
                  width: 400,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 12, top: 8),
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
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// What is playing: kind, name, credit, progress for a recording, transport.
class _Details extends StatelessWidget {
  const _Details(this.session, {required this.visual, this.large = false});
  final ListeningSession session;
  final ListeningVisual visual;
  final bool large;

  @override
  Widget build(BuildContext context) {
    // On the phone the title block sits centred under the moon; on the wide
    // stage it reads from the left edge of the sky column.
    final centre = !large;
    final align = centre ? CrossAxisAlignment.center : CrossAxisAlignment.start;
    final textAlign = centre ? TextAlign.center : TextAlign.start;
    final names = SessionSelect(
      session: session,
      select: (s) => s.rain,
      builder: (context, _) => Column(
        crossAxisAlignment: align,
        children: [
          Text(
            entryKind(context, visual),
            textAlign: textAlign,
            style: TextStyle(fontSize: 13, color: visual.accent),
          ),
          const SizedBox(height: 4),
          Semantics(
            header: true,
            child: AnimatedSwitcher(
              duration: timed(context, settle),
              layoutBuilder: (current, previous) => Stack(
                alignment: centre
                    ? Alignment.topCenter
                    : AlignmentDirectional.topStart,
                children: [...previous, ?current],
              ),
              child: Text(
                entryTitle(context, visual, session),
                key: ValueKey('$visual${session.rain}'),
                textAlign: textAlign,
                style: display(large ? 40 : 32),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            entryDetail(context, visual, session),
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
        if (visual.layer != null) ...[
          const SizedBox(height: 10),
          TrackProgress(session, key: ValueKey(visual), accent: visual.accent),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            // Phone: the pill takes the width. Wide: the heart sits beside it.
            if (large)
              PlayControl(session, entry: visual)
            else
              Expanded(
                child: PlayControl(session, entry: visual, expand: true),
              ),
            const SizedBox(width: 4),
            FavoriteToggle(session, entry: visual),
            if (visual.layer != null)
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
        ),
        _Issue(session),
      ],
    );
  }
}

/// A transport or storage problem, in place, with its one recovery.
class _Issue extends StatelessWidget {
  const _Issue(this.session);
  final ListeningSession session;
  @override
  Widget build(BuildContext context) => SessionSelect(
    session: session,
    select: (s) => (issue: s.issue, busy: s.busy),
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
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 18,
                      color: negative,
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(tr(context, v.issue!))),
                    if (v.issue == 'playError')
                      TextButton(
                        onPressed: v.busy ? null : session.start,
                        child: Text(tr(context, 'retry')),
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
        trailing: TextButton(
          onPressed: session.resetMix,
          child: Text(tr(context, 'reset')),
        ),
      ),
      SessionSelect(
        session: session,
        select: (s) => s.selectedLayer,
        builder: (context, layer) => AnimatedSize(
          duration: timed(context, settle),
          curve: ease,
          child: layer == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Panel(
                    padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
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
                        ),
                        TextButton(
                          onPressed: session.selectMix,
                          child: Text(tr(context, 'returnToMix')),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
      MixerControls(session),
      const SizedBox(height: 24),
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
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(tr(context, 'saved'))));
              }
            },
            icon: const Icon(Icons.bookmark_add_outlined, size: 19),
            label: Text(tr(context, 'saveMix')),
          ),
          OutlinedButton.icon(
            onPressed: () => modal(context, MixCodeSheet(session)),
            icon: const Icon(Icons.swap_horiz_rounded, size: 19),
            label: Text(tr(context, 'mixTransfer')),
          ),
        ],
      ),
    ],
  );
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
        if (other != visual)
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
          button: true,
          label: tr(context, 'showControls'),
          child: GestureDetector(
            onTap: host.toggleImmersive,
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: background),
                // The strongest moment: the sky alone, the moon large.
                TickerMode(
                  enabled: on,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final moon = math.min(
                        math.min(box.maxWidth * .74, box.maxHeight * .5),
                        560.0,
                      );
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          NightSky(
                            session,
                            visual: visual,
                            moonDiameter: moon,
                            moonY: .42,
                          ),
                          Positioned(
                            left: 24,
                            right: 24,
                            top: box.maxHeight * .42 + moon / 2 + 48,
                            child: ExcludeSemantics(
                              child: Text(
                                entryTitle(context, visual, session),
                                textAlign: TextAlign.center,
                                style: display(30),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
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
