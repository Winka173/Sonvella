import 'dart:async';
import 'dart:convert';
import 'dart:io';

// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/audio_transport.dart';
import 'package:sonvella/now_playing.dart';
import 'package:sonvella/player_widgets.dart';
import 'package:sonvella/rain_edition.dart';
import 'package:sonvella/scene/art.dart';
import 'package:sonvella/session.dart';
import 'package:sonvella/strings.dart';

class _Settings implements SettingsStore {
  String? data;
  @override
  Future<String?> read() async => data;
  @override
  Future<void> write(String value) async => data = value;
}

class _Audio implements AudioBackend {
  /// Holds `resume` open while set, so the session stays loading.
  Completer<void>? gate;
  bool fail = false;

  @override
  Future<void> resume(
    void Function({bool temporary}) interrupted, [
    void Function()? interruptionEnded,
  ]) async {
    if (fail) throw StateError('no output');
    await gate?.future;
  }

  @override
  Future<void> pause({bool keepFocus = false}) async {}
  @override
  Future<void> close() async {}
  @override
  Future<void> useRain(RainEdition edition) async {}
  @override
  void setLayer(int index, double gain) {}
  @override
  void setMaster(double gain) {}
  @override
  void setSheltered(bool sheltered) {}
  @override
  Duration position(int index) => Duration.zero;
  @override
  Duration duration(int index) => Duration.zero;
  @override
  void seek(int index, Duration position) {}
}

/// The native side of the channel: records pushes, hands out queued taps.
class _Native {
  _Native(this.channel) {
    listen();
  }

  void listen() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          switch (call.method) {
            case 'update':
              updates.add(
                jsonDecode((call.arguments as Map)['state'] as String)
                    as Map<String, Object?>,
              );
              return null;
            case 'cover':
              covers.add((call.arguments as Map)['key'] as String);
              return '/data/cover-${covers.length}.png';
            case 'take':
              final taken = [...queue];
              queue.clear();
              return taken;
          }
          return null;
        });
  }

  final MethodChannel channel;
  final updates = <Map<String, Object?>>[];
  final covers = <String>[];
  final queue = <Object?>[];

  /// The native side announcing new taps, as `PlayerWidgets.kt` does.
  Future<void> wake() async {
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(const MethodCall('wake')),
          (_) {},
        );
  }

  void close() => TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .setMockMethodCallHandler(channel, null);
}

