import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/utils/price_formatter.dart';
import '../../../market_data/domain/entities/stock.dart';
import '../../../market_data/presentation/cubit/market_cubit.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/order_side.dart';
import '../../domain/repositories/portfolio_unit_of_work.dart';
import '../../domain/usecases/place_order.dart';
import '../cubit/trade_cubit.dart';
import '../cubit/trade_state.dart';
import '../widgets/info_row.dart';

/// Buy/Sell order form for one stock.
///
/// Needs a [MarketCubit] and a [PortfolioUnitOfWork] above it in the tree.
class TradeTicketPage extends StatelessWidget {
  const TradeTicketPage({super.key, required this.symbol});

  final String symbol;

  static const int maxQuantityDigits = 7;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => TradeCubit(
        portfolio: context.read<PortfolioUnitOfWork>(),
        symbol: symbol,
      )..load(),
      child: _TradeTicketView(symbol: symbol),
    );
  }
}

class _TradeTicketView extends StatefulWidget {
  const _TradeTicketView({required this.symbol});

  final String symbol;

  @override
  State<_TradeTicketView> createState() => _TradeTicketViewState();
}

class _TradeTicketViewState extends State<_TradeTicketView> {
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
    _quantity.addListener(() {
      context.read<TradeCubit>().clearError();
      setState(() {});
    });
  }

  @override
  void dispose() {
    _quantity.dispose();
    super.dispose();
  }

  void _submit(Stock stock, int quantity) {
    context.read<TradeCubit>().submit(
      OrderRequest(
        side: _side,
        symbol: stock.symbol,
        quantity: quantity,
        price: stock.price,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const tabular = [FontFeature.tabularFigures()];

    return BlocListener<TradeCubit, TradeState>(
      listenWhen: (prev, curr) => prev.receipt == null && curr.receipt != null,
      listener: (context, state) => context.pushReplacement(
        AppRoutes.orderConfirmation,
        extra: state.receipt,
      ),
      child: Scaffold(
        appBar: AppBar(title: Text(widget.symbol)),
        body: BlocSelector<MarketCubit, MarketState, Stock?>(
          selector: (state) => state[widget.symbol],
          builder: (context, stock) {
            if (stock == null) {
              return Center(child: Text('Unknown symbol "${widget.symbol}"'));
            }
            final trade = context.watch<TradeCubit>().state;
            final quantity = _validQuantity;
            // Live check as the user types and as LTP moves: blocks Submit
            // with the same rules PlaceOrder re-checks inside its transaction.
            final rejection = quantity == null || trade.balance == null
                ? null
                : PlaceOrder.validate(
                    OrderRequest(
                      side: _side,
                      symbol: stock.symbol,
                      quantity: quantity,
                      price: stock.price,
                    ),
                    balance: trade.balance!,
                    heldQuantity: trade.heldQuantity,
                  );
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
                  onSelectionChanged: (s) {
                    context.read<TradeCubit>().clearError();
                    setState(() => _side = s.first);
                  },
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
                        : rejection?.message ?? trade.error,
                  ),
                ),
                const SizedBox(height: 16),
                InfoRow(
                  label: 'LTP',
                  value: PriceFormatter.price(stock.price),
                  style: const TextStyle(fontFeatures: tabular),
                ),
                InfoRow(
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
                InfoRow(
                  label: 'Wallet balance',
                  value: trade.balance == null
                      ? '—'
                      : PriceFormatter.price(trade.balance!),
                  style: const TextStyle(fontFeatures: tabular),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: sideColor,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed:
                      quantity == null ||
                          rejection != null ||
                          trade.isLoading ||
                          trade.isSubmitting
                      ? null
                      : () => _submit(stock, quantity),
                  child: Text('${_side.label} ${widget.symbol}'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
