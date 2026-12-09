import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/price_formatter.dart';
import '../../domain/entities/stock.dart';
import '../cubit/market_cubit.dart';

/// One market row that flashes green/red when its price ticks up/down.
///
/// Performance: the row listens only to its own symbol (distinct), so a tick
/// rebuilds one row. The flash is an animation that only repaints a
/// background inside a [RepaintBoundary]; it doesn't rebuild the row's text.
class MarketOverviewRow extends StatefulWidget {
  const MarketOverviewRow({super.key, required this.symbol});

  final String symbol;

  static const Duration flashDuration = Duration(milliseconds: 450);

  @override
  State<MarketOverviewRow> createState() => _MarketOverviewRowState();
}

class _MarketOverviewRowState extends State<MarketOverviewRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flash = AnimationController(
    vsync: this,
    duration: MarketOverviewRow.flashDuration,
    value: 1, // 1 = flash fully faded
  );
  late final StreamSubscription<Stock?> _subscription;
  Stock? _stock;
  Color _flashColor = Colors.transparent;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<MarketCubit>();
    _stock = cubit.state[widget.symbol];
    _subscription = cubit.stream
        .map((s) => s[widget.symbol])
        .distinct()
        .listen(_onStock);
  }

  void _onStock(Stock? stock) {
    if (stock == null) return;
    final previous = _stock;
    setState(() => _stock = stock);
    if (previous != null && stock.price != previous.price) {
      _flashColor = stock.price > previous.price
          ? Colors.green.withValues(alpha: 0.28)
          : Colors.red.withValues(alpha: 0.28);
      _flash.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    _flash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stock = _stock;
    final theme = Theme.of(context);
    const tabular = [FontFeature.tabularFigures()];
    final change = stock?.dayChange ?? 0;
    final changeColor = change > 0
        ? Colors.green.shade700
        : change < 0
        ? Colors.red.shade700
        : theme.colorScheme.onSurfaceVariant;

    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Text(
              widget.symbol,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (stock == null)
            const Text('—')
          else
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  PriceFormatter.price(stock.price),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontFeatures: tabular,
                  ),
                ),
                Text(
                  '${PriceFormatter.change(change)} '
                  '(${PriceFormatter.percent(stock.dayChangePercent)})',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: changeColor,
                    fontFeatures: tabular,
                  ),
                ),
              ],
            ),
        ],
      ),
    );

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _flash,
        child: content,
        builder: (context, child) => ColoredBox(
          color: Color.lerp(
            _flashColor,
            _flashColor.withValues(alpha: 0),
            Curves.easeOut.transform(_flash.value),
          )!,
          child: child,
        ),
      ),
    );
  }
}
