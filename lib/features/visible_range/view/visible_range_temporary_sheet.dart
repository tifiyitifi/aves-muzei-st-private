import 'package:aves/features/visible_range/services/visible_range_controller.dart';
import 'package:aves/features/wallpaper_lock/view/wallpaper_lock_prompt.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// The choices made in the temporary-visible sheet.
@immutable
class VisibleRangeTemporaryRequest {
  final Set<int> entryIds;
  final String name;
  final bool temporary;

  /// Null with [temporary] means "until I end it"; ignored when not temporary.
  final Duration? lifetime;
  final bool lock;

  const new({
    required this.entryIds,
    required this.name,
    required this.temporary,
    this.lifetime,
    this.lock = false,
  });
}

/// Opens the temporary-visible sheet and, on confirm, creates the group.
///
/// The sheet is the only place the user creates an explicit-entry collection;
/// the controller executes it so the sheet never writes a half-applied group.
/// [initialTemporary] lets the add-to-collection empty state open the same sheet
/// already in permanent mode.
Future<bool> showTemporaryVisibleSheet(BuildContext context, {required Set<int> entryIds, bool initialTemporary = true}) async {
  if (entryIds.isEmpty) return false;
  final request = await showModalBottomSheet<VisibleRangeTemporaryRequest>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => VisibleRangeTemporarySheet(entryIds: entryIds, initialTemporary: initialTemporary),
  );
  if (request == null || !context.mounted) return false;
  final controller = visibleRangeController;
  if (controller.gallery.locked) {
    if (!await ensureVisibleRangeUnlocked(context)) return false;
    await controller.unlock();
    if (!context.mounted) return false;
  }
  try {
    await controller.createEntrySetGroup(
      entryIds: request.entryIds,
      temporary: request.temporary,
      lifetime: request.lifetime,
      name: request.name,
      lock: request.lock,
    );
    if (!context.mounted) return true;
    final l10n = context.l10n;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(request.temporary ? l10n.visibleRangeTemporaryStarted : l10n.visibleRangeTemporaryCreated)),
    );
    return true;
  } on StateError {
    if (!context.mounted) return false;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.visibleRangeManagementBlocked)));
    return false;
  }
}

/// Duration choices the temporary sheet offers.
enum _TemporaryLifetime {
  min5,
  min15,
  min30,
  hour1,
  hour2,
  manual;

  Duration? get duration => switch (this) {
    min5 => const Duration(minutes: 5),
    min15 => const Duration(minutes: 15),
    min30 => const Duration(minutes: 30),
    hour1 => const Duration(hours: 1),
    hour2 => const Duration(hours: 2),
    manual => null,
  };

  String label(BuildContext context) {
    final l10n = context.l10n;
    return switch (this) {
      min5 => l10n.visibleRangeTemporaryDuration5,
      min15 => l10n.visibleRangeTemporaryDuration15,
      min30 => l10n.visibleRangeTemporaryDuration30,
      hour1 => l10n.visibleRangeTemporaryDuration60,
      hour2 => l10n.visibleRangeTemporaryDuration120,
      manual => l10n.visibleRangeTemporaryDurationManual,
    };
  }
}

class VisibleRangeTemporarySheet extends StatefulWidget {
  final Set<int> entryIds;
  final bool initialTemporary;

  const new({super.key, required this.entryIds, this.initialTemporary = true});

  @override
  State<VisibleRangeTemporarySheet> createState() => _VisibleRangeTemporarySheetState();
}

class _VisibleRangeTemporarySheetState extends State<VisibleRangeTemporarySheet> {
  late final TextEditingController _nameController = TextEditingController();
  late bool _temporary;
  bool _lock = true;
  _TemporaryLifetime _lifetime = _TemporaryLifetime.min30;

  @override
  void initState() {
    super.initState();
    _temporary = widget.initialTemporary;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _confirm() {
    Navigator.pop(
      context,
      VisibleRangeTemporaryRequest(
        entryIds: widget.entryIds,
        name: _nameController.text.trim(),
        temporary: _temporary,
        lifetime: _temporary ? _lifetime.duration : null,
        lock: _temporary && _lock,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 24, 0),
            child: Text(_temporary ? l10n.visibleRangeTemporaryTitle : l10n.visibleRangeCollectionNewTitle, style: theme.textTheme.titleLarge),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.visibleRangeEntrySetLabel(widget.entryIds.length),
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    key: const Key('temporary-visible-name'),
                    controller: _nameController,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: l10n.visibleRangeTemporaryName,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    key: const Key('temporary-visible-mode'),
                    contentPadding: EdgeInsets.zero,
                    value: _temporary,
                    title: Text(l10n.visibleRangeTemporaryMode),
                    subtitle: Text(
                      l10n.visibleRangeTemporaryModeHint,
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                    onChanged: (value) => setState(() => _temporary = value),
                  ),
                  if (_temporary) ...[
                    const SizedBox(height: 8),
                    DropdownButtonFormField<_TemporaryLifetime>(
                      key: const Key('temporary-visible-duration'),
                      initialValue: _lifetime,
                      decoration: InputDecoration(
                        labelText: l10n.visibleRangeTemporaryDuration,
                        border: const OutlineInputBorder(),
                      ),
                      items: [
                        for (final lifetime in _TemporaryLifetime.values)
                          DropdownMenuItem(value: lifetime, child: Text(lifetime.label(context))),
                      ],
                      onChanged: (value) => setState(() => _lifetime = value ?? _TemporaryLifetime.min30),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      key: const Key('temporary-visible-lock'),
                      contentPadding: EdgeInsets.zero,
                      value: _lock,
                      title: Text(l10n.visibleRangeTemporaryLock),
                      subtitle: Text(
                        l10n.visibleRangeTemporaryLockHint,
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                      onChanged: (value) => setState(() => _lock = value),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const Key('temporary-visible-confirm'),
                  onPressed: _confirm,
                  child: Text(_temporary ? l10n.visibleRangeTemporaryShow : l10n.visibleRangeTemporaryKeep),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
