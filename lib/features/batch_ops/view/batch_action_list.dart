import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/view/batch_tool_catalog.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// The run sheet and the preset editor share one reorderable action list.
///
/// On Android a long press starts the drag (Flutter's default drag handles), so
/// a short tap still opens the action editor and the switch still toggles. The
/// list order is the chain order sent to the native job.
class BatchActionReorderableList extends StatelessWidget {
  final List<BatchAction> actions;
  final ValueChanged<int> onEdit;
  final void Function(int index, bool enabled) onEnabledChanged;
  final void Function(int oldIndex, int newIndex) onReorder;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  const new({
    super.key,
    required this.actions,
    required this.onEdit,
    required this.onEnabledChanged,
    required this.onReorder,
    this.shrinkWrap = false,
    this.physics,
  });

  @override
  Widget build(BuildContext context) {
    return ReorderableListView.builder(
      shrinkWrap: shrinkWrap,
      physics: physics,
      buildDefaultDragHandles: true,
      itemCount: actions.length,
      onReorderItem: onReorder,
      itemBuilder: (context, index) {
        final action = actions[index];
        final info = batchToolInfo(action.kind);
        // The recycle bin is the only prerequisite an action has at the catalog
        // level: without it a trash row cannot run, so it is shown disabled
        // instead of failing halfway through a batch.
        final needsConfig = !action.isConfigured;
        final binOff = action.kind == BatchToolKind.fileTrash && !settings.enableBin;
        final unavailable = binOff || needsConfig;
        return ListTile(
          key: ValueKey(action.kind),
          enabled: !binOff,
          leading: Icon(info.icon),
          title: Text(info.title(context)),
          subtitle: Text(
            needsConfig
                ? context.l10n.batchEditorActionUnconfigured
                : binOff
                ? context.l10n.batchEditorTrashBinDisabled
                : info.description(context),
          ),
          trailing: Switch(
            value: action.enabled && !unavailable,
            // A row still needs its target before it can run, so the switch is
            // disabled while the row itself stays tappable to open the editor.
            onChanged: unavailable ? null : (value) => onEnabledChanged(index, value),
          ),
          onTap: binOff ? null : () => onEdit(index),
        );
      },
    );
  }
}
