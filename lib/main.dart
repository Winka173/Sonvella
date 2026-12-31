import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'audio_backend.dart';
import 'content/delivery.dart';
import 'content/downloads_page.dart';
import 'content/noise.dart';
import 'content/shelf.dart';
import 'controls.dart';
import 'design.dart';
import 'media_transport.dart';
import 'now_playing.dart';
import 'player_widgets.dart';
import 'rituals/rituals_view.dart';
import 'scene/art.dart';
import 'session.dart';
import 'strings.dart';
import 'sync/drive_sync.dart';
import 'ui/frame_log.dart';
import 'ui/library.dart';
import 'ui/player.dart';
import 'ui/router.dart';
import 'ui/settings.dart';
import 'ui/first_run.dart';
import 'ui/welcome.dart';
import 'ui/focus_ring.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (frameLogEnabled) startFrameLog();
  LicenseRegistry.addLicense(() async* {
    for (final entry in {
      'Be Vietnam Pro': 'assets/fonts/BeVietnamPro_OFL.txt',
      'Spectral': 'assets/fonts/Spectral_OFL.txt',
      'flutter_soloud native components': 'assets/registry/native_notices.txt',
    }.entries) {
      yield LicenseEntryWithLineBreaks([
        entry.key,
      ], await rootBundle.loadString(entry.value));
    }
  });
  final session = ListeningSession(WorldAudio(), LocalSettings());
  // "Close the app when the timer ends": the sound has already faded out.
  session.onSleepDone = () => unawaited(SystemNavigator.pop());
  // Which per-sound pictures are bundled; the rest show their fallback.
  await Future.wait([session.restore(), ArtShelf.instance.load(rootBundle)]);
  // Home-screen and lock-screen widgets (Android, iOS). Their taps may have
  // started this engine without a window; the bridge runs them once ready.
  PlayerWidgetBridge? widgets;
  final strings = SystemStrings(session);
  if (PlayerWidgetBridge.supported) {
    await strings.start();
    widgets = PlayerWidgetBridge(session, strings: strings);
  }
  // Android binds the service asynchronously. Its connection can lag
  // behind a cold start. The handler publishes current state on attach.
  unawaited(
    initializeMediaTransport(
      session,
      strings,
      artwork: widgets?.cover,
    ).catchError((Object error) {
      debugPrint('Sonvella system media controls unavailable: $error');
    }),
  );
  if (widgets != null) unawaited(widgets.start());
  ContentDelivery? content;
  try {
    content = await StoreContentProvider.open();
  } catch (error) {
    debugPrint('Sonvella content configuration: $error');
  }
  // The film plays once, for a new listener only: not after an update.
  final welcome = !session.returning && !await welcomeSeen();
  final sync = DriveSyncController(
    // Drive brought mixes or settings from another device. The session merges
    // them with what is on screen (levels stay put while sound plays), so a
    // stale screen can never write over them.
    onApplied: (keys) {
      if (keys.contains(syncedKeys.first)) unawaited(session.adoptSynced());
    },
  );
  unawaited(sync.start());
  runApp(
    Sonvella(session: session, content: content, sync: sync, welcome: welcome),
  );
}

class Sonvella extends StatefulWidget {
  const Sonvella({
    super.key,
    required this.session,
    required this.sync,
    this.content,
    this.initialRoute,
    this.welcome = false,
  });
  final ListeningSession session;
  final ContentDelivery? content;

  /// Shows the welcome film before the Library.
  final bool welcome;
  final DriveSyncController sync;

  /// Starts somewhere other than the platform's route (tests, deep links).
  final String? initialRoute;

  @override
  State<Sonvella> createState() => _SonvellaState();
}

