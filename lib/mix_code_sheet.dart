import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'design.dart';
import 'mix_code.dart';
import 'session.dart';

class MixCodeSheet extends StatefulWidget {
  const MixCodeSheet(this.session, {super.key});
  final ListeningSession session;

  @override
  State<MixCodeSheet> createState() => _MixCodeSheetState();
}

class _MixCodeSheetState extends State<MixCodeSheet> {
  final _input = TextEditingController();
  late final _code = MixCode.encode(
    widget.session.audibleLevels,
    rain: widget.session.rain,
    sheltered: widget.session.sheltered,
  );
  String? _error;
  String? _copyStatus;

  Future<void> _apply() async {
    try {
      final mix = MixCode.decodeSettings(_input.text);
      final loaded = await widget.session.loadMix(
        SavedMix(
          'Imported mix',
          mix.levels,
          rain: mix.rain,
          sheltered: mix.sheltered,
        ),
      );
      if (!mounted) return;
      if (loaded) {
        Navigator.pop(context);
      } else {
        setState(() => _error = 'rainChangeError');
      }
    } on FormatException {
      setState(() => _error = 'mixCodeError');
    }
  }

  Future<void> _copy() async {
    try {
      await Clipboard.setData(ClipboardData(text: _code));
      if (mounted) setState(() => _copyStatus = 'mixCopied');
    } on PlatformException {
      if (mounted) setState(() => _copyStatus = 'mixSelect');
    }
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tr(context, 'mixTransfer'),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        Text(tr(context, 'mixTransferIntro')),
        const SizedBox(height: 12),
        SelectableText(_code, maxLines: 3),
        TextButton.icon(
          onPressed: _copy,
          icon: const Icon(Icons.copy_rounded),
          label: Text(tr(context, 'mixCopy')),
        ),
        if (_copyStatus != null)
          Semantics(liveRegion: true, child: Text(tr(context, _copyStatus!))),
        const SizedBox(height: 12),
        TextField(
          controller: _input,
          maxLength: MixCode.maxLength,
          maxLines: 2,
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          decoration: InputDecoration(
            labelText: tr(context, 'mixPaste'),
            errorText: _error == null ? null : tr(context, _error!),
          ),
        ),
        FilledButton(onPressed: _apply, child: Text(tr(context, 'mixApply'))),
      ],
    );
  }
}
