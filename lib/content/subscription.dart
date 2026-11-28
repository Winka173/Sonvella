/// Sonvella Premium's plans as the store sells them: one subscription with a
/// monthly and a yearly period. On Play they are two base plans of
/// `sonvella_premium_monthly`; on the App Store two products of one group
/// (`sonvella_premium_monthly`, `sonvella_premium_yearly`). Either plan
/// unlocks the same packs.
library;

/// Base plan ids, shared by both bridges.
const monthlyPlan = 'monthly';
const yearlyPlan = 'yearly';

/// One period the store sells, with the store's own localized price.
class PlanOffer {
  const PlanOffer({
    required this.id,
    required this.price,
    required this.micros,
    required this.currency,
    required this.period,
  });

  /// Reads one plan from the bridge; null when a field is missing or odd.
  static PlanOffer? fromMap(Object? value) {
    if (value is! Map) return null;
    final id = value['id'], price = value['price'], micros = value['micros'];
    final currency = value['currency'], period = value['period'];
    if (id is! String ||
        price is! String ||
        micros is! num ||
        currency is! String ||
        period is! String ||
        id.isEmpty ||
        price.isEmpty ||
        micros <= 0) {
      return null;
    }
    return PlanOffer(
      id: id,
      price: price,
      micros: micros.toInt(),
      currency: currency,
      period: period,
    );
  }

  final String id;

  /// Formatted by the store for the listener's country ("US$29.99").
  final String price;

  /// The amount in millionths of [currency], for comparing plans.
  final int micros;
  final String currency;

  /// ISO 8601 billing period: "P1M", "P1Y".
  final String period;

  /// Months in one billing period, or null for a period that is not whole
  /// months (weeks, days).
  int? get months {
    final match = RegExp(r'^P(\d+)([MY])$').firstMatch(period);
    if (match == null) return null;
    final n = int.parse(match.group(1)!);
    return match.group(2) == 'Y' ? n * 12 : n;
  }

  bool get yearly => months == 12;
}

/// What the store offers for one product: its name and every plan.
class SubscriptionOffer {
  const SubscriptionOffer({required this.title, required this.plans});

  /// Reads the bridge's answer: `{title, plans: [{id, price, micros,
  /// currency, period}]}`. Plans the app cannot read are left out; an offer
  /// with none is null.
  static SubscriptionOffer? fromMap(Object? value) {
    if (value is! Map) return null;
    final title = value['title'];
    final raw = value['plans'];
    if (title is! String || raw is! List) return null;
    final plans = [for (final item in raw) ?PlanOffer.fromMap(item)]
      ..sort((a, b) => (b.months ?? 0).compareTo(a.months ?? 0));
    return plans.isEmpty ? null : SubscriptionOffer(title: title, plans: plans);
  }

  final String title;

  /// Longest period first, so the yearly plan leads.
  final List<PlanOffer> plans;

  PlanOffer? get yearly => plans.where((p) => p.yearly).firstOrNull;
  PlanOffer? get monthly => plans.where((p) => p.months == 1).firstOrNull;

  /// The plan chosen when the sheet opens: yearly when the store sells it.
  PlanOffer get preselected => yearly ?? plans.first;

  /// Whole percent the yearly plan saves against twelve monthly payments,
  /// from the store's prices in one currency; rounded down so it never
  /// overstates. Null when either plan is missing, the currencies differ or
  /// there is no saving.
  int? get yearlySaving {
    final year = yearly, month = monthly;
    if (year == null || month == null || year.currency != month.currency) {
      return null;
    }
    final full = month.micros * 12;
    final percent = (full - year.micros) * 100 ~/ full;
    return percent > 0 ? percent : null;
  }
}
