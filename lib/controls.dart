import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'design.dart';
import 'rain_edition.dart';
import 'session.dart';

String countdown(Duration duration) {
  final seconds = duration.inSeconds;
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

Future<T?> modal<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 620),
      backgroundColor: surface,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: SafeArea(
          top: false,
          left: false,
          right: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * .85,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 2, 24, 24),
              child: child,
            ),
          ),
        ),
      ),
    );

class PlayButton extends StatelessWidget {
  const PlayButton(this.session, {super.key, this.small = false, this.entry});
  final ListeningSession session;
  final bool small;
  final ListeningVisual? entry;
  @override
  Widget build(BuildContext context) {
    final isCurrent = entry == null || session.selectedLayer == entry!.layer;
    final playing = isCurrent && session.playing;
    final loading = isCurrent && session.busy;
    final action = session.busy
        ? null
        : entry == null
        ? session.togglePlayback
        : () => session.toggleEntry(entry!.layer);
    final label = tr(
      context,
      loading
          ? 'loading'
          : playing
          ? 'pause'
          : isCurrent && session.heard
          ? 'resume'
          : 'listen',
    );
    final icon = loading
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(
            playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
            size: small ? 24 : 22,
          );
    if (small) {
      return IconButton.filled(
        tooltip: label,
        onPressed: action,
        style: IconButton.styleFrom(
          backgroundColor: entry?.accent,
          foregroundColor: entry == null ? null : background,
        ),
        icon: icon,
      );
    }
    return FilledButton.icon(
      onPressed: action,
      style: entry == null
          ? null
          : FilledButton.styleFrom(backgroundColor: entry!.accent),
      icon: icon,
      label: Text(label),
    );
  }
}

class PerspectiveChips extends StatelessWidget {
  const PerspectiveChips(this.session, {super.key});
  final ListeningSession session;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(tr(context, 'perspective'), style: const TextStyle(color: soft)),
      const SizedBox(height: 4),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final sheltered in [true, false])
            ChoiceChip(
              label: Text(tr(context, sheltered ? 'sheltered' : 'openAir')),
              selected: session.sheltered == sheltered,
              onSelected: session.busy
                  ? null
                  : (_) => session.choosePerspective(sheltered),
            ),
        ],
      ),
    ],
  );
}

class RainEditionPicker extends StatelessWidget {
  const RainEditionPicker(this.session, {super.key});
  final ListeningSession session;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(tr(context, 'rainEdition'), style: const TextStyle(color: soft)),
      const SizedBox(height: 4),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final edition in RainEdition.values)
            ChoiceChip(
              label: Text(tr(context, edition.title)),
              selected: session.rain == edition,
              onSelected: session.busy
                  ? null
                  : (_) => session.chooseRain(edition),
            ),
        ],
      ),
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          tr(context, session.rain.detail),
          style: const TextStyle(color: soft),
        ),
      ),
    ],
  );
}

class FavoriteButton extends StatelessWidget {
  const FavoriteButton(
    this.session, {
    super.key,
    this.entry = ListeningVisual.world,
  });
  final ListeningSession session;
  final ListeningVisual entry;
  @override
  Widget build(BuildContext context) {
    final saved = session.isFavorite(entry.layer);
    return IconButton(
      tooltip: tr(context, saved ? 'unfavorite' : 'favorite'),
      isSelected: saved,
      onPressed: () => session.toggleFavorite(entry.layer),
      icon: Icon(
        saved ? Icons.favorite_rounded : Icons.favorite_outline_rounded,
        color: saved ? entry.accent : paper,
      ),
    );
  }
}

class SleepSheet extends StatefulWidget {
  const SleepSheet(this.session, {super.key});
  final ListeningSession session;
  @override
  State<SleepSheet> createState() => _SleepSheetState();
}

class _SleepSheetState extends State<SleepSheet> {
  final _field = TextEditingController(text: '30');
  bool _bad = false;
  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(tr(context, 'timer'), style: display(32)),
      const SizedBox(height: 10),
      Text(tr(context, 'timerInfo')),
      const SizedBox(height: 18),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final n in [15, 30, 45, 60])
            ChoiceChip(
              showCheckmark: false,
              label: Text(tr(context, 'min').replaceAll('{n}', '$n')),
              selected: _field.text == '$n',
              onSelected: (_) => setState(() {
                _field.text = '$n';
                _bad = false;
              }),
            ),
        ],
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _field,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(3),
        ],
        decoration: InputDecoration(
          labelText: tr(context, 'minutes'),
          errorText: _bad ? tr(context, 'timerInvalid') : null,
        ),
        onChanged: (_) => setState(() => _bad = false),
      ),
      const SizedBox(height: 20),
      Wrap(
        spacing: 8,
        children: [
          FilledButton(
            onPressed: () {
              final n = int.tryParse(_field.text);
              if (n == null || n < 1 || n > 720) {
                setState(() => _bad = true);
                return;
              }
              widget.session.setSleep(Duration(minutes: n));
              Navigator.pop(context);
            },
            child: Text(tr(context, 'setTimer')),
          ),
          if (widget.session.sleepEnd != null)
            TextButton(
              onPressed: () {
                widget.session.setSleep(null);
                Navigator.pop(context);
              },
              child: Text(tr(context, 'stopTimer')),
            ),
        ],
      ),
    ],
  );
}

