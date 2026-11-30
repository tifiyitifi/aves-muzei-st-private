import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/features/visible_range/services/visible_range_controller.dart';
import 'package:aves/features/visible_range/view/visible_range_labels.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// The group an "edit group" overflow action targets.
///
/// The page offers the action in both plain states: with nothing selected it
/// edits the current group, and a single selected group tile edits itself.
/// A condition selection, or several selected groups, has no single target and
/// resolves to null so the entry is left out. Group 0 (「Unrestricted」) still
/// resolves here: the caller is what refuses it, because it holds no conditions.
String? visibleRangeEditGroupId({
  required bool selecting,
  required int selectedItemCount,
  required Iterable<String> selectedGroupIds,
  required String currentGroupId,
}) {
  if (!selecting || selectedItemCount == 0) return currentGroupId;
  final ids = selectedGroupIds.toList();
  if (selectedItemCount == 1 && ids.length == 1) return ids.single;
  return null;
}

/// Asks for a name and copies [group] into a new group after it.
///
/// The copy keeps the source's conditions and enabled state, but is never
/// current and never carries a temporary session or a lock.
Future<bool> duplicateVisibleRangeGroup(BuildContext context, VisibleRange group) async {
  final controller = visibleRangeController;
  if (!controller.initialized || !controller.canEdit) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.visibleRangeManagementBlocked)));
    return false;
  }
  final l10n = context.l10n;
  final nameController = TextEditingController(
    text: l10n.visibleRangeGroupCopyName(visibleRangeGroupName(context, group)),
  );
  final name = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.visibleRangeGroupDuplicate),
      content: TextField(
        controller: nameController,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.visibleRangeGroupName, border: const OutlineInputBorder()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
        FilledButton(onPressed: () => Navigator.pop(context, nameController.text.trim()), child: Text(MaterialLocalizations.of(context).okButtonLabel)),
      ],
    ),
  );
  nameController.dispose();
  if (name == null || name.isEmpty) return false;
  final copy = await controller.duplicateGalleryGroup(group.id, name: name);
  if (!context.mounted) return false;
  if (copy == null) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.visibleRangeManagementBlocked)));
    return false;
  }
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.visibleRangeGroupDuplicated)));
  return true;
}
