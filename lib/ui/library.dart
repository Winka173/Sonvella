import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../content/catalog.dart';
import '../content/delivery.dart';
import '../content/downloads_page.dart';
import '../content/nature_listening.dart';
import '../content/noise.dart';
import '../content/shelf.dart';
import '../controls.dart' show mixNameLimit, nearLimitCounter;
import '../design.dart';
import '../downloaded_layers.dart';
import '../rain_edition.dart';
import '../scene/art.dart';
import '../session.dart';
import '../strings.dart';
import 'common.dart';
import 'motion.dart';
import 'press_menu.dart';
import 'shelves.dart';

String fold(String text) {
  var result = text.toLowerCase().trim();
  const vowels = [
    'aàáảãạăằắẳẵặâầấẩẫậ',
    'eèéẻẽẹêềếểễệ',
    'iìíỉĩị',
    'oòóỏõọôồốổỗộơờớởỡợ',
    'uùúủũụưừứửữự',
    'yỳýỷỹỵ',
    'dđ',
  ];
  for (final group in vowels) {
    result = result.replaceAll(RegExp('[$group]'), group[0]);
  }
  return result.replaceAll(RegExp('[̀-ͯ]'), '');
}

/// What can I play, and what have I kept?
class LibraryView extends StatefulWidget {
  const LibraryView(
    this.session, {
    super.key,
    required this.onOpen,
    required this.onOpenStage,
    required this.openDownloads,
    required this.wide,
    this.catalog,
    this.openPack,
  });
  final ListeningSession session;
  final void Function(ListeningVisual visual, Rect? from) onOpen;
  final VoidCallback onOpenStage;
  final VoidCallback? openDownloads;
  final bool wide;

  /// Every downloadable collection and recording, when the store has packs.
  final ContentCatalog? catalog;

  /// Opens Downloads on one pack (download, play, remove happen there).
  final ValueChanged<String>? openPack;

  @override
  State<LibraryView> createState() => _LibraryViewState();
}

class _LibraryViewState extends State<LibraryView> {
  final _search = TextEditingController();
  String _type = 'all';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<ListeningVisual> _matches(BuildContext context) {
    final q = fold(_search.text);
    bool matches(String value) =>
        q.split(RegExp(r'\s+')).every(fold(value).contains);
    final s = widget.session;
    return [
      for (final visual in [
        ListeningVisual.world,
        ListeningVisual.aria,
        ListeningVisual.rain,
        ListeningVisual.wind,
      ])
        if (switch (_type) {
              'tracks' => visual == ListeningVisual.aria,
              'sounds' => visual == ListeningVisual.world,
              'layers' =>
                visual == ListeningVisual.rain ||
                    visual == ListeningVisual.wind,
              'favorites' => s.isFavorite(visual.layer),
              _ => true,
            } &&
            matches(switch (visual) {
              ListeningVisual.world =>
                '${tr(context, 'world')} ${tr(context, 'searchTags')} ${tr(context, 'collection')}',
              ListeningVisual.aria =>
                '${tr(context, 'score')} ${tr(context, 'ariaCredits')} ${tr(context, 'soloPiano')}',
              ListeningVisual.rain =>
                '${tr(context, visual.title)} ${tr(context, visual.subtitle)} ${[for (final e in RainEdition.values) '${tr(context, e.title)} ${tr(context, e.detail)}'].join(' ')}',
              _ =>
                '${tr(context, visual.title)} ${tr(context, visual.subtitle)}',
            }))
          visual,
    ];
  }

  /// Scenes and noise as rows: the kept ones under Favourites, the matching
  /// ones in a search. At rest they have shelves of their own.
  List<Widget> _shelved(BuildContext context) {
    final q = fold(_search.text);
    final kept = _type == 'favorites';
    if (!kept && (q.isEmpty || !const {'all', 'sounds'}.contains(_type))) {
      return const [];
    }
    final words = q.split(RegExp(r'\s+'));
    bool shows(String id, String title, String detail) =>
        (!kept || widget.session.isFavoriteDownload(id)) &&
        words.every(
          fold('${tr(context, title)} ${tr(context, detail)}').contains,
        );
    return [
      for (final scene in scenesFor(DownloadsScope.maybeOf(context)?.shelf))
        if (shows(scene.entryId, scene.titleKey, scene.detailKey))
          SoundRow.scene(
            context,
            widget.session,
            scene,
            key: ValueKey('row-${scene.id}'),
            onOpenStage: widget.onOpenStage,
          ),
      for (final noise in NoiseColor.values)
        if (shows(noise.id, noise.titleKey, noise.detailKey))
          SoundRow.noise(
            context,
            widget.session,
            noise,
            key: ValueKey('row-${noise.id}'),
          ),
    ];
  }

