import 'package:material_ui/material_ui.dart';

import 'controls.dart';
import 'design.dart';
import 'listening.dart';
import 'mix_code_sheet.dart';
import 'session.dart';

class ListeningRoom extends StatelessWidget {
  const ListeningRoom(
    this.session,
    this.openEntry,
    this.openExplore, {
    super.key,
  });
  final ListeningSession session;
  final ValueChanged<ListeningVisual> openEntry;
  final VoidCallback openExplore;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final narrow = box.maxWidth < 620;
      const visual = ListeningVisual.aria;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(narrow ? 19 : 24),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Atmosphere(
                    visual: visual,
                    animate:
                        session.playing &&
                        session.selectedLayer == visual.layer,
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: narrow
                            ? Alignment.bottomCenter
                            : Alignment.centerLeft,
                        end: narrow
                            ? Alignment.topCenter
                            : Alignment.centerRight,
                        colors: const [
                          Color(0xf0100b0b),
                          Color(0xb5100b0b),
                          Color(0x08100b0b),
                        ],
                        stops: narrow ? const [0, .46, 1] : const [0, .44, .9],
                      ),
                    ),
                  ),
                ),
                Container(
                  constraints: BoxConstraints(minHeight: narrow ? 345 : 386),
                  alignment: Alignment.bottomLeft,
                  padding: EdgeInsets.fromLTRB(
                    narrow ? 21 : 40,
                    65,
                    20,
                    narrow ? 22 : 34,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 610),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Eyebrow(tr(context, 'ariaRelease'), color: amber),
                        const SizedBox(height: 10),
                        Text(
                          tr(context, 'ariaTitle'),
                          style: display(narrow ? 62 : 91),
                        ),
                        const SizedBox(height: 9),
                        Text(
                          tr(context, 'ariaCredits'),
                          style: const TextStyle(color: paper, fontSize: 15),
                        ),
                        const SizedBox(height: 19),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            PlayButton(session, entry: visual),
                            FavoriteButton(session, entry: visual),
                            IconButton.filledTonal(
                              tooltip: tr(context, 'openPlayer'),
                              icon: const Icon(Icons.fullscreen_rounded),
                              onPressed: session.busy
                                  ? null
                                  : () => openEntry(visual),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 23),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(tr(context, 'sounds'), style: display(narrow ? 28 : 33)),
              TextButton.icon(
                onPressed: openExplore,
                label: Text(tr(context, 'browseCollection')),
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AudioEntryRow(
            session,
            ListeningVisual.world,
            () => openEntry(ListeningVisual.world),
          ),
        ],
      );
    },
  );
}

class LayerTile extends StatelessWidget {
  const LayerTile(
    this.index,
    this.session, {
    super.key,
    this.compact = false,
    this.studio = false,
  });
  final int index;
  final ListeningSession session;
  final bool compact, studio;
  @override
  Widget build(BuildContext context) {
    final s = session,
        i = index,
        color = layerColors[i],
        title = tr(context, layerKeys[i]);
    final muted = s.muted.contains(i);
    final level = LevelSlider(
      label: '$title · ${tr(context, 'level')}',
      value: s.gains[i],
      color: color,
      onChanged: (v) => s.changeGain(i, v),
    );
    final icon = DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: .115),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(11),
        child: Icon(layerIcons[i], color: color, size: 22),
      ),
    );
    final titleText = Text(
      title,
      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
    );
    final detail = Text(
      tr(context, layerSubKeys[i]),
      style: const TextStyle(fontSize: 13, color: soft),
    );
    return Container(
      margin: EdgeInsets.only(bottom: compact ? 0 : 10),
      padding: EdgeInsets.all(compact ? 16 : 12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: line.withValues(alpha: .65)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              icon,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [titleText, detail],
                ),
              ),
              if (!compact)
                IconButton(
                  tooltip: '${tr(context, muted ? 'unmute' : 'mute')} · $title',
                  onPressed: () => s.toggleMute(i),
                  isSelected: muted,
                  icon: Icon(
                    muted
                        ? Icons.volume_off_outlined
                        : Icons.volume_up_outlined,
                    size: 20,
                  ),
                ),
            ],
          ),
          Row(
            children: [
              Expanded(child: level),
              SizedBox(
                width: 44,
                child: Text(
                  '${(s.gains[i] * 100).round()}%',
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontSize: 12, color: soft),
                ),
              ),
            ],
          ),
          if (studio)
            FilterChip(
              selected: s.solo == i,
              label: Text(tr(context, 'solo')),
              onSelected: (_) => s.toggleSolo(i),
            ),
        ],
      ),
    );
  }
}

