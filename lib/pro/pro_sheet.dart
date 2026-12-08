import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../content/subscription.dart';
import '../controls.dart';
import '../design.dart';
import '../ui/common.dart';
import 'entitlement.dart';
import 'pro_demos.dart';

/// Compact coloured pill marking subscription-only additions.
/// Never placed on core free controls.
class ProTag extends StatelessWidget {
  const ProTag({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: tr(context, 'proTagLabel'),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: ShapeDecoration(
        color: amber.withValues(alpha: .16),
        shape: StadiumBorder(
          side: BorderSide(color: amber.withValues(alpha: .42)),
        ),
      ),
      child: Text(
        tr(context, 'proTag'),
        style: const TextStyle(
          fontFamily: sans,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          letterSpacing: .6,
          color: amber,
        ),
      ),
    ),
  );
}

/// Checks verified subscription entitlement before a Pro action.
///
/// Never interrupts an active sleep session with a paywall
/// (`docs/SUBSCRIPTION_ARCHITECTURE.md`).
Future<bool> requirePro(
  BuildContext context, {
  required SubscriptionEntitlement entitlement,
  required ProFeature feature,
  bool activeSleepSession = false,
}) async {
  if (entitlement.active) return true;
  if (activeSleepSession) return false;
  await modal<void>(context, ProSheet(entitlement, highlight: feature));
  return entitlement.active;
}

/// Transparent subscription sheet: real store offer only when configured,
/// live feature previews, explicit "Always free" summary, close and restore.
class ProSheet extends StatefulWidget {
  const ProSheet(this.entitlement, {super.key, this.highlight});

  final SubscriptionEntitlement entitlement;
  final ProFeature? highlight;

  @override
  State<ProSheet> createState() => _ProSheetState();
}