  /// Favourite downloaded recordings, under Favourites, matching the search.
  List<Widget> _favoriteDownloads(BuildContext context) {
    final scope = DownloadsScope.maybeOf(context);
    if (scope == null || _type != 'favorites') return const [];
    final words = fold(_search.text).split(RegExp(r'\s+'));
    final language = languageOf(context);
    final catalog = scope.shelf.catalog;
    return [
      for (final id in widget.session.favoriteDownloads)
        if (scope.shelf.asset(id) case final asset?)
          if (words.every(
            fold(
              '${asset.title} ${asset.author} ${catalog.packs[asset.pack]?.titleIn(language) ?? ''}',
            ).contains,
          ))
            DownloadRow(
              widget.session,
              asset: asset,
              scope: scope,
              onOpenStage: widget.onOpenStage,
            ),
    ];
  }

  String _recent(BuildContext context) {
    final scene = widget.session.playingScene;
    return scene != null
        ? tr(context, scene.titleKey)
        : entryTitle(
            context,
            ListeningVisual.forLayer(widget.session.selectedLayer),
            widget.session,
          );
  }

  /// Search reaches the downloadable library too: a downloaded recording
  /// plays from here, the others link to their collection in Downloads.
  List<Widget> _downloadable(BuildContext context) {
    final catalog = widget.catalog;
    final open = widget.openPack;
    final scope = DownloadsScope.maybeOf(context);
    final q = fold(_search.text);
    if (catalog == null || open == null || q.isEmpty || _type != 'all') {
      return const [];
    }
    final words = q.split(RegExp(r'\s+'));
    final language = languageOf(context);
    final natureNames = {
      for (final family in NatureFamily.values)
        for (final (id, titleKey) in family.editions)
          id: '${tr(context, family.titleKey)} ${tr(context, titleKey)}',
    };
    final found = [
      for (final asset in catalog.assets)
        if (words.every(
          fold(
            '${asset.title} ${asset.author} ${catalog.packs[asset.pack]?.titleIn(language) ?? ''} ${natureNames[asset.id] ?? ''}',
          ).contains,
        ))
          asset,
    ];
    if (found.isEmpty) return const [];
    return [
      const SizedBox(height: 20),
      SectionHead(
        tr(context, 'contentMatchingRecordings'),
        trailing: Text(
          '${found.length}',
          style: const TextStyle(
            fontSize: 13,
            color: soft,
            fontFeatures: figures,
          ),
        ),
      ),
      for (final asset in found.take(40))
        if (scope != null)
          DownloadRow(
            widget.session,
            asset: asset,
            scope: scope,
            onOpenStage: widget.onOpenStage,
          )
        else
          _PackRow(
            title: asset.title,
            detail:
                '${tr(context, 'contentInCollection').replaceAll('{pack}', catalog.packs[asset.pack]!.titleIn(language))} · ${formatDuration(asset.duration)}',
            pack: catalog.packs[asset.pack]!,
            onTap: () => open(asset.pack),
          ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final collection = _collection(context);
    final kept = _Kept(
      widget.session,
      onOpenStage: widget.onOpenStage,
      openDownloads: widget.openDownloads,
      catalog: widget.catalog,
      openPack: widget.openPack,
    );
    // A phone on its side: the mini player floats over the last rows, so
    // the list ends with room for it (the last row scrolls fully clear).
    final landscapeClear = MediaQuery.sizeOf(context).height < 500 ? 72.0 : 0.0;
    if (!widget.wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          collection,
          const SizedBox(height: 36),
          kept,
          SizedBox(
            key: const ValueKey('library-bottom-clear'),
            height: landscapeClear,
          ),
        ],
      );
    }
    // Desktop: 384 px kept column after a 40 px gap. Tablet (688 px of
    // column): 312 + 24 leaves 352 for the collection, a phone row's width.
    return LayoutBuilder(
      builder: (context, box) {
        final roomy = box.maxWidth >= 960;
        return Padding(
          padding: EdgeInsets.only(bottom: landscapeClear),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: collection),
              SizedBox(width: roomy ? 40 : 24),
              SizedBox(width: roomy ? 384 : 312, child: kept),
            ],
          ),
        );
      },
    );
  }

  Widget _collection(BuildContext context) => SessionSelect(
    session: widget.session,
    select: (s) => (
      favorites: [for (final v in ListeningVisual.values) s.isFavorite(v.layer)]
          .join(),
      heard: s.heard,
      last: (s.selectedLayer, s.playingScene?.id),
      downloads: s.favoriteDownloads.join(','),
    ),
    builder: (context, v) {
      final items = _matches(context);
      final saved = [..._shelved(context), ..._favoriteDownloads(context)];
      // A phone on its side: the filters scroll in one line and the nature
      // card sits after the sounds, so rows show above the mini player.
      final compact = MediaQuery.sizeOf(context).height < 500;
      final showNature = _search.text.trim().isEmpty && _type == 'all';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (compact)
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: tr(context, 'search'),
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: tr(context, 'resetSearch'),
                              onPressed: () => setState(_search.clear),
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: _FadedRow(
                    child: Row(
                      children: [
                        for (final key in [
                          'all',
                          'sounds',
                          'tracks',
                          'layers',
                          'favorites',
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(tr(context, key)),
                              selected: _type == key,
                              onSelected: (_) => setState(() => _type = key),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            )
          else ...[
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: tr(context, 'search'),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: tr(context, 'resetSearch'),
                        onPressed: () => setState(_search.clear),
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
            SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final key in [
                  'all',
                  'sounds',
                  'tracks',
                  'layers',
                  'favorites',
                ])
                  ChoiceChip(
                    label: Text(tr(context, key)),
                    selected: _type == key,
                    onSelected: (_) => setState(() => _type = key),
                  ),
              ],
            ),
          ],
          SizedBox(height: compact ? 4 : 20),
          if (showNature && !compact) ...[
            NoiseShelf(widget.session),
            const SizedBox(height: 28),
            SceneShelf(widget.session, onOpenStage: widget.onOpenStage),
            const SizedBox(height: 20),
            _NatureListening(widget.session, onOpenStage: widget.onOpenStage),
            const SizedBox(height: 24),
          ],
          if (!compact)
            SectionHead(
              tr(context, 'collectionTitle'),
              trailing: Text(
                tr(context, 'countOfTotal')
                    .replaceAll('{n}', '${items.length}')
                    .replaceAll('{total}', '4'),
                style: const TextStyle(
                  fontSize: 13,
                  color: soft,
                  fontFeatures: figures,
                ),
              ),
            ),
          AnimatedSize(
            duration: timed(context, settle),
            curve: ease,
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (items.isEmpty && saved.isEmpty) ...[
                  const SizedBox(height: 8),
                  EmptyArt(
                    _type == 'favorites' && _search.text.isEmpty
                        ? 'empty-favorites'
                        : 'empty-search',
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            tr(
                              context,
                              _type == 'favorites' && _search.text.isEmpty
                                  ? 'favoriteEmpty'
                                  : 'noResults',
                            ),
                            style: const TextStyle(color: soft),
                          ),
                        ),
                        if (_search.text.isNotEmpty || _type != 'all')
                          TextButton(
                            onPressed: () => setState(() {
                              _search.clear();
                              _type = 'all';
                            }),
                            child: Text(tr(context, 'showAll')),
                          ),
                      ],
                    ),
                  ),
                ],
                for (final visual in items)
                  EntryRow(
                    widget.session,
                    visual,
                    key: ValueKey(visual),
                    onOpen: widget.onOpen,
                  ),
                ...saved,
                ..._downloadable(context),
              ],
            ),
          ),
          if (showNature && compact) ...[
            const SizedBox(height: 20),
            NoiseShelf(widget.session),
            const SizedBox(height: 20),
            SceneShelf(widget.session, onOpenStage: widget.onOpenStage),
            const SizedBox(height: 8),
            _NatureListening(widget.session, onOpenStage: widget.onOpenStage),
          ],
          if (v.heard) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${tr(context, 'recent')} · ${_recent(context)}',
                    // Two lines so "Recently played" is not cut beside
                    // "Clear history" at the largest text (Mac T11).
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: soft),
                  ),
                ),
                TextButton(
                  onPressed: widget.session.clearHistory,
                  child: Text(tr(context, 'clearHistory')),
                ),
              ],
            ),
          ],
        ],
      );
    },
  );
}

