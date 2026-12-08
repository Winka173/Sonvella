import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../controls.dart';
import '../design.dart';
import '../rain_edition.dart';
import '../session.dart';
import '../sleep_program.dart';
import '../ui/common.dart';
import 'entitlement.dart';
import 'pro_sheet.dart';

/// Sleep programs tab inside [SleepSheet]:
/// 1) Fade the current mix down over a chosen length.
/// 2) Run a curated or custom multi-step scene schedule.
class SleepProgramsPanel extends StatefulWidget {
  const SleepProgramsPanel(
    this.session, {
    super.key,
    required this.entitlement,
    required this.onStarted,
  });

  final ListeningSession session;
  final SubscriptionEntitlement entitlement;
  final VoidCallback onStarted;

  @override
  State<SleepProgramsPanel> createState() => _SleepProgramsPanelState();
}

class _SleepProgramsPanelState extends State<SleepProgramsPanel> {
  int _fadeTotalMin = 45;
  int _fadeLengthMin = 15;

  Future<void> _startProgram(SleepProgram program) async {
    final allowed = await requirePro(
      context,
      entitlement: widget.entitlement,
      feature: ProFeature.sleepPrograms,
      activeSleepSession: widget.session.sleepEnd != null,
    );
    if (!allowed || !mounted) return;
    widget.session.startSleepProgram(program);
    if (!widget.session.playing && !widget.session.busy) {
      unawaited(widget.session.start());
    }
    widget.onStarted();
  }

  Future<void> _openBuilder() async {
    final allowed = await requirePro(
      context,
      entitlement: widget.entitlement,
      feature: ProFeature.sleepPrograms,
      activeSleepSession: widget.session.sleepEnd != null,
    );
    if (!allowed || !mounted) return;
    final created = await modal<SleepProgram>(
      context,
      _SleepProgramBuilderSheet(widget.session),
    );
    if (created != null && mounted) {
      widget.session.saveSleepProgram(created);
    }
  }

  String _programTitle(BuildContext context, SleepProgram program) =>
      program.builtIn ? tr(context, program.name) : program.name;

