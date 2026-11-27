import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'audio_backend.dart';
import 'content/delivery.dart';
import 'content/downloads_page.dart';
import 'controls.dart';
import 'design.dart';
import 'listening.dart';
import 'media_transport.dart';
import 'rituals/rituals_view.dart';
import 'rooms.dart';
import 'session.dart';
import 'strings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final entry in {
      'DM Sans': 'assets/fonts/DM_Sans_OFL.txt',
      'Baskervville': 'assets/fonts/Baskervville_OFL.txt',
      'flutter_soloud native components': 'assets/registry/native_notices.txt',
    }.entries) {
      yield LicenseEntryWithLineBreaks([
        entry.key,
      ], await rootBundle.loadString(entry.value));
    }
  });
  final session = ListeningSession(WorldAudio(), LocalSettings());
  await session.restore();
  try {
    await initializeMediaTransport(session);
  } catch (error) {
    debugPrint('Sonvella system media controls unavailable: $error');
  }
  ContentDelivery? content;
  try {
    content = await StoreContentProvider.open();
  } catch (error) {
    debugPrint('Sonvella content configuration: $error');
  }
  runApp(Sonvella(session: session, content: content));
}

class Sonvella extends StatefulWidget {
  const Sonvella({super.key, required this.session, this.content});
  final ListeningSession session;
  final ContentDelivery? content;
  @override
  State<Sonvella> createState() => _SonvellaState();
}

class _SonvellaState extends State<Sonvella> with WidgetsBindingObserver {
  String? _locale;
  @override
  void initState() {
    super.initState();
    _locale = widget.session.locale;
    WidgetsBinding.instance.addObserver(this);
    widget.session.addListener(_syncLocale);
  }

  void _syncLocale() {
    if (_locale != widget.session.locale) {
      setState(() => _locale = widget.session.locale);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.session.checkSleep();
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(widget.session.flush());
    }
  }

