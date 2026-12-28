import '../downloaded_layers.dart';
import '../rain_edition.dart';
import '../session.dart';

/// One finished night: a name, a picture and a mix of recordings the app
/// already has. The built-in rain, wind and piano play from the first
/// second; [downloads] come from the noise in the app or from store packs.
///
/// Levels follow each file's measured loudness (`assets/registry/audio.json`);
/// the wind recording is about 7 dB quieter than the rest.
///
/// To add a scene: a row here, `assets/art/scene_<id>.webp`, and its
/// `scene<Key>` and `scene<Key>Detail` texts. Up to four downloads a scene,
/// from as few packs as possible: a listener waits for each one.
/// `test/sound_scenes_test.dart` checks the ids against the release plan and
/// that [premium] says what the packs say.
class SoundScene {
  const SoundScene(
    this.id,
    this._key, {
    this.premium = false,
    this.rain,
    this.rainLevel = 0,
    this.wind = 0,
    this.piano = 0,
    this.sheltered = false,
    this.downloads = const [],
  });

  final String id;
  final String _key;
  final bool premium;
  final RainEdition? rain;
  final double rainLevel, wind, piano;
  final bool sheltered;
  final List<MixDownload> downloads;

  String get titleKey => 'scene$_key';
  String get detailKey => 'scene${_key}Detail';
  String get art => 'assets/art/scene_$id.webp';

  /// Its id among favourites, beside the recordings' catalog ids.
  String get entryId => 'scene-$id';

  SavedMix get mix => SavedMix(
    id,
    [rainLevel, wind, piano],
    rain: rain,
    sheltered: sheltered,
    downloads: downloads,
  );

  static SoundScene? byId(Object? id) =>
      soundScenes.where((scene) => scene.id == id).firstOrNull;
  static SoundScene? byEntry(String id) =>
      soundScenes.where((scene) => scene.entryId == id).firstOrNull;
}

/// In shelf order. The first two need no download at all.
const soundScenes = [
  SoundScene(
    'attic_rain',
    'Attic',
    rain: RainEdition.roof,
    rainLevel: .72,
    wind: .36,
  ),
  SoundScene(
    'piano_window',
    'Piano',
    rain: RainEdition.window,
    rainLevel: .46,
    piano: .46,
  ),
  SoundScene(
    'winter_hearth',
    'Hearth',
    wind: .8,
    sheltered: true,
    downloads: [MixDownload('hearth_fire', 1)],
  ),
  SoundScene(
    'night_train',
    'Train',
    rain: RainEdition.window,
    rainLevel: .34,
    downloads: [MixDownload('bsb-2727', .72)],
  ),
  SoundScene(
    'closed_library',
    'Library',
    premium: true,
    wind: .55,
    piano: .22,
    sheltered: true,
    downloads: [MixDownload('fs-686442', .7)],
  ),
  SoundScene(
    'tavern_fire',
    'Tavern',
    premium: true,
    rain: RainEdition.terrace,
    rainLevel: .5,
    sheltered: true,
    downloads: [MixDownload('fs-695295', .4), MixDownload('hearth_pagdev', .7)],
  ),
  SoundScene(
    'starship_cabin',
    'Starship',
    premium: true,
    downloads: [
      MixDownload('fs-715175', .62),
      MixDownload('oga-space-flight-sound-effects-spaceflight12', .26),
      // The hum of the first two sits below what a phone speaker plays.
      MixDownload('noise-brown', .5),
    ],
  ),
  SoundScene(
    'neon_alley',
    'Alley',
    premium: true,
    rain: RainEdition.gutter,
    rainLevel: .5,
    downloads: [MixDownload('fs-744003', .48)],
  ),
  SoundScene(
    'anchored_boat',
    'Boat',
    premium: true,
    wind: .5,
    downloads: [MixDownload('anchored_cabin', .74)],
  ),
  SoundScene(
    'storm_tent',
    'Tent',
    premium: true,
    wind: .5,
    downloads: [MixDownload('rain_on_tent', .66), MixDownload('fs-107518', .5)],
  ),
];

/// Plain names for the scenes' recordings in the mixer, where the archive's
/// own title is a file name ("102610_distant_thunder_01.wav").
const _soundKeys = {
  'hearth_fire': 'soundFire',
  'hearth_pagdev': 'soundFire',
  'bsb-2727': 'soundTrain',
  'fs-686442': 'soundReadingRoom',
  'fs-695295': 'soundTavern',
  'fs-715175': 'soundCabinHum',
  'oga-space-flight-sound-effects-spaceflight12': 'soundEngines',
  'fs-744003': 'soundCity',
  'anchored_cabin': 'soundBoat',
  'rain_on_tent': 'soundTentRain',
  'fs-107518': 'soundThunder',
};
String? sceneSoundKey(String id) => _soundKeys[id];