  String _stepSummary(BuildContext context, SleepProgram program) {
    final parts = <String>[];
    for (final step in program.steps) {
      final mins = tr(
        context,
        'min',
      ).replaceAll('{n}', '${step.duration.inMinutes}');
      final label = step.label == null
          ? tr(context, 'sleepStepCurrent')
          : (program.builtIn ? tr(context, step.label!) : step.label!);
      parts.add('$mins $label');
    }
    final fadeMins = program.effectiveFadeLength.inMinutes;
    if (fadeMins > 0) {
      parts.add(tr(context, 'sleepFadeTag').replaceAll('{n}', '$fadeMins'));
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final effectiveFade = _fadeLengthMin > _fadeTotalMin
        ? _fadeTotalMin
        : _fadeLengthMin;
    return ListenableBuilder(
      listenable: Listenable.merge([widget.session, widget.entitlement]),
      builder: (context, _) {
        final isPro = widget.entitlement.active;
        final custom = widget.session.customSleepPrograms;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1) Fade-down over a chosen length
            Panel(
              color: raised,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tr(context, 'sleepProgramFadeTitle'),
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: paper,
                          ),
                        ),
                      ),
                      if (!isPro) const ProTag(),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tr(context, 'sleepProgramFadeDetail'),
                    style: const TextStyle(fontSize: 13, color: soft),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr(context, 'sleepTotalLength'),
                    style: const TextStyle(fontSize: 12.5, color: soft),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final n in const [15, 30, 45, 60, 90])
                        ChoiceChip(
                          label: Text(
                            tr(context, 'min').replaceAll('{n}', '$n'),
                            style: const TextStyle(fontFeatures: figures),
                          ),
                          selected: _fadeTotalMin == n,
                          onSelected: (_) => setState(() {
                            _fadeTotalMin = n;
                            if (_fadeLengthMin > n) _fadeLengthMin = n;
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr(context, 'sleepFadeLength'),
                    style: const TextStyle(fontSize: 12.5, color: soft),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final n in const [5, 10, 15, 30, 60])
                        if (n <= _fadeTotalMin)
                          ChoiceChip(
                            label: Text(
                              tr(context, 'min').replaceAll('{n}', '$n'),
                              style: const TextStyle(fontFeatures: figures),
                            ),
                            selected: effectiveFade == n,
                            onSelected: (_) =>
                                setState(() => _fadeLengthMin = n),
                          ),
                      if (!const [5, 10, 15, 30, 60].contains(_fadeTotalMin))
                        ChoiceChip(
                          label: Text(tr(context, 'sleepFadeFull')),
                          selected: effectiveFade == _fadeTotalMin,
                          onSelected: (_) =>
                              setState(() => _fadeLengthMin = _fadeTotalMin),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: FilledButton(
                      onPressed: () => _startProgram(
                        SleepProgram.fadeOnly(
                          duration: Duration(minutes: _fadeTotalMin),
                          fadeLength: Duration(minutes: effectiveFade),
                        ),
                      ),
                      child: Text(tr(context, 'sleepProgramStart')),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            // 2) Scene schedules (built-in + custom)
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      tr(context, 'sleepSchedulesTitle'),
                      style: display(20),
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _openBuilder,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(tr(context, 'sleepProgramNew')),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (final program in [...builtInSleepPrograms, ...custom])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Panel(
                  color: raised,
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  _programTitle(context, program),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: paper,
                                  ),
                                ),
                                if (!isPro) const ProTag(),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _stepSummary(context, program),
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: soft,
                                fontFeatures: figures,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!program.builtIn)
                        IconButton(
                          tooltip: '${tr(context, 'remove')} · ${program.name}',
                          onPressed: () =>
                              widget.session.removeSleepProgram(program.id),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: soft,
                            size: 20,
                          ),
                        ),
                      OutlinedButton(
                        onPressed: () => _startProgram(program),
                        child: Text(tr(context, 'sleepProgramStart')),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

enum _StepPreset { current, rain, wind, pianoRain, savedMix }

class _DraftStep {
  _DraftStep({required this.minutes, required this.preset});
  int minutes;
  _StepPreset preset;
  SavedMix? savedMix;
}

class _SleepProgramBuilderSheet extends StatefulWidget {
  const _SleepProgramBuilderSheet(this.session);
  final ListeningSession session;

  @override
  State<_SleepProgramBuilderSheet> createState() =>
      _SleepProgramBuilderSheetState();
}

class _SleepProgramBuilderSheetState extends State<_SleepProgramBuilderSheet> {
  final _name = TextEditingController();
  final _steps = <_DraftStep>[
    _DraftStep(minutes: 20, preset: _StepPreset.rain),
    _DraftStep(minutes: 25, preset: _StepPreset.wind),
  ];
  int _fadeMinutes = 10;
  bool _badName = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  SleepStep _buildStep(BuildContext context, _DraftStep draft) =>
      switch (draft.preset) {
        _StepPreset.current => SleepStep(
          duration: Duration(minutes: draft.minutes),
          label: tr(context, 'sleepStepCurrent'),
        ),
        _StepPreset.rain => SleepStep(
          duration: Duration(minutes: draft.minutes),
          label: tr(context, 'sleepStepRain'),
          levels: const [0.78, 0.25, 0.0],
          rain: RainEdition.rainfall,
          sheltered: false,
        ),
        _StepPreset.wind => SleepStep(
          duration: Duration(minutes: draft.minutes),
          label: tr(context, 'sleepStepWind'),
          levels: const [0.0, 0.58, 0.0],
          sheltered: true,
        ),
        _StepPreset.pianoRain => SleepStep(
          duration: Duration(minutes: draft.minutes),
          label: tr(context, 'sleepStepPianoRain'),
          levels: const [0.45, 0.15, 0.62],
          rain: RainEdition.window,
          sheltered: true,
        ),
        _StepPreset.savedMix => SleepStep(
          duration: Duration(minutes: draft.minutes),
          label: draft.savedMix?.name ?? tr(context, 'sleepStepCurrent'),
          levels: draft.savedMix?.levels,
          rain: draft.savedMix?.rain,
          sheltered: draft.savedMix?.sheltered,
        ),
      };

  void _save() {
    final trimmed = _name.text.trim();
    if (trimmed.isEmpty || trimmed.length > 64) {
      setState(() => _badName = true);
      return;
    }
    final builtSteps = [for (final s in _steps) _buildStep(context, s)];
    final total = builtSteps.fold(Duration.zero, (a, b) => a + b.duration);
    final fade = Duration(minutes: _fadeMinutes);
    final program = SleepProgram(
      id: 'custom-${DateTime.now().millisecondsSinceEpoch}',
      name: trimmed,
      steps: builtSteps,
      fadeLength: fade > total ? total : fade,
    );
    Navigator.pop(context, program);
  }

  @override
  Widget build(BuildContext context) {
    final mixes = widget.session.mixes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(tr(context, 'sleepProgramNew'), style: display(26)),
            ),
            IconButton(
              tooltip: tr(context, 'close'),
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _name,
          maxLength: 64,
          buildCounter: nearLimitCounter,
          decoration: InputDecoration(
            labelText: tr(context, 'sleepProgramName'),
            errorText: _badName ? tr(context, 'sleepProgramNameInvalid') : null,
          ),
          onChanged: (_) {
            if (_badName) setState(() => _badName = false);
          },
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < _steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Panel(
              color: raised,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tr(
                            context,
                            'sleepStepNumber',
                          ).replaceAll('{n}', '${i + 1}'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: soft,
                          ),
                        ),
                      ),
                      if (_steps.length > 1)
                        IconButton(
                          tooltip: tr(context, 'remove'),
                          onPressed: () => setState(() => _steps.removeAt(i)),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 19,
                            color: soft,
                          ),
                        ),
                    ],
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final (preset, key) in const [
                        (_StepPreset.rain, 'sleepStepRain'),
                        (_StepPreset.wind, 'sleepStepWind'),
                        (_StepPreset.pianoRain, 'sleepStepPianoRain'),
                        (_StepPreset.current, 'sleepStepCurrent'),
                      ])
                        ChoiceChip(
                          label: Text(tr(context, key)),
                          selected: _steps[i].preset == preset,
                          onSelected: (_) => setState(() {
                            _steps[i].preset = preset;
                            _steps[i].savedMix = null;
                          }),
                        ),
                      for (final mix in mixes.take(4))
                        ChoiceChip(
                          label: Text(mix.name),
                          selected:
                              _steps[i].preset == _StepPreset.savedMix &&
                              _steps[i].savedMix?.name == mix.name,
                          onSelected: (_) => setState(() {
                            _steps[i].preset = _StepPreset.savedMix;
                            _steps[i].savedMix = mix;
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final mins in const [10, 15, 20, 30, 45])
                        ChoiceChip(
                          label: Text(
                            tr(context, 'min').replaceAll('{n}', '$mins'),
                            style: const TextStyle(fontFeatures: figures),
                          ),
                          selected: _steps[i].minutes == mins,
                          onSelected: (_) =>
                              setState(() => _steps[i].minutes = mins),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        if (_steps.length < maxSleepSteps)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => setState(
                () => _steps.add(
                  _DraftStep(minutes: 15, preset: _StepPreset.wind),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(tr(context, 'sleepAddStep')),
            ),
          ),
        const SizedBox(height: 12),
        Text(
          tr(context, 'sleepFadeLength'),
          style: const TextStyle(fontSize: 13, color: soft),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final n in const [5, 10, 15, 20, 30])
              ChoiceChip(
                label: Text(
                  tr(context, 'min').replaceAll('{n}', '$n'),
                  style: const TextStyle(fontFeatures: figures),
                ),
                selected: _fadeMinutes == n,
                onSelected: (_) => setState(() => _fadeMinutes = n),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: FilledButton(
            onPressed: _save,
            child: Text(tr(context, 'save')),
          ),
        ),
      ],
    );
  }
}
