import '../downloaded_layers.dart';
import '../rain_edition.dart';
import '../session.dart';

enum NatureFamily {
  rain('natureRain', [
    ('fs-73026', 'natureDrizzle'),
    ('bsb-1294', 'natureDownpour'),
    ('tent_storm', 'natureTent'),
  ]),
  forest('natureForest', [
    ('bsb-0905', 'natureForestEdge'),
    ('woodland_brook', 'natureForestBrook'),
    ('fs-662095', 'natureForestNight'),
    ('fs-804838', 'natureTropicalForest'),
  ]),
  sea('natureSea', [
    ('bsb-1448', 'natureSoftWaves'),
    ('atlantic_surf', 'natureAtlanticSurf'),
    ('bsb-1445', 'natureRockyShore'),
  ]),
  thunder('natureThunder', [
    ('fs-717845', 'natureFirstThunder'),
    ('fs-478073', 'natureRainThunder'),
    ('rolling_storm', 'natureHeavyStorm'),
  ]);

  const NatureFamily(this.titleKey, this.editions);

  final String titleKey;
  final List<(String, String)> editions;
}

enum NatureMix {
  beforeStorm('natureBeforeStorm', 'natureBeforeStormDetail', [
    MixDownload('fs-717845', .28),
  ], rain: RainEdition.rainfall),
  forestStream('natureForestMix', 'natureForestMixDetail', [
    MixDownload('bsb-2714', .58),
    MixDownload('evening_birds', .24),
  ]),
  rockyShore('natureShoreMix', 'natureShoreMixDetail', [
    MixDownload('bsb-1445', .60),
    MixDownload('bsb-0904', .19),
  ]);

  const NatureMix(this.titleKey, this.detailKey, this.downloads, {this.rain});

  final String titleKey;
  final String detailKey;
  final List<MixDownload> downloads;
  final RainEdition? rain;

  SavedMix withName(String name) => SavedMix(
    name,
    [rain == null ? 0 : .58, 0, 0],
    rain: rain,
    sheltered: false,
    downloads: downloads,
  );
}
