import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../content/shelf.dart';
import '../design.dart';
import '../scene/art.dart';
import '../scene/scene_view.dart';
import '../ui/common.dart';
import '../ui/motion.dart';
import '../ui/whole_words.dart';
import '../session.dart';
import 'timeline.dart';
import '../strings.dart';

const _focusKey = 'sonvella.rituals.v1';
const _tags = ['reading', 'writing', 'coding', 'study'];

/// Tests set this to say whether Premium is open, without a store.
bool? debugOwnJourneyPremium;

/// Stands in for the clock in a test.
@visibleForTesting
DateTime Function()? debugRitualNow;
DateTime _now() => (debugRitualNow ?? DateTime.now)();

class RitualsView extends StatefulWidget {
  const RitualsView({
    super.key,
    required this.locale,
    required this.session,
    this.wide = false,
  });
  final Locale locale;
  final ListeningSession session;
  final bool wide;

  @override
  State<RitualsView> createState() => _RitualsState();
}

class _RitualsState extends State<RitualsView> with WidgetsBindingObserver {
  final _storage = SharedPreferencesAsync();
  Future<void> _writes = Future.value();
  late Future<Map<String, dynamic>> _strings;
  Practice _mode = Practice.focus;
  DateTime? _started;
  DateTime? _journeyPausedAt;
  Timer? _ticker;
  var _work = 25, _rest = 5, _longRest = 15, _length = 3, _journeyMinutes = 9;
  var _distractions = 0, _elapsed = 0, _lastApplied = -1;
  var _box = false, _ready = false, _starting = false, _ownedPlayback = false;
  var _storageError = false;
  var _tag = 'reading';
  String? _message;
  List<double> _initial = [];
  final _history = <Map<String, dynamic>>[];

  /// When the history was last cleared (UTC ISO). Drive sync drops rows that
  /// ended before it on every device; a row missing on one side never does.
  String? _cleared;
  FocusPlan get _plan => FocusPlan(_work * 60, _rest * 60, _longRest * 60);
  ObservatoryJourney get _journey => ObservatoryJourney(_journeyMinutes * 60);

  /// The listener's own journey (Premium) and whether it is the one chosen.
  OwnJourney? _own;
  var _useOwn = false;
  bool get _ownChosen => _useOwn && _own != null;

  /// Each step's levels from its saved mix; null when a mix is gone.
  List<List<double>>? get _ownLevels {
    final own = _own;
    if (own == null) return null;
    final byName = {for (final m in widget.session.mixes) m.name: m};
    final levels = <List<double>>[];
    for (final step in own.steps) {
      final mix = byName[step.mix];
      if (mix == null) return null;
      levels.add(mix.levels);
    }
    return levels;
  }

