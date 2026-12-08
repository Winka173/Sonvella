import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/last_mix_widget.dart';
import 'package:sonvella/media_transport.dart';
import 'package:sonvella/session.dart';
import 'package:sonvella/strings.dart';
import 'package:sonvella/ui/router.dart';

import 'harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'widget play links are one-shot routes for cold and warm launches',
    () async {
      const parser = PlaceParser();
      Future<Place> parse(String url) =>
          parser.parseRouteInformation(RouteInformation(uri: Uri.parse(url)));

      final place = await parse('sonvella://launcher/widget/play-last-mix');
      expect(place.stage, isTrue);
      expect(place.playLastMix, isTrue);
      expect(parser.restoreRouteInformation(place).uri.path, '/listen');
      expect(
        (await parse('sonvella://elsewhere/widget/play-last-mix')).playLastMix,
        isFalse,
      );
      expect(
        (await parse('sonvella://launcher/widget/play-last-mix/extra'))
            .playLastMix,
        isFalse,
      );
      expect(
        (await parse('sonvella://launcher/widget/play-last-mix?mix=other'))
            .playLastMix,
        isFalse,
      );
      expect((await parse('sonvella://launcher/library')).stage, isFalse);
    },
  );

  test(
    'a widget route invokes play and then becomes the ordinary player route',
    () async {
      var plays = 0;
      final router = PlaceDelegate(
        (_) => const SizedBox.shrink(),
        onPlayLastMix: () async {
          plays++;
          return plays == 1;
        },
      );
      addTearDown(router.dispose);
      const play = Place(Section.library, stage: true, playLastMix: true);
      await router.setInitialRoutePath(play);
      expect(router.place, const Place(Section.library, stage: true));
      await router.setNewRoutePath(router.currentConfiguration);
      expect(plays, 1);
      await router.setNewRoutePath(play);
      expect(router.place, const Place(Section.library));
    },
  );

  test(
    'the widget bridge consumes each queued cold or warm link once',
    () async {
      const play = 'sonvella://launcher/widget/play-last-mix';
      const choose = 'sonvella://launcher/library';
      String? pending = play;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(LastMixWidget.channel, (call) async {
        if (call.method == 'setState') return null;
        expect(call.method, 'takeLaunchLink');
        final link = pending;
        pending = null;
        return link;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(LastMixWidget.channel, null),
      );
      final session = ListeningSession(FakeAudio(), MemoryStore());
      final widget = await LastMixWidget.attach(
        session,
        MemoryStore(),
        en: _en,
        vi: _vi,
      );
      addTearDown(() {
        widget.detach();
        session.dispose();
      });
      final links = <String>[];
      await widget.watchLaunches((uri) async => links.add(uri.toString()));
      expect(links, [play]);
      pending = choose;
      for (var i = 0; i < 2; i++) {
        await messenger.handlePlatformMessage(
          LastMixWidget.channel.name,
          LastMixWidget.channel.codec.encodeMethodCall(
            const MethodCall('launchAvailable'),
          ),
          (_) {},
        );
      }
      expect(links, [play, choose]);
    },
  );

  test(
    'widget publishes only the last played title and actual play state',
    () async {
      final session = ListeningSession(FakeAudio(), MemoryStore());
      final states = <Map<Object?, Object?>>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(LastMixWidget.channel, (call) async {
        expect(call.method, 'setState');
        states.add(call.arguments as Map<Object?, Object?>);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(LastMixWidget.channel, null),
      );
      final widget = await LastMixWidget.attach(
        session,
        MemoryStore(),
        en: _en,
        vi: _vi,
      );
      addTearDown(() {
        widget.detach();
        session.dispose();
      });

      expect(states.last, {'mixName': null, 'playing': false});
      await session.loadMix(SavedMix('Late reading', [.8, .1, .4]));
      await widget.settled;
      expect(states, hasLength(1));
      await session.start();
      await widget.settled;
      expect(states.last, {'mixName': 'Late reading', 'playing': true});
      await SonvellaMediaTransport(session, en: _en, vi: _vi).pause();
      await widget.settled;
      expect(states.last, {'mixName': 'Late reading', 'playing': false});
      await session.loadMix(SavedMix('Unplayed draft', [.1, .2, .3]));
      await widget.settled;
      expect(states.last, {'mixName': 'Late reading', 'playing': false});
      session.clearHistory();
      await widget.settled;
      expect(states.last, {'mixName': null, 'playing': false});
      expect(await widget.play(), isFalse);
    },
  );

  test(
    'a cold widget play restores the exact last mix through the session',
    () async {
      final history = MemoryStore();
      final settings = MemoryStore();
      final previous = ListeningSession(FakeAudio(), settings);
      final first = await LastMixWidget.attach(
        previous,
        history,
        en: _en,
        vi: _vi,
      );
      await previous.loadMix(SavedMix('Late reading', [.8, .1, .4]));
      await previous.start();
      previous.toggleMute(1);
      await previous.pause();
      await previous.loadMix(SavedMix('Unplayed draft', [.1, .2, .3]));
      await previous.flush();
      await first.settled;
      first.detach();
      previous.dispose();

      final next = ListeningSession(FakeAudio(), settings);
      await next.restore();
      final widget = await LastMixWidget.attach(
        next,
        history,
        en: _en,
        vi: _vi,
      );
      addTearDown(() {
        widget.detach();
        next.dispose();
      });
      expect(next.gains, [.1, .2, .3]);
      expect(await widget.play(), isTrue);
      expect(next.playing, isTrue);
      expect(next.gains, [.8, 0, .4]);
      expect(next.loadedMixName, 'Late reading');
    },
  );

  test(
    'legacy single-sound history gets a localized title and resumes',
    () async {
      final settings = MemoryStore();
      final previous = ListeningSession(FakeAudio(), settings);
      previous.changeLocale('vi');
      await previous.listenTo(1);
      await previous.flush();
      previous.dispose();

      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      Map<Object?, Object?>? state;
      messenger.setMockMethodCallHandler(LastMixWidget.channel, (call) async {
        state = call.arguments as Map<Object?, Object?>;
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(LastMixWidget.channel, null),
      );
      final session = ListeningSession(FakeAudio(), settings);
      await session.restore();
      final widget = await LastMixWidget.attach(
        session,
        MemoryStore(),
        en: _en,
        vi: _vi,
      );
      addTearDown(() {
        widget.detach();
        session.dispose();
      });
      expect(state, {'mixName': 'Gió ngoài trời', 'playing': false});
      expect(await widget.play(), isTrue);
      expect(session.selectedLayer, 1);
      expect(session.playing, isTrue);
    },
  );
}

const _en = Strings({'world': 'Rain Observatory', 'air': 'Field wind'});
const _vi = Strings({
  'world': 'Đài thiên văn trong mưa',
  'air': 'Gió ngoài trời',
});
