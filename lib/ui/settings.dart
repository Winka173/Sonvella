import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controls.dart';
import '../design.dart';
import '../player_widgets.dart';
import '../pro/entitlement.dart';
import '../pro/pro_sheet.dart';
import '../session.dart';
import '../sync/drive_sync.dart';
import '../strings.dart';
import '../sync/sync_page.dart';
import 'common.dart';
import 'credits.dart';

/// The release shown in Settings; `test/ui_flow_test.dart` keeps it equal to
/// pubspec's version name.
const appVersion = '0.2.8';
const _appStoreId = '6839960742';

/// How is Sonvella set up on this device?
class SettingsView extends StatelessWidget {
  const SettingsView(
    this.session, {
    super.key,
    required this.sync,
    required this.openDownloads,
    required this.wide,
    this.entitlement,
  });
  final ListeningSession session;
  final DriveSyncController sync;
  final SubscriptionEntitlement? entitlement;
  final VoidCallback? openDownloads;
  final bool wide;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Section(
        title: tr(context, 'language'),
        note: tr(context, 'languageNote'),
        wide: wide,
        child: SessionSelect(
          session: session,
          select: (s) => s.locale,
          builder: (context, locale) => Column(
            children: [
              for (final (value, label) in [
                (null, tr(context, 'system')),
                for (final code in sonvellaLanguages)
                  (code, languageNames[code]!),
              ])
                _Choice(
                  label: label,
                  selected: locale == value,
                  onTap: () => session.changeLocale(value),
                ),
            ],
          ),
        ),
      ),
      _Section(
        title: tr(context, 'syncSection'),
        note: tr(context, 'syncNote'),
        wide: wide,
        padding: EdgeInsets.zero,
        child: SyncRow(controller: sync),
      ),
      if (entitlement != null)
        _Section(
          title: tr(context, 'proTitle'),
          note: tr(context, 'proSettingsNote'),
          wide: wide,
          padding: EdgeInsets.zero,
          child: ListenableBuilder(
            listenable: entitlement!,
            builder: (context, _) => ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: const ProTag(),
              title: Text(
                tr(
                  context,
                  entitlement!.active
                      ? 'contentSubscriptionActive'
                      : 'proManage',
                ),
                style: const TextStyle(fontSize: 15),
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => modal<void>(context, ProSheet(entitlement!)),
            ),
          ),
        ),
      _Section(
        title: tr(context, 'contentDownloads'),
        note: tr(context, 'packsDetail'),
        wide: wide,
        padding: EdgeInsets.zero,
        child: _Link(
          icon: Icons.download_for_offline_outlined,
          label: tr(
            context,
            openDownloads == null ? 'packsUnavailable' : 'packsManage',
          ),
          onTap: openDownloads,
        ),
      ),
      _WidgetPin(wide: wide),
      _Section(
        title: tr(context, 'about'),
        note: tr(context, 'privacy'),
        wide: wide,
        padding: EdgeInsets.zero,
        last: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  const Brand(size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      tr(
                        context,
                        'version',
                      ).replaceAll('{version}', appVersion),
                      textAlign: TextAlign.end,
                      style: const TextStyle(fontSize: 13, color: soft),
                    ),
                  ),
                ],
              ),
            ),
            _Link(
              icon: Icons.mail_outline,
              label: tr(context, 'feedback'),
              onTap: () => _tryLaunch(
                () => launchUrl(
                  Uri.parse(
                    'mailto:apps.winka.studio@gmail.com?subject=Sonvella',
                  ),
                  mode: LaunchMode.externalApplication,
                ),
              ),
            ),
            _Link(
              icon: Icons.star_outline,
              label: tr(context, 'rate'),
              onTap: () => _tryLaunch(
                () => InAppReview.instance.openStoreListing(
                  appStoreId: _appStoreId,
                ),
              ),
            ),
            if (_shareUrl case final url?)
              _Link(
                icon: Icons.ios_share,
                label: tr(context, 'share'),
                onTap: () => _tryLaunch(() {
                  final shareText = tr(
                    context,
                    'shareText',
                  ).replaceAll('{url}', url);
                  return SharePlus.instance.share(ShareParams(text: shareText));
                }),
              ),
            for (final (label, asset) in const [
              ('privacyPolicy', 'docs/PRIVACY_POLICY.md'),
              ('termsOfService', 'docs/TERMS_OF_SERVICE.md'),
            ])
              _Link(
                label: tr(context, label),
                onTap: () =>
                    openPage<void>(context, (_) => LegalPage(label, asset)),
              ),
            _Link(
              label: tr(context, 'credits'),
              onTap: () => openPage<void>(context, (_) => const CreditsPage()),
            ),
          ],
        ),
      ),
    ],
  );

  static String? get _shareUrl => kIsWeb
      ? null
      : switch (defaultTargetPlatform) {
          TargetPlatform.android => 'https://play.google.com/store/apps/details?id=studio.sonvella.sonvella',
          TargetPlatform.iOS ||
          TargetPlatform.macOS => 'https://apps.apple.com/app/id$_appStoreId',
          _ => null,
        };

  static Future<void> _tryLaunch(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // External apps and services can be unavailable on this device.
    }
  }
}

/// A settings section: its name and what it does beside (or above) its panel.
class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.note,
    required this.child,
    required this.wide,
    this.padding = const EdgeInsets.all(16),
    this.last = false,
  });
  final String title, note;
  final Widget child;
  final bool wide, last;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(title, style: display(22))),
        const SizedBox(height: 4),
        Text(note, style: const TextStyle(fontSize: 14, color: soft)),
      ],
    );
    final panel = Panel(padding: padding, child: child);
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 32),
      // Label beside panel from tablet width: 300 px on a desktop, 240 px on
      // a tablet (688 px of column leaves the panel 448 px).
      child: wide
          ? LayoutBuilder(
              builder: (context, box) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: box.maxWidth >= 960 ? 300 : 240,
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: 8,
                        right: box.maxWidth >= 960 ? 32 : 24,
                      ),
                      child: label,
                    ),
                  ),
                  Expanded(child: panel),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [label, const SizedBox(height: 12), panel],
            ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: selected,
    child: InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 15))),
            AnimatedSwitcher(
              duration: timed(context, quick),
              child: selected
                  ? const Icon(Icons.check_rounded, color: paper, size: 20)
                  : const SizedBox(width: 20),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Android launchers that can pin a widget from the app get a row for it;
/// elsewhere (iOS, desktop, web, older launchers) nothing shows.
class _WidgetPin extends StatefulWidget {
  const _WidgetPin({required this.wide});
  final bool wide;
  @override
  State<_WidgetPin> createState() => _WidgetPinState();
}

class _WidgetPinState extends State<_WidgetPin> {
  final _supported = canPinPlayerWidget();

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _supported,
    builder: (context, snapshot) => snapshot.data != true
        ? const SizedBox.shrink()
        : _Section(
            title: tr(context, 'widgetSection'),
            note: tr(context, 'widgetAddDetail'),
            wide: widget.wide,
            padding: EdgeInsets.zero,
            child: _Link(
              icon: Icons.widgets_outlined,
              label: tr(context, 'widgetAdd'),
              onTap: pinPlayerWidget,
            ),
          ),
  );
}

class _Link extends StatelessWidget {
  const _Link({required this.label, required this.onTap, this.icon});
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => ListTile(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    enabled: onTap != null,
    leading: icon == null ? null : Icon(icon, color: soft),
    title: Text(label, style: const TextStyle(fontSize: 15)),
    trailing: onTap == null ? null : const Icon(Icons.chevron_right_rounded),
    onTap: onTap,
  );
}