class TimerButton extends StatelessWidget {
  const TimerButton(this.session, {super.key});
  final ListeningSession session;
  @override
  Widget build(BuildContext context) {
    final label = tr(context, 'timer');
    if (session.sleepEnd != null) {
      return TextButton.icon(
        onPressed: () => modal(context, SleepSheet(session)),
        icon: const Icon(Icons.bedtime_outlined, size: 18),
        label: Text(countdown(session.remaining)),
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      );
    }
    return IconButton(
      tooltip: label,
      onPressed: () => modal(context, SleepSheet(session)),
      icon: const Icon(Icons.bedtime_outlined),
    );
  }
}

class SaveSheet extends StatefulWidget {
  const SaveSheet(this.session, {super.key});
  final ListeningSession session;
  @override
  State<SaveSheet> createState() => _SaveSheetState();
}

class _SaveSheetState extends State<SaveSheet> {
  final field = TextEditingController();
  bool bad = false;
  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  void submit() {
    try {
      widget.session.saveMix(field.text);
      Navigator.pop(context, true);
    } on FormatException {
      setState(() => bad = true);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(tr(context, 'saveMix'), style: display(32)),
      const SizedBox(height: 12),
      Text(tr(context, 'mixNamesHint')),
      const SizedBox(height: 16),
      TextField(
        controller: field,
        autofocus: true,
        maxLength: 64,
        decoration: InputDecoration(
          labelText: tr(context, 'mixName'),
          errorText: bad ? tr(context, 'mixInvalid') : null,
        ),
        onSubmitted: (_) => submit(),
      ),
      const SizedBox(height: 12),
      FilledButton(onPressed: submit, child: Text(tr(context, 'save'))),
    ],
  );
}

class AboutSheet extends StatelessWidget {
  const AboutSheet({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      const Brand(),
      const SizedBox(height: 12),
      Text(tr(context, 'version'), style: const TextStyle(color: soft)),
      const SizedBox(height: 16),
      Text(tr(context, 'privacy')),
      const SizedBox(height: 16),
      for (final (label, asset) in const [
        ('privacyPolicy', 'docs/PRIVACY_POLICY.md'),
        ('termsOfService', 'docs/TERMS_OF_SERVICE.md'),
      ])
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(tr(context, label)),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(builder: (_) => _LegalPage(label, asset)),
          ),
        ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.music_note_outlined),
        title: Text(tr(context, 'credits')),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => modal(context, _Credits()),
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.article_outlined),
        title: Text(tr(context, 'licenses')),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => showLicensePage(
          context: context,
          applicationName: 'Sonvella',
          applicationVersion: '0.1.0',
        ),
      ),
    ],
  );
}

class _LegalPage extends StatefulWidget {
  const _LegalPage(this.label, this.asset);

  final String label, asset;

  @override
  State<_LegalPage> createState() => _LegalPageState();
}

class _LegalPageState extends State<_LegalPage> {
  late final _document = rootBundle.loadString(widget.asset);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr(context, widget.label))),
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: FutureBuilder<String>(
            future: _document,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text(tr(context, 'legalDocumentError')));
              }
              final source = snapshot.data;
              if (source == null) {
                return const Center(child: CircularProgressIndicator());
              }
              final language = Localizations.localeOf(context).languageCode;
              final parts = source.split(RegExp(r'<!-- (?:en|vi) -->'));
              if (parts.length != 3) {
                return Center(child: Text(tr(context, 'legalDocumentError')));
              }
              final paragraphs = parts[language == 'vi' ? 2 : 1].trim().split(
                RegExp(r'\r?\n[ \t]*\r?\n'),
              );
              return SelectionArea(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 36),
                  itemCount: paragraphs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final paragraph = paragraphs[index].trim();
                    if (paragraph.startsWith('## ')) {
                      return Semantics(
                        header: true,
                        child: Text(
                          paragraph.substring(3),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      );
                    }
                    return Text(
                      paragraph.replaceAll('**', ''),
                      style: Theme.of(context).textTheme.bodyLarge,
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
}

class _Credits extends StatelessWidget {
  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
    future: rootBundle.loadString('assets/registry/sound_credits.json'),
    builder: (context, snap) {
      if (snap.hasError) return Text(tr(context, 'creditsError'));
      if (!snap.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final entries = jsonDecode(snap.data!) as List;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tr(context, 'credits'), style: display(32)),
          const SizedBox(height: 12),
          for (final e in entries)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(e['title'] as String),
              subtitle: Text(
                [e['author'], e['license'], e['attribution']]
                    .whereType<String>()
                    .where((s) => s.isNotEmpty)
                    .toSet()
                    .join(' · '),
              ),
            ),
        ],
      );
    },
  );
}
