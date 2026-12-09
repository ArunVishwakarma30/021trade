import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/price_formatter.dart';
import '../../../market_data/domain/entities/stock.dart';
import '../../../market_data/presentation/cubit/market_cubit.dart';
import '../../domain/entities/order_side.dart';

/// Wallet balance shown on the ticket until a real wallet exists (₹1,00,000).
const int kPlaceholderWalletBalancePaise = 10000000;

/// Buy/Sell order form for one stock. Submitting only logs the order.
class TradeTicketPage extends StatefulWidget {
  const TradeTicketPage({super.key, required this.symbol});

  final String symbol;

  static const int maxQuantityDigits = 7;

  @override
  State<TradeTicketPage> createState() => _TradeTicketPageState();
}

class _TradeTicketPageState extends State<TradeTicketPage> {
  final TextEditingController _quantity = TextEditingController();
  OrderSide _side = OrderSide.buy;

  /// Parsed quantity, or null if empty / not a positive integer.
  int? get _validQuantity {
    final q = int.tryParse(_quantity.text);
    return q != null && q > 0 ? q : null;
  }

  @override
  void initState() {
    super.initState();
    _quantity.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  void _submit(Stock stock, int quantity) {
    appLogger.i(
      'Order submitted (not executed):\n'
      '  side:     ${_side.name.toUpperCase()}\n'
      '  symbol:   ${stock.symbol}\n'
      '  quantity: $quantity\n'
      '  price:    ${PriceFormatter.price(stock.price)} (${stock.price} paise)\n'
      '  value:    ${PriceFormatter.price(stock.price * quantity)} '
      '(${stock.price * quantity} paise)\n'
      '  time:     ${DateTime.now().toIso8601String()}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const tabular = [FontFeature.tabularFigures()];

    return Scaffold(
      appBar: AppBar(title: Text(widget.symbol)),
      body: BlocSelector<MarketCubit, MarketState, Stock?>(
        selector: (state) => state[widget.symbol],
        builder: (context, stock) {
          if (stock == null) {
            return Center(child: Text('Unknown symbol "${widget.symbol}"'));
          }
          final quantity = _validQuantity;
          final sideColor = _side == OrderSide.buy
              ? Colors.green.shade700
              : Colors.red.shade700;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Stock', style: theme.textTheme.labelMedium),
              Text(
                widget.symbol,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              SegmentedButton<OrderSide>(
                segments: [
                  for (final side in OrderSide.values)
                    ButtonSegment(value: side, label: Text(side.label)),
                ],
                selected: {_side},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() => _side = s.first),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('quantityField'),
                controller: _quantity,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(
                    TradeTicketPage.maxQuantityDigits,
                  ),
                ],
                decoration: InputDecoration(
                  labelText: 'Quantity',
                  border: const OutlineInputBorder(),
                  errorText: _quantity.text.isNotEmpty && quantity == null
                      ? 'Enter a quantity greater than 0'
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              _InfoRow(
                label: 'LTP',
                value: PriceFormatter.price(stock.price),
                style: const TextStyle(fontFeatures: tabular),
              ),
              _InfoRow(
                label: 'Order value',
                value: quantity == null
                    ? '—'
                    : PriceFormatter.price(stock.price * quantity),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: tabular,
                ),
              ),
              const Divider(height: 32),
              _InfoRow(
                label: 'Wallet balance',
                value: PriceFormatter.price(kPlaceholderWalletBalancePaise),
                style: const TextStyle(fontFeatures: tabular),
              ),
              const SizedBox(height: 24),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: sideColor,
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: quantity == null
                    ? null
                    : () => _submit(stock, quantity),
                child: Text('${_side.label} ${widget.symbol}'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.style});

  final String label;
  final String value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 12),
          // Large values scale down instead of overflowing narrow screens.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(value, style: style),
            ),
          ),
        ],
      ),
    );
  }
}