class _NatureListening extends StatefulWidget {
  const _NatureListening(this.session, {required this.onOpenStage});

  final ListeningSession session;
  final VoidCallback onOpenStage;

  @override
  State<_NatureListening> createState() => _NatureListeningState();
}

class _NatureListeningState extends State<_NatureListening> {
  NatureFamily _family = NatureFamily.rain;
  bool _opening = false;

  Future<void> _playRain(RainEdition edition) async {
    final session = widget.session;
    if (session.busy || _opening) return;
    if (await session.listenToRain(edition)) {
      if (mounted && session.playing) widget.onOpenStage();
    }
  }

  Future<void> _playMix(NatureMix mix, DownloadsScope scope) async {
    final session = widget.session;
    if (session.busy || _opening) return;
    final messenger = ScaffoldMessenger.of(context);
    final strings = Strings.of(context);
    setState(() => _opening = true);
    try {
      for (final layer in mix.downloads) {
        final asset = scope.shelf.asset(layer.id);
        if (asset == null) return;
        if (!scope.shelf.ready(asset)) {
          if (mounted) scope.openPack(asset.pack);
          return;
        }
        final result = await scope.shelf.lookup(layer.id);
        if (!mounted) return;
        if (result.availability != DownloadAvailability.ready) {
          final locked = result.availability == DownloadAvailability.locked;
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                strings[locked ? 'layerNeedsPremium' : 'layerNeedsDownload'],
              ),
              action: SnackBarAction(
                label: strings['layerOpenDownloads'],
                onPressed: () => scope.openPack(asset.pack),
              ),
            ),
          );
          return;
        }
      }
      if (await session.loadMix(mix.withName(strings[mix.titleKey]))) {
        await session.start();
        if (mounted && session.playing) widget.onOpenStage();
      }
    } catch (error) {
      debugPrint('Sonvella nature mix: $error');
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(strings['contentPlaybackError'])),
        );
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = DownloadsScope.maybeOf(context);
    return ListenableBuilder(
      listenable: Listenable.merge([widget.session, scope?.shelf]),
      builder: (context, _) {
        final shelf = scope?.shelf;
        final families = [
          for (final family in NatureFamily.values)
            if (family == NatureFamily.rain ||
                family.editions.any((item) => shelf?.asset(item.$1) != null))
              family,
        ];
        final selection = families.contains(_family)
            ? _family
            : NatureFamily.rain;
        final mixes = scope == null
            ? <NatureMix>[]
            : [
                for (final mix in NatureMix.values)
                  if (mix.downloads.every(
                    (layer) => shelf?.asset(layer.id) != null,
                  ))
                    mix,
              ];
        final busy = _opening || widget.session.busy;
        // Its own Material: the panel behind it is coloured, which hid the
        // header's ink.
        return Material(
          type: MaterialType.transparency,
          child: ExpansionTile(
            // Its own storage slot: without it the open state is read from the
            // list's saved scroll offset (a double) and the tile throws.
            key: const PageStorageKey<String>('nature-listening'),
            tilePadding: EdgeInsets.zero,
            title: Text(tr(context, 'natureListening')),
            childrenPadding: const EdgeInsets.only(bottom: 8),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (families.length > 1)
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final family in families)
                      ChoiceChip(
                        label: Text(tr(context, family.titleKey)),
                        selected: selection == family,
                        onSelected: (_) => setState(() => _family = family),
                      ),
                  ],
                ),
              if (selection == NatureFamily.rain)
                for (final edition in RainEdition.values)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: Cover(
                      ArtShelf.instance.resolve(ArtSlot.forRain(edition)),
                      size: 40,
                    ),
                    title: Text(tr(context, edition.title)),
                    trailing: const Icon(Icons.play_arrow_rounded),
                    onTap: busy ? null : () => _playRain(edition),
                  ),
              if (scope != null)
                for (final (id, titleKey) in selection.editions)
                  if (scope.shelf.asset(id) case final asset?)
                    DownloadRow(
                      widget.session,
                      asset: asset,
                      scope: scope,
                      onOpenStage: widget.onOpenStage,
                      displayTitle: tr(context, titleKey),
                    ),
              if (scope != null && mixes.isNotEmpty) ...[
                const SizedBox(height: 16),
                SectionHead(tr(context, 'natureMixes')),
                for (final mix in mixes)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    leading: ArtShelf.instance.has(mix.art)
                        ? Cover((path: mix.art, crop: 0), size: 56, radius: 12)
                        : null,
                    title: Text(tr(context, mix.titleKey)),
                    subtitle: Text(tr(context, mix.detailKey)),
                    trailing: Icon(
                      mix.downloads.every((layer) {
                            final asset = scope.shelf.asset(layer.id);
                            return asset != null && scope.shelf.ready(asset);
                          })
                          ? Icons.play_arrow_rounded
                          : Icons.download_outlined,
                    ),
                    onTap: busy ? null : () => _playMix(mix, scope),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// What the listener has kept on this device: mixes, then downloads.
class _Kept extends StatelessWidget {
  const _Kept(
    this.session, {
    required this.onOpenStage,
    required this.openDownloads,
    this.catalog,
    this.openPack,
  });
  final ListeningSession session;
  final VoidCallback onOpenStage;
  final VoidCallback? openDownloads;
  final ContentCatalog? catalog;
  final ValueChanged<String>? openPack;

  /// Every collection, grouped by family, each with its size and access.
  List<Widget> _packs(BuildContext context) {
    final catalog = this.catalog;
    final open = openPack;
    if (catalog == null || open == null || catalog.packs.isEmpty) {
      return const [];
    }
    final language = languageOf(context);
    final counts = <String, int>{};
    for (final asset in catalog.assets) {
      counts.update(asset.pack, (n) => n + 1, ifAbsent: () => 1);
    }
    final total = catalog.packs.values.fold(0, (sum, p) => sum + p.bytes);
    String? group = '';
    return [
      Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Text(
          tr(context, 'contentLibrarySummary')
              .replaceAll('{packs}', '${catalog.packs.length}')
              .replaceAll('{tracks}', '${catalog.assets.length}')
              .replaceAll('{size}', formatBytes(total)),
          style: const TextStyle(
            fontSize: 13,
            color: soft,
            fontFeatures: figures,
          ),
        ),
      ),
      for (final pack in orderedPacks(catalog, language)) ...[
        if (pack.family != group)
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 2),
            child: Semantics(
              header: true,
              child: Text(
                familyLabel(context, group = pack.family),
                style: const TextStyle(
                  fontSize: 13,
                  color: soft,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        _PackRow(
          title: pack.titleIn(language),
          detail:
              '${tr(context, counts[pack.id] == 1 ? 'contentOneRecording' : 'contentRecordings').replaceAll('{count}', '${counts[pack.id] ?? 0}')} · ${formatBytes(pack.bytes)}',
          pack: pack,
          onTap: () => open(pack.id),
        ),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SessionSelect(
        session: session,
        select: (s) => (
          // Mixes are replaced, never mutated, so identity tracks changes.
          mixes: Object.hashAll(s.mixes),
          busy: s.busy,
        ),
        builder: (context, v) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHead(
              tr(context, 'savedMixes'),
              // The cap of 40 is shown only once it is near.
              trailing: Text(
                session.mixes.length > 30
                    ? tr(
                        context,
                        'mixCount',
                      ).replaceAll('{n}', '${session.mixes.length}')
                    : session.mixes.isEmpty
                    ? ''
                    : '${session.mixes.length}',
                style: const TextStyle(
                  fontSize: 13,
                  color: soft,
                  fontFeatures: figures,
                ),
              ),
            ),
            if (session.mixes.isEmpty)
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const EmptyArt('empty-mixes', height: 88),
                    Text(
                      tr(context, 'mixEmpty'),
                      style: const TextStyle(color: soft),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                      onPressed: onOpenStage,
                      icon: const Icon(Icons.tune_rounded, size: 18),
                      label: Text(tr(context, 'openMixer')),
                    ),
                  ],
                ),
              ),
            for (final mix in session.mixes)
              _MixRow(
                session,
                mix,
                key: ObjectKey(mix),
                busy: v.busy,
                onLoaded: onOpenStage,
              ),
          ],
        ),
      ),
      // Without a catalog there is nothing to open: Settings says why.
      if (openDownloads != null) ...[
        const SizedBox(height: 32),
        SectionHead(tr(context, 'contentDownloads')),
        Panel(
          padding: EdgeInsets.zero,
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
            ),
            leading: const Icon(Icons.download_for_offline_outlined),
            title: Text(tr(context, 'packsTitle')),
            subtitle: Text(
              tr(context, 'packsDetail'),
              style: const TextStyle(color: soft, fontSize: 13),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: openDownloads,
          ),
        ),
      ],
      ..._packs(context),
    ],
  );
}

