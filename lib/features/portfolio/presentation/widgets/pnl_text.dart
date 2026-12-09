import 'package:flutter/material.dart';

import '../../../../core/utils/price_formatter.dart';

/// "+₹1,234.50 (+2.31%)" coloured green/red.
class PnlText extends StatelessWidget {
  const PnlText({
    super.key,
    required this.pnl,
    required this.percent,
    this.style,
  });

  final int pnl;
  final double percent;
  final TextStyle? style;

  static Color colorFor(BuildContext context, int pnl) => pnl > 0
      ? Colors.green.shade700
      : pnl < 0
      ? Colors.red.shade700
      : Theme.of(context).colorScheme.onSurfaceVariant;

  @override
  Widget build(BuildContext context) {
    final sign = pnl > 0
        ? '+'
        : pnl < 0
        ? '-'
        : '';
    return Text(
      '$sign${PriceFormatter.price(pnl.abs())} '
      '(${PriceFormatter.percent(percent)})',
      style: (style ?? const TextStyle()).copyWith(
        color: colorFor(context, pnl),
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