  @override
  void initState() {
    super.initState();
    _loadStrings();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_restore());
  }

  void _loadStrings() {
    Future<Map<String, dynamic>> read(String code) => rootBundle
        .loadString('assets/l10n/rituals_$code.json')
        .then((text) => jsonDecode(text) as Map<String, dynamic>);
    final code = languageFile(widget.locale);
    // English fills whatever a language's file lacks.
    _strings = code == 'en'
        ? read('en')
        : Future.wait([
            read('en'),
            read(code).catchError((_) => <String, dynamic>{}),
          ]).then((both) => {...both[0], ...both[1]});
  }

  @override
  void didUpdateWidget(RitualsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.locale != widget.locale) _loadStrings();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _started != null) _tick();
  }

  Future<void> _restore() async {
    try {
      final raw = await _storage.getString(_focusKey);
      if (!mounted) return;
      if (raw != null) {
        if (raw.length > 65536) throw const FormatException();
        final saved = jsonDecode(raw) as Map<String, dynamic>;
        if (saved['v'] != 1) throw const FormatException();
        int readInt(String key, int low, int high) {
          final value = saved[key];
          if (value is! int || value < low || value > high) {
            throw const FormatException();
          }
          return value;
        }

        final work = readInt('work', 1, 120);
        final rest = readInt('rest', 1, 60);
        final longRest = readInt('longRest', 1, 60);
        final count = readInt('distractions', 0, 1000000);
        final tag = saved['tag'];
        final history = saved['history'];
        if (!_tags.contains(tag) || history is! List || history.length > 40) {
          throw const FormatException();
        }
        final rows = <Map<String, dynamic>>[];
        for (final row in history) {
          if (row is! Map<String, dynamic> ||
              !_tags.contains(row['tag']) ||
              row['seconds'] is! int ||
              (row['seconds'] as int) < 0 ||
              row['count'] is! int ||
              row['at'] is! String ||
              DateTime.tryParse(row['at'] as String) == null) {
            throw const FormatException();
          }
          rows.add(row);
        }
        final start = saved['start'] == null
            ? null
            : DateTime.parse(saved['start'] as String).toUtc();
        _work = work;
        _rest = rest;
        _longRest = longRest;
        _tag = tag as String;
        _distractions = count;
        _history.addAll(rows);
        _own = OwnJourney.parse(saved['own']);
        _useOwn = saved['useOwn'] == true && _own != null;
        final cleared = saved['cleared'];
        _cleared = cleared is String && DateTime.tryParse(cleared) != null
            ? cleared
            : null;
        _started = start;
        if (_started != null) _startClock();
      }
    } catch (_) {
      _storageError = true;
    }
    if (mounted) setState(() => _ready = true);
  }

  void _save() {
    final snapshot = jsonEncode({
      'v': 1,
      'work': _work,
      'rest': _rest,
      'longRest': _longRest,
      'tag': _tag,
      'distractions': _distractions,
      'start': _mode == Practice.focus ? _started?.toIso8601String() : null,
      'history': _history,
      'cleared': ?_cleared,
      'own': ?_own?.toJson(),
      if (_useOwn) 'useOwn': true,
    });
    _writes = _writes.then((_) async {
      try {
        await _storage.setString(_focusKey, snapshot);
        if (mounted && _storageError) setState(() => _storageError = false);
      } catch (_) {
        if (mounted) setState(() => _storageError = true);
      }
    });
  }

  void _startClock() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
    _tick();
  }

  Future<void> _start() async {
    if (_started != null || _starting || !_ready) return;
    setState(() {
      _starting = true;
      _message = null;
    });
    if (_mode == Practice.journey && _ownChosen) {
      if (_ownLevels == null) {
        setState(() => _message = 'ownMissingMix');
        return;
      }
      if (!await _premium()) return;
      if (!mounted) return;
    }
    if (_mode == Practice.journey) {
      _ownedPlayback = !widget.session.playing;
      _initial = List.of(widget.session.gains);
      await widget.session.listenTo(null);
      if (!mounted) return;
      if (!(widget.session.playing || widget.session.playPending) ||
          widget.session.selectedLayer != null) {
        setState(() {
          _starting = false;
          _message = 'unavailable';
        });
        return;
      }
    }
    setState(() {
      _started = _now().toUtc();
      _starting = false;
      _distractions = 0;
      _elapsed = 0;
      _lastApplied = -1;
    });
    if (_mode == Practice.focus) _save();
    if (_mode == Practice.journey) {
      widget.session.addListener(_trackPause);
      _trackPause(); // A call may still hold the sound.
    }
    _startClock();
    unawaited(_showStop());
  }

  /// The stop button, for [_showStop].
  final _actions = GlobalKey();

  /// Started, the page grows: the time left and the picture push the button
  /// that stops it under the player bar. It is brought back into view.
  Future<void> _showStop() async {
    await Future<void>.delayed(
      timed(context, settle) + const Duration(milliseconds: 40),
    );
    final button = _actions.currentContext;
    if (!mounted || _started == null || button == null || !button.mounted) {
      return;
    }
    final box = button.findRenderObject();
    final position = Scrollable.maybeOf(button)?.position;
    if (box is! RenderBox || !box.hasSize || position == null) return;
    // What the player bar and the sections cover at the bottom.
    final under =
        box.localToGlobal(Offset(0, box.size.height)).dy -
        (MediaQuery.sizeOf(context).height - 190);
    if (under <= 0) return;
    final to = math.min(position.pixels + under, position.maxScrollExtent);
    final glide = timed(context, settle);
    if (glide == Duration.zero) {
      position.jumpTo(to);
    } else {
      await position.animateTo(to, duration: glide, curve: ease);
    }
  }

  int get _duration => switch (_mode) {
    Practice.focus => _plan.duration,
    Practice.breathe => _length * 60,
    Practice.journey => _ownChosen ? _own!.duration : _journey.duration,
  };

  // Playback can pause in either player or in the system media controls.
  // Shift the origin on resume so time spent paused never advances a stage.
  void _trackPause() {
    final start = _started;
    if (start == null) return;
    final paused = _journeyPausedAt;
    if (!widget.session.playing) {
      _journeyPausedAt ??= _now().toUtc();
    } else if (paused != null) {
      _started = start.add(_now().toUtc().difference(paused));
      _journeyPausedAt = null;
    }
  }

  void _tick() {
    final start = _started;
    if (start == null) return;
    if (_mode == Practice.journey) {
      if (widget.session.selectedLayer != null ||
          widget.session.sleepFinished ||
          (_lastApplied >= 0 && !widget.session.hasJourneyGains)) {
        _finish();
        return;
      }
      if (_journeyPausedAt != null) return;
    }
    final elapsed = elapsedAt(start, _now());
    if (elapsed >= _duration) {
      _finish(completed: true);
      return;
    }
    if (_mode == Practice.journey) {
      if (_lastApplied != elapsed) {
        final levels = _ownChosen ? _ownLevels : null;
        if (_ownChosen && levels == null) {
          _finish();
          return;
        }
        final next = levels != null
            ? _own!.gains(elapsed, _initial, levels)
            : _journey.gains(elapsed, _initial);
        if (!widget.session.hasJourneyGains ||
            !_sameLevels(widget.session.gains, next)) {
          widget.session.applyJourneyGains(next);
        }
        _lastApplied = elapsed;
      }
    }
    if (_mode == Practice.focus && elapsed != _elapsed) {
      // A focus period or a break has just ended: a light tap in the hand
      // (the bar glows with it).
      final before = _plan.position(_elapsed), after = _plan.position(elapsed);
      if (before.onBreak != after.onBreak && _elapsed > 0) touch(strong: true);
    }
    if (elapsed != _elapsed) setState(() => _elapsed = elapsed);
  }

  bool _sameLevels(List<double> a, List<double> b) =>
      a.length == b.length &&
      List.generate(
        a.length,
        (i) => (a[i] - b[i]).abs() < .00001,
      ).every((same) => same);

  void _finish({bool completed = false}) {
    final start = _started;
    if (start == null) return;
    _ticker?.cancel();
    if (_mode == Practice.focus) {
      final worked = _plan.workCompleted(elapsedAt(start, _now()));
      if (worked > 0) {
        _history.insert(0, {
          'at': start.toIso8601String(),
          'seconds': worked,
          'count': _distractions,
          'tag': _tag,
          'done': _now().toUtc().toIso8601String(),
        });
        if (_history.length > 40) _history.removeLast();
      }
    }
    if (_mode == Practice.journey) {
      widget.session.removeListener(_trackPause);
      _journeyPausedAt = null;
      // A sleep timer that still runs decides when the sound ends: the
      // journey stopped it minutes early (MINH33-sonvella-03).
      if (_ownedPlayback &&
          !(completed && widget.session.sleepEnd != null) &&
          widget.session.hasJourneyGains &&
          (widget.session.playing || widget.session.waitingToResume) &&
          widget.session.selectedLayer == null) {
        unawaited(widget.session.pause());
      }
      widget.session.applyJourneyGains(null);
    }
    setState(() {
      _started = null;
      _elapsed = 0;
      _message = completed ? 'finish' : null;
    });
    if (_mode == Practice.focus) _save();
  }

  /// Own journeys are Premium. Free listeners are told so and offered the
  /// collections page, where Premium is bought.
  Future<bool> _premium() async {
    if (debugOwnJourneyPremium case final forced?) {
      if (forced) return true;
    } else {
      final shelf = DownloadsScope.maybeOf(context)?.shelf;
      if (shelf != null && await shelf.premium()) return true;
    }
    if (!mounted) return false;
    final words = await _strings;
    if (!mounted) return false;
    final scope = DownloadsScope.maybeOf(context);
    final open = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(words['ownPremiumTitle'] as String),
        content: Text(words['ownPremiumBody'] as String),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(tr(dialog, 'cancel')),
          ),
          if (scope != null)
            FilledButton(
              key: const ValueKey('own-journey-premium'),
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(words['ownPremiumOpen'] as String),
            ),
        ],
      ),
    );
    if (open == true) scope?.openPack(null);
    return false;
  }

  /// Makes or changes the own journey: 2 to 4 saved mixes, minutes each.
  Future<void> _editOwn(
    String Function(String) t,
    String Function(int, String) number,
  ) async {
    final mixes = [for (final m in widget.session.mixes) m.name];
    if (mixes.isEmpty) {
      setState(() => _message = 'ownNeedsMix');
      return;
    }
    if (!await _premium() || !mounted) return;
    final steps = <JourneyStep>[
      ...?_own?.steps.where((s) => mixes.contains(s.mix)),
    ];
    while (steps.length < OwnJourney.minSteps) {
      steps.add((mix: mixes[steps.length % mixes.length], minutes: 10));
    }
    final result = await showModalBottomSheet<List<JourneyStep>?>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, set) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(t('ownJourney'), style: display(24)),
                const SizedBox(height: 6),
                Text(t('ownIntro'), style: const TextStyle(color: soft)),
                const SizedBox(height: 12),
                for (final (i, step) in steps.indexed) ...[
                  Row(
                    children: [
                      Text(
                        '${i + 1}.',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButton<String>(
                          key: ValueKey('own-step-$i'),
                          isExpanded: true,
                          value: step.mix,
                          items: [
                            for (final name in mixes)
                              DropdownMenuItem(value: name, child: Text(name)),
                          ],
                          onChanged: (name) => set(
                            () => steps[i] = (
                              mix: name ?? step.mix,
                              minutes: step.minutes,
                            ),
                          ),
                        ),
                      ),
                      if (steps.length > OwnJourney.minSteps)
                        IconButton(
                          tooltip: t('ownRemoveStep'),
                          onPressed: () => set(() => steps.removeAt(i)),
                          icon: const Icon(Icons.close_rounded),
                        ),
                    ],
                  ),
                  _Stepper(
                    label: t('ownMinutes'),
                    value: step.minutes,
                    limit: OwnJourney.maxMinutes,
                    format: (n) => number(n, 'minutes'),
                    onChanged: (v) =>
                        set(() => steps[i] = (mix: step.mix, minutes: v)),
                  ),
                  const SizedBox(height: 8),
                ],
                if (steps.length < OwnJourney.maxSteps)
                  TextButton.icon(
                    key: const ValueKey('own-step-add'),
                    onPressed: () => set(
                      () => steps.add((
                        mix: mixes[steps.length % mixes.length],
                        minutes: 10,
                      )),
                    ),
                    icon: const Icon(Icons.add_rounded),
                    label: Text(t('ownAddStep')),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (_own != null)
                      TextButton(
                        onPressed: () => Navigator.pop(sheet, <JourneyStep>[]),
                        child: Text(
                          t('ownDelete'),
                          style: const TextStyle(color: negative),
                        ),
                      ),
                    const Spacer(),
                    FilledButton(
                      key: const ValueKey('own-journey-save'),
                      onPressed: () => Navigator.pop(sheet, [...steps]),
                      child: Text(t('ownSave')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _own = result.isEmpty ? null : OwnJourney(result);
      _useOwn = _own != null;
      _message = null;
    });
    _save();
  }

  @override
  void dispose() {
    widget.session.removeListener(_trackPause);
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: _strings,
    builder: (context, snapshot) {
      if (!snapshot.hasData || !_ready) {
        return const SizedBox(
          height: 120,
          child: Center(
            child: SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      }
      final words = snapshot.data!;
      String t(String key) => words[key] as String;
      String number(int n, String key) => t(key).replaceAll('{n}', '$n');
      String clock(int n) =>
          '${n ~/ 60}:${(n % 60).toString().padLeft(2, '0')}';
      final running = _started != null;
      final locked = running || _starting;
      final focus = _plan.position(_elapsed);
      final beat = _box ? _elapsed % 16 : _elapsed % 10;
      final cue = _box
          ? ['inhale', 'hold', 'exhale', 'hold'][beat ~/ 4]
          : (beat < 4 ? 'inhale' : 'exhale');
      final status = switch (_mode) {
        Practice.focus => number(
          focus.round,
          focus.onBreak ? 'breaking' : 'working',
        ),
        Practice.breathe => t(cue),
        Practice.journey =>
          _ownChosen
              ? _own!.steps[_own!.stage(_elapsed)].mix
              : t('stage${_journey.stage(_elapsed) + 1}'),
      };

      Widget stepper(
        String label,
        int value,
        int limit,
        ValueChanged<int> change,
      ) => _Stepper(
        label: t(label),
        value: value,
        limit: limit,
        format: (n) => number(n, 'minutes'),
        onChanged: (v) {
          setState(() => change(v));
          _save();
        },
      );

      final setup = switch (_mode) {
        Practice.focus => [
          stepper('work', _work, 120, (v) => _work = v),
          stepper('rest', _rest, 60, (v) => _rest = v),
          stepper('longRest', _longRest, 60, (v) => _longRest = v),
          const SizedBox(height: 16),
          Text(t('tag'), style: const TextStyle(fontSize: 13, color: soft)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final key in _tags)
                ChoiceChip(
                  label: Text(t(key)),
                  selected: _tag == key,
                  onSelected: (_) {
                    setState(() => _tag = key);
                    _save();
                  },
                ),
            ],
          ),
        ],
        Practice.breathe => [
          Text(t('pattern'), style: const TextStyle(fontSize: 13, color: soft)),
          const SizedBox(height: 8),
          Segmented<bool>(
            value: _box,
            options: [(false, t('gentle')), (true, t('box'))],
            onChanged: (box) => setState(() => _box = box),
          ),
          const SizedBox(height: 8),
          stepper('length', _length, 30, (v) => _length = v),
        ],
        Practice.journey => [
          if (_own != null) ...[
            Segmented<bool>(
              value: _ownChosen,
              options: [(false, t('observatory')), (true, t('ownJourney'))],
              onChanged: (own) {
                setState(() => _useOwn = own);
                _save();
              },
            ),
            const SizedBox(height: 12),
          ],
          if (_ownChosen) ...[
            for (final (i, step) in _own!.steps.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '${i + 1}. ${step.mix} · ${number(step.minutes, 'minutes')}',
                  style: const TextStyle(fontSize: 15),
                ),
              ),
            const SizedBox(height: 4),
            OutlinedButton.icon(
              key: const ValueKey('own-journey-edit'),
              onPressed: () => _editOwn(t, number),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: Text(t('ownEdit')),
            ),
          ] else ...[
            stepper('length', _journeyMinutes, 60, (v) => _journeyMinutes = v),
            const SizedBox(height: 4),
            Text(
              t('restore'),
              style: const TextStyle(fontSize: 13, color: soft),
            ),
            if (_own == null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const ValueKey('own-journey-make'),
                onPressed: () => _editOwn(t, number),
                icon: const Icon(Icons.route_outlined, size: 18),
                label: Text(t('ownMake')),
              ),
            ],
          ],
        ],
      };

      final figure = switch (_mode) {
        Practice.focus => _PeriodGlow(
          period: running ? focus.round * 2 + (focus.onBreak ? 1 : 0) : 0,
          child: _PlanBar(
            plan: _plan,
            elapsed: running ? _elapsed : null,
            start: number(0, 'minutes'),
            end: number(_plan.duration ~/ 60, 'minutes'),
          ),
        ),
        Practice.breathe => Center(
          child: _BreathOrb(
            running: running,
            box: _box,
            elapsed: _elapsed,
            cue: running ? t(cue) : null,
          ),
        ),
        Practice.journey when _ownChosen => _StageBar(
          names: [for (final s in _own!.steps) s.mix],
          times: [
            for (var i = 0; i < _own!.steps.length; i++)
              clock(_own!.startOf(i)),
          ],
          flex: [for (final s in _own!.steps) s.minutes],
          stage: running ? _own!.stage(_elapsed) : null,
          progress: running ? _elapsed / _own!.duration : null,
        ),
        Practice.journey => _StageBar(
          names: [for (var i = 1; i <= 3; i++) t('stage$i')],
          times: [
            for (var i = 0; i < 3; i++) clock(i * _journey.duration ~/ 3),
          ],
          stage: running ? _journey.stage(_elapsed) : null,
          progress: running ? _elapsed / _journey.duration : null,
        ),
      };

      final live = running
          ? <Widget>[
              Semantics(
                liveRegion: true,
                child: AnimatedSwitcher(
                  duration: timed(context, settle),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: AlignmentDirectional.topStart,
                    children: [...previous, ?current],
                  ),
                  child: Text(
                    status,
                    key: ValueKey(status),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Text(
                clock(
                  _mode == Practice.focus
                      ? focus.remaining
                      : _duration - _elapsed,
                ),
                style: const TextStyle(
                  fontSize: 46,
                  fontWeight: FontWeight.w300,
                  height: 1.15,
                  fontFeatures: figures,
                ),
              ),
              const SizedBox(height: 16),
            ]
          : const <Widget>[];

      final actions = Wrap(
        key: _actions,
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilledButton.icon(
            onPressed: _starting
                ? null
                : running
                ? () => _finish()
                : _start,
            icon: Icon(running ? Icons.stop_rounded : Icons.play_arrow_rounded),
            label: WholeWords(
              t(
                running
                    ? (_mode == Practice.journey ? 'endJourney' : 'stop')
                    : ['startFocus', 'startCalm', 'startJourney'][_mode.index],
              ),
            ),
          ),
          if (running && _mode == Practice.focus) ...[
            OutlinedButton(
              onPressed: () {
                setState(() => _distractions++);
                _save();
              },
              child: Text(t('distraction')),
            ),
            Text(
              number(_distractions, 'count'),
              style: const TextStyle(color: soft, fontFeatures: figures),
            ),
          ],
        ],
      );

      final notes = [
        if (_message != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _message == 'unavailable' && widget.session.playbackFailed
                    ? tr(context, widget.session.issue!)
                    : t(_message!),
                style: TextStyle(color: _message == 'finish' ? mint : negative),
              ),
            ),
          ),
        if (_storageError)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(t('storage'), style: const TextStyle(color: negative)),
          ),
      ];

      // The answer first: what this practice is, how long is left, start or
      // stop. Adjusting comes after, and redraws the plan above it live.
      // Each practice has its own picture; a running journey shows its stage.
      final slot = switch (_mode) {
        Practice.focus => ArtSlot.ritualFocus,
        Practice.breathe => ArtSlot.ritualBreathe,
        Practice.journey =>
          running && !_ownChosen
              ? ArtSlot.journeyStages[_journey.stage(_elapsed)]
              : ArtSlot.ritualJourney,
      };
      final moon = MediaQuery.sizeOf(context).width < 360 ? 72.0 : 96.0;
      List<Widget> practiceBody({required bool withFigure}) => [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WholeWords(
                    t(['focusTitle', 'calmTitle', 'journeyTitle'][_mode.index]),
                    style: display(26),
                  ),
                  const SizedBox(height: 6),
                  WholeWords(
                    t(['focusIntro', 'calmIntro', 'journeyIntro'][_mode.index]),
                    style: const TextStyle(fontSize: 15, color: soft),
                  ),
                ],
              ),
            ),
            // Large text needs the picture's place for its words.
            if (widget.wide ||
                MediaQuery.textScalerOf(context).scale(16) <= 22) ...[
              const SizedBox(width: 16),
              SizedBox.square(
                dimension: moon,
                child: ClipOval(
                  child: ScenePicture(
                    art: ArtShelf.instance.resolve(slot),
                    drift: running,
                    cacheWidth:
                        (moon * MediaQuery.devicePixelRatioOf(context) * 2)
                            .round(),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 20),
        ...live,
        if (withFigure) ...[figure, const SizedBox(height: 20)],
        actions,
        ...notes,
        if (!running) ...[
          const SizedBox(height: 20),
          const Divider(),
          const SizedBox(height: 12),
          ...setup,
        ],
      ];

      Widget panel(List<Widget> children) => Panel(
        padding: const EdgeInsets.all(20),
        child: AnimatedSize(
          duration: timed(context, settle),
          curve: ease,
          alignment: Alignment.topCenter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      );

      final history = _mode == Practice.focus && _history.isNotEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHead(
                  t('history'),
                  trailing: TextButton(
                    onPressed: () async {
                      final clear = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text(t('clearConfirm')),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: Text(t('cancel')),
                            ),
                            TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor: negative,
                              ),
                              onPressed: () => Navigator.pop(context, true),
                              child: Text(t('clear')),
                            ),
                          ],
                        ),
                      );
                      if (clear == true && mounted) {
                        _cleared = _now().toUtc().toIso8601String();
                        setState(_history.clear);
                        _save();
                      }
                    },
                    child: Text(t('clear')),
                  ),
                ),
                for (final row in _history.take(5))
                  _HistoryRow(
                    title:
                        '${t(row['tag'])} · ${MaterialLocalizations.of(context).formatShortDate(DateTime.parse(row['at']).toLocal())}',
                    detail: number(row['count'], 'count'),
                    figure: clock(row['seconds']),
                  ),
              ],
            )
          : null;

      final segmented = ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Segmented<Practice>(
          value: _mode,
          enabled: !locked,
          options: [
            for (final mode in Practice.values)
              (mode, t(['focus', 'breathe', 'journey'][mode.index])),
          ],
          onChanged: (mode) => setState(() {
            _mode = mode;
            _message = null;
          }),
        ),
      );

      if (!widget.wide) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            segmented,
            const SizedBox(height: 20),
            panel(practiceBody(withFigure: true)),
            if (history != null) ...[const SizedBox(height: 32), history],
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(alignment: AlignmentDirectional.centerStart, child: segmented),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: panel(practiceBody(withFigure: false))),
              const SizedBox(width: 24),
              SizedBox(
                width: 400,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    panel([figure]),
                    if (_mode == Practice.focus) ...[
                      const SizedBox(height: 28),
                      history ??
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SectionHead(t('history')),
                              Text(
                                t('asideNote'),
                                style: const TextStyle(color: soft),
                              ),
                            ],
                          ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      );
    },
  );
}

