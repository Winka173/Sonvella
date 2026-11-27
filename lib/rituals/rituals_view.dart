import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../design.dart';
import '../session.dart';
import 'timeline.dart';

const _focusKey = 'sonvella.rituals.v1';
const _tags = ['reading', 'writing', 'coding', 'study'];

class RitualsView extends StatefulWidget {
  const RitualsView({super.key, required this.locale, required this.session});
  final Locale locale;
  final ListeningSession session;

  @override
  State<RitualsView> createState() => _RitualsState();
}

class _RitualsState extends State<RitualsView> with WidgetsBindingObserver {
  final _storage = SharedPreferencesAsync();
  Future<void> _writes = Future.value();
  late Future<Map<String, dynamic>> _strings;
  Practice _mode = Practice.focus;
  DateTime? _started;
  Timer? _ticker;
  var _work = 25, _rest = 5, _longRest = 15, _length = 3, _journeyMinutes = 9;
  var _distractions = 0, _elapsed = 0, _lastApplied = -1;
  var _box = false, _ready = false, _starting = false, _ownedPlayback = false;
  var _storageError = false;
  var _tag = 'reading';
  String? _message;
  List<double> _initial = [];
  final _history = <Map<String, dynamic>>[];
  FocusPlan get _plan => FocusPlan(_work * 60, _rest * 60, _longRest * 60);
  ObservatoryJourney get _journey => ObservatoryJourney(_journeyMinutes * 60);