class _SonvellaState extends State<Sonvella> with WidgetsBindingObserver {
  String? _locale;
  late final _shelf = widget.content == null
      ? null
      : DownloadShelf(widget.content!);
  late bool _welcome = widget.welcome;
  late final _delegate = PlaceDelegate(
    (delegate) => FirstRun(
      welcoming: _welcome,
      welcome: (_) => WelcomePage(
        packs: widget.content != null,
        onDone: () {
          _welcome = false;
          unawaited(markWelcomeSeen());
          delegate.refresh();
        },
      ),
      home: (_) => Shell(
        widget.session,
        delegate: delegate,
        content: widget.content,
        shelf: _shelf,
        sync: widget.sync,
      ),
    ),
  );
  late final _provider = PlatformRouteInformationProvider(
    initialRouteInformation: RouteInformation(
      uri: Uri.parse(
        widget.initialRoute ??
            WidgetsBinding.instance.platformDispatcher.defaultRouteName,
      ),
    ),
  );

  @override
  void initState() {
    super.initState();
    _locale = widget.session.locale;
    final shelf = _shelf;
    // Downloaded layers in the restored mix are checked against the store;
    // the noise in the app needs none.
    widget.session.downloads = BuiltInSounds(shelf);
    if (shelf != null) unawaited(shelf.refresh());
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
    if (state == AppLifecycleState.resumed) {
      widget.session.checkSleep();
      widget.session.wokeUp();
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(widget.session.flush());
    }
  }