/// A minutes value with large − and + targets, read as an adjustable value.
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.value,
    required this.limit,
    required this.format,
    required this.onChanged,
  });
  final String label;
  final int value, limit;
  final String Function(int n) format;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    void step(int by) {
      final next = (value + by).clamp(1, limit);
      if (next != value) onChanged(next);
    }

    final text = Text(label, style: const TextStyle(fontSize: 15));
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(
          tooltip: '−',
          onPressed: value > 1 ? () => step(-1) : null,
          icon: const Icon(Icons.remove_rounded, size: 20),
        ),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 76),
            // Large text grows past the minimum: keep it off the circles.
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                format(value),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  fontFeatures: figures,
                ),
              ),
            ),
          ),
        ),
        IconButton.outlined(
          tooltip: '+',
          onPressed: value < limit ? () => step(1) : null,
          icon: const Icon(Icons.add_rounded, size: 20),
        ),
      ],
    );

    return Semantics(
      label: label,
      value: format(value),
      increasedValue: value < limit ? format(value + 1) : null,
      decreasedValue: value > 1 ? format(value - 1) : null,
      onIncrease: value < limit ? () => step(1) : null,
      onDecrease: value > 1 ? () => step(-1) : null,
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, box) =>
              MediaQuery.textScalerOf(context).scale(15) >= 23 ||
                  box.maxWidth < 240
              ? Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [text, controls],
                  ),
                )
              : ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Row(
                    children: [
                      Expanded(child: text),
                      controls,
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

/// The focus plan as it will run: four focus blocks, the breaks between, and
/// the long break, at their real proportions. Running, it fills to now.
class _PlanBar extends StatelessWidget {
  const _PlanBar({
    required this.plan,
    required this.elapsed,
    required this.start,
    required this.end,
  });
  final FocusPlan plan;
  final int? elapsed;
  final String start, end;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 14,
          child: CustomPaint(
            painter: _PlanPainter(
              plan,
              elapsed,
              mirrored: Directionality.of(context) == TextDirection.rtl,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(start, style: _tick),
            Text(end, style: _tick),
          ],
        ),
      ],
    ),
  );
}

