import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/price_formatter.dart';
import '../../../../core/widgets/change_badge.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/fade_in.dart';
import '../../../../core/widgets/stock_avatar.dart';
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
    // Rebuild on every keystroke so order value and validation stay live;
    // a stale submit error is cleared as soon as the user edits.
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

    // Navigate once, when a receipt first appears. pushReplacement drops the
    // ticket so Back from the confirmation can't resubmit the same order.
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
              return EmptyState(
                icon: Icons.search_off_rounded,
                message: 'Unknown symbol "${widget.symbol}"',
              );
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
            final market = MarketColors.of(context);
            final sideColor = _side == OrderSide.buy
                ? market.gain
                : market.loss;
            final canSubmit =
                quantity != null &&
                rejection == null &&
                !trade.isLoading &&
                !trade.isSubmitting;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                FadeIn(child: _QuoteHeader(stock: stock)),
                const SizedBox(height: 20),
                SegmentedButton<OrderSide>(
                  style: ButtonStyle(
                    backgroundColor: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.selected)
                          ? sideColor.withValues(alpha: 0.18)
                          : AppColors.surface,
                    ),
                    foregroundColor: WidgetStateProperty.resolveWith(
                      (states) => states.contains(WidgetState.selected)
                          ? sideColor
                          : AppColors.textMuted,
                    ),
                    side: WidgetStateProperty.resolveWith(
                      (states) => BorderSide(
                        color: states.contains(WidgetState.selected)
                            ? sideColor.withValues(alpha: 0.6)
                            : AppColors.outline,
                      ),
                    ),
                  ),
                  segments: [
                    for (final side in OrderSide.values)
                      ButtonSegment(
                        value: side,
                        label: Text(side.label),
                        icon: Icon(
                          side == OrderSide.buy
                              ? Icons.trending_up_rounded
                              : Icons.trending_down_rounded,
                        ),
                      ),
                  ],
                  selected: {_side},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) {
                    context.read<TradeCubit>().clearError();
                    setState(() => _side = s.first);
                  },
                ),
                const SizedBox(height: 20),
                TextField(
                  key: const Key('quantityField'),
                  controller: _quantity,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  style: theme.textTheme.titleMedium,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(
                      TradeTicketPage.maxQuantityDigits,
                    ),
                  ],
                  decoration: InputDecoration(
                    labelText: 'Quantity',
                    prefixIcon: const Icon(Icons.numbers_rounded),
                    errorText: _quantity.text.isNotEmpty && quantity == null
                        ? 'Enter a quantity greater than 0'
                        : rejection?.message ?? trade.error,
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Column(
                      children: [
                        InfoRow(
                          label: 'Order value',
                          value: quantity == null
                              ? '—'
                              : PriceFormatter.price(stock.price * quantity),
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontFeatures: tabular,
                          ),
                        ),
                        const Divider(height: 20),
                        InfoRow(
                          label: 'Wallet balance',
                          value: trade.balance == null
                              ? '—'
                              : PriceFormatter.price(trade.balance!),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontFeatures: tabular,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: sideColor,
                    foregroundColor: AppColors.background,
                    minimumSize: const Size.fromHeight(54),
                  ),
                  onPressed: canSubmit ? () => _submit(stock, quantity) : null,
                  child: Text('${_side.label} ${widget.symbol}'),
                ),
                const SizedBox(height: 12),
                Text(
                  'Market order · executes at the LTP when you submit',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Stock identity plus the live LTP and day change.
class _QuoteHeader extends StatelessWidget {
  const _QuoteHeader({required this.stock});

  final Stock stock;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outline),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.teal.withValues(alpha: 0.14),
            AppColors.indigo.withValues(alpha: 0.10),
          ],
        ),
      ),
      child: Row(
        children: [
          StockAvatar(symbol: stock.symbol, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Stock',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  stock.symbol,
                  style: theme.textTheme.headlineSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'LTP',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    PriceFormatter.price(stock.price),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 4),
                  ChangeBadge(
                    direction: stock.dayChange,
                    text:
                        '${PriceFormatter.change(stock.dayChange)} '
                        '(${PriceFormatter.percent(stock.dayChangePercent)})',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
