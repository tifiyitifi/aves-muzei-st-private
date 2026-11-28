import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/view/batch_preset_name.dart';
import 'package:aves/features/batch_ops/view/batch_tool_catalog.dart';
import 'package:aves/features/triage/model/triage_pad.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

/// The pad name, or the localized default when the user left it empty.
String triagePadName(BuildContext context, TriagePad pad) {
  final name = pad.name.trim();
  return name.isNotEmpty ? name : context.l10n.triageDefaultPadName;
}

String triagePresetLabel(BuildContext context, BatchProfile? preset) {
  if (preset == null) return context.l10n.triageSettingsNoPreset;
  return batchPresetDisplayName(context, preset);
}

/// One line naming what the preset does, used under the label.
String triagePresetDescription(BuildContext context, BatchProfile? preset) {
  final stored = preset?.description.trim() ?? '';
  if (stored.isNotEmpty) return stored;
  final actions = preset?.actions.where((action) => action.enabled).toList(growable: false) ?? const <BatchAction>[];
  if (actions.isEmpty) return context.l10n.triagePresetNoActions;
  return actions.map((action) {
    final title = batchToolInfo(action.kind).title(context);
    final target = triagePresetTarget(action);
    return target == null ? title : '$title · $target';
  }).join(' · ');
}

/// The preset's first enabled action decides its icon, so the wheel reads like
/// the batch catalog the user configured it from.
IconData triagePresetIcon(BatchProfile? preset) {
  final action = preset?.actions.where((action) => action.enabled).firstOrNull;
  return action == null ? AIcons.sort : batchToolInfo(action.kind).icon;
}

/// The short target shown when a preset is only a move or copy bucket.
String? triagePresetTarget(BatchAction action) {
  final relative = action.settings['relativePath'] as String?;
  if (relative == null || relative.trim().isEmpty) return null;
  final segments = relative.split('/').where((segment) => segment.isNotEmpty).toList(growable: false);
  return segments.isEmpty ? relative : segments.last;
}
