import 'art.dart';

/// What moves in one painting. The rest (how hard it rains, how strong the
/// wind is) comes from the mix; where it moves comes from the painting's map
/// (`assets/art/maps/`, red: open air or glass, green: water, blue: leaves).
class Place {
  const Place({
    this.glass = 0,
    this.snow = false,
    this.drips = false,
    this.motes = 0,
    this.storm,
  });

  /// Seen from indoors: rain runs down the pane instead of falling. 1 for a
  /// window that fills the picture, more for one across the room.
  final double glass;
  final bool snow;

  /// Water lets go from an edge at the top of the picture.
  final bool drips;

  /// Fireflies or lamp dust that belong to the place itself.
  final double motes;

  /// A glow deep in the clouds: x, y and reach in the picture, 0 to 1.
  final (double, double, double)? storm;

  static Place of(String path) =>
      (path.contains('/tall/') ? _places['tall_${_name(path)}'] : null) ??
      _places[_name(path)] ??
      const Place();
}

String _name(String path) => path.split('/').last.split('.').first;

/// By file name; `tall_` where the upright painting takes another view.
const _places = {
  'rain_roof': Place(glass: 1.7),
  'tall_rain_roof': Place(),
  'rain_window': Place(glass: 1),
  'tall_rain_window': Place(glass: 1.6),
  'rain_gutter': Place(drips: true),
  'tall_rain_gutter': Place(),
  'rain_roof_gutter': Place(drips: true),
  'tall_rain_roof_gutter': Place(),
  'aria_studio': Place(motes: .5),
  'ritual_focus': Place(glass: 1.7),
  'tall_ritual_focus': Place(glass: 1.1),
  'ritual_breathe': Place(motes: .35),
  'journey_dome': Place(motes: .5),
  'journey_clearing': Place(motes: .4),
  'scene_attic_rain': Place(glass: 2.6),
  'tall_scene_attic_rain': Place(glass: 1.6),
  'scene_piano_window': Place(glass: 2.6, motes: .3),
  'scene_winter_hearth': Place(snow: true, motes: .3),
  'scene_night_train': Place(glass: 2.6),
  'tall_scene_night_train': Place(glass: 1.6),
  'scene_closed_library': Place(snow: true, motes: .5),
  'scene_tavern_fire': Place(glass: 2.6, motes: .6),
  'scene_starship_cabin': Place(),
  'scene_neon_alley': Place(),
  'scene_anchored_boat': Place(),
  'scene_storm_tent': Place(storm: (.42, .2, .34)),
  'tall_scene_storm_tent': Place(storm: (.38, .17, .4)),
  'pack_nature_thunder_storm': Place(storm: (.35, .4, .3)),
};

/// How a painting is shown in a frame: the tall or the wide picture, whichever
/// fits, and the map that goes with it when there is one.
typedef Staging = ({String path, String? map, double crop});

Staging stagingOf(ArtChoice art, {required bool tall}) {
  final shelf = ArtShelf.instance;
  final name = _name(art.path);
  final upright = 'assets/art/tall/$name.webp';
  if (art.path == upright || (tall && shelf.has(upright))) {
    final map = 'assets/art/maps/tall_$name.webp';
    return (path: upright, map: shelf.has(map) ? map : null, crop: 0);
  }
  final map = 'assets/art/maps/$name.webp';
  return (path: art.path, map: shelf.has(map) ? map : null, crop: art.crop);
}