class StudioRoom extends StatelessWidget {
  const StudioRoom(this.session, {super.key});
  final ListeningSession session;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Eyebrow(tr(context, 'mix')),
            const SizedBox(height: 5),
            Text(tr(context, 'world'), style: display(33)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                PlayButton(session, entry: ListeningVisual.world),
                OutlinedButton.icon(
                  onPressed: () async {
                    final saved = await modal<bool>(
                      context,
                      SaveSheet(session),
                    );
                    if (context.mounted && saved == true) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(tr(context, 'saved'))),
                      );
                    }
                  },
                  icon: const Icon(Icons.bookmark_add_outlined),
                  label: Text(tr(context, 'saveMix')),
                ),
                OutlinedButton.icon(
                  onPressed: () => modal(context, MixCodeSheet(session)),
                  icon: const Icon(Icons.swap_horiz_rounded),
                  label: Text(tr(context, 'mixTransfer')),
                ),
              ],
            ),
            const SizedBox(height: 14),
            RainEditionPicker(session),
            const SizedBox(height: 14),
            PerspectiveChips(session),
            const SizedBox(height: 14),
            Text(tr(context, 'master')),
            LevelSlider(
              label: tr(context, 'master'),
              value: session.master,
              onChanged: session.changeMaster,
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(tr(context, 'volumeLevels'), style: display(28)),
          TextButton(
            onPressed: session.resetMix,
            child: Text(tr(context, 'reset')),
          ),
        ],
      ),
      const SizedBox(height: 8),
      LayoutBuilder(
        builder: (context, size) {
          final cols =
              size.maxWidth >= 780 &&
              MediaQuery.textScalerOf(context).scale(16) < 21;
          final tiles = [
            for (var i = 0; i < 3; i++) LayerTile(i, session, studio: true),
          ];
          return cols
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < 3; i++) ...[
                      if (i > 0) const SizedBox(width: 12),
                      Expanded(child: tiles[i]),
                    ],
                  ],
                )
              : Column(children: tiles);
        },
      ),
    ],
  );
}

class WorldRow extends StatelessWidget {
  const WorldRow(this.session, this.open, {super.key});
  final ListeningSession session;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.asset(
        artPath,
        width: 58,
        height: 58,
        fit: BoxFit.cover,
        alignment: Alignment.centerRight,
      ),
    ),
    title: Text(tr(context, 'world')),
    subtitle: Text(tr(context, 'collection')),
    trailing: FavoriteButton(session),
    onTap: open,
  );
}

