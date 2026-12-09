import 'package:flutter/material.dart';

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
      children: [
        for (final symbol in symbols)
          ListTile(
            title: Text(symbol),
            enabled: !alreadyAdded.contains(symbol),
            trailing: alreadyAdded.contains(symbol)
                ? const Icon(Icons.check, size: 20)
                : null,
            onTap: () => Navigator.of(context).pop(symbol),
          ),
      ],
    ),
  );
}
