import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'design.dart';
import 'pro/entitlement.dart';
import 'pro/pro_sheet.dart';
import 'pro/sleep_program_sheet.dart';
import 'ui/common.dart';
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
      // Sheets cover the bottom navigation on a phone, never sit above it.
      useRootNavigator: true,
      constraints: const BoxConstraints(maxWidth: 620),
      backgroundColor: surface,
      sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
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

/// A text field's length counter, shown only within a quarter of its limit:
/// "0/64" at rest is noise for a short name.
Widget? nearLimitCounter(
  BuildContext context, {
  required int currentLength,
  required bool isFocused,
  required int? maxLength,
}) => maxLength == null || currentLength < maxLength * 3 ~/ 4
    ? null
    : Text(
        '$currentLength/$maxLength',
        style: const TextStyle(
          fontSize: 12,
          color: soft,
          fontFeatures: figures,
        ),
      );

class SleepSheet extends StatefulWidget {
  const SleepSheet(this.session, {super.key, this.entitlement});
  final ListeningSession session;
  final SubscriptionEntitlement? entitlement;
  @override
  State<SleepSheet> createState() => _SleepSheetState();
}

class _SleepSheetState extends State<SleepSheet> {
  final _field = TextEditingController(text: '30');
  late final SubscriptionEntitlement _fallbackEntitlement =
      SubscriptionEntitlement.none();
  bool _bad = false;
  late bool _programsTab = widget.session.activeSleepProgram != null;

  SubscriptionEntitlement get _entitlement =>
      widget.entitlement ?? _fallbackEntitlement;

  @override
  void dispose() {
    _field.dispose();
    _fallbackEntitlement.dispose();
    super.dispose();
  }

  bool get _mobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  String _fadeLabel(BuildContext context, int seconds) => seconds < 60
      ? tr(context, 'secondsShort').replaceAll('{n}', '$seconds')
      : tr(context, 'min').replaceAll('{n}', '${seconds ~/ 60}');

  void _set(int minutes) {
    widget.session.setSleep(Duration(minutes: minutes));
    Navigator.pop(context);
  }