/// One downloadable collection or recording: name, detail and access badge.
class _PackRow extends StatelessWidget {
  const _PackRow({
    required this.title,
    required this.detail,
    required this.pack,
    required this.onTap,
  });
  final String title, detail;
  final ContentPack pack;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: Row(
        children: [
          Cover(packCover(pack), size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: soft,
                    fontFeatures: figures,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PackBadge(pack),
          const Icon(Icons.chevron_right_rounded, color: soft, size: 20),
        ],
      ),
    ),
  );
}

class _MixRow extends StatelessWidget {
  const _MixRow(
    this.session,
    this.mix, {
    super.key,
    required this.busy,
    required this.onLoaded,
  });
  final ListeningSession session;
  final SavedMix mix;
  final bool busy;
  final VoidCallback onLoaded;

  @override
  Widget build(BuildContext context) {
    final detail = [
      if (mix.rain != null) tr(context, mix.rain!.title),
      if (mix.sheltered != null)
        tr(context, mix.sheltered! ? 'sheltered' : 'openAir'),
      if (mix.downloads.isNotEmpty)
        tr(
          context,
          mix.downloads.length == 1 ? 'mixOneDownload' : 'mixDownloads',
        ).replaceAll('{n}', '${mix.downloads.length}'),
    ].join(' · ');
    // Pictured when the mix is removed, so it can come apart in threads.
    final boundary = GlobalObjectKey(mix);
    Future<void> play() async {
      final loaded = await session.loadMix(mix);
      if (!loaded) return;
      if (!session.playing) await session.start();
      if (context.mounted) onLoaded();
    }

    Future<void> remove() async {
      final remove = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(
            tr(ctx, 'deleteQuestion').replaceAll('{name}', mix.name),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr(ctx, 'cancel')),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: negative),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr(ctx, 'remove')),
            ),
          ],
        ),
      );
      if (remove != true || !context.mounted) return;
      touch();
      await unravel(context, boundary);
      session.removeMix(mix);
    }

    Future<void> rename() async {
      final name = await showDialog<String>(
        context: context,
        builder: (_) => _RenameMix(mix.name),
      );
      if (name == null || name.trim().isEmpty || !context.mounted) return;
      if (!session.renameMix(mix, name)) {
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(tr(context, 'mixNameTaken'))));
      }
    }

    // A hold lifts the row and opens its choices beside it; the ⋯ stays for
    // a mouse, a keyboard and a screen reader.
    Future<void> hold() => showPressMenu(context, boundary, [
      if (!busy)
        PressAction(Icons.play_arrow_rounded, tr(context, 'playMix'), play),
      PressAction(
        Icons.drive_file_rename_outline,
        tr(context, 'renameMix'),
        rename,
      ),
      PressAction(
        Icons.delete_outline,
        tr(context, 'removeMix'),
        remove,
        destructive: true,
      ),
      if (session.mixes.length > 1)
        PressAction(
          Icons.swap_vert_rounded,
          tr(context, 'arrangeMixes'),
          () => openArrangeMixes(context, session),
        ),
    ], fallback: () {});

    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(label: tr(context, 'renameMix')): rename,
        CustomSemanticsAction(label: tr(context, 'removeMix')): remove,
        if (session.mixes.length > 1)
          CustomSemanticsAction(label: tr(context, 'arrangeMixes')): () =>
              openArrangeMixes(context, session),
      },
      child: RepaintBoundary(
        key: boundary,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: busy ? null : play,
          onLongPress: hold,
          onSecondaryTap: hold,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Row(
              children: [
                // The mix's own rain recording as its moon, so mixes are told
                // apart by sight like every other row.
                Cover(
                  ArtShelf.instance.resolve(
                    mix.rain == null
                        ? ArtSlot.world
                        : ArtSlot.forRain(mix.rain!),
                  ),
                  size: 56,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mix.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        detail.isEmpty ? tr(context, 'restoreMix') : detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: soft),
                      ),
                    ],
                  ),
                ),
                // Play in sight (the row plays too), and the rest behind ⋯.
                // The same paper disc as every other row's play.
                Tooltip(
                  message: '${tr(context, 'playMix')} · ${mix.name}',
                  child: Semantics(
                    button: true,
                    label: '${tr(context, 'playMix')} · ${mix.name}',
                    child: SizedBox.square(
                      key: ValueKey('mix-play-${mix.name}'),
                      dimension: 48,
                      child: Material(
                        color: paper,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: busy ? null : play,
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: background,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // A mouse gets the ⋯; a finger holds the row, and a screen
                // reader finds the same choices as actions.
                if (RendererBinding.instance.mouseTracker.mouseIsConnected)
                  PopupMenuButton<String>(
                    key: ValueKey('mix-more-${mix.name}'),
                    tooltip: '${tr(context, 'moreActions')} · ${mix.name}',
                    icon: const Icon(Icons.more_vert_rounded, color: soft),
                    onSelected: (v) => v == 'rename' ? rename() : remove(),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'rename',
                        child: Text(tr(context, 'renameMix')),
                      ),
                      PopupMenuItem(
                        value: 'remove',
                        child: Text(
                          tr(context, 'removeMix'),
                          style: const TextStyle(color: negative),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The saved mixes in a list to drag into order.
Future<void> openArrangeMixes(BuildContext context, ListeningSession session) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/library/arrange-mixes'),
        builder: (_) => _ArrangeMixes(session),
      ),
    );

class _RenameMix extends StatefulWidget {
  const _RenameMix(this.name);
  final String name;
  @override
  State<_RenameMix> createState() => _RenameMixState();
}

class _RenameMixState extends State<_RenameMix> {
  late final _field = TextEditingController(text: widget.name);
  final _inputKey = GlobalKey();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext ctx) {
    final media = MediaQuery.of(ctx);
    final compact = media.size.height - media.viewInsets.bottom < 300;
    final input = TextField(
      key: _inputKey,
      controller: _field,
      autofocus: true,
      maxLength: mixNameLimit,
      buildCounter: compact ? null : nearLimitCounter,
      decoration: InputDecoration(
        labelText: tr(ctx, 'mixName'),
        counterText: compact ? '' : null,
        isDense: compact,
      ),
      onSubmitted: (v) => Navigator.pop(ctx, v),
    );
    final actions = [
      TextButton(
        onPressed: () => Navigator.pop(ctx),
        child: Text(tr(ctx, 'cancel')),
      ),
      TextButton(
        onPressed: () => Navigator.pop(ctx, _field.text),
        child: Text(tr(ctx, 'save')),
      ),
    ];
    if (compact) {
      return AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        content: SizedBox(
          width: 520,
          child: Row(
            children: [
              Expanded(child: input),
              ...actions,
            ],
          ),
        ),
      );
    }
    return AlertDialog(
      title: Text(tr(ctx, 'renameMix')),
      content: input,
      actions: actions,
    );
  }
}

class _ArrangeMixes extends StatefulWidget {
  const _ArrangeMixes(this.session);
  final ListeningSession session;
  @override
  State<_ArrangeMixes> createState() => _ArrangeMixesState();
}

class _ArrangeMixesState extends State<_ArrangeMixes> {
  late final names = [for (final m in widget.session.mixes) m.name];

  void _move(int from, int to) {
    setState(() => names.insert(to, names.removeAt(from)));
    HapticFeedback.selectionClick();
    widget.session.arrangeMixes(names);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(tr(context, 'arrangeMixes')),
      actions: [
        TextButton(
          key: const ValueKey('arrange-mixes-done'),
          onPressed: () => Navigator.of(context).maybePop(),
          child: Text(tr(context, 'done')),
        ),
        const SizedBox(width: 8),
      ],
    ),
    body: ReorderableListView.builder(
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.only(bottom: 24),
      header: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
        child: Text(
          tr(context, 'arrangeMixesHint'),
          style: const TextStyle(color: soft),
        ),
      ),
      itemCount: names.length,
      onReorderItem: _move,
      itemBuilder: (context, i) => ListTile(
        key: ValueKey('arrange-mix-${names[i]}'),
        contentPadding: const EdgeInsetsDirectional.fromSTEB(20, 2, 8, 2),
        title: Text(names[i], maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: ReorderableDragStartListener(
          index: i,
          child: SizedBox.square(
            dimension: 48,
            child: Tooltip(
              message: tr(context, 'dragToMove'),
              child: const Icon(Icons.drag_handle_rounded, color: soft),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Plays a downloaded recording alone, or pauses it when it is playing.
/// Says what is needed when it cannot play here.
Future<void> listenToDownload(
  BuildContext context,
  ListeningSession session,
  DownloadAsset asset,
  DownloadsScope scope, {
  VoidCallback? onStarted,
}) async {
  if (session.downloadedTrack?.id == asset.id &&
      (session.playing || session.playPending)) {
    await session.pause();
    return;
  }
  final messenger = ScaffoldMessenger.maybeOf(context);
  final strings = Strings.of(context);
  String? problem;
  try {
    final found = await scope.shelf.lookupAsset(asset);
    final track = found.track;
    if (track == null) {
      problem = 'layerNeedsDownload';
    } else if (!await session.playDownload(track)) {
      problem = 'contentPlaybackError';
    }
  } on ContentLocked {
    problem = 'layerNeedsPremium';
  } catch (error) {
    debugPrint('Sonvella downloaded recording: $error');
    problem = 'contentPlaybackError';
  }
  if (problem == null) {
    onStarted?.call();
    return;
  }
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(strings[problem]),
        action: problem == 'contentPlaybackError'
            ? null
            : SnackBarAction(
                label: strings['layerOpenDownloads'],
                onPressed: () => scope.openPack(asset.pack),
              ),
      ),
    );
}

/// A downloadable recording: plays here once its collection is downloaded,
/// otherwise opens the collection in Downloads.
class DownloadRow extends StatelessWidget {
  const DownloadRow(
    this.session, {
    super.key,
    required this.asset,
    required this.scope,
    required this.onOpenStage,
    this.displayTitle,
  });
  final ListeningSession session;
  final DownloadAsset asset;
  final DownloadsScope scope;
  final VoidCallback onOpenStage;
  final String? displayTitle;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: scope.shelf,
    builder: (context, _) {
      final shelf = scope.shelf;
      final pack = shelf.catalog.packs[asset.pack]!;
      final ready = shelf.ready(asset);
      final language = languageOf(context);
      return SessionSelect(
        session: session,
        select: (s) => (
          current: s.downloadedTrack?.id == asset.id,
          playing:
              s.downloadedTrack?.id == asset.id && (s.playing || s.playPending),
          busy: s.busy,
        ),
        builder: (context, v) {
          final detail = ready
              ? (v.current
                    ? tr(context, 'nowPlaying')
                    : '${pack.titleIn(language)} · ${formatDuration(asset.duration)}')
              : tr(
                  context,
                  'contentInCollection',
                ).replaceAll('{pack}', pack.titleIn(language));
          Future<void> play() => listenToDownload(
            context,
            session,
            asset,
            scope,
            onStarted: onOpenStage,
          );
          return PressMenu(
            items: [
              if (ready && !v.busy)
                PressAction(
                  v.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  tr(context, v.playing ? 'pause' : 'contentPlayOffline'),
                  play,
                ),
              PressAction(
                Icons.folder_open_rounded,
                tr(context, 'layerOpenDownloads'),
                () => scope.openPack(asset.pack),
              ),
            ],
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: v.busy
                  ? null
                  : ready
                  ? play
                  : () => scope.openPack(asset.pack),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                child: Row(
                  children: [
                    Cover(packCover(pack), size: 40),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayTitle ?? asset.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            detail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: v.current ? mint : soft,
                              fontFeatures: figures,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    FavoriteToggle(
                      session,
                      entry: ListeningVisual.rain,
                      download: asset.id,
                    ),
                    if (ready)
                      IconButton(
                        tooltip: tr(
                          context,
                          v.playing ? 'pause' : 'contentPlayOffline',
                        ),
                        onPressed: v.busy ? null : play,
                        icon: Icon(
                          v.playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                      )
                    else ...[
                      PackBadge(pack),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: soft,
                        size: 20,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

/// A row that scrolls sideways and fades on the side where more of it waits,
/// so a chip past the end is never missed because the row happens to end
/// neatly between two chips.
class _FadedRow extends StatefulWidget {
  const _FadedRow({required this.child});
  final Widget child;

  @override
  State<_FadedRow> createState() => _FadedRowState();
}

class _FadedRowState extends State<_FadedRow> {
  bool _before = false, _after = false;

  bool _read(ScrollMetrics m) {
    final before = m.extentBefore > 1, after = m.extentAfter > 1;
    if (before != _before || after != _after) {
      setState(() {
        _before = before;
        _after = after;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    const clear = Color(0x00000000), full = Color(0xFF000000);
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) => _read(n.metrics),
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: (n) => _read(n.metrics),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) {
            final edge = (48 / rect.width).clamp(0.0, .5);
            return LinearGradient(
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.centerEnd,
              colors: [
                _before ? clear : full,
                full,
                full,
                _after ? clear : full,
              ],
              stops: [0, edge, 1 - edge, 1],
            ).createShader(rect, textDirection: Directionality.of(context));
          },
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