  @override
  void dispose() {
    widget.session.removeListener(_syncLocale);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Sonvella',
    theme: makeTheme(),
    supportedLocales: const [Locale('en'), Locale('vi')],
    locale: _locale == null ? null : Locale(_locale!),
    localizationsDelegates: const [
      Strings.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    home: Shell(widget.session, content: widget.content),
  );
}

const _destinations = ['home', 'explore', 'studio', 'rituals', 'library'];
const _sectionTitles = ['room', 'explore', 'studio', 'rituals', 'library'];
const _icons = [
  Icons.home_outlined,
  Icons.explore_outlined,
  Icons.tune_rounded,
  Icons.spa_outlined,
  Icons.bookmarks_outlined,
];

class Shell extends StatefulWidget {
  const Shell(this.session, {super.key, this.content});
  final ListeningSession session;
  final ContentDelivery? content;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  void select(int i) => setState(() => tab = i);
  bool _playerOpen = false;
  Future<void> openDownloads() async {
    final session = widget.session;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ContentDownloadsPage(widget.content!, session),
      ),
    );
    await session.closeDownloadPreview();
  }

  Future<void> openPlayer([ListeningVisual? entry]) async {
    if (_playerOpen) return;
    if (entry != null) unawaited(widget.session.listenTo(entry.layer));
    _playerOpen = true;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final studio = await Navigator.of(context).push<bool>(
      PageRouteBuilder(
        transitionDuration: Duration(milliseconds: reduced ? 0 : 240),
        reverseTransitionDuration: Duration(milliseconds: reduced ? 0 : 190),
        pageBuilder: (_, _, _) => ImmersivePlayer(widget.session),
        transitionsBuilder: (context, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
    _playerOpen = false;
    if (mounted && studio == true) select(2);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) {
      final session = widget.session;
      final width = MediaQuery.sizeOf(context).width;
      final scaled = MediaQuery.textScalerOf(context).scale(16);
      final desktop = width >= 940 && scaled < 25;
      final narrow = width < 600;
      final pages = [
        ListeningRoom(session, openPlayer, () => select(1)),
        ExploreRoom(session, openPlayer),
        StudioRoom(session),
        RitualsView(locale: Localizations.localeOf(context), session: session),
        LibraryRoom(
          session,
          openPlayer,
          () => select(2),
          openDownloads: widget.content == null ? null : openDownloads,
        ),
      ];
      final body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              narrow ? 18 : 32,
              narrow ? 8 : 18,
              narrow ? 8 : 24,
              narrow ? 0 : 8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: desktop
                      ? Text(
                          tr(context, 'offline'),
                          style: const TextStyle(color: soft, fontSize: 13),
                        )
                      : const Brand(),
                ),
                TimerButton(session),
                PopupMenuButton<String>(
                  tooltip: tr(context, 'language'),
                  icon: const Icon(Icons.translate_rounded, size: 21),
                  initialValue: session.locale ?? 'device',
                  onSelected: (value) =>
                      session.changeLocale(value == 'device' ? null : value),
                  itemBuilder: (ctx) => [
                    PopupMenuItem(
                      value: 'device',
                      child: Text(tr(ctx, 'system')),
                    ),
                    const PopupMenuItem(value: 'en', child: Text('English')),
                    const PopupMenuItem(value: 'vi', child: Text('Tiếng Việt')),
                  ],
                ),
                if (!desktop)
                  IconButton(
                    tooltip: tr(context, 'about'),
                    onPressed: () => modal(context, const AboutSheet()),
                    icon: const Icon(Icons.info_outline_rounded, size: 21),
                  ),
              ],
            ),
          ),
          if (session.issue != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 18),
                  const SizedBox(width: 10),
                  Expanded(child: Text(tr(context, session.issue!))),
                  if (session.issue == 'playError')
                    TextButton(
                      onPressed: session.busy ? null : session.start,
                      child: Text(tr(context, 'retry')),
                    ),
                ],
              ),
            ),
          Expanded(
            child: IndexedStack(
              index: tab,
              children: [
                for (var i = 0; i < pages.length; i++)
                  TickerMode(
                    enabled: i == tab,
                    child: SingleChildScrollView(
                      key: PageStorageKey(_destinations[i]),
                      padding: EdgeInsets.fromLTRB(
                        narrow ? 16 : 32,
                        narrow ? 16 : 10,
                        narrow ? 16 : 32,
                        28,
                      ),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1320),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  tr(context, _sectionTitles[i]),
                                  style: display(narrow ? 37 : 48),
                                ),
                              ),
                              SizedBox(height: narrow ? 18 : 20),
                              pages[i],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (session.heard || session.playing)
            _MiniPlayer(session, openPlayer),
          if (!desktop) _BottomNav(index: tab, onSelect: select),
        ],
      );
      return Scaffold(
        body: SafeArea(
          child: desktop
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      width: 198,
                      decoration: const BoxDecoration(
                        color: Color(0xff15141a),
                        border: BorderDirectional(end: BorderSide(color: line)),
                      ),
                      padding: const EdgeInsets.fromLTRB(15, 28, 15, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(left: 9),
                            child: Brand(),
                          ),
                          const SizedBox(height: 42),
                          for (var i = 0; i < 5; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: ListTile(
                                visualDensity: VisualDensity.compact,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                selected: i == tab,
                                selectedColor: amber,
                                selectedTileColor: const Color(0xff322631),
                                textColor: soft,
                                iconColor: soft,
                                leading: Icon(_icons[i], size: 21),
                                title: Text(
                                  tr(context, _destinations[i]),
                                  style: const TextStyle(fontSize: 15),
                                ),
                                onTap: () => select(i),
                              ),
                            ),
                          const Spacer(),
                          const Divider(),
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8,
                            ),
                            leading: const Icon(Icons.info_outline, size: 20),
                            title: Text(
                              tr(context, 'about'),
                              style: const TextStyle(fontSize: 13, color: soft),
                            ),
                            onTap: () => modal(context, const AboutSheet()),
                          ),
                        ],
                      ),
                    ),
                    Expanded(child: body),
                  ],
                )
              : body,
        ),
      );
    },
  );
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.index, required this.onSelect});
  final int index;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Color(0xff15141a),
      border: Border(top: BorderSide(color: line)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < 5; i++)
          Expanded(
            child: Semantics(
              selected: i == index,
              button: true,
              child: InkWell(
                onTap: () => onSelect(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 9,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _icons[i],
                        color: i == index ? amber : soft,
                        size: 22,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tr(context, _destinations[i]),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: i == index
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: i == index ? amber : soft,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _MiniPlayer extends StatelessWidget {
  const _MiniPlayer(this.session, this.open);
  final ListeningSession session;
  final VoidCallback open;

  @override
  Widget build(BuildContext context) {
    final visual = ListeningVisual.forLayer(session.selectedLayer);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 3, 12, 7),
      child: Material(
        color: const Color(0xff25212a),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: const BorderSide(color: line),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                onVerticalDragEnd: (event) {
                  if ((event.primaryVelocity ?? 0) < -100) open();
                },
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                  leading: ReleaseCover(visual, size: 43, radius: 7),
                  title: Text(
                    tr(
                      context,
                      visual == ListeningVisual.rain
                          ? session.rain.title
                          : visual.title,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    session.sleepEnd == null
                        ? tr(context, visual.subtitle)
                        : countdown(session.remaining),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: soft, fontSize: 12),
                  ),
                  onTap: open,
                ),
              ),
            ),
            IconButton(
              tooltip: tr(context, 'openPlayer'),
              icon: const Icon(Icons.keyboard_arrow_up_rounded),
              onPressed: open,
            ),
            PlayButton(session, small: true, entry: visual),
            const SizedBox(width: 9),
          ],
        ),
      ),
    );
  }
}

class ImmersivePlayer extends StatefulWidget {
  const ImmersivePlayer(this.session, {super.key});
  final ListeningSession session;

  @override
  State<ImmersivePlayer> createState() => _ImmersivePlayerState();
}

