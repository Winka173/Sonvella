import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../content/credit.dart';
import '../design.dart';
import 'common.dart';
import 'library.dart' show fold;

/// One bundled or downloadable recording's credit, as the registry ships it.
class SoundCredit {
  const SoundCredit({
    required this.title,
    required this.author,
    required this.license,
    required this.source,
    this.attribution,
  });

  factory SoundCredit.fromJson(Map<String, dynamic> json) => SoundCredit(
    title: json['title'] as String,
    author: json['author'] as String,
    license: json['license'] as String,
    source: json['sourceUrl'] as String? ?? '',
    attribution: json['attribution'] as String?,
  );

  final String title, author, license, source;

  /// The full credit line a CC BY licence asks for; null when none is due.
  final String? attribution;

  /// The title without a file extension or underscores. A bare number
  /// ("1") takes the name of its source page ("Space portal sounds 1").
  String get readableTitle => readableCreditTitle(title, source);

  /// "Freesound", "OpenGameArt": the source in one or two words.
  String get sourceName => creditSourceName(source);

  LicenceGroup get group => switch (license) {
    final id when id.startsWith('CC-BY') => LicenceGroup.attribution,
    'Public-Domain-Verified' => LicenceGroup.publicDomain,
    _ => LicenceGroup.cc0,
  };
}

/// Credits are shown in three groups: those whose licence requires the
/// credit first, then public domain, then CC0.
enum LicenceGroup { attribution, publicDomain, cc0 }

final _extension = RegExp(
  r'\.(wav|wave|mp3|flac|ogg|oga|opus|aiff?|m4a)$',
  caseSensitive: false,
);

