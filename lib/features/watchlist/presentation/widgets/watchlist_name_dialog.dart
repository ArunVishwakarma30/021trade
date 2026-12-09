import 'package:flutter/material.dart';

/// Asks for a watchlist name. Returns the trimmed name, or null if cancelled.
Future<String?> showWatchlistNameDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  required bool Function(String name) isNameTaken,
  String initialName = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _WatchlistNameDialog(
      title: title,
      confirmLabel: confirmLabel,
      isNameTaken: isNameTaken,
      initialName: initialName,
    ),
  );
}

class _WatchlistNameDialog extends StatefulWidget {
  const _WatchlistNameDialog({
    required this.title,
    required this.confirmLabel,
    required this.isNameTaken,
    required this.initialName,
  });

  final String title;
  final String confirmLabel;
  final bool Function(String name) isNameTaken;
  final String initialName;

  @override
  State<_WatchlistNameDialog> createState() => _WatchlistNameDialogState();
}

class _WatchlistNameDialogState extends State<_WatchlistNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Name cannot be empty');
    } else if (widget.isNameTaken(name)) {
      setState(() => _error = 'A watchlist with this name already exists');
    } else {
      Navigator.of(context).pop(name);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 30,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: 'Name', errorText: _error),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.confirmLabel)),
      ],
    );
  }
}
