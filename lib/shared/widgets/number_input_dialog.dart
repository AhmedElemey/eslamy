import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/localization/context_l10n_extension.dart';

/// Asks for a whole number between [min] and [max].
Future<int?> showNumberInputDialog(
  BuildContext context, {
  required String title,
  required int min,
  required int max,
  int? initial,
}) => showDialog<int>(
  context: context,
  builder:
      (_) => _NumberInputDialog(
        title: title,
        min: min,
        max: max,
        initial: initial,
      ),
);

class _NumberInputDialog extends StatefulWidget {
  const _NumberInputDialog({
    required this.title,
    required this.min,
    required this.max,
    this.initial,
  });

  final String title;
  final int min;
  final int max;
  final int? initial;

  @override
  State<_NumberInputDialog> createState() => _NumberInputDialogState();
}

class _NumberInputDialogState extends State<_NumberInputDialog> {
  late final _controller = TextEditingController(
    text: widget.initial?.toString() ?? '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int? get _value {
    final value = int.tryParse(_controller.text);
    if (value == null || value < widget.min || value > widget.max) return null;
    return value;
  }

  void _submit() {
    final value = _value;
    if (value != null) Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [
          // Arabic keyboards may type ٠-٩.
          TextInputFormatter.withFunction(
            (_, next) => next.copyWith(
              text: next.text.replaceAllMapped(
                RegExp('[٠-٩]'),
                (m) => '${m[0]!.codeUnitAt(0) - 0x0660}',
              ),
            ),
          ),
          FilteringTextInputFormatter.digitsOnly,
        ],
        textAlign: TextAlign.center,
        decoration: InputDecoration(hintText: '${widget.min} - ${widget.max}'),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _value == null ? null : _submit,
          child: Text(l10n.ok),
        ),
      ],
    );
  }
}
