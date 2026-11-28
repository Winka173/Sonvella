import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../design.dart';
import 'drive_folder.dart';
import 'drive_sync.dart';

/// Backup and sync in Settings. Optional: listening never needs an account.
class DriveSyncTile extends StatelessWidget {
  const DriveSyncTile({super.key, required this.controller});
  final DriveSyncController controller;

  String _when(BuildContext context, DateTime time) {
    final local = time.toLocal();
    final now = DateTime.now();
    final m = MaterialLocalizations.of(context);
    final clock = m.formatTimeOfDay(TimeOfDay.fromDateTime(local));
    final sameDay =
        local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
    return sameDay ? clock : '${m.formatShortDate(local)} $clock';
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final phase = controller.phase;
      final last = controller.lastSync;
      final status = switch (phase) {
        DriveSyncPhase.unsupported => tr(context, 'syncUnsupported'),
        DriveSyncPhase.off => tr(
          context,
          controller.error == null ? 'syncOff' : 'syncConnectFailed',
        ),
        DriveSyncPhase.working => tr(context, 'syncWorking'),
        DriveSyncPhase.ready =>
          last == null
              ? tr(context, 'syncReady')
              : tr(
                  context,
                  'syncLast',
                ).replaceAll('{time}', _when(context, last)),
        DriveSyncPhase.failed => tr(context, switch (controller.failure) {
          DriveFailure.offline => 'syncOffline',
          DriveFailure.authNeeded => 'syncAuth',
          DriveFailure.quota => 'syncQuota',
          _ => 'syncFailed',
        }),
      };
      final failed = phase == DriveSyncPhase.failed;
      final busy = phase == DriveSyncPhase.working;
      final connected =
          phase == DriveSyncPhase.ready ||
          failed ||
          (busy && controller.account != null);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.cloud_sync_outlined, color: soft),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(context, 'syncTitle'),
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (controller.account case final account?)
                      Text(
                        account,
                        style: const TextStyle(fontSize: 13, color: soft),
                      ),
                    const SizedBox(height: 4),
                    Semantics(
                      liveRegion: true,
                      child: AnimatedSwitcher(
                        duration: timed(context, quick),
                        child: Row(
                          key: ValueKey(status),
                          children: [
                            if (busy) ...[
                              const SizedBox.square(
                                dimension: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.6,
                                  color: soft,
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Text(
                                status,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: failed ? negative : soft,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (phase != DriveSyncPhase.unsupported) ...[
            const SizedBox(height: 10),
            Text(
              tr(context, 'syncWhat'),
              style: const TextStyle(fontSize: 13, color: faint),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (!connected)
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () => unawaited(controller.connect()),
                    child: Text(tr(context, 'syncConnect')),
                  )
                else ...[
                  OutlinedButton(
                    onPressed: busy
                        ? null
                        : () => unawaited(controller.syncNow()),
                    child: Text(tr(context, failed ? 'retry' : 'syncNow')),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => unawaited(controller.disconnect()),
                    child: Text(tr(context, 'syncDisconnect')),
                  ),
                ],
              ],
            ),
          ],
        ],
      );
    },
  );
}
