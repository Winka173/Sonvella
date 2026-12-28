import 'package:flutter/services.dart';

import '../content/nature_listening.dart';
import '../design.dart';
import '../rain_edition.dart';
import '../session.dart';

/// One picture as the app draws it: the asset and the horizontal crop used
/// when the 16:9 painting fills a square (-1 left edge, 1 right edge).
typedef ArtChoice = ({String path, double crop});

/// Every picture a recording, scene or ritual can show. Each slot has its own
/// painting (see `docs/ART_BRIEF.md` §F) and falls back to one of the two
/// shipped paintings, at the crop that suits it, while its file is missing.
enum ArtSlot {
  world('world', artPath, artPath, .42, .42),
  rainOutdoor('rain.outdoor', 'assets/art/rain_outdoor.webp', artPath, 0, .67),
  rainTerrace('rain.terrace', 'assets/art/rain_terrace.webp', artPath, 0, .67),
  rainWindow('rain.window', 'assets/art/rain_window.webp', artPath, 0, .67),
  rainRoof('rain.roof', 'assets/art/rain_roof.webp', artPath, 0, .67),
  rainGutter('rain.gutter', 'assets/art/rain_gutter.webp', artPath, 0, .67),
  rainRoofGutter(
    'rain.roof-gutter',
    'assets/art/rain_roof_gutter.webp',
    artPath,
    0,
    .67,
  ),
  wind('wind', 'assets/art/wind_field.webp', artPath, 0, -.66),
  piano('piano', ariaArtPath, ariaArtPath, .66, .66),
  ritualFocus(
    'ritual.focus',
    'assets/art/ritual_focus.webp',
    ariaArtPath,
    0,
    .66,
  ),
  ritualBreathe(
    'ritual.breathe',
    'assets/art/ritual_breathe.webp',
    artPath,
    0,
    .42,
  ),
  ritualJourney(
    'ritual.journey',
    'assets/art/ritual_journey.webp',
    artPath,
    0,
    .42,
  ),
  journeyApproach(
    'journey.approach',
    'assets/art/journey_approach.webp',
    artPath,
    0,
    .67,
  ),
  journeyDome(
    'journey.dome',
    'assets/art/journey_dome.webp',
    ariaArtPath,
    0,
    .66,
  ),
  journeyClearing(
    'journey.clearing',
    'assets/art/journey_clearing.webp',
    artPath,
    0,
    -.66,
  );

  const ArtSlot(
    this.id,
    this.path,
    this.fallback,
    this.crop,
    this.fallbackCrop,
  );

  /// Stable id, also accepted in a catalog row's `art` field.
  final String id;
  final String path;
  final String fallback;
  final double crop;
  final double fallbackCrop;

  /// The slots whose painting is still to be delivered (their own file).
  bool get planned => path != fallback;

  static ArtSlot? byId(String id) =>
      values.where((slot) => slot.id == id).firstOrNull;

  static ArtSlot forRain(RainEdition edition) => switch (edition) {
    RainEdition.rainfall => rainOutdoor,
    RainEdition.terrace => rainTerrace,
    RainEdition.window => rainWindow,
    RainEdition.roof => rainRoof,
    RainEdition.gutter => rainGutter,
    RainEdition.roofGutter => rainRoofGutter,
  };

  static const journeyStages = [journeyApproach, journeyDome, journeyClearing];
}

/// Which pictures the bundle really holds. Read once from the asset manifest
/// at start; until then (and for any file that is absent) a slot shows its
/// fallback, so the app never draws a blank moon.
class ArtShelf {
  ArtShelf._();
  static final instance = ArtShelf._();

  Set<String>? _bundled;

  Future<void> load(AssetBundle bundle) async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(bundle);
      _bundled = manifest.listAssets().toSet();
    } catch (_) {
      _bundled = null;
    }
  }

  /// Tests set the bundle's contents directly.
  set debugBundled(Set<String>? paths) => _bundled = paths;

  bool has(String path) => _bundled?.contains(path) ?? false;

  ArtChoice resolve(ArtSlot slot) => has(slot.path)
      ? (path: slot.path, crop: slot.crop)
      : (path: slot.fallback, crop: slot.fallbackCrop);

  /// A catalog row's `art`: a slot id or a bundled `assets/art/` path. Anything
  /// unknown or missing shows [fallback] instead.
  ArtChoice resolveCatalog(String? art, ArtSlot fallback) {
    if (art != null) {
      final slot = ArtSlot.byId(art);
      if (slot != null) return resolve(slot);
      if (has(art)) return (path: art, crop: 0);
      // A pack cover slot (`pack.nature-rain`) maps to its painting
      // (`assets/art/pack_nature_rain.webp`, docs/PACK_ART_BRIEF.md) once drawn.
      final cover = 'assets/art/${art.replaceAll(RegExp('[.-]'), '_')}.webp';
      if (has(cover)) return (path: cover, crop: 0);
    }
    return resolve(fallback);
  }
}

/// The slot for a listening entry with the chosen rain recording.
ArtSlot slotFor(ListeningVisual visual, RainEdition rain) => switch (visual) {
  ListeningVisual.world => ArtSlot.world,
  ListeningVisual.rain => ArtSlot.forRain(rain),
  ListeningVisual.wind => ArtSlot.wind,
  ListeningVisual.aria => ArtSlot.piano,
};

/// The picture for [visual] now: a downloaded recording that replaces the
/// rain shows its own catalog art.
ArtChoice sceneArt(ListeningVisual visual, ListeningSession session) {
  final slot = slotFor(visual, session.rain);
  final download = session.downloadedTrack;
  if (download != null &&
      (visual == ListeningVisual.world || visual == ListeningVisual.rain)) {
    return ArtShelf.instance.resolveCatalog(download.art, slot);
  }
  if (session.playingScene case final scene?) return sceneCover(scene.art);
  if (visual == ListeningVisual.world) {
    if (NatureMix.playingIn(session) case final mix?
        when ArtShelf.instance.has(mix.art)) {
      return (path: mix.art, crop: 0);
    }
  }
  return ArtShelf.instance.resolve(slot);
}

/// A sound scene's painting, or the world's while it has none.
ArtChoice sceneCover(String path) => ArtShelf.instance.has(path)
    ? (path: path, crop: 0)
    : ArtShelf.instance.resolve(ArtSlot.world);
