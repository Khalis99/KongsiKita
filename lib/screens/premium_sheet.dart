import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';

/// Fake-door test from the business case: premium features are visible but
/// not built yet. Each tap and each "Reserve" is counted so the team can
/// measure how many users would pay before building the feature.
Future<void> showPremiumSheet(BuildContext context, {required String feature}) {
  final state = AppScope.read(context);
  state.countPremiumTap(feature);
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _PremiumSheet(feature: feature, state: state),
  );
}

class _Plan {
  const _Plan(this.id, this.name, this.price, this.per, this.points, {this.highlight = false});
  final String id;
  final String name;
  final String price;
  final String per;
  final List<String> points;
  final bool highlight;
}

const _plans = [
  _Plan('monthly', 'Premium monthly', 'RM4.90', 'per month',
      ['Receipt scanning', 'Recurring bills split automatically', 'Reports and export']),
  _Plan('yearly', 'Premium yearly', 'RM39.90', 'per year · about 32% cheaper', ['Everything in Premium, paid once a year']),
  _Plan('house', 'House plan', 'RM9.90', 'per month · whole group',
      ['Premium for every housemate', 'One person pays', 'Fairer than per-person billing'],
      highlight: true),
];

class _PremiumSheet extends StatefulWidget {
  const _PremiumSheet({required this.feature, required this.state});
  final String feature;
  final AppState state;

  @override
  State<_PremiumSheet> createState() => _PremiumSheetState();
}

class _PremiumSheetState extends State<_PremiumSheet> {
  String? _reserved;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .85,
      maxChildSize: .95,
      builder: (ctx, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          const Align(alignment: Alignment.centerLeft, child: PremiumBadge()),
          const SizedBox(height: 10),
          Text('${widget.feature} is coming with Premium',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, height: 1.15)),
          const SizedBox(height: 6),
          const Text(
            'Splitting, balances, reminders and the DuitNow pay screen stay free forever, '
            'with no daily expense limit.',
            style: TextStyle(color: KK.soft),
          ),
          const SizedBox(height: 18),
          if (_reserved != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: KK.mint, borderRadius: BorderRadius.circular(16)),
              child: const Text(
                'Thanks for reserving! Premium isn’t launched yet, so nothing was charged. '
                'We’ll offer you the launch price first.',
                style: TextStyle(color: KK.deep, fontWeight: FontWeight.w700),
              ),
            )
          else
            for (final p in _plans) ...[
              _planCard(p),
              const SizedBox(height: 12),
            ],
          const SizedBox(height: 8),
          const Text('Prices are proposals we are testing with users.',
              textAlign: TextAlign.center, style: TextStyle(color: KK.soft, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _planCard(_Plan p) {
    final fg = p.highlight ? Colors.white : KK.ink;
    final sub = p.highlight ? const Color(0xFFBFE0DA) : KK.soft;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.highlight ? KK.teal : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: p.highlight ? null : Border.all(color: const Color(0xFFDCE6E4), width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(child: Text(p.name, style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 16))),
            if (p.highlight)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: KK.gold, borderRadius: BorderRadius.circular(999)),
                child: const Text('OUR EDGE',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF2B2200))),
              ),
          ]),
          const SizedBox(height: 6),
          Text(p.price, style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 30)),
          Text(p.per, style: TextStyle(color: sub, fontSize: 13)),
          const SizedBox(height: 8),
          for (final pt in p.points)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(children: [
                Icon(Icons.check_rounded, size: 18, color: p.highlight ? KK.gold : KK.teal),
                const SizedBox(width: 8),
                Expanded(child: Text(pt, style: TextStyle(color: fg))),
              ]),
            ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: p.highlight ? KK.gold : KK.teal,
              foregroundColor: p.highlight ? const Color(0xFF2B2200) : Colors.white,
            ),
            onPressed: () {
              widget.state.countReservation(p.id);
              setState(() => _reserved = p.id);
            },
            child: const Text('Reserve. Nothing to pay now'),
          ),
        ],
      ),
    );
  }
}
