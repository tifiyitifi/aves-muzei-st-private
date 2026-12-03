import 'dart:async';

import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/features/visible_range/services/visible_range_controller.dart';
import 'package:aves/features/visible_range/view/visible_range_labels.dart';
import 'package:aves/features/visible_range/view/visible_range_temporary_sheet.dart';
import 'package:aves/features/wallpaper_lock/view/wallpaper_lock_prompt.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Adds the selected entries to one or more permanent collections.
///
/// The picker answers "which collection?"; the write itself is the controller's
/// in-place union. With no collection to pick, it opens the creation sheet in
/// permanent mode instead of showing a dead-end list.
Future<int> showVisibleRangeAddMembersSheet(BuildContext context, {required Set<int> entryIds, VisibleRangeController? controller}) async {
  if (entryIds.isEmpty) return 0;
  final rangeController = controller ?? visibleRangeController;
  if (rangeController.entrySetCollections.isEmpty) {
    final created = await showTemporaryVisibleSheet(context, entryIds: entryIds, initialTemporary: false);
    return created ? entryIds.length : 0;
  }
  if (!context.mounted) return 0;
  final targets = await showModalBottomSheet<Set<String>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => VisibleRangeMembershipSheet(entryIds: entryIds, controller: rangeController),
  );
  if (targets == null || targets.isEmpty || !context.mounted) return 0;
  // The sheet may have been opened while a locked group was current: the user
  // picked a target, so ask for the PIN now instead of blocking the page.
  if (!rangeController.canEdit) {
    if (!await ensureVisibleRangeUnlocked(context)) return 0;
    await rangeController.unlock();
    if (!context.mounted) return 0;
  }
  final changed = <String, int>{};
  for (final id in targets) {
    try {
      final result = await rangeController.addEntrySetMembers(id, entryIds);
      if (result != null && result.changed > 0) changed[id] = result.changed;
    } on StateError {
      // The current range was locked again between the prompt and the write.
    }
  }
  if (!context.mounted) return 0;
  final l10n = context.l10n;
  final total = changed.values.fold(0, (sum, count) => sum + count);
  if (total == 0) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.visibleRangeCollectionUnchanged)));
    return 0;
  }
  final message = changed.length == 1
      ? l10n.visibleRangeCollectionAdded(changed.values.single, _collectionName(context, rangeController, changed.keys.single))
      : l10n.visibleRangeCollectionAddedToTargets(changed.length);
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  return total;
}

/// Removes the selected entries from the collection currently being browsed.
///
/// Only a current pure entry set is a collection; the action is hidden
/// elsewhere. The lock is asked for before the write, and the snackbar can put
/// the removed ids back.
Future<int> removeSelectionFromCurrentCollection(BuildContext context, {required Set<int> entryIds, VisibleRangeController? controller}) async {
  if (entryIds.isEmpty) return 0;
  final rangeController = controller ?? visibleRangeController;
  final group = rangeController.gallery;
  if (group.entrySetFilter == null || group.isTemporary) return 0;
  if (!rangeController.canEdit) {
    if (!await ensureVisibleRangeUnlocked(context)) return 0;
    await rangeController.unlock();
    if (!context.mounted) return 0;
    // The PIN dialog can outlive a temporary session: only the group the user
    // was browsing is the target of "remove these".
    if (rangeController.gallery.id != group.id) return 0;
  }
  final result = await rangeController.removeEntrySetMembers(group.id, entryIds);
  if (result == null || result.changed == 0 || !context.mounted) return 0;
  final l10n = context.l10n;
  final name = _collectionName(context, rangeController, result.group.id);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(l10n.visibleRangeCollectionRemoved(result.changed, name)),
      action: SnackBarAction(
        label: l10n.visibleRangeCollectionUndo,
        onPressed: () => unawaited(_restoreMembers(rangeController, result.group.id, entryIds)),
      ),
      // Follow the app's feedback convention: an action does not pin the bar.
      persist: false,
    ),
  );
  return result.changed;
}

/// Re-adds the ids a removal took out. Best effort: a lock that came back or a
/// deleted group leaves the undo a no-op rather than an error dialog.
Future<void> _restoreMembers(VisibleRangeController controller, String groupId, Set<int> entryIds) async {
  try {
    await controller.addEntrySetMembers(groupId, entryIds);
  } on StateError {
    // The PIN lock may have returned; there is no surface to explain an undo.
  }
}

String _collectionName(BuildContext context, VisibleRangeController controller, String groupId) {
  final group = controller.galleryGroupById(groupId);
  return group == null ? '' : visibleRangeGroupName(context, group, controller: controller);
}

/// The target list of [showVisibleRangeAddMembersSheet].
///
/// A pure picker: it returns the ticked group ids and never writes. Locked
/// collections stay visible but disabled, so the user can see where the data
/// lives and unlock it deliberately.
class VisibleRangeMembershipSheet extends StatefulWidget {
  final Set<int> entryIds;
  final VisibleRangeController controller;

  const new({super.key, required this.entryIds, required this.controller});

  @override
  State<VisibleRangeMembershipSheet> createState() => _VisibleRangeMembershipSheetState();
}

class _VisibleRangeMembershipSheetState extends State<VisibleRangeMembershipSheet> {
  final Set<String> _selected = {};

  void _toggle(VisibleRange group, bool? checked) {
    if (group.locked) return;
    setState(() {
      if (checked == true) {
        _selected.add(group.id);
      } else {
        _selected.remove(group.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final groups = widget.controller.entrySetCollections;
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 24, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.visibleRangeCollectionAddTitle, style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  l10n.visibleRangeEntrySetLabel(widget.entryIds.length),
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Flexible(
            child: groups.isEmpty
                ? Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 24),
                    child: Text(l10n.visibleRangeCollectionAddEmpty),
                  )
                : ListView(
                    shrinkWrap: true,
                    children: [
                      for (final group in groups)
                        CheckboxListTile(
                          key: Key('visible-range-collection-${group.id}'),
                          value: _selected.contains(group.id),
                          onChanged: group.locked ? null : (checked) => _toggle(group, checked),
                          secondary: group.locked ? const Icon(AIcons.locked) : null,
                          title: Text(visibleRangeGroupName(context, group, controller: widget.controller)),
                          subtitle: Text(l10n.visibleRangeCollectionMembers(group.entrySetFilter?.ids.length ?? 0)),
                        ),
                    ],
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
                  key: const Key('visible-range-collection-confirm'),
                  onPressed: _selected.isEmpty ? null : () => Navigator.pop(context, Set<String>.unmodifiable(_selected)),
                  child: Text(l10n.visibleRangeCollectionAddConfirm),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
