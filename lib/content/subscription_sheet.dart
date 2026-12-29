import 'package:material_ui/material_ui.dart';

import '../controls.dart';
import '../design.dart';
import 'subscription.dart';
import '../ui/common.dart';

/// The cancellation terms of the store behind [platform]: each names only
/// itself (2.3.10).
String subscriptionTermsKey(String platform) => switch (platform) {
  'apple' => 'contentSubscriptionTermsApple',
  'windows' => 'contentSubscriptionTermsMicrosoft',
  _ => 'contentSubscriptionTerms',
};

/// The Premium offer before the store sheet opens (App Store 3.1.2, Play):
/// each plan with the store's price, the yearly one chosen first with its
/// saving, then the renewal and cancellation terms and the legal links.
/// Returns the chosen plan's id, or null when the listener cancels.
Future<String?> showSubscriptionOffer(
  BuildContext context,
  SubscriptionOffer offer, {
  required String terms,
  ({int collections, int recordings})? contents,
}) => showDialog<String>(
  context: context,
  builder: (context) =>
      SubscriptionOfferDialog(offer: offer, terms: terms, contents: contents),
);

class SubscriptionOfferDialog extends StatefulWidget {
  const SubscriptionOfferDialog({
    super.key,
    required this.offer,
    required this.terms,
    this.contents,
  });
  final SubscriptionOffer offer;

  /// The message key of the store's cancellation terms.
  final String terms;

  /// What Premium opens, counted from the catalog; the lines are left out
  /// when unknown.
  final ({int collections, int recordings})? contents;

  @override
  State<SubscriptionOfferDialog> createState() =>
      _SubscriptionOfferDialogState();
}

class _SubscriptionOfferDialogState extends State<SubscriptionOfferDialog> {
  late PlanOffer _plan = widget.offer.preselected;

  @override
  Widget build(BuildContext context) {
    final offer = widget.offer;
    final saving = offer.yearlySaving;
    return AlertDialog(
      title: Text(offer.title),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // What Premium opens, before the price (polish 2).
          if (widget.contents case final c? when c.collections > 0) ...[
            for (final (icon, line) in [
              (
                Icons.library_music_outlined,
                tr(
                      context,
                      c.collections == 1
                          ? 'premiumPerkOneCollection'
                          : 'premiumPerkCollections',
                    )
                    .replaceAll('{collections}', '${c.collections}')
                    .replaceAll('{recordings}', '${c.recordings}'),
              ),
              (Icons.download_done_rounded, tr(context, 'premiumPerkOffline')),
              (Icons.route_outlined, tr(context, 'premiumPerkJourneys')),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(icon, size: 20, color: mint),
                    const SizedBox(width: 10),
                    Expanded(child: Text(line)),
                  ],
                ),
              ),
            const SizedBox(height: 8),
          ],
          for (final plan in offer.plans)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _PlanTile(
                plan: plan,
                selected: plan == _plan,
                saving: plan.yearly ? saving : null,
                onTap: () => setState(() => _plan = plan),
              ),
            ),
          const SizedBox(height: 8),
          // Price, period and renewal of the chosen plan, then the store's
          // own cancellation terms (each store names only itself, 2.3.10).
          Text(
            tr(
              context,
              _plan.yearly
                  ? 'contentSubscriptionPriceYearly'
                  : 'contentSubscriptionPrice',
            ).replaceAll('{price}', _plan.price),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(tr(context, widget.terms)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            children: [
              for (final (label, asset) in const [
                ('termsOfService', 'docs/TERMS_OF_SERVICE.md'),
                ('privacyPolicy', 'docs/PRIVACY_POLICY.md'),
              ])
                EdgeWords(
                  start: true,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => LegalPage(label, asset),
                      ),
                    ),
                    child: Text(tr(context, label)),
                  ),
                ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(context, 'cancel')),
        ),
        FilledButton(
          key: const ValueKey('subscription-continue'),
          onPressed: () => Navigator.pop(context, _plan.id),
          child: Text(tr(context, 'contentSubscriptionContinue')),
        ),
      ],
    );
  }
}

/// One plan as a choice: period, price per period and, for the yearly plan,
/// what it saves. The chosen plan is raised and outlined in light.
class _PlanTile extends StatelessWidget {
  const _PlanTile({
    required this.plan,
    required this.selected,
    required this.saving,
    required this.onTap,
  });
  final PlanOffer plan;
  final bool selected;
  final int? saving;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = tr(
      context,
      plan.yearly ? 'contentPlanYearly' : 'contentPlanMonthly',
    );
    final price = tr(
      context,
      plan.yearly ? 'contentPlanPerYear' : 'contentPlanPerMonth',
    ).replaceAll('{price}', plan.price);
    final save = saving == null
        ? null
        : tr(context, 'contentPlanSave').replaceAll('{percent}', '$saving');
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: [name, price, ?save].join(', '),
      excludeSemantics: true,
      child: Material(
        color: selected ? raised : surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: selected ? soft : line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('plan-${plan.id}'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 22,
                  color: selected ? paper : soft,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        price,
                        style: const TextStyle(
                          fontSize: 14,
                          color: soft,
                          fontFeatures: figures,
                        ),
                      ),
                    ],
                  ),
                ),
                if (save != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: ShapeDecoration(
                      color: mint.withValues(alpha: .16),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      save,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: mint,
                        fontFeatures: figures,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
