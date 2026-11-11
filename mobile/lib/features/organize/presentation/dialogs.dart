import 'package:flutter/material.dart';

/// Asks for a folder or tag name. Returns the trimmed name, or `null` when cancelled.
Future<String?> askName(
  BuildContext context, {
  required String title,
  required int maxLength,
  String initial = '',
  String action = 'Save',
}) => showDialog<String>(
  context: context,
  builder: (context) => _NameDialog(title: title, initial: initial, action: action, maxLength: maxLength),
);

/// Asks the user to confirm something that cannot be undone.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.initial, required this.action, required this.maxLength});

  final String title;
  final int maxLength;
  final String initial;
  final String action;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isNotEmpty) {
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
        maxLength: widget.maxLength,
        decoration: const InputDecoration(labelText: 'Name'),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
        ListenableBuilder(
          listenable: _controller,
          builder: (context, _) =>
              FilledButton(onPressed: _controller.text.trim().isEmpty ? null : _submit, child: Text(widget.action)),
        ),
      ],
    );
  }
}