String readableCreditTitle(String raw, String source) {
  var text = raw
      .trim()
      .replaceAll(_extension, '')
      .replaceAll('_', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (RegExp(r'^\d+$').hasMatch(text)) {
    final segments = Uri.tryParse(source)?.pathSegments ?? const <String>[];
    final slug = segments.where((s) => s.isNotEmpty).lastOrNull ?? '';
    final words = slug
        .replaceAll(RegExp('[-_]+'), ' ')
        .replaceFirst(RegExp(r'^\d+\s+'), '')
        .trim();
    if (words.isNotEmpty && !RegExp(r'^\d+$').hasMatch(words)) {
      text = '$words $text';
    }
  }
  if (text.isEmpty) return raw;
  return text[0].toUpperCase() + text.substring(1);
}

const _sourceNames = {
  'freesound.org': 'Freesound',
  'opengameart.org': 'OpenGameArt',
  'lpc.opengameart.org': 'OpenGameArt',
  'bigsoundbank.com': 'BigSoundBank',
  'nps.gov': 'National Park Service',
  'commons.wikimedia.org': 'Wikimedia Commons',
  'sfxjar.com': 'SFX Jar',
  'wnoise.org': 'wNoise',
  'archive.org': 'Internet Archive',
};

String creditSourceName(String source) {
  final host = (Uri.tryParse(source)?.host ?? '').replaceFirst('www.', '');
  if (host.isEmpty) return '';
  return _sourceNames[host] ?? (host.endsWith('.itch.io') ? 'itch.io' : host);
}

List<SoundCredit>? _credits;

/// Parsed once per run (the list is a few hundred kilobytes); a second visit
/// gets the parsed list at once.
Future<List<SoundCredit>> loadSoundCredits(AssetBundle bundle) {
  final cached = _credits;
  if (cached != null) return SynchronousFuture(cached);
  return bundle
      .loadString('assets/registry/sound_credits.json')
      .then(
        (text) => _credits = [
          for (final item in jsonDecode(text) as List)
            SoundCredit.fromJson(item as Map<String, dynamic>),
        ],
      );
}

/// Who made each recording, and under which licence. Grouped by licence
/// (credits the licence requires first) and by recordist, searchable, each
/// recording opening its full credit, licence and source.
class CreditsPage extends StatefulWidget {
  const CreditsPage({super.key});

  @override
  State<CreditsPage> createState() => _CreditsPageState();
}

class _CreditsPageState extends State<CreditsPage> {
  final _search = TextEditingController();
  late final _load = loadSoundCredits(rootBundle);
  LicenceGroup? _group;

  /// Recordists whose whole list is open; the rest show their first five.
  final _open = <String>{};
  static const _preview = 5;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(tr(context, 'credits')),
        Expanded(
          child: FutureBuilder<List<SoundCredit>>(
            future: _load,
            builder: (context, snap) {
              if (snap.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      tr(context, 'creditsError'),
                      style: const TextStyle(color: soft),
                    ),
                  ),
                );
              }
              final credits = snap.data;
              if (credits == null) {
                return const Center(child: CircularProgressIndicator());
              }
              return _list(context, credits);
            },
          ),
        ),
      ],
    ),
  );

  Widget _list(BuildContext context, List<SoundCredit> credits) {
    final words = fold(_search.text)
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    bool matches(SoundCredit c) =>
        words.isEmpty ||
        words.every(
          fold('${c.readableTitle} ${c.title} ${c.author} ${c.sourceName}')
              .contains,
        );
    final counts = {
      for (final group in LicenceGroup.values)
        group: credits.where((c) => c.group == group).length,
    };
    final authors = credits.map((c) => c.author).toSet().length;
    final rows = <Widget>[];
    var shown = 0;
    for (final group in LicenceGroup.values) {
      if (_group != null && _group != group) continue;
      final found = credits.where((c) => c.group == group && matches(c));
      if (found.isEmpty) continue;
      final byAuthor = <String, List<SoundCredit>>{};
      for (final c in found) {
        byAuthor.putIfAbsent(c.author, () => []).add(c);
      }
      final names = byAuthor.keys.toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      rows.add(
        Padding(
          padding: EdgeInsets.only(top: shown == 0 ? 8 : 36),
          child: SectionHead(
            _groupTitle(context, group),
            trailing: Text(
              '${found.length}',
              style: const TextStyle(
                fontSize: 13,
                color: soft,
                fontFeatures: figures,
              ),
            ),
          ),
        ),
      );
      for (final name in names) {
        final items = byAuthor[name]!
          ..sort(
            (a, b) => a.readableTitle.toLowerCase().compareTo(
              b.readableTitle.toLowerCase(),
            ),
          );
        final key = '${group.name}/$name';
        final open = _open.contains(key) || words.isNotEmpty;
        rows.add(_AuthorHead(name: name, items: items));
        for (final c in open ? items : items.take(_preview)) {
          rows.add(_CreditRow(c));
        }
        if (!open && items.length > _preview) {
          rows.add(
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: EdgeWords(
                start: true,
                child: TextButton(
                  style: TextButton.styleFrom(foregroundColor: soft),
                  onPressed: () => setState(() => _open.add(key)),
                  child: Text(
                    tr(
                      context,
                      'creditsShowAll',
                    ).replaceAll('{n}', '${items.length}'),
                  ),
                ),
              ),
            ),
          );
        }
      }
      shown += found.length;
    }
    final head = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          tr(context, 'creditsIntro')
              .replaceAll('{n}', '${credits.length}')
              .replaceAll('{authors}', '$authors'),
          style: const TextStyle(color: soft, fontSize: 15),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: tr(context, 'creditsSearch'),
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
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final group in [null, ...LicenceGroup.values])
              ChoiceChip(
                label: Text(
                  '${group == null ? tr(context, 'all') : _chipLabel(context, group)} · ${group == null ? credits.length : counts[group]}',
                  style: const TextStyle(fontFeatures: figures),
                ),
                selected: _group == group,
                onSelected: (_) => setState(() => _group = group),
              ),
          ],
        ),
        if (shown == 0)
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tr(context, 'creditsNone'),
                    style: const TextStyle(color: soft),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _search.clear();
                    _group = null;
                  }),
                  child: Text(tr(context, 'showAll')),
                ),
              ],
            ),
          ),
      ],
    );
    return SafeArea(
      top: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
            itemCount: rows.length + 1,
            itemBuilder: (context, index) =>
                index == 0 ? head : rows[index - 1],
          ),
        ),
      ),
    );
  }

  String _groupTitle(BuildContext context, LicenceGroup group) =>
      switch (group) {
        LicenceGroup.attribution => tr(context, 'creditsGroupAttribution'),
        LicenceGroup.publicDomain => tr(context, 'licensePublicDomain'),
        LicenceGroup.cc0 => tr(context, 'creditsGroupCc0'),
      };

  String _chipLabel(BuildContext context, LicenceGroup group) =>
      switch (group) {
        LicenceGroup.attribution => tr(context, 'creditsChipAttribution'),
        LicenceGroup.publicDomain => tr(context, 'licensePublicDomain'),
        LicenceGroup.cc0 => 'CC0',
      };
}

/// A recordist: name, how many recordings, and where they come from.
class _AuthorHead extends StatelessWidget {
  const _AuthorHead({required this.name, required this.items});
  final String name;
  final List<SoundCredit> items;

  @override
  Widget build(BuildContext context) {
    final sources = items
        .map((c) => c.sourceName)
        .where((s) => s.isNotEmpty)
        .toSet();
    final count = tr(
      context,
      items.length == 1 ? 'contentOneRecording' : 'contentRecordings',
    ).replaceAll('{count}', '${items.length}');
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 2),
      child: Semantics(
        header: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            Text(
              [count, ...sources].join(' · '),
              style: const TextStyle(
                fontSize: 13,
                color: soft,
                fontFeatures: figures,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One recording: its readable title and licence; a tap opens the full
/// credit line, the licence's deed and the source address.
class _CreditRow extends StatelessWidget {
  const _CreditRow(this.credit);
  final SoundCredit credit;

  @override
  Widget build(BuildContext context) {
    final title = credit.readableTitle;
    return Semantics(
      button: true,
      label: tr(context, 'contentCreditFor').replaceAll('{title}', title),
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => showCreditDetails(
          context,
          title: title,
          author: credit.author,
          credit: credit.attribution ?? credit.author,
          license: credit.license,
          source: credit.source,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  shortLicense(context, credit.license),
                  style: const TextStyle(fontSize: 13, color: soft),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded, color: soft, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