  void _custom() {
    final n = int.tryParse(_field.text);
    if (n == null || n < 1 || n > 720) {
      setState(() => _bad = true);
      return;
    }
    _set(n);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _entitlement,
    builder: (context, _) {
      final isPro = _entitlement.active;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tr(context, 'timer'), style: display(28)),
          const SizedBox(height: 6),
          if (_programsTab)
            Text(
              tr(context, 'proSleepBody'),
              style: const TextStyle(color: soft),
            )
          else
            ListenableBuilder(
              listenable: widget.session,
              builder: (context, _) => Text(
                tr(context, 'timerInfoFade').replaceAll(
                  '{fade}',
                  _fadeLabel(context, widget.session.sleepFadeSeconds),
                ),
                style: const TextStyle(color: soft),
              ),
            ),
          SessionSelect(
            session: widget.session,
            select: (s) => s.sleepEnd == null
                ? null
                : (
                    left: countdown(s.remaining),
                    programName: s.activeSleepProgram == null
                        ? null
                        : (s.activeSleepProgram!.builtIn
                              ? s.activeSleepProgram!.name
                              : 'custom:${s.activeSleepProgram!.name}'),
                    stepIndex: s.sleepProgramState?.stepIndex,
                    stepCount: s.sleepProgramState?.stepCount,
                    inFade: s.sleepProgramState?.inFade ?? false,
                  ),
            builder: (context, active) => AnimatedSize(
              duration: timed(context, settle),
              curve: ease,
              child: active == null
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Panel(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tr(context, 'timerLeft'),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: soft,
                                    ),
                                  ),
                                  Text(
                                    active.left,
                                    style: const TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.w300,
                                      fontFeatures: figures,
                                    ),
                                  ),
                                  if (active.programName != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      [
                                        if (active.programName!.startsWith(
                                          'custom:',
                                        ))
                                          active.programName!.substring(7)
                                        else
                                          tr(context, active.programName!),
                                        if (active.stepCount != null &&
                                            active.stepCount! > 1 &&
                                            active.stepIndex != null)
                                          tr(context, 'sleepStepProgress')
                                              .replaceAll(
                                                '{n}',
                                                '${active.stepIndex! + 1}',
                                              )
                                              .replaceAll(
                                                '{total}',
                                                '${active.stepCount}',
                                              ),
                                        if (active.inFade)
                                          tr(context, 'sleepFading'),
                                      ].join(' · '),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: mint,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            OutlinedButton(
                              onPressed: () {
                                widget.session.setSleep(null);
                                Navigator.pop(context);
                              },
                              child: Text(tr(context, 'stopTimer')),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Segmented<bool>(
                  value: _programsTab,
                  options: [
                    (false, tr(context, 'sleepTabTimer')),
                    (true, tr(context, 'sleepTabPrograms')),
                  ],
                  onChanged: (v) => setState(() => _programsTab = v),
                ),
              ),
              if (!isPro) ...[const SizedBox(width: 10), const ProTag()],
            ],
          ),
          const SizedBox(height: 18),
          if (!_programsTab) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final n in [15, 30, 45, 60, 90])
                  OutlinedButton(
                    onPressed: () => _set(n),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(76, 48),
                    ),
                    child: Text(
                      tr(context, 'min').replaceAll('{n}', '$n'),
                      style: const TextStyle(fontFeatures: figures),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              tr(context, 'timerFade'),
              style: const TextStyle(fontSize: 13, color: soft),
            ),
            const SizedBox(height: 8),
            ListenableBuilder(
              listenable: widget.session,
              builder: (context, _) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final n in ListeningSession.sleepFades)
                    ChoiceChip(
                      key: ValueKey('fade-$n'),
                      label: Text(_fadeLabel(context, n)),
                      selected: widget.session.sleepFadeSeconds == n,
                      onSelected: (_) => widget.session.setSleepFade(n),
                    ),
                ],
              ),
            ),
            if (_mobile) ...[
              const SizedBox(height: 8),
              ListenableBuilder(
                listenable: widget.session,
                builder: (context, _) => SwitchListTile(
                  key: const ValueKey('close-when-done'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr(context, 'closeWhenDone')),
                  value: widget.session.closeWhenDone,
                  onChanged: widget.session.setCloseWhenDone,
                ),
              ),
            ],
            if (defaultTargetPlatform == TargetPlatform.android && !kIsWeb) ...[
              const SizedBox(height: 8),
              Text(
                tr(context, 'batteryTip'),
                style: const TextStyle(fontSize: 13, color: soft),
              ),
            ],
            const SizedBox(height: 20),
            // The field's label cannot wrap, so at large text the button goes
            // under the field instead of squeezing it ("Other lengt…", Mac T11).
            if (MediaQuery.textScalerOf(context).scale(16) >= 24) ...[
              TextField(
                controller: _field,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(3),
                ],
                decoration: InputDecoration(
                  labelText: tr(context, 'timerOther'),
                  errorText: _bad ? tr(context, 'timerInvalid') : null,
                ),
                onChanged: (_) => setState(() => _bad = false),
                onSubmitted: (_) => _custom(),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: _custom,
                child: Text(tr(context, 'setTimer')),
              ),
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _field,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(3),
                      ],
                      decoration: InputDecoration(
                        labelText: tr(context, 'timerOther'),
                        errorText: _bad ? tr(context, 'timerInvalid') : null,
                      ),
                      onChanged: (_) => setState(() => _bad = false),
                      onSubmitted: (_) => _custom(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: FilledButton(
                      onPressed: _custom,
                      child: Text(tr(context, 'setTimer')),
                    ),
                  ),
                ],
              ),
          ] else
            SleepProgramsPanel(
              widget.session,
              entitlement: _entitlement,
              onStarted: () => Navigator.pop(context),
            ),
        ],
      );
    },
  );
}

