import 'package:material_ui/material_ui.dart';

/// The places a listener can be. The stage (expanded player) sits over the
/// last section, so collapsing it returns there.
enum Section { library, rituals, settings }

@immutable
class Place {
  const Place(this.section, {this.stage = false, this.playLastMix = false});
  final Section section;
  final bool stage;
  final bool playLastMix;

  @override
  bool operator ==(Object other) =>
      other is Place &&
      other.section == section &&
      other.stage == stage &&
      other.playLastMix == playLastMix;
  @override
  int get hashCode => Object.hash(section, stage, playLastMix);
}

/// Web URLs: `#/listen`, `#/library`, `#/rituals`, `#/settings`.
class PlaceParser extends RouteInformationParser<Place> {
  const PlaceParser();

  @override
  Future<Place> parseRouteInformation(RouteInformation routeInformation) async {
    final uri = routeInformation.uri;
    if (uri.toString() == 'sonvella://launcher/widget/play-last-mix') {
      return const Place(Section.library, stage: true, playLastMix: true);
    }
    final segments = uri.pathSegments;
    final segment = segments.isEmpty ? '' : segments.first;
    return switch (segment) {
      'library' => const Place(Section.library),
      'rituals' => const Place(Section.rituals),
      'settings' => const Place(Section.settings),
      _ => const Place(Section.library, stage: true),
    };
  }

  @override
  RouteInformation restoreRouteInformation(Place configuration) =>
      RouteInformation(
        uri: Uri(
          path: configuration.stage
              ? '/listen'
              : '/${configuration.section.name}',
        ),
      );
}

/// One page (the shell); sheets and pushed pages ride on its navigator.
/// Back closes a pushed page or sheet, then the stage, then returns to
/// Library, then leaves the app.
class PlaceDelegate extends RouterDelegate<Place>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<Place> {
  PlaceDelegate(this.builder, {this.onPlayLastMix});
  final Widget Function(PlaceDelegate delegate) builder;
  final Future<bool> Function()? onPlayLastMix;

  @override
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  Place _place = const Place(Section.library, stage: true);
  Section _last = Section.library;
  Place get place => _place;

  @override
  Place get currentConfiguration => _place;

  void go(Place place) {
    if (place == _place) return;
    _place = place;
    if (!place.stage) _last = place.section;
    notifyListeners();
  }

  void section(Section section) => go(Place(section));
  void stage(bool open) =>
      go(Place(open ? _place.section : _last, stage: open));

  @override
  Future<void> setNewRoutePath(Place configuration) async {
    if (configuration.playLastMix && onPlayLastMix != null) {
      go(Place(Section.library, stage: await onPlayLastMix!()));
    } else {
      go(configuration.stage ? Place(_last, stage: true) : configuration);
    }
  }

  @override
  Future<bool> popRoute() async {
    final navigator = navigatorKey.currentState;
    if (navigator != null && await navigator.maybePop()) return true;
    if (_place.stage) {
      stage(false);
      return true;
    }
    if (_place.section != Section.library) {
      section(Section.library);
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => Navigator(
    key: navigatorKey,
    pages: [
      MaterialPage<void>(key: const ValueKey('shell'), child: builder(this)),
    ],
    onDidRemovePage: (_) {},
  );
}