  @override
  void dispose() {
    widget.session.removeListener(_syncLocale);
    WidgetsBinding.instance.removeObserver(this);
    _delegate.dispose();
    _provider.dispose();
    _shelf?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    debugShowCheckedModeBanner: false,
    // Text follows Dynamic Type up to twice the size; past that, titles
    // broke mid-word and fixed bars overflowed (Mac session T11/P11).
    // and the keyboard's place is a visible ring (Mac session M3: Tab
    // moved the focus with nothing to see).
    builder: (context, child) => MediaQuery.withClampedTextScaling(
      maxScaleFactor: 2,
      child: FocusRing(child: child ?? const SizedBox.shrink()),
    ),
    title: 'Sonvella',
    theme: makeTheme(),
    supportedLocales: [for (final code in sonvellaLanguages) localeOf(code)],
    locale: _locale == null ? null : localeOf(_locale!),
    localizationsDelegates: const [
      Strings.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    routerDelegate: _delegate,
    routeInformationParser: const PlaceParser(),
    routeInformationProvider: _provider,
    backButtonDispatcher: RootBackButtonDispatcher(),
  );
}

const _sections = [
  (Section.library, 'library', Icons.library_music_outlined),
  (Section.rituals, 'rituals', Icons.spa_outlined),
  (Section.settings, 'settings', Icons.settings_outlined),
];

class Shell extends StatefulWidget {
  const Shell(
    this.session, {
    super.key,
    required this.delegate,
    required this.sync,
    this.content,
    this.shelf,
  });
  final ListeningSession session;
  final PlaceDelegate delegate;
  final DriveSyncController sync;
  final ContentDelivery? content;
  final DownloadShelf? shelf;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with TickerProviderStateMixin {
  final _panel = GlobalKey<PlayerPanelState>();
  final _pages = GlobalKey<NavigatorState>();
  final _headers = {
    for (final section in Section.values)
      section: FocusNode(canRequestFocus: false),
  };

  // The rail and the section navigator live in different focus scopes.
  // Enter the current page explicitly even after rotation reparents the
  // navigator. A pushed page retains its own traversal.
  KeyEventResult _leaveRail(FocusNode node, KeyEvent event) {
    if (!const SingleActivator(LogicalKeyboardKey.tab)
            .accepts(event, HardwareKeyboard.instance) ||
        _pages.currentState?.canPop() != false)
      return KeyEventResult.ignored;
    final first = _headers[_section]!.traversalDescendants.firstOrNull;
    if (first == null) return KeyEventResult.ignored;
    FocusTraversalPolicy.defaultTraversalRequestFocusCallback(first);
    return KeyEventResult.handled;
  }

  late final _player = AnimationController(
    vsync: this,
    value: widget.delegate.place.stage ? 1 : 0,
  );
  late final _fade = AnimationController(
    vsync: this,
    duration: settle,
    value: 1,
  );
  late Section _section = widget.delegate.place.section;
  Section? _previous;
  bool _precached = false;

  /// Holds the shortcuts. When the focus falls back above the shell (the
  /// pages under an open stage give it up), it returns here, so Esc
  /// and the number keys keep working.
  final _keys = FocusNode(debugLabel: 'shell keys', skipTraversal: true);

  /// While the player's controls are hidden nothing on screen shows a focus,
  /// so Tab or Enter first brings the controls back, with the ring on Close
  /// player (MINH33-sonvella-01).
  KeyEventResult _revealControls(FocusNode node, KeyEvent event) {
    final panel = _panel.currentState;
    if (event is! KeyDownEvent ||
        panel == null ||
        !panel.immersive ||
        !node.hasPrimaryFocus ||
        !const [
          LogicalKeyboardKey.tab,
          LogicalKeyboardKey.enter,
          LogicalKeyboardKey.numpadEnter,
        ].contains(event.logicalKey)) {
      return KeyEventResult.ignored;
    }
    panel.toggleImmersive();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !panel.immersive && _keys.hasPrimaryFocus) {
        _keys.nextFocus();
      }
    });
    return KeyEventResult.handled;
  }

  void _keepKeys() {
    final focus = FocusManager.instance.primaryFocus;
    if (!mounted || focus == null || focus == _keys) return;
    if (_keys.ancestors.contains(focus)) _keys.requestFocus();
  }

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_keepKeys);
    FocusManager.instance.addEarlyKeyEventHandler(_playbackKey);
    session.onPlaybackRequested = _explainPlaybackNotifications;
  }

  void _explainPlaybackNotifications() =>
      unawaited(requestPlaybackNotifications(context));

  KeyEventResult _playbackKey(KeyEvent event) {
    const space = SingleActivator(LogicalKeyboardKey.space);
    if (!space.accepts(event, HardwareKeyboard.instance) ||
        ModalRoute.of(context)?.isCurrent != true) {
      return KeyEventResult.ignored;
    }
    final focused = FocusManager.instance.primaryFocus?.context;
    if (focused?.widget is EditableText ||
        focused?.findAncestorWidgetOfExactType<EditableText>() != null) {
      return KeyEventResult.ignored;
    }
    // A focused button (Mute, Close...) takes Space itself, like
    // Enter; Space plays or pauses only when nothing activatable has focus.
    if (focused != null &&
        Actions.maybeFind<ButtonActivateIntent>(focused) != null) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent && !session.busy) {
      unawaited(session.togglePlayback());
    }
    return KeyEventResult.handled;
  }

  PlaceDelegate get _router => widget.delegate;
  ListeningSession get session => widget.session;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      // The stage and the flight draw these at once; decode them up front.
      for (final path in [artPath, ariaArtPath]) {
        unawaited(precacheImage(AssetImage(path), context));
      }
    }
  }

  @override
  void didUpdateWidget(Shell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != session) {
      oldWidget.session.onPlaybackRequested = null;
      session.onPlaybackRequested = _explainPlaybackNotifications;
    }
    final place = _router.place;
    if (place.section != _section) _show(place.section);
    final panel = _panel.currentState;
    if (panel != null && place.stage != panel.expanded) {
      place.stage ? panel.open() : panel.close();
    }
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_keepKeys);
    FocusManager.instance.removeEarlyKeyEventHandler(_playbackKey);
    session.onPlaybackRequested = null;
    for (final header in _headers.values) {
      header.dispose();
    }
    _keys.dispose();
    _player.dispose();
    _fade.dispose();
    super.dispose();
  }

  void _show(Section next) {
    if (next == _section) return;
    _previous = _section;
    _section = next;
    if (motionOf(context)) {
      _fade.forward(from: 0);
    } else {
      _fade.value = 1;
    }
  }

  void _go(Section section) {
    if (_router.place.stage) _panel.currentState?.close();
    // A page opened beside the navigation gives way to the chosen section.
    _pages.currentState?.popUntil((route) => route.isFirst);
    _router.section(section);
  }

  void _openStage({Rect? from}) => _panel.currentState?.open(from: from);

  void _openEntry(ListeningVisual visual, Rect? from) {
    if (MediaQuery.viewInsetsOf(context).bottom > 0) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
    unawaited(session.listenTo(visual.layer));
    _openStage(from: from);
  }

  /// Downloads is a pushed page: over the shell on a phone, beside the rail
  /// or sidebar (and above the player bar) on a tablet or desktop. What plays
  /// from it keeps playing after it closes, like any bundled sound.
  Future<void> _openDownloads([String? focus]) async {
    final phone = MediaQuery.sizeOf(context).width < 600;
    final navigator = phone
        ? Navigator.of(context)
        : _pages.currentState ?? Navigator.of(context);
    await navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => ScaffoldMessenger(
          child: ContentDownloadsPage(
            widget.content!,
            session,
            focus: focus,
            shelf: widget.shelf,
          ),
        ),
      ),
    );
    await widget.shelf?.refresh();
    await session.refreshDownloadLayers();
  }

  Map<ShortcutActivator, VoidCallback> get _shortcuts {
    final apple =
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.iOS;
    SingleActivator key(LogicalKeyboardKey k) =>
        SingleActivator(k, control: !apple, meta: apple);
    return {
      const SingleActivator(LogicalKeyboardKey.escape): () {
        // A sheet or dialog above the shell closes first, like Back.
        final root = Navigator.of(context, rootNavigator: true);
        if (root.canPop()) {
          unawaited(root.maybePop());
          return;
        }
        final panel = _panel.currentState;
        if (panel == null) return;
        if (panel.immersive) {
          panel.toggleImmersive();
        } else if (panel.expanded) {
          panel.close();
        } else {
          // Esc leaves a page opened beside the navigation.
          unawaited(_pages.currentState?.maybePop());
        }
      },
      const SingleActivator(LogicalKeyboardKey.keyF): () {
        final panel = _panel.currentState;
        if (panel != null && panel.expanded) panel.toggleImmersive();
      },
      key(LogicalKeyboardKey.keyL): _openStage,
      key(LogicalKeyboardKey.digit1): () => _go(Section.library),
      key(LogicalKeyboardKey.digit2): () => _go(Section.rituals),
      key(LogicalKeyboardKey.digit3): () => _go(Section.settings),
    };
  }

  @override
  Widget build(BuildContext context) {
    final shelf = widget.shelf;
    final shell = _shell(context);
    final stageOpen = _router.place.stage;
    return PopScope<void>(
      canPop: !stageOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && stageOpen) _router.stage(false);
      },
      child: shelf == null
          ? shell
          : DownloadsScope(
              shelf: shelf,
              openPack: _openDownloads,
              child: shell,
            ),
    );
  }

  Widget _shell(BuildContext context) => CallbackShortcuts(
    bindings: _shortcuts,
    // Holds the keyboard shortcuts; it is not a Tab stop of its own (Mac
    // M3: one Tab drew nothing, the whole window had the focus).
    child: Focus(
      focusNode: _keys,
      onKeyEvent: _revealControls,
      autofocus: true,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final big = MediaQuery.textScalerOf(context).scale(16) >= 25;
          final phone = w < 600;
          final desktop = w >= 1024 && !big;
          final pad = MediaQuery.paddingOf(context);
          final viewPad = MediaQuery.viewPaddingOf(context);
          final viewInsets = MediaQuery.viewInsetsOf(context);
          final keyboard = viewInsets.bottom > 0;
          final compactLandscape = !phone && !desktop && box.maxHeight < 480;
          final visibleViewPadBottom = (viewPad.bottom - viewInsets.bottom)
              .clamp(0.0, double.infinity)
              .toDouble();
          final systemBottom = pad.bottom > visibleViewPadBottom
              ? pad.bottom
              : visibleViewPadBottom;
          final barH = desktop
              ? 76.0
              : compactLandscape
              ? 50.0
              : 64.0;
          final showNav = phone && !keyboard;
          final navH = showNav ? 64.0 + systemBottom : 0.0;
          final gap = desktop ? 0.0 : 8.0;
          final bottomReserve = keyboard
              ? 0.0
              : (phone ? navH : systemBottom) + gap;
          final contentWidth = w - (phone ? 0 : (desktop ? 232 : 88));
          final stageOpen = _router.place.stage;
          final content = Stack(
            children: [
              Positioned.fill(
                bottom: keyboard ? 0 : barH + bottomReserve,
                // Pages pushed beside the navigation (Downloads, credits,
                // legal text) ride on this navigator; back closes them first
                // unless the stage is open over them.
                // Under an open stage the pages take no Tab (Mac M3: Tab
                // went through the sections hidden behind the stage).
                // Excluded as soon as the stage is half open, not only once
                // it settles: a Tab pressed during the slide landed on a
                // page control behind it and drew no ring (MINH-sonvella-01).
                child: AnimatedBuilder(
                  animation: _player,
                  builder: (context, inner) => ExcludeFocus(
                    excluding: stageOpen || _player.value > .5,
                    child: inner!,
                  ),
                  child: AnimatedBuilder(
                    animation: _player,
                    builder: (context, child) => ExcludeSemantics(
                      excluding: _player.value > .5,
                      child: Offstage(
                        offstage: _player.value == 1,
                        child: child,
                      ),
                    ),
                    child: NavigatorPopHandler(
                      enabled: !stageOpen,
                      onPopWithResult: (_) {
                        if (!stageOpen) {
                          unawaited(_pages.currentState?.maybePop());
                        }
                      },
                      child: Navigator(
                        key: _pages,
                        pages: [
                          MaterialPage<void>(
                            key: const ValueKey('sections'),
                            child: _sectionsView(
                              phone: phone,
                              width: contentWidth,
                            ),
                          ),
                        ],
                        onDidRemovePage: (_) {},
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: Offstage(
                  offstage: keyboard && !stageOpen,
                  child: PlayerPanel(
                    session,
                    key: _panel,
                    progress: _player,
                    onSettled: _router.stage,
                    barHeight: barH,
                    bottomReserve: bottomReserve,
                    barInset: desktop ? 0 : 8,
                    wide: contentWidth >= 900 && !big,
                    desktop: desktop,
                  ),
                ),
              ),
              if (showNav)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: navH,
                  child: AnimatedBuilder(
                    animation: _player,
                    builder: (context, child) => Transform.translate(
                      offset: Offset(0, _player.value * navH),
                      child: ExcludeSemantics(
                        excluding: _player.value > .5,
                        child: Offstage(
                          offstage: _player.value == 1,
                          child: child,
                        ),
                      ),
                    ),
                    child: ExcludeFocus(
                      excluding: stageOpen,
                      child: _BottomNav(
                        current: _section,
                        onSelect: _go,
                        bottom: systemBottom,
                      ),
                    ),
                  ),
                ),
            ],
          );
          return Scaffold(
            body: phone
                ? content
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Like the phone's bottom bar: behind an open player
                      // the rail takes no Tab, so the first ring lands on the
                      // player (MIN-sonvella-01).
                      AnimatedBuilder(
                        animation: _player,
                        builder: (context, child) => ExcludeFocus(
                          excluding: stageOpen || _player.value > .5,
                          child: child!,
                        ),
                        child: _SideNav(
                          current: _section,
                          stage: _router.place.stage,
                          wide: desktop,
                          showListen: desktop,
                          onSelect: _go,
                          onListen: _openStage,
                          onLeaveRail: _leaveRail,
                        ),
                      ),
                      // A route paints its barrier as "blocks the semantics
                      // of everything painted before it", which reached out
                      // of the navigator and silenced the rail. A container
                      // keeps it inside (MINH33-sonvella-02).
                      Expanded(
                        child: Semantics(
                          container: true,
                          explicitChildNodes: true,
                          child: content,
                        ),
                      ),
                    ],
                  ),
          );
        },
      ),
    ),
  );

  Widget _page(Section section, {required bool phone, required double width}) {
    final wide = width >= 900;
    // Library and Settings open a second column from tablet width (the rail
    // leaves 752 px at 840), so a tablet is not a stretched phone.
    // A landscape phone (short, 600+ wide) takes two columns too, so the
    // collection and the kept sounds sit side by side in the little height.
    final shortLandscape = !phone && MediaQuery.sizeOf(context).height < 480;
    final columns =
        (width >= 720 || (shortLandscape && width >= 560)) &&
        MediaQuery.textScalerOf(context).scale(16) < 25;
    final body = switch (section) {
      Section.library => LibraryView(
        session,
        onOpen: _openEntry,
        onOpenStage: _openStage,
        openDownloads: widget.content == null ? null : _openDownloads,
        // A phone on its side keeps the Library one list, rows first.
        wide: columns && !shortLandscape,
        catalog: widget.content?.catalog,
        openPack: widget.content == null ? null : _openDownloads,
      ),
      Section.rituals => RitualsView(
        locale: Localizations.localeOf(context),
        session: session,
        wide: wide,
      ),
      Section.settings => SettingsView(
        session,
        sync: widget.sync,
        openDownloads: widget.content == null ? null : _openDownloads,
        wide: columns,
      ),
    };
    final side = phone ? 16.0 : 32.0;
    final title = Semantics(
      header: true,
      child: Text(
        tr(context, section.name),
        style: display(phone ? 30 : (shortLandscape ? 24 : 34)),
      ),
    );
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        key: PageStorageKey(section),
        padding: EdgeInsets.fromLTRB(
          side,
          phone ? 8 : (shortLandscape ? 2 : 28),
          side,
          32,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // One header: the section's name beside the sleep timer (the
                // brand bar above it on phones cost a second header).
                Row(
                  children: [
                    Expanded(child: title),
                    Focus(
                      focusNode: _headers[section],
                      canRequestFocus: false,
                      child: TimerButton(session),
                    ),
                  ],
                ),
                SizedBox(height: phone ? 12 : (shortLandscape ? 2 : 24)),
                body,
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Sections fade through each other; all three keep their state.
  Widget _sectionsView({required bool phone, required double width}) {
    final enter = CurvedAnimation(
      parent: _fade,
      curve: const Interval(.3, 1, curve: Curves.easeOut),
    );
    final leave = CurvedAnimation(
      parent: _fade,
      curve: const Interval(0, .3, curve: Curves.easeIn),
    );
    // Built once per shell build; the fade reuses the same widgets per frame.
    final pages = {
      for (final (section, _, _) in _sections)
        section: _page(section, phone: phone, width: width),
    };
    return AnimatedBuilder(
      animation: _fade,
      builder: (context, _) {
        final fading = _fade.isAnimating;
        return Stack(
          fit: StackFit.expand,
          children: [
            for (final (section, _, _) in _sections)
              KeyedSubtree(
                key: ValueKey(section),
                child: Offstage(
                  offstage:
                      section != _section && !(fading && section == _previous),
                  child: TickerMode(
                    enabled: section == _section,
                    // Offstage keeps a section's controls in the Tab order;
                    // only the shown section takes the focus (Mac M3: Tab
                    // stayed on three timer buttons drawn at one place).
                    child: ExcludeFocus(
                      excluding: section != _section,
                      child: IgnorePointer(
                        ignoring: section != _section,
                        child: FadeTransition(
                          opacity: section == _section
                              ? enter
                              : ReverseAnimation(leave),
                          child: SlideTransition(
                            position: Tween(
                              begin: Offset(0, section == _section ? .012 : 0),
                              end: Offset.zero,
                            ).animate(enter),
                            child: pages[section]!,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.current,
    required this.onSelect,
    required this.bottom,
  });
  final Section current;
  final ValueChanged<Section> onSelect;
  final double bottom;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: background,
    child: Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Row(
        children: [
          for (final (section, key, icon) in _sections)
            Expanded(
              child: _NavItem(
                label: tr(context, key),
                icon: icon,
                selected: section == current,
                onTap: () => onSelect(section),
                vertical: true,
              ),
            ),
        ],
      ),
    ),
  );
}

/// Navigation recedes: the active item brightens on a neutral pill.
class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.vertical = false,
  });
  final String label;
  final IconData icon;
  final bool selected, vertical;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? paper : soft;
    final glyph = AnimatedContainer(
      duration: timed(context, settle),
      curve: ease,
      width: vertical ? 56 : 28,
      height: 30,
      decoration: ShapeDecoration(
        color: selected && vertical ? raised : Colors.transparent,
        shape: const StadiumBorder(),
      ),
      child: Icon(icon, size: 21, color: color),
    );
    final text = AnimatedDefaultTextStyle(
      duration: timed(context, quick),
      style: TextStyle(
        fontFamily: sans,
        fontFamilyFallback: scriptFallback,
        fontSize: vertical ? 12 : 15,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        color: color,
      ),
      // Navigation labels stay readable but bounded: at the largest Dynamic
      // Type they overran the rail and the bar (Mac session T11/P11); the
      // label is also the button's spoken name.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        // Under the icon there is no room to spare, so a longer word (Vietnamese
        // "Nếp nghe") shrinks a little instead of losing its end.
        child: vertical
            ? FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, maxLines: 1, softWrap: false),
              )
            : Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: vertical
            ? SizedBox(
                height: 64,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [glyph, const SizedBox(height: 4), text],
                ),
              )
            : AnimatedContainer(
                duration: timed(context, settle),
                curve: ease,
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: selected ? raised : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    glyph,
                    const SizedBox(width: 8),
                    Expanded(child: text),
                  ],
                ),
              ),
      ),
    );
  }
}