class _ImmersivePlayerState extends State<ImmersivePlayer> {
  bool minimal = false;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) {
      final session = widget.session;
      final visual = ListeningVisual.forLayer(session.selectedLayer);
      return Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            Atmosphere(
              visual: visual,
              rain: session.rain,
              animate: session.playing,
            ),
            if (!minimal)
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xbb131016),
                      Color(0xc6151117),
                      Color(0xfa141116),
                    ],
                    stops: [0, .50, 1],
                  ),
                ),
              ),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 4, 10, 2),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: tr(context, 'back'),
                          icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 30,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Expanded(
                          child: Text(
                            tr(context, 'nowPlaying'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: tr(
                            context,
                            minimal ? 'showControls' : 'hideControls',
                          ),
                          icon: Icon(
                            minimal
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () => setState(() => minimal = !minimal),
                        ),
                      ],
                    ),
                  ),
                  if (!minimal)
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, box) {
                          final wide =
                              box.maxWidth >= 760 &&
                              box.maxHeight >= 390 &&
                              MediaQuery.textScalerOf(context).scale(16) < 23;
                          final coverSize =
                              (wide ? box.maxWidth * .34 : box.maxHeight * .43)
                                  .clamp(148.0, 390.0);
                          final cover = DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(19),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x66000000),
                                  blurRadius: 38,
                                  offset: Offset(0, 14),
                                ),
                              ],
                            ),
                            child: ReleaseCover(
                              visual,
                              size: coverSize,
                              radius: 19,
                            ),
                          );
                          final details = ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Eyebrow(
                                  tr(
                                    context,
                                    visual == ListeningVisual.aria
                                        ? 'ariaRelease'
                                        : visual == ListeningVisual.world
                                        ? 'sounds'
                                        : 'fieldRecording',
                                  ),
                                  color: visual.accent,
                                ),
                                const SizedBox(height: 9),
                                Text(
                                  tr(
                                    context,
                                    visual == ListeningVisual.aria
                                        ? 'ariaTitle'
                                        : visual == ListeningVisual.rain
                                        ? session.rain.title
                                        : visual.title,
                                  ),
                                  style: display(wide ? 60 : 42),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  tr(
                                    context,
                                    visual == ListeningVisual.aria
                                        ? 'ariaCredits'
                                        : visual == ListeningVisual.rain
                                        ? session.rain.detail
                                        : visual.subtitle,
                                  ),
                                  style: const TextStyle(
                                    color: soft,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                if (visual.layer != null)
                                  TrackProgress(
                                    session,
                                    key: ValueKey(visual),
                                    accent: visual.accent,
                                  ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 8,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    PlayButton(session, entry: visual),
                                    if (visual.layer != null)
                                      IconButton(
                                        tooltip: tr(context, 'restartTrack'),
                                        onPressed:
                                            session.busy ||
                                                session.duration ==
                                                    Duration.zero
                                            ? null
                                            : () => session.seek(Duration.zero),
                                        icon: const Icon(Icons.replay_rounded),
                                      ),
                                    TimerButton(session),
                                    FavoriteButton(session, entry: visual),
                                    IconButton(
                                      tooltip: tr(context, 'master'),
                                      icon: const Icon(
                                        Icons.volume_up_outlined,
                                      ),
                                      onPressed: () => modal(
                                        context,
                                        ListenableBuilder(
                                          listenable: session,
                                          builder: (context, _) => Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                tr(context, 'master'),
                                                style: display(28),
                                              ),
                                              LevelSlider(
                                                label: tr(context, 'master'),
                                                value: session.master,
                                                onChanged: session.changeMaster,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 13),
                                if (visual == ListeningVisual.world ||
                                    visual == ListeningVisual.rain)
                                  TextButton.icon(
                                    icon: const Icon(
                                      Icons.water_drop_outlined,
                                      size: 19,
                                    ),
                                    label: Text(
                                      tr(context, session.rain.title),
                                    ),
                                    onPressed: () => modal(
                                      context,
                                      ListenableBuilder(
                                        listenable: session,
                                        builder: (context, _) =>
                                            RainEditionPicker(session),
                                      ),
                                    ),
                                  ),
                                TextButton.icon(
                                  label: Text(
                                    tr(
                                      context,
                                      visual == ListeningVisual.world
                                          ? 'openStudio'
                                          : 'returnToMix',
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.tune_rounded,
                                    size: 19,
                                  ),
                                  onPressed: () {
                                    if (visual != ListeningVisual.world) {
                                      session.selectMix();
                                    }
                                    Navigator.pop(context, true);
                                  },
                                ),
                              ],
                            ),
                          );
                          return SingleChildScrollView(
                            padding: EdgeInsets.fromLTRB(
                              wide ? 42 : 24,
                              22,
                              wide ? 42 : 24,
                              32,
                            ),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: (box.maxHeight - 54).clamp(
                                  0.0,
                                  double.infinity,
                                ),
                              ),
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 1120,
                                  ),
                                  child: wide
                                      ? Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            cover,
                                            const SizedBox(width: 48),
                                            Flexible(child: details),
                                          ],
                                        )
                                      : Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Center(child: cover),
                                            const SizedBox(height: 23),
                                            details,
                                          ],
                                        ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    )
                  else
                    Expanded(
                      child: Semantics(
                        button: true,
                        label: tr(context, 'showControls'),
                        child: InkWell(
                          onTap: () => setState(() => minimal = false),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}
