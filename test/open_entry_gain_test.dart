import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/audio_transport.dart';
import 'package:sonvella/rain_edition.dart';
import 'package:sonvella/session.dart';

import 'harness.dart';

/// Records the level each layer was last given, as the real backend
/// would hold it once audible.
class _Levels extends FakeAudio {
  final levels = <int, double>{};
  final log = <String>[];
  bool audible = false;
  @override
  Future<void> resume(void Function() interrupted) async {
    audible = true;
    log.add('resume');
  }

  @override
  Future<void> pause() async {
    audible = false;
    log.add('pause');
  }

  @override
  void setLayer(int index, double gain) {
    levels[index] = gain;
    log.add('layer $index $gain');
  }
}

void main() {
  for (final playing in [true, false]) {
    for (final layer in [0, 1, 2]) {
      test('opening entry $layer while ${playing ? 'playing' : 'stopped'} '
          'keeps the mix', () async {
        final audio = _Levels();
        final session = ListeningSession(audio, MemoryStore());
        if (playing) {
          await session.start();
          await session.listenTo(null);
        }
        audio.log.clear();
        await session.listenTo(layer);
        expect(session.playing, isTrue);
        // Owner decision (30/11): opening an entry keeps the mix, so the
        // rain and every other layer play at their mix level.
        for (var i = 0; i < defaultGains.length; i++) {
          expect(session.heardLevel(i), defaultGains[i], reason: 'layer $i');
        }
        expect(audio.levels[0], defaultGains[0], reason: 'rain stays heard');
      });
    }
  }
}