const _tick = TextStyle(fontSize: 12, color: soft, fontFeatures: figures);

class _PlanPainter extends CustomPainter {
  _PlanPainter(this.plan, this.elapsed, {this.mirrored = false});
  final FocusPlan plan;
  final int? elapsed;

  /// Runs from the right, as its labels do.
  final bool mirrored;

  @override
  void paint(Canvas canvas, Size size) {
    if (mirrored) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final parts = <(int, bool)>[
      for (var round = 1; round <= 4; round++) ...[
        (plan.work, true),
        (round == 4 ? plan.longRest : plan.rest, false),
      ],
    ];
    const gap = 3.0;
    final usable = size.width - gap * (parts.length - 1);
    var x = 0.0, cursor = 0;
    final now = elapsed;
    for (final (seconds, work) in parts) {
      final w = usable * seconds / plan.duration;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, 2, w, size.height - 4),
        const Radius.circular(4),
      );
      final base = work ? amber : const Color(0xff4a4550);
      final done = now != null && now >= cursor + seconds;
      final paint = Paint()
        ..color = now == null || done ? base : base.withValues(alpha: .35);
      canvas.drawRRect(rect, paint);
      if (now != null && now > cursor && now < cursor + seconds) {
        final fill = w * (now - cursor) / seconds;
        canvas.save();
        canvas.clipRect(Rect.fromLTWH(x, 0, fill, size.height));
        canvas.drawRRect(rect, Paint()..color = base);
        canvas.restore();
        canvas.drawRect(
          Rect.fromLTWH(x + fill - 1, 0, 2, size.height),
          Paint()..color = paper,
        );
      }
      x += w + gap;
      cursor += seconds;
    }
  }

  @override
  bool shouldRepaint(_PlanPainter old) =>
      old.elapsed != elapsed ||
      old.mirrored != mirrored ||
      old.plan.work != plan.work ||
      old.plan.rest != plan.rest ||
      old.plan.longRest != plan.longRest;
}