class TimerButton extends StatelessWidget {
  const TimerButton(this.session, {super.key, this.entitlement});
  final ListeningSession session;
  final SubscriptionEntitlement? entitlement;
  @override
  Widget build(BuildContext context) => SessionSelect(
    session: session,
    select: (s) => s.sleepEnd == null ? null : countdown(s.remaining),
    builder: (context, left) {
      void open() =>
          modal(context, SleepSheet(session, entitlement: entitlement));
      // Setting or ending the timer turns the moon over rather than
      // swapping the button in one frame.
      return AnimatedSwitcher(
        duration: timed(context, settle),
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: RotationTransition(
            turns: Tween(begin: -.08, end: 0.0).animate(a),
            child: child,
          ),
        ),
        child: left == null
            ? IconButton(
                key: const ValueKey('timer-off'),
                tooltip: tr(context, 'timer'),
                onPressed: open,
                icon: const Icon(Icons.bedtime_outlined),
              )
            : Tooltip(
                key: const ValueKey('timer-on'),
                message: tr(context, 'timer'),
                child: TextButton.icon(
                  onPressed: open,
                  icon: const Icon(Icons.bedtime_rounded, size: 18),
                  label: Text(
                    left,
                    style: const TextStyle(fontFeatures: figures),
                  ),
                ),
              ),
      );
    },
  );
}

class SaveSheet extends StatefulWidget {
  const SaveSheet(this.session, {super.key, this.entitlement});
  final ListeningSession session;
  final SubscriptionEntitlement? entitlement;
  @override
  State<SaveSheet> createState() => _SaveSheetState();
}

class _SaveSheetState extends State<SaveSheet> {
  final field = TextEditingController();
  late final SubscriptionEntitlement _fallbackEntitlement =
      SubscriptionEntitlement.none();
  bool bad = false;
  bool limitHit = false;

  SubscriptionEntitlement get _entitlement =>
      widget.entitlement ?? _fallbackEntitlement;

  @override
  void dispose() {
    field.dispose();
    _fallbackEntitlement.dispose();
    super.dispose();
  }

  Future<void> _openPro() async {
    await requirePro(
      context,
      entitlement: _entitlement,
      feature: ProFeature.unlimitedMixes,
      activeSleepSession: widget.session.sleepEnd != null,
    );
    if (mounted) setState(() => limitHit = false);
  }

  void submit() {
    try {
      widget.session.saveMix(field.text, unlimited: _entitlement.active);
      Navigator.pop(context, true);
    } on MixLimitReached {
      setState(() {
        bad = false;
        limitHit = true;
      });
    } on FormatException {
      setState(() {
        bad = true;
        limitHit = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _entitlement,
    builder: (context, _) {
      final atFreeLimit =
          !_entitlement.active &&
          !widget.session.canAddNewMix(unlimited: false);
      final limitText = tr(
        context,
        'mixLimitNotice',
      ).replaceAll('{limit}', '${widget.session.freeMixLimit}');
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tr(context, 'saveMix'), style: display(28)),
          const SizedBox(height: 6),
          Text(
            tr(context, 'mixNamesHint'),
            style: const TextStyle(color: soft),
          ),
          if (atFreeLimit || limitHit) ...[
            const SizedBox(height: 14),
            Panel(
              color: raised,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const ProTag(),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tr(context, 'proMixesTitle'),
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: paper,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    limitText,
                    style: const TextStyle(fontSize: 13, color: soft),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: _openPro,
                    child: Text(tr(context, 'proManage')),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: field,
            autofocus: true,
            maxLength: 64,
            buildCounter: nearLimitCounter,
            decoration: InputDecoration(
              labelText: tr(context, 'mixName'),
              errorText: bad ? tr(context, 'mixNameInvalid') : null,
            ),
            onChanged: (_) {
              if (bad || limitHit) {
                setState(() {
                  bad = false;
                  limitHit = false;
                });
              }
            },
            onSubmitted: (_) => submit(),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton(
              onPressed: submit,
              child: Text(tr(context, 'save')),
            ),
          ),
        ],
      );
    },
  );
}

class LegalPage extends StatefulWidget {
  const LegalPage(this.label, this.asset, {super.key});

  final String label, asset;

  @override
  State<LegalPage> createState() => _LegalPageState();
}

class _LegalPageState extends State<LegalPage> {
  late final _document = rootBundle.loadString(widget.asset);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(tr(context, widget.label), maxWidth: 720),
        Expanded(child: _body(context)),
      ],
    ),
  );

  Widget _body(BuildContext context) => SafeArea(
    top: false,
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
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 36),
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
  );
}
