import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../ui/common.dart';
import 'drive_folder.dart';
import 'drive_sync.dart';

/// Settings › Backup & sync, on its own page, laid out as in the Handy apps
/// (owner 06/12): a status mark and headline that answer "are my mixes in
/// step?", one main button, the facts, the way out, then what goes where.
/// The mark turns while syncing, a tick pops in when done, an error shakes
/// once; all still with reduced motion.
class SyncPage extends StatelessWidget {
  const SyncPage({super.key, required this.controller});
  final DriveSyncController controller;

  String _when(BuildContext context, DateTime time) {
    final local = time.toLocal();
    final m = MaterialLocalizations.of(context);
    return '${m.formatShortDate(local)} '
        '${m.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
  }

  String? _error(BuildContext context) => switch (controller.phase) {
    DriveSyncPhase.failed => tr(context, switch (controller.failure) {
      DriveFailure.offline => 'syncOffline',
      DriveFailure.authNeeded => 'syncAuth',
      DriveFailure.quota => 'syncQuota',
      _ => 'syncFailed',
    }),
    DriveSyncPhase.off when controller.error != null => tr(
      context,
      'syncConnectFailed',
    ),
    _ => null,
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(tr(context, 'syncSection')),
        Expanded(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => _body(context),
          ),
        ),
      ],
    ),
  );

  Widget _body(BuildContext context) {
    final phase = controller.phase;
    final busy = phase == DriveSyncPhase.working;
    final failed = phase == DriveSyncPhase.failed;
    final connected =
        phase == DriveSyncPhase.ready ||
        failed ||
        (busy && controller.lastSync != null);
    final error = _error(context);
    final headline = switch (phase) {
      DriveSyncPhase.unsupported => tr(context, 'syncUnsupported'),
      DriveSyncPhase.off => tr(context, 'syncHeadOff'),
      DriveSyncPhase.working => tr(context, 'syncWorking'),
      DriveSyncPhase.ready => tr(context, 'syncHeadReady'),
      DriveSyncPhase.failed => tr(context, 'syncHeadFailed'),
    };
    final primary = busy
        ? tr(context, 'syncWait')
        : !connected
        ? tr(context, 'syncConnect')
        : controller.failure == DriveFailure.authNeeded
        ? tr(context, 'syncAllowAgain')
        : tr(context, 'syncNow');
    Widget fact(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: soft)),
          const SizedBox(height: 4),
          AnimatedSwitcher(
            duration: timed(context, settle),
            child: Text(
              value,
              key: ValueKey(value),
              style: const TextStyle(fontSize: 15.5, color: paper),
            ),
          ),
        ],
      ),
    );
    return SingleChildScrollView(
      key: const Key('sync-scroll'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 728),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _SyncMark(phase: phase, error: error),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Semantics(
                      key: const Key('sync-status'),
                      liveRegion: true,
                      child: AnimatedSwitcher(
                        duration: timed(context, settle),
                        child: Text(
                          headline,
                          key: ValueKey(headline),
                          style: display(26),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              AnimatedSize(
                duration: timed(context, settle),
                curve: ease,
                child: busy && !reducedMotion(context)
                    ? const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: LinearProgressIndicator(
                          key: Key('sync-progress'),
                          color: paper,
                          backgroundColor: line,
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
              const SizedBox(height: 10),
              Text(
                tr(context, 'syncNote'),
                style: const TextStyle(fontSize: 15, color: paper),
              ),
              const SizedBox(height: 16),
              AnimatedSize(
                duration: timed(context, settle),
                curve: ease,
                child: error == null
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Semantics(
                          liveRegion: true,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.info_outline,
                                size: 20,
                                color: negative,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  error,
                                  key: const Key('sync-error'),
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    color: paper,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
              if (phase != DriveSyncPhase.unsupported)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilledButton(
                    key: const Key('sync-primary'),
                    onPressed: busy
                        ? null
                        : !connected ||
                              controller.failure == DriveFailure.authNeeded
                        ? () => unawaited(controller.connect())
                        : () => unawaited(controller.syncNow()),
                    child: AnimatedSwitcher(
                      duration: timed(context, quick),
                      child: Text(primary, key: ValueKey(primary)),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              const Divider(color: line),
              fact(tr(context, 'syncProvider'), tr(context, 'syncTitle')),
              fact(
                tr(context, 'syncAccount'),
                controller.account ??
                    tr(context, connected ? 'syncAllowed' : 'syncNotConnected'),
              ),
              fact(
                tr(context, 'syncLastOk'),
                controller.lastSync == null
                    ? tr(context, 'syncNever')
                    : _when(context, controller.lastSync!),
              ),
              fact(
                tr(context, 'syncLastError'),
                error ?? tr(context, 'syncNone'),
              ),
              if (connected)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: EdgeWords(
                    start: true,
                    child: TextButton(
                      key: const Key('sync-disconnect'),
                      onPressed: busy
                          ? null
                          : () => unawaited(controller.disconnect()),
                      child: Text(tr(context, 'syncDisconnect')),
                    ),
                  ),
                ),
              const Divider(color: line),
              const SizedBox(height: 12),
              Text(
                '${tr(context, 'syncWhat')} ${tr(context, 'syncKeeps')}',
                key: const Key('sync-privacy'),
                style: const TextStyle(fontSize: 13.5, color: faint),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

bool reducedMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) == true;

/// The status mark: sync arrows that turn while working, a cloud with a tick
/// that pops in when done, a mark that shakes once on an error.
class _SyncMark extends StatefulWidget {
  const _SyncMark({required this.phase, this.error});
  final DriveSyncPhase phase;
  final String? error;
  @override
  State<_SyncMark> createState() => _SyncMarkState();
}

class _SyncMarkState extends State<_SyncMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  bool get _working => widget.phase == DriveSyncPhase.working;

  void _spin() {
    if (_working && !reducedMotion(context)) {
      if (!spin.isAnimating) spin.repeat();
    } else {
      spin
        ..stop()
        ..value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _spin();
  }

  @override
  void didUpdateWidget(covariant _SyncMark old) {
    super.didUpdateWidget(old);
    _spin();
  }

  @override
  void dispose() {
    spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (widget.phase) {
      DriveSyncPhase.unsupported ||
      DriveSyncPhase.off => (Icons.cloud_off_outlined, soft),
      DriveSyncPhase.working => (Icons.sync_rounded, paper),
      DriveSyncPhase.ready => (Icons.cloud_done_outlined, mint),
      DriveSyncPhase.failed => (Icons.cloud_off_rounded, negative),
    };
    final still = reducedMotion(context);
    Widget mark = Icon(
      icon,
      key: ValueKey(widget.phase),
      size: 32,
      color: color,
    );
    if (_working) {
      mark = RotationTransition(
        key: ValueKey(widget.phase),
        turns: Tween(begin: 0.0, end: -1.0).animate(spin),
        child: mark,
      );
    }
    if (widget.phase == DriveSyncPhase.failed && !still) {
      mark = TweenAnimationBuilder<double>(
        key: ValueKey('error:${widget.error}'),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 420),
        builder: (context, t, child) => Transform.translate(
          offset: Offset(math.sin(t * math.pi * 4) * 5 * (1 - t), 0),
          child: child,
        ),
        child: mark,
      );
    }
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 36,
        child: AnimatedSwitcher(
          duration: timed(context, settle),
          switchInCurve: Curves.easeOutBack,
          switchOutCurve: Curves.easeIn,
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: ScaleTransition(
              scale: Tween(begin: .6, end: 1.0).animate(a),
              child: child,
            ),
          ),
          child: mark,
        ),
      ),
    );
  }
}

/// The Settings row for sync: where it stands, opening [SyncPage].
class SyncRow extends StatelessWidget {
  const SyncRow({super.key, required this.controller});
  final DriveSyncController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final last = controller.lastSync;
      final status = switch (controller.phase) {
        DriveSyncPhase.unsupported => tr(context, 'syncUnsupported'),
        DriveSyncPhase.off => tr(context, 'syncOff'),
        DriveSyncPhase.working => tr(context, 'syncWorking'),
        DriveSyncPhase.ready =>
          last == null
              ? tr(context, 'syncReady')
              : tr(context, 'syncLast').replaceAll(
                  '{time}',
                  MaterialLocalizations.of(context)
                      .formatTimeOfDay(TimeOfDay.fromDateTime(last.toLocal())),
                ),
        DriveSyncPhase.failed => tr(context, 'syncHeadFailed'),
      };
      return ListTile(
        key: const Key('settings-sync'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        leading: const Icon(Icons.cloud_sync_outlined, color: soft),
        title: Text(
          tr(context, 'syncTitle'),
          style: const TextStyle(fontSize: 15),
        ),
        subtitle: Text(
          status,
          style: TextStyle(
            fontSize: 13,
            color: controller.phase == DriveSyncPhase.failed ? negative : soft,
          ),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () =>
            openPage<void>(context, (_) => SyncPage(controller: controller)),
      );
    },
  );
}
