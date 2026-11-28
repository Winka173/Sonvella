import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'controls.dart';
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

  /// "SV1.eyJ3b3JsZCI6…bWl4In0": the start and end of the code.
  static String _preview(String code) => code.length <= 32
      ? code
      : '${code.substring(0, 20)}…${code.substring(code.length - 8)}';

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
      // The code is for copying, not reading: one line in the UI face with
      // Copy as the main action. The whole code appears, selectable, only
      // when the clipboard is unavailable.
      Panel(
        color: raised,
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                label: tr(context, 'mixCodeLabel'),
                child: Text(
                  _preview(_code),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontFeatures: figures,
                    color: soft,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: _copy,
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: Text(tr(context, 'mixCopy')),
            ),
          ],
        ),
      ),
      AnimatedSwitcher(
        duration: timed(context, quick),
        child: _copyStatus == null
            ? const SizedBox(width: double.infinity)
            : Padding(
                key: ValueKey(_copyStatus),
                padding: const EdgeInsets.only(top: 8),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    tr(context, _copyStatus!),
                    style: const TextStyle(fontSize: 13, color: soft),
                  ),
                ),
              ),
      ),
      if (_copyStatus == 'mixSelect')
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: SelectableText(
            _code,
            style: const TextStyle(fontSize: 14, fontFeatures: figures),
          ),
        ),
      const SizedBox(height: 24),
      TextField(
        controller: _input,
        maxLength: MixCode.maxLength,
        buildCounter: nearLimitCounter,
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
