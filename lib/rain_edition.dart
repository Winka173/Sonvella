enum RainEdition {
  rainfall('rain_glass', 'rainField', 'rainFieldDetail'),
  terrace('rain_terrace', 'rainTerrace', 'rainTerraceDetail'),
  window('rain_window', 'rainWindow', 'rainWindowDetail', close: true),
  roof('rain_roof', 'rainRoof', 'rainRoofDetail', close: true),
  gutter('rain_gutter_close', 'rainGutter', 'rainGutterDetail', close: true),
  roofGutter(
    'roof_gutter',
    'rainRoofGutter',
    'rainRoofGutterDetail',
    close: true,
  );

  const RainEdition(this.asset, this.title, this.detail, {this.close = false});

  final String asset;
  final String title;
  final String detail;
  final bool close;

  static RainEdition? fromAsset(Object? asset) =>
      values.where((edition) => edition.asset == asset).firstOrNull;
}
