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
