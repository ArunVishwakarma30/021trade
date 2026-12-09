import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Pill showing a signed change, tinted gain/loss by [direction].
class ChangeBadge extends StatelessWidget {
  const ChangeBadge({
    super.key,
    required this.text,
    required this.direction,
    this.style,
  });

  final String text;

  /// Sign decides the colour: > 0 gain, < 0 loss, 0 neutral.
  final num direction;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final color = MarketColors.of(context).forChange(direction);
    final icon = direction > 0
        ? Icons.arrow_drop_up_rounded
        : direction < 0
        ? Icons.arrow_drop_down_rounded
        : null;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(icon == null ? 8 : 2, 3, 8, 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) Icon(icon, size: 18, color: color),
            Text(
              text,
              style: (style ?? Theme.of(context).textTheme.bodySmall)?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
