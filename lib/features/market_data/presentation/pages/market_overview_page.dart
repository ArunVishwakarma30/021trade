import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';

import '../cubit/market_cubit.dart';
import '../widgets/market_overview_row.dart';

/// Live list of all stocks with tick flashes and a tick-rate control.
class MarketOverviewPage extends StatefulWidget {
  const MarketOverviewPage({super.key});

  /// Tick-rate presets (total ticks/sec across all stocks).
  static const List<double> tickRates = [1, 2, 5, 10, 25, 50, 100, 200];

  /// Fixed row height, so rows never change size as prices and badges tick.
  static const double rowHeight = 64;

  @override
  State<MarketOverviewPage> createState() => _MarketOverviewPageState();
}

class _MarketOverviewPageState extends State<MarketOverviewPage> {
  @override
  Widget build(BuildContext context) {
    final cubit = context.read<MarketCubit>();
    final symbols = cubit.symbols;
    final rate = cubit.ticksPerSecond;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Market'),
        actions: [
          PopupMenuButton<double>(
            tooltip: 'Tick rate',
            initialValue: rate,
            // setState only refreshes the rate label; rows update via ticks.
            onSelected: (value) => setState(() => cubit.setTickRate(value)),
            itemBuilder: (_) => [
              for (final r in MarketOverviewPage.tickRates)
                CheckedPopupMenuItem(
                  value: r,
                  checked: r == rate,
                  child: Text('${_fmt(r)} ticks/sec'),
                ),
            ],
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.teal.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppColors.teal.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.speed_rounded,
                    size: 18,
                    color: AppColors.teal,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_fmt(rate)}/s',
                    style: const TextStyle(
                      color: AppColors.teal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(30),
          child: _LiveHeader(),
        ),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.only(top: 4, bottom: 24),
        itemCount: symbols.length,
        separatorBuilder: (_, _) =>
            const Divider(height: 1, indent: 72, endIndent: 20),
        itemBuilder: (_, i) => SizedBox(
          height: MarketOverviewPage.rowHeight,
          child: MarketOverviewRow(
            key: ValueKey(symbols[i]),
            symbol: symbols[i],
          ),
        ),
      ),
    );
  }

  static String _fmt(double r) =>
      r == r.roundToDouble() ? r.toInt().toString() : r.toString();
}

/// "LIVE · NSE" strip under the title, with a static glowing dot (static, so
/// it costs nothing per frame).
class _LiveHeader extends StatelessWidget {
  const _LiveHeader();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: AppColors.gain,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.gain.withValues(alpha: 0.6),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text('LIVE', style: style?.copyWith(color: AppColors.gain)),
          Text(
            '  ·  NSE equities',
            style: style?.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