/// Tablet rail (labels under icons) or desktop sidebar (labels beside).
class _SideNav extends StatelessWidget {
  const _SideNav({
    required this.current,
    required this.stage,
    required this.wide,
    required this.showListen,
    required this.onSelect,
    required this.onListen,
    required this.onLeaveRail,
  });
  final Section current;
  final bool stage, wide, showListen;
  final ValueChanged<Section> onSelect;
  final VoidCallback onListen;
  final FocusOnKeyEventCallback onLeaveRail;

  @override
  Widget build(BuildContext context) {
    // The same three destinations as the phone bar; the player bar opens
    // the stage. The desktop sidebar keeps its Listen row.
    final items = [
      if (showListen)
        _NavItem(
          label: tr(context, 'listenNav'),
          icon: Icons.graphic_eq_rounded,
          selected: stage,
          vertical: !wide,
          onTap: onListen,
        ),
      for (final (section, key, icon) in _sections)
        _NavItem(
          label: tr(context, key),
          icon: icon,
          selected: !stage && section == current,
          vertical: !wide,
          onTap: () => onSelect(section),
        ),
    ];
    return SafeArea(
      right: false,
      child: SizedBox(
        width: wide ? 232 : 88,
        child: CustomScrollView(
          primary: false,
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  wide ? 16 : 8,
                  24,
                  wide ? 16 : 8,
                  16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(left: wide ? 8 : 0, bottom: 28),
                      child: Align(
                        alignment: wide
                            ? AlignmentDirectional.centerStart
                            : Alignment.center,
                        child: Brand(size: wide ? 26 : 30, name: wide),
                      ),
                    ),
                    for (final item in items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: item == items.last
                            ? Focus(
                                canRequestFocus: false,
                                onKeyEvent: onLeaveRail,
                                child: item,
                              )
                            : item,
                      ),
                    const Spacer(),
                    if (wide)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Text(
                          tr(context, 'offline'),
                          style: const TextStyle(fontSize: 12, color: faint),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
