import 'package:material_ui/material_ui.dart';

import '../design.dart';
import 'catalog.dart';

/// Sources whose full names are long and whose licence needs no credit line.
/// A CC BY credit is never swapped for a short name: the author stays.
const _shortSources = {
  'U.S. National Park Service': 'NPS',
  'Wikimedia Commons': 'Wikimedia',
  'wNoise.org': 'wNoise',
};

/// The source in a few words: parentheses dropped, cut at the first clause,
/// at most 28 characters. The full credit stays in [showCredit].
String shortCredit(String credit, String license) {
  var text = credit.replaceAll(RegExp(r'\s*\([^)]*\)'), '').trim();
  if (!license.startsWith('CC-BY')) {
    final mapped = _shortSources[text];
    if (mapped != null) return mapped;
  }
  final cut = text.indexOf(RegExp(r'[,;]\s|(?<=[a-z]{3})\.\s'));
  if (cut > 0) text = text.substring(0, cut).trim();
  if (text.length > 28) text = '${text.substring(0, 27).trimRight()}…';
  return text.isEmpty ? credit : text;
}

/// "CC0", "Public domain", "CC BY 4.0".
String shortLicense(BuildContext context, String id) => switch (id) {
  'CC0-1.0' => 'CC0',
  'Public-Domain-Verified' => tr(context, 'licensePublicDomain'),
  final value when value.startsWith('CC-BY-') => 'CC BY ${value.substring(6)}',
  final value => value.replaceAll('-', ' '),
};

/// The licence's full name and its deed, for the credit sheet.
(String, String?) fullLicense(BuildContext context, String id) => switch (id) {
  'CC0-1.0' => (
    'CC0 1.0 Universal',
    'https://creativecommons.org/publicdomain/zero/1.0/',
  ),
  'CC-BY-4.0' => (
    'Creative Commons Attribution 4.0',
    'https://creativecommons.org/licenses/by/4.0/',
  ),
  'CC-BY-3.0' => (
    'Creative Commons Attribution 3.0',
    'https://creativecommons.org/licenses/by/3.0/',
  ),
  'Public-Domain-Verified' => (tr(context, 'licensePublicDomainLong'), null),
  final value => (value, null),
};

/// Title, recordist, full credit, licence and source of one recording.
Future<void> showCredit(BuildContext context, DownloadAsset track) =>
    showCreditDetails(
      context,
      title: track.title,
      author: track.author,
      credit: track.credit,
      license: track.license,
      source: track.source,
    );

/// The credit sheet: every field a licence asks for, selectable, nothing
/// fetched. [credit] is the full attribution line when the licence needs one.
Future<void> showCreditDetails(
  BuildContext context, {
  required String title,
  required String author,
  required String credit,
  required String license,
  required String source,
}) {
  final (name, deed) = fullLicense(context, license);
  Widget row(String label, String value) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: soft)),
        const SizedBox(height: 2),
        SelectableText(value, style: const TextStyle(fontSize: 15)),
      ],
    ),
  );
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 620),
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(tr(context, 'contentCredit'), style: display(24)),
            ),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(color: soft)),
            row(tr(context, 'contentCreditAuthor'), author),
            if (credit != author) row(tr(context, 'contentCreditLine'), credit),
            row(
              tr(context, 'contentCreditLicense'),
              deed == null ? name : '$name\n$deed',
            ),
            if (source.isNotEmpty)
              row(tr(context, 'contentCreditSource'), source),
          ],
        ),
      ),
    ),
  );
}
