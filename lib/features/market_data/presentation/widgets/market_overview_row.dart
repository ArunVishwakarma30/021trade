import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/price_formatter.dart';
import '../../../../core/widgets/change_badge.dart';
import '../../../../core/widgets/stock_avatar.dart';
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
      _flashColor = MarketColors.of(
        context,
      ).flash(up: stock.price > previous.price);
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

    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          StockAvatar(symbol: widget.symbol, size: 38),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.symbol,
                  style: theme.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  'NSE',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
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
                const SizedBox(height: 4),
                ChangeBadge(
                  direction: change,
                  text:
                      '${PriceFormatter.change(change)} '
                      '(${PriceFormatter.percent(stock.dayChangePercent)})',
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
