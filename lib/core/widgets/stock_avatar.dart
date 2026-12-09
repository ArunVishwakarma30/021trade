import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Rounded tile with the stock's initial on an accent gradient. Stocks
/// alternate between the teal and indigo accents for visual rhythm.
class StockAvatar extends StatelessWidget {
  const StockAvatar({super.key, required this.symbol, this.size = 40});

  final String symbol;
  final double size;

  static const _teal = [Color(0xFF134E4A), Color(0xFF0F766E)];
  static const _indigo = [Color(0xFF312E81), Color(0xFF4338CA)];

  @override
  Widget build(BuildContext context) {
    final useTeal = symbol.codeUnits.fold<int>(0, (a, b) => a + b).isEven;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: useTeal ? _teal : _indigo,
        ),
      ),
      // Decorative: the symbol is always shown next to it, so screen readers
      // skip the monogram.
      child: ExcludeSemantics(
        child: RichText(
          text: TextSpan(
            text: symbol.isEmpty ? '?' : symbol[0],
            style: TextStyle(
              fontFamily: 'Inter',
              color: useTeal ? AppColors.teal : AppColors.indigo,
              fontSize: size * 0.42,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}
