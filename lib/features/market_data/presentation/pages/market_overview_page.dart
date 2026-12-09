import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/market_cubit.dart';
import '../widgets/market_overview_row.dart';

/// Live list of all stocks with tick flashes and a tick-rate control.
class MarketOverviewPage extends StatefulWidget {
  const MarketOverviewPage({super.key});

  /// Tick-rate presets (total ticks/sec across all stocks).
  static const List<double> tickRates = [1, 2, 5, 10, 25, 50, 100, 200];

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
            onSelected: (value) => setState(() => cubit.setTickRate(value)),
            itemBuilder: (_) => [
              for (final r in MarketOverviewPage.tickRates)
                CheckedPopupMenuItem(
                  value: r,
                  checked: r == rate,
                  child: Text('${_fmt(r)} ticks/sec'),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  const Icon(Icons.speed),
                  const SizedBox(width: 4),
                  Text('${_fmt(rate)}/s'),
                ],
              ),
            ),
          ),
        ],
      ),
      body: ListView.separated(
        itemCount: symbols.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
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