  @override
  void initState() {
    super.initState();
    _loadStrings();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_restore());
  }

  void _loadStrings() {
    final lang = widget.locale.languageCode == 'vi' ? 'vi' : 'en';
    _strings = rootBundle
        .loadString('assets/l10n/rituals_$lang.json')
        .then((text) => jsonDecode(text) as Map<String, dynamic>);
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
    if (_mode == Practice.journey) {
      _ownedPlayback = !widget.session.playing;
      _initial = List.of(widget.session.gains);
      await widget.session.listenTo(null);
      if (!mounted) return;
      if (!widget.session.playing || widget.session.selectedLayer != null) {
        setState(() {
          _starting = false;
          _message = 'unavailable';
        });
        return;
      }
    }
    setState(() {
      _started = DateTime.now().toUtc();
      _starting = false;
      _distractions = 0;
      _elapsed = 0;
      _lastApplied = -1;
    });
    if (_mode == Practice.focus) _save();
    _startClock();
  }

  int get _duration => switch (_mode) {
    Practice.focus => _plan.duration,
    Practice.breathe => _length * 60,
    Practice.journey => _journey.duration,
  };

  void _tick() {
    final start = _started;
    if (start == null) return;
    final elapsed = elapsedAt(start, DateTime.now());
    if (elapsed >= _duration) {
      _finish(completed: true);
      return;
    }
    if (_mode == Practice.journey) {
      if (!widget.session.playing || widget.session.selectedLayer != null) {
        _finish();
        return;
      }
      if (_lastApplied != elapsed) {
        final next = _journey.gains(elapsed, _initial);
        if (!_sameLevels(widget.session.gains, next)) {
          widget.session.applyJourneyGains(next);
        }
        _lastApplied = elapsed;
      }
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
      final worked = _plan.workCompleted(elapsedAt(start, DateTime.now()));
      if (worked > 0) {
        _history.insert(0, {
          'at': start.toIso8601String(),
          'seconds': worked,
          'count': _distractions,
          'tag': _tag,
        });
        if (_history.length > 40) _history.removeLast();
      }
    }
    if (_mode == Practice.journey) {
      if (_ownedPlayback &&
          widget.session.playing &&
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

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: _strings,
    builder: (context, snapshot) {
      if (!snapshot.hasData || !_ready) {
        return const Center(child: CircularProgressIndicator());
      }
      final words = snapshot.data!;
      String t(String key) => words[key] as String;
      String number(int n, String key) => t(key).replaceAll('{n}', '$n');
      String clock(int n) =>
          '${n ~/ 60}:${(n % 60).toString().padLeft(2, '0')}';
      final text = Theme.of(context).textTheme;
      final running = _started != null;
      final locked = running || _starting;
      final cards = ['focus', 'breathe', 'journey'];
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
        Practice.journey => t('stage${_journey.stage(_elapsed) + 1}'),
      };

      Widget minutes(
        String label,
        int value,
        int limit,
        ValueChanged<int> change,
      ) => Semantics(
        container: true,
        label: t(label),
        child: DropdownMenu<int>(
          label: Text(t(label)),
          initialSelection: value,
          width: 184,
          menuHeight: 280,
          requestFocusOnTap: false,
          dropdownMenuEntries: [
            for (var n = 1; n <= limit; n++)
              DropdownMenuEntry(value: n, label: number(n, 'minutes')),
          ],
          onSelected: (value) {
            if (value != null) {
              setState(() => change(value));
              _save();
            }
          },
        ),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final mode in Practice.values)
                ChoiceChip(
                  label: Text(t(cards[mode.index])),
                  selected: _mode == mode,
                  onSelected: locked
                      ? null
                      : (_) => setState(() {
                          _mode = mode;
                          _message = null;
                        }),
                ),
            ],
          ),
          const SizedBox(height: 26),
          Text(
            t(['focusTitle', 'calmTitle', 'journeyTitle'][_mode.index]),
            style: display(32),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Text(
              t(['focusIntro', 'calmIntro', 'journeyIntro'][_mode.index]),
              style: text.bodyLarge,
            ),
          ),
          const SizedBox(height: 24),
          if (!running && _mode == Practice.focus) ...[
            Wrap(
              spacing: 12,
              runSpacing: 14,
              children: [
                minutes('work', _work, 120, (v) => _work = v),
                minutes('rest', _rest, 60, (v) => _rest = v),
                minutes('longRest', _longRest, 60, (v) => _longRest = v),
              ],
            ),
            const SizedBox(height: 16),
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
          if (!running && _mode == Practice.breathe) ...[
            Wrap(
              spacing: 8,
              children: [
                for (final box in [false, true])
                  ChoiceChip(
                    label: Text(t(box ? 'box' : 'gentle')),
                    selected: _box == box,
                    onSelected: (_) => setState(() => _box = box),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            minutes('length', _length, 30, (v) => _length = v),
          ],
          if (!running && _mode == Practice.journey) ...[
            for (var i = 1; i <= 3; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${clock((i - 1) * _journey.duration ~/ 3)}    ${t('stage$i')}',
                ),
              ),
            const SizedBox(height: 12),
            minutes('length', _journeyMinutes, 60, (v) => _journeyMinutes = v),
            const SizedBox(height: 12),
            Text(t('restore')),
          ],
          if (running) ...[
            Semantics(
              liveRegion: true,
              child: Text(status, style: text.headlineSmall),
            ),
            const SizedBox(height: 8),
            Text(
              clock(
                _mode == Practice.focus
                    ? focus.remaining
                    : _duration - _elapsed,
              ),
              style: text.displayMedium,
            ),
            const SizedBox(height: 14),
            LinearProgressIndicator(value: _elapsed / _duration),
            if (_mode == Practice.focus) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: () {
                      setState(() => _distractions++);
                      _save();
                    },
                    child: Text(t('distraction')),
                  ),
                  Text(number(_distractions, 'count')),
                ],
              ),
            ],
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _starting
                ? null
                : running
                ? () => _finish()
                : _start,
            icon: Icon(running ? Icons.stop_rounded : Icons.play_arrow_rounded),
            label: Text(
              t(
                running
                    ? (_mode == Practice.journey ? 'endJourney' : 'stop')
                    : ['startFocus', 'startCalm', 'startJourney'][_mode.index],
              ),
            ),
          ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Semantics(liveRegion: true, child: Text(t(_message!))),
            ),
          if (_storageError) Text(t('storage')),
          if (_mode == Practice.focus && _history.isNotEmpty) ...[
            const SizedBox(height: 28),
            Text(t('history'), style: text.titleLarge),
            for (final row in _history.take(5))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${t(row['tag'])} · ${MaterialLocalizations.of(context).formatShortDate(DateTime.parse(row['at']).toLocal())}',
                ),
                subtitle: Text(
                  number(
                    row['count'],
                    'historyRow',
                  ).replaceAll('{time}', clock(row['seconds'])),
                ),
              ),
            TextButton(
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
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(t('clear')),
                      ),
                    ],
                  ),
                );
                if (clear == true && mounted) {
                  setState(_history.clear);
                  _save();
                }
              },
              child: Text(t('clear')),
            ),
          ],
        ],
      );
    },
  );
}
