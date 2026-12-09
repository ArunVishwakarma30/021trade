import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/stock_avatar.dart';

/// Lets the user pick one symbol. Symbols in [alreadyAdded] are shown disabled.
Future<String?> showStockPickerDialog(
  BuildContext context, {
  required List<String> symbols,
  required Set<String> alreadyAdded,
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Add stock'),
      contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
      children: [
        for (final symbol in symbols)
          _PickerTile(
            symbol: symbol,
            added: alreadyAdded.contains(symbol),
            onTap: () => Navigator.of(context).pop(symbol),
          ),
      ],
    ),
  );
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.symbol,
    required this.added,
    required this.onTap,
  });

  final String symbol;
  final bool added;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: added ? 0.45 : 1,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        leading: StockAvatar(symbol: symbol, size: 36),
        title: Text(symbol),
        enabled: !added,
        trailing: added
            ? const Icon(
                Icons.check_circle_rounded,
                size: 20,
                color: AppColors.teal,
              )
            : const Icon(Icons.add_circle_outline_rounded, size: 20),
        onTap: onTap,
      ),
    );
  }
}
