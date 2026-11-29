import 'package:aves/features/batch_ops/model/batch_run_history.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for the run-history limit.
///
/// Returns the chosen value, or null when the user cancelled. `0` is valid: it
/// turns recording off without deleting existing runs.
Future<int?> showBatchRunHistoryLimitDialog(BuildContext context, {required int limit}) {
  return showDialog<int>(
    context: context,
    builder: (_) => _RunHistoryLimitDialog(limit: limit),
  );
}

class _RunHistoryLimitDialog extends StatefulWidget {
  final int limit;

  const new({required this.limit});

  @override
  State<_RunHistoryLimitDialog> createState() => _RunHistoryLimitDialogState();
}

class _RunHistoryLimitDialogState extends State<_RunHistoryLimitDialog> {
  late final TextEditingController _controller = TextEditingController(text: '${BatchRunHistoryLimit.sanitize(widget.limit)}');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.pop(
        context,
        BatchRunHistoryLimit.sanitize(int.tryParse(_controller.text) ?? BatchRunHistoryLimit.defaultLimit),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(l10n.batchRunHistoryLimit),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: const [_RunHistoryLimitFormatter()],
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              hintText: l10n.batchRunHistoryLimitRange(BatchRunHistoryLimit.maxLimit),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.batchRunHistoryLimitHint,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
        TextButton(onPressed: _submit, child: Text(MaterialLocalizations.of(context).okButtonLabel)),
      ],
    );
  }
}

class _RunHistoryLimitFormatter extends TextInputFormatter {
  const new();

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp('[^0-9]'), '');
    final text = digits.isEmpty ? '' : '${BatchRunHistoryLimit.sanitize(int.tryParse(digits) ?? 0)}';
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}
