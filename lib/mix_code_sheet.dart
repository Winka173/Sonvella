import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'design.dart';
import 'ui/common.dart';
import 'mix_code.dart';
import 'downloaded_layers.dart';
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
    downloads: [
      for (final layer in widget.session.downloadLayers)
        MixDownload(layer.id, widget.session.solo == null ? layer.level : 0),
    ],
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
          downloads: mix.downloads,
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
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(tr(context, 'mixTransfer'), style: display(28)),
      const SizedBox(height: 6),
      Text(
        tr(context, 'mixTransferIntro'),
        style: const TextStyle(color: soft),
      ),
      const SizedBox(height: 16),
      Panel(
        color: raised,
        child: SelectableText(
          _code,
          maxLines: 3,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 13.5,
            height: 1.45,
          ),
        ),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          OutlinedButton.icon(
            onPressed: _copy,
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: Text(tr(context, 'mixCopy')),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: AnimatedSwitcher(
              duration: timed(context, quick),
              child: _copyStatus == null
                  ? const SizedBox.shrink()
                  : Semantics(
                      liveRegion: true,
                      child: Text(
                        tr(context, _copyStatus!),
                        key: ValueKey(_copyStatus),
                        style: const TextStyle(fontSize: 13, color: soft),
                      ),
                    ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 24),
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
      const SizedBox(height: 8),
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: FilledButton(
          onPressed: _apply,
          child: Text(tr(context, 'mixApply')),
        ),
      ),
    ],
  );
}