class _ProSheetState extends State<ProSheet> {
  SubscriptionOffer? _offer;
  PlanOffer? _selectedPlan;
  bool _loadingOffer = false;
  bool _busy = false;
  String? _statusKey;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_load());
    });
  }

  Future<void> _load() async {
    await widget.entitlement.refresh();
    if (!mounted) return;
    if (!widget.entitlement.canSubscribe) return;
    setState(() => _loadingOffer = true);
    try {
      final offer = await widget.entitlement.fetchOffer();
      if (mounted) {
        setState(() {
          _offer = offer;
          _selectedPlan = offer?.preselected;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _statusKey = 'contentSubscriptionUnavailable');
      }
    } finally {
      if (mounted) setState(() => _loadingOffer = false);
    }
  }

  Future<void> _subscribe() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _statusKey = null;
    });
    try {
      final status = await widget.entitlement.purchase(plan: _selectedPlan?.id);
      if (!mounted || status == 'cancelled') return;
      setState(
        () => _statusKey = switch (status) {
          'active' => 'contentSubscriptionActive',
          'pending' => 'contentSubscriptionPending',
          _ => 'contentSubscriptionUnavailable',
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() => _statusKey = 'contentSubscriptionUnavailable');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _statusKey = null;
    });
    try {
      final active = await widget.entitlement.restore();
      if (mounted) {
        setState(
          () => _statusKey = active
              ? 'contentSubscriptionActive'
              : 'contentSubscriptionMissing',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _statusKey = 'contentSubscriptionUnavailable');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.entitlement,
    builder: (context, _) {
      final active = widget.entitlement.active;
      final canSubscribe = widget.entitlement.canSubscribe;
      final statusKey = _statusKey;
      final good = statusKey == 'contentSubscriptionActive';
      final pending = statusKey == 'contentSubscriptionPending';
      final offer = _offer;
      final plan = _selectedPlan ?? offer?.preselected;
      final saving = offer?.yearlySaving;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(tr(context, 'proTitle'), style: display(28)),
                    ),
                    const ProTag(),
                  ],
                ),
              ),
              IconButton(
                tooltip: tr(context, 'close'),
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            tr(context, active ? 'proActiveIntro' : 'proIntro'),
            style: const TextStyle(color: soft),
          ),
          if (statusKey != null) ...[
            const SizedBox(height: 14),
            Semantics(
              liveRegion: true,
              child: Panel(
                color: raised,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      good
                          ? Icons.check_circle_outline
                          : pending
                          ? Icons.schedule_rounded
                          : Icons.info_outline_rounded,
                      size: 20,
                      color: good
                          ? mint
                          : pending
                          ? amber
                          : negative,
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(tr(context, statusKey))),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          _FeatureCard(
            title: tr(context, 'proMixesTitle'),
            body: tr(context, 'proMixesBody'),
            highlighted: widget.highlight == ProFeature.unlimitedMixes,
            demo: const MixesProDemo(),
          ),
          const SizedBox(height: 12),
          _FeatureCard(
            title: tr(context, 'proSleepTitle'),
            body: tr(context, 'proSleepBody'),
            highlighted: widget.highlight == ProFeature.sleepPrograms,
            demo: const SleepProgramProDemo(),
          ),
          const SizedBox(height: 16),
          Panel(
            color: raised,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(context, 'proAlwaysFreeTitle'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: mint,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  tr(context, 'proAlwaysFreeBody'),
                  style: const TextStyle(fontSize: 13.5, color: soft),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (active)
            Panel(
              color: raised,
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline, color: mint, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(tr(context, 'contentSubscriptionActive')),
                  ),
                ],
              ),
            )
          else if (canSubscribe) ...[
            if (_loadingOffer)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (offer != null && plan != null) ...[
              for (final option in offer.plans)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _ProPlanTile(
                    plan: option,
                    selected: option == plan,
                    saving: option.yearly ? saving : null,
                    onTap: () => setState(() => _selectedPlan = option),
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                tr(
                  context,
                  plan.yearly
                      ? 'contentSubscriptionPriceYearly'
                      : 'contentSubscriptionPrice',
                ).replaceAll('{price}', plan.price),
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: paper,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                tr(
                  context,
                  widget.entitlement.isApple
                      ? 'contentSubscriptionTermsApple'
                      : 'contentSubscriptionTerms',
                ),
                style: const TextStyle(fontSize: 13, color: soft),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _busy ? null : _subscribe,
                child: Text(tr(context, 'contentSubscriptionContinue')),
              ),
            ] else ...[
              Text(
                tr(context, 'proStoreUnavailable'),
                style: const TextStyle(fontSize: 13.5, color: soft),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _busy ? null : _load,
                child: Text(tr(context, 'retry')),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                TextButton.icon(
                  onPressed: _busy ? null : _restore,
                  icon: const Icon(Icons.restore_rounded, size: 18),
                  label: Text(tr(context, 'contentRestorePurchases')),
                ),
                for (final (label, asset) in const [
                  ('termsOfService', 'docs/TERMS_OF_SERVICE.md'),
                  ('privacyPolicy', 'docs/PRIVACY_POLICY.md'),
                ])
                  TextButton(
                    onPressed: () => Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => LegalPage(label, asset),
                      ),
                    ),
                    child: Text(tr(context, label)),
                  ),
              ],
            ),
          ] else
            Text(
              tr(context, 'proStoreNotConfigured'),
              style: const TextStyle(fontSize: 13.5, color: soft),
            ),
        ],
      );
    },
  );
}

class _ProPlanTile extends StatelessWidget {
  const _ProPlanTile({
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
          key: ValueKey('pro-plan-${plan.id}'),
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

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.title,
    required this.body,
    required this.demo,
    required this.highlighted,
  });

  final String title;
  final String body;
  final Widget demo;
  final bool highlighted;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: raised,
      borderRadius: BorderRadius.circular(16),
      border: highlighted
          ? Border.all(color: amber.withValues(alpha: .55))
          : null,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
            color: paper,
          ),
        ),
        const SizedBox(height: 4),
        Text(body, style: const TextStyle(fontSize: 13.5, color: soft)),
        const SizedBox(height: 10),
        demo,
      ],
    ),
  );
}