Strings _load(String locale) => Strings(
  Map<String, String>.from(
    jsonDecode(File('assets/l10n/$locale.json').readAsStringSync()) as Map,
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final en = _load('en');
  final vi = _load('vi');
  var clock = DateTime(2026, 11, 29, 22);

  late _Audio audio;
  late ListeningSession session;

  setUp(() {
    clock = DateTime(2026, 11, 29, 22);
    audio = _Audio();
    session = ListeningSession(audio, _Settings(), now: () => clock)
      ..changeLocale('en');
  });
  tearDown(() => session.dispose());

  group('state', () {
    test('a new listener sees the empty widget with three starters', () {
      final state = widgetStateOf(session, en);
      expect(state.status, 'empty');
      expect(state.playing, isFalse);
      expect(state.coverKey, isNull);
      expect(state.picks.map((p) => p.id), [
        'entry:world',
        'entry:0',
        'entry:1',
      ]);
      expect(state.picks.every((p) => p.title.isNotEmpty), isTrue);
      expect(state.toJson()['sleepEnd'], 0);
    });

    test('playing, paused, loading and error follow the session', () async {
      await session.listenTo(2);
      var state = widgetStateOf(session, en);
      expect(state.status, 'playing');
      expect(state.title, en['ariaTitle']);
      expect(state.detail, en['ariaCredits']);
      expect(state.coverKey, isNotNull);
      expect(state.toJson()['playing'], isTrue);

      await session.pause();
      state = widgetStateOf(session, en);
      expect(state.status, 'paused');
      expect(state.coverKey, isNotNull, reason: 'paused keeps its picture');

      audio.gate = Completer();
      final starting = session.start();
      await Future<void>.delayed(Duration.zero);
      expect(widgetStateOf(session, en).status, 'loading');
      expect(widgetStateOf(session, en).playing, isTrue);
      audio.gate!.complete();
      await starting;
      expect(widgetStateOf(session, en).status, 'playing');

      await session.pause();
      audio.fail = true;
      await session.start();
      expect(session.issue, 'playError');
      expect(widgetStateOf(session, en).status, 'error');
    });

    test('the sleep timer counts whole minutes, rounded up', () {
      session.setSleep(const Duration(minutes: 30));
      var state = widgetStateOf(session, en);
      expect(state.sleepLeft, 30);
      expect(state.sleepLength, const Duration(minutes: 30).inMilliseconds);
      expect(state.sleepEnd, session.sleepEnd!.millisecondsSinceEpoch);

      clock = clock.add(const Duration(minutes: 1, seconds: 1));
      expect(widgetStateOf(session, en).sleepLeft, 29);
      clock = clock.add(const Duration(minutes: 28, seconds: 58));
      expect(widgetStateOf(session, en).sleepLeft, 1);

      session.setSleep(null);
      state = widgetStateOf(session, en);
      expect(state.sleepLeft, isNull);
      expect(state.toJson()['sleepLength'], 0);
    });

    test('labels come from the listener’s language', () {
      final state = widgetStateOf(session, vi);
      for (final key in widgetLabelKeys.keys) {
        expect(state.labels[key], isNotEmpty, reason: key);
      }
      expect(state.labels['left'], vi['widgetLeft']);
      expect(state.labels['left'], contains('{n}'));
    });
  });

  group('quick starts', () {
    test('favourite entries come before the starters, never twice', () {
      session
        ..toggleFavorite(2)
        ..toggleFavorite(0);
      expect(quickStarts(session, en).map((p) => p.id), [
        'entry:0',
        'entry:2',
        'entry:world',
      ]);
    });

    test('saved mixes come first, newest first, always three', () {
      session
        ..saveMix('Study')
        ..saveMix('Night');
      final picks = quickStarts(session, en);
      expect(picks.map((p) => p.id), ['mix:Night', 'mix:Study', 'entry:world']);
      expect(picks.first.detail, en['widgetSavedMix']);

      session
        ..saveMix('Rain')
        ..saveMix('Late');
      expect(quickStarts(session, en).map((p) => p.id), [
        'mix:Late',
        'mix:Rain',
        'mix:Night',
      ]);
    });
  });

  group('bridge', () {
    late _Native native;
    late int renders;

    late SystemStrings strings;

    setUp(() async {
      strings = SystemStrings(
        session,
        load: (locale) async => _load(languageFile(locale)),
      );
      await strings.start();
    });
    tearDown(() => strings.dispose());

    PlayerWidgetBridge bridge() {
      renders = 0;
      final channel = MethodChannel('test/widgets-${DateTime.now().hashCode}');
      native = _Native(channel);
      addTearDown(native.close);
      return PlayerWidgetBridge(
        session,
        strings: strings,
        channel: channel,
        renderCover: (ArtChoice art) async {
          renders++;
          return Uint8List.fromList([1, 2, 3]);
        },
      );
    }

    test('pushes once per 400 ms and skips unchanged state', () {
      fakeAsync((async) {
        final widgets = bridge();
        unawaited(widgets.start());
        async.flushMicrotasks();
        expect(native.updates, hasLength(1));
        expect(native.updates.single['status'], 'empty');

        for (var i = 0; i < 5; i++) {
          session.toggleFavorite(i.isEven ? 1 : null);
          async.elapse(const Duration(milliseconds: 50));
        }
        expect(native.updates, hasLength(1), reason: 'still throttled');
        async.elapse(const Duration(milliseconds: 200));
        expect(native.updates, hasLength(2));
        expect(
          (native.updates.last['picks'] as List).first,
          containsPair('id', 'entry:1'),
        );

        // A change that alters nothing drawn is never sent.
        session.changeLocale('en');
        async.elapse(const Duration(milliseconds: 500));
        expect(native.updates, hasLength(2));

        session.changeLocale('vi');
        async.elapse(const Duration(milliseconds: 400));
        expect(native.updates, hasLength(3));
        expect(
          (native.updates.last['labels'] as Map)['play'],
          vi['widgetPlay'],
        );
        widgets.dispose();
        session.changeLocale('en');
        async.elapse(const Duration(seconds: 1));
        expect(native.updates, hasLength(3), reason: 'disposed');
      });
    });

    test('the sleep timer pushes once a minute, not every second', () {
      fakeAsync((async) {
        final widgets = bridge();
        unawaited(widgets.start());
        async.flushMicrotasks();
        session.setSleep(const Duration(minutes: 3));
        async.elapse(const Duration(milliseconds: 400));
        final count = native.updates.length;
        expect(native.updates.last['sleepLeft'], 3);
        for (var i = 0; i < 59; i++) {
          clock = clock.add(const Duration(seconds: 1));
          async.elapse(const Duration(seconds: 1));
        }
        expect(native.updates, hasLength(count));
        clock = clock.add(const Duration(seconds: 2));
        async.elapse(const Duration(seconds: 2));
        expect(native.updates.last['sleepLeft'], 2);
        widgets.dispose();
      });
    });

    test('draws each cover once and shares the file', () async {
      final widgets = bridge();
      await widgets.start();
      expect(renders, 0, reason: 'nothing has played yet');
      expect(native.updates.single['cover'], '');

      await session.listenTo(2);
      await widgets.push();
      expect(renders, 1);
      expect(native.covers, hasLength(1));
      expect(native.updates.last['cover'], '/data/cover-1.png');
      expect(widgets.cover.value, '/data/cover-1.png');

      await session.pause();
      await widgets.push();
      await session.start();
      await widgets.push();
      expect(renders, 1, reason: 'same picture, same file');
      expect(native.updates.last['status'], 'playing');
      expect(native.updates.last['coverKey'], native.covers.single);
      widgets.dispose();
    });

    test('runs queued taps from take and on wake', () async {
      final widgets = bridge();
      native.queue.addAll(['toggle', 'sleep:45', 42, 'bogus']);
      await widgets.start();
      expect(session.wantsPlayback, isTrue);
      expect(session.sleepLength, const Duration(minutes: 45));

      native.queue.addAll(['pause', 'sleep:off']);
      await native.wake();
      await widgets.drain();
      expect(session.playing, isFalse);
      expect(session.sleepEnd, isNull);
      widgets.dispose();
    });

    test('a saved mix keeps its name after a restart', () async {
      final settings = _Settings();
      final first = ListeningSession(_Audio(), settings, now: () => clock)
        ..changeLocale('en')
        ..changeGain(0, .33)
        ..saveMix('Bravo');
      await first.flush();
      final again = ListeningSession(_Audio(), settings, now: () => clock);
      await again.restore();
      expect(again.playingMix?.name, 'Bravo');
      expect(widgetStateOf(again, en).title, 'Bravo');
      again.changeGain(0, .5);
      expect(again.playingMix, isNull);
      first.dispose();
      again.dispose();
    });

    test(
      'of mixes with the same levels the one played keeps its name',
      () async {
        final settings = _Settings();
        final first = ListeningSession(_Audio(), settings, now: () => clock)
          ..changeGain(0, .33)
          ..saveMix('One')
          ..saveMix('Two')
          ..saveMix('Three');
        await first.loadMix(first.mixes.first);
        await first.flush();
        final again = ListeningSession(_Audio(), settings, now: () => clock);
        await again.restore();
        expect(again.playingMix?.name, 'One');
        first.dispose();
        again.dispose();
      },
    );

    test('follows every language of the app at once, right to left too', () {
      fakeAsync((async) {
        final widgets = bridge();
        unawaited(widgets.start());
        async.flushMicrotasks();
        for (final code in sonvellaLanguages.skip(1)) {
          session.changeLocale(code);
          async.elapse(const Duration(milliseconds: 400));
          final sent = native.updates.last;
          final words = _load(code);
          expect((sent['labels'] as Map)['quick'], words['widgetQuick']);
          expect(
            (sent['picks'] as List).first,
            containsPair('title', words['world']),
          );
          expect(sent['rtl'], code == 'ar' || code == 'ur', reason: code);
        }
        widgets.dispose();
      });
    });

    test('an engine the system started alone: the first tap plays', () async {
      session.saveMix('Night');
      await session.start();
      await session.pause();
      final widgets = bridge();
      native.close();
      await widgets.start();
      expect(native.updates, isEmpty);

      // The tap opens the channel and announces itself.
      native.listen();
      native.queue.add('toggle');
      await native.wake();
      await widgets.drain();
      await widgets.push();
      expect(session.wantsPlayback, isTrue);
      expect(native.covers, isNotEmpty);
      expect(native.updates.last['status'], isNot('paused'));
      expect(native.updates.last['cover'], startsWith('/data/cover-'));
      widgets.dispose();
    });

    test('actions: sleep bounds, picks and stale mixes', () async {
      final widgets = bridge();
      await widgets.handle('sleep:0');
      await widgets.handle('sleep:721');
      await widgets.handle('sleep:-5');
      await widgets.handle('sleep:1000');
      expect(session.sleepEnd, isNull);
      await widgets.handle('sleep:15');
      expect(session.sleepEnd, isNull, reason: 'nothing plays');
      await session.start();
      await widgets.handle('sleep:720');
      expect(session.sleepLength, const Duration(minutes: 720));
      await widgets.handle('sleep:off');
      expect(session.sleepEnd, isNull);

      await session.pause();
      await widgets.handle('pick:mix:Gone');
      expect(session.wantsPlayback, isFalse, reason: 'stale mix does nothing');

      await widgets.handle('pick:entry:1');
      expect(session.selectedLayer, 1);
      expect(session.playing, isTrue);

      await widgets.handle('pick:entry:3');
      expect(session.selectedLayer, 1, reason: 'out of range');

      await widgets.handle('pick:entry:world');
      expect(session.selectedLayer, isNull);
      expect(session.playing, isTrue);

      session.saveMix('Night');
      await widgets.handle('pause');
      await widgets.handle('pick:mix:Night');
      expect(session.playing, isTrue);

      await widgets.handle('toggle');
      expect(session.playing, isFalse);
      await widgets.handle('play');
      expect(session.playing, isTrue);
      widgets.dispose();
    });
  });
}