/// The journey's three stages on one axis, with where the session is now.
class _StageBar extends StatelessWidget {
  const _StageBar({
    required this.names,
    required this.times,
    required this.stage,
    required this.progress,
    this.flex,
  });
  final List<String> names, times;

  /// Each stage's share of the bar (its minutes); equal when null.
  final List<int>? flex;
  final int? stage;
  final double? progress;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(
        height: 14,
        child: LayoutBuilder(
          builder: (context, box) => Stack(
            children: [
              Row(
                children: [
                  for (var i = 0; i < names.length; i++) ...[
                    if (i > 0) const SizedBox(width: 3),
                    Expanded(
                      flex: flex?[i] ?? 1,
                      child: AnimatedContainer(
                        duration: timed(context, travel),
                        curve: ease,
                        margin: const EdgeInsets.symmetric(vertical: 2),
                        decoration: BoxDecoration(
                          color: stage == null || stage == i
                              ? mint
                              : mint.withValues(alpha: stage! > i ? .7 : .25),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (progress != null)
                PositionedDirectional(
                  start: (box.maxWidth * progress!.clamp(0.0, 1.0)) - 1,
                  top: 0,
                  bottom: 0,
                  width: 2,
                  child: const ColoredBox(color: paper),
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 8),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < names.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              flex: flex?[i] ?? 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(times[i], style: _tick),
                  Text(
                    names[i],
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: stage == i ? FontWeight.w600 : null,
                      color: stage == null || stage == i ? paper : soft,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ],
  );
}

/// The breathing cue as a circle that fills on the in-breath and empties on
/// the out-breath, timed to the real phase boundary. Static on reduced motion.
class _BreathOrb extends StatefulWidget {
  const _BreathOrb({
    required this.running,
    required this.box,
    required this.elapsed,
    required this.cue,
  });
  final bool running, box;
  final int elapsed;
  final String? cue;

  @override
  State<_BreathOrb> createState() => _BreathOrbState();
}

class _BreathOrbState extends State<_BreathOrb>
    with SingleTickerProviderStateMixin {
  late final _scale = AnimationController(vsync: this, value: .55);
  int? _phase;

  // (phase index, seconds left in the phase, target scale)
  (int, int, double) _now() {
    if (widget.box) {
      final beat = widget.elapsed % 16;
      final phase = beat ~/ 4;
      return (phase, 4 - beat % 4, const [1.0, 1.0, .55, .55][phase]);
    }
    final beat = widget.elapsed % 10;
    return beat < 4 ? (0, 4 - beat, 1.0) : (1, 10 - beat, .55);
  }

  @override
  void didUpdateWidget(_BreathOrb old) {
    super.didUpdateWidget(old);
    if (!widget.running) {
      _phase = null;
      if (_scale.value != .55) {
        _scale.animateTo(.55, duration: timed(context, settle));
      }
      return;
    }
    final (phase, left, target) = _now();
    final cycle = widget.elapsed ~/ (widget.box ? 16 : 10);
    final key = cycle * 4 + phase;
    if (key == _phase) return;
    _phase = key;
    if (!motionOf(context)) {
      _scale.value = target;
      return;
    }
    _scale.animateTo(
      target,
      duration: Duration(seconds: math.max(1, left)),
      curve: Curves.easeInOutSine,
    );
  }

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 200,
    child: Stack(
      alignment: Alignment.center,
      children: [
        AnimatedContainer(
          duration: timed(context, settle),
          width: 200,
          height: 200,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: raised,
            // A faint ring marks the full breath the orb will grow to.
            border: Border.all(
              color: mint.withValues(alpha: widget.running ? 0 : .35),
              width: 1.5,
            ),
          ),
        ),
        RepaintBoundary(
          child: ScaleTransition(
            scale: _scale,
            child: Container(
              width: 196,
              height: 196,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: mint.withValues(alpha: .28),
              ),
            ),
          ),
        ),
        if (widget.cue case final cue?)
          AnimatedSwitcher(
            duration: timed(context, settle),
            child: Text(
              cue,
              key: ValueKey(cue),
              textAlign: TextAlign.center,
              style: display(widget.running ? 24 : 20)
                  .copyWith(color: widget.running ? paper : soft),
            ),
          ),
      ],
    ),
  );
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.title,
    required this.detail,
    required this.figure,
  });
  final String title, detail, figure;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 15)),
              const SizedBox(height: 2),
              Text(detail, style: const TextStyle(fontSize: 13, color: soft)),
            ],
          ),
        ),
        Text(
          figure,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            fontFeatures: figures,
          ),
        ),
      ],
    ),
  );
}

/// When a focus period or a break ends, the plan bar glows once in mint
/// and settles, felt with a light tap. Still on reduced motion.
class _PeriodGlow extends StatefulWidget {
  const _PeriodGlow({required this.period, required this.child});

  /// Changes each time a period ends (0 when nothing runs).
  final int period;
  final Widget child;

  @override
  State<_PeriodGlow> createState() => _PeriodGlowState();
}

class _PeriodGlowState extends State<_PeriodGlow>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
    value: 1,
  );

  @override
  void didUpdateWidget(_PeriodGlow old) {
    super.didUpdateWidget(old);
    if (old.period != 0 &&
        widget.period != 0 &&
        old.period != widget.period &&
        motionOf(context)) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (context, child) {
      final glow = math.sin(_c.value * math.pi);
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            if (glow > .01)
              BoxShadow(
                color: mint.withValues(alpha: .35 * glow),
                blurRadius: 18 * glow,
                spreadRadius: 2 * glow,
              ),
          ],
        ),
        child: child,
      );
    },
  );
}