class LibraryRoom extends StatelessWidget {
  const LibraryRoom(
    this.session,
    this.open,
    this.goStudio, {
    super.key,
    this.openDownloads,
  });
  final ListeningSession session;
  final ValueChanged<ListeningVisual> open;
  final VoidCallback goStudio;
  final VoidCallback? openDownloads;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (openDownloads != null) ...[
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.download_for_offline_outlined),
          title: Text(tr(context, 'contentDownloads')),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: openDownloads,
        ),
        const Divider(height: 28),
      ],
      Text(tr(context, 'favorites'), style: display(28)),
      const SizedBox(height: 8),
      if (session.favorite)
        WorldRow(session, () => open(ListeningVisual.world))
      else if (ListeningVisual.values
          .skip(1)
          .every((item) => !session.isFavorite(item.layer)))
        Text(tr(context, 'favoriteEmpty'), style: const TextStyle(color: soft)),
      for (final item in ListeningVisual.values.skip(1))
        if (session.isFavorite(item.layer))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: AudioEntryRow(session, item, () => open(item)),
          ),
      const Divider(height: 38),
      Text(tr(context, 'savedMixes'), style: display(28)),
      const SizedBox(height: 8),
      if (session.mixes.isEmpty)
        Text(tr(context, 'mixEmpty'), style: const TextStyle(color: soft)),
      for (final mix in session.mixes)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.tune),
          title: Text(mix.name),
          subtitle: Text(tr(context, 'restoreMix')),
          onTap: session.busy
              ? null
              : () async {
                  final loaded = await session.loadMix(mix);
                  if (loaded && context.mounted) goStudio();
                },
          trailing: IconButton(
            tooltip: tr(context, 'removeMix'),
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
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
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(tr(ctx, 'remove')),
                    ),
                  ],
                ),
              );
              if (remove == true) session.removeMix(mix);
            },
          ),
        ),
      if (session.heard) ...[
        const Divider(height: 38),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(tr(context, 'recent'), style: display(28)),
            TextButton(
              onPressed: session.clearHistory,
              child: Text(tr(context, 'clearHistory')),
            ),
          ],
        ),
        AudioEntryRow(
          session,
          ListeningVisual.forLayer(session.selectedLayer),
          () => open(ListeningVisual.forLayer(session.selectedLayer)),
        ),
      ],
    ],
  );
}

String _fold(String text) {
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
  return result.replaceAll(RegExp('[\u0300-\u036f]'), '');
}

class ExploreRoom extends StatefulWidget {
  const ExploreRoom(this.session, this.openPlayer, {super.key});
  final ListeningSession session;
  final ValueChanged<ListeningVisual> openPlayer;
  @override
  State<ExploreRoom> createState() => _ExploreRoomState();
}

class _ExploreRoomState extends State<ExploreRoom> {
  final _search = TextEditingController();
  String type = 'all';
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _fold(_search.text), s = widget.session;
    bool matches(String value) =>
        q.split(RegExp(r'\s+')).every(_fold(value).contains);
    final world =
        (type == 'all' || type == 'sounds') &&
        matches(
          '${tr(context, 'world')} ${tr(context, 'searchTags')} ${tr(context, 'collection')}',
        );
    final music =
        (type == 'all' || type == 'tracks') &&
        matches(
          '${tr(context, 'score')} ${tr(context, 'ariaCredits')} ${tr(context, 'soloPiano')}',
        );
    final field = [
      for (final item in [ListeningVisual.rain, ListeningVisual.wind])
        if ((type == 'all' || type == 'layers') &&
            matches('${tr(context, item.title)} ${tr(context, item.subtitle)}'))
          item,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: tr(context, 'search'),
            prefixIcon: const Icon(Icons.search),
            suffixIcon: q.isEmpty
                ? null
                : IconButton(
                    tooltip: tr(context, 'resetSearch'),
                    onPressed: () => setState(_search.clear),
                    icon: const Icon(Icons.close),
                  ),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 7,
          children: [
            for (final key in ['all', 'tracks', 'sounds', 'layers'])
              ChoiceChip(
                showCheckmark: false,
                label: Text(tr(context, key)),
                selected: type == key,
                onSelected: (_) => setState(() => type = key),
              ),
          ],
        ),
        const SizedBox(height: 24),
        if (music) ...[
          Text(tr(context, 'tracks'), style: display(29)),
          const SizedBox(height: 8),
          AudioEntryRow(
            s,
            ListeningVisual.aria,
            () => widget.openPlayer(ListeningVisual.aria),
          ),
          const SizedBox(height: 24),
        ],
        if (world) ...[
          Text(tr(context, 'sounds'), style: display(27)),
          const SizedBox(height: 8),
          AudioEntryRow(
            s,
            ListeningVisual.world,
            () => widget.openPlayer(ListeningVisual.world),
          ),
          const SizedBox(height: 24),
        ],
        if (field.isNotEmpty) ...[
          Text(tr(context, 'layers'), style: display(27)),
          const SizedBox(height: 8),
          for (final item in field)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AudioEntryRow(s, item, () => widget.openPlayer(item)),
            ),
        ],
        if (!world && !music && field.isEmpty)
          Text(tr(context, 'noResults'), style: const TextStyle(color: soft)),
      ],
    );
  }
}
