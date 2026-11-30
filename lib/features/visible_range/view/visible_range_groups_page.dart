import 'dart:async';

import 'package:aves/features/meta_settings/model/page_keys.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/features/visible_range/services/visible_range_controller.dart';
import 'package:aves/features/visible_range/view/visible_range_group_actions.dart';
import 'package:aves/features/visible_range/view/visible_range_labels.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Enables, disables and copies gallery visibility groups.
///
/// A disabled group is data, not a browsing choice: it stays in this list with
/// its conditions so the user can re-enable it later, while the visible-range
/// page and the save targets only offer the enabled ones.
class VisibleRangeGroupsPage extends StatefulWidget {
  static const routeName = MetaPageKeys.visibleRangeGroups;

  const new({super.key});

  @override
  State<VisibleRangeGroupsPage> createState() => _VisibleRangeGroupsPageState();
}

class _VisibleRangeGroupsPageState extends State<VisibleRangeGroupsPage> {
  VisibleRangeController get _controller => visibleRangeController;

  @override
  void initState() {
    super.initState();
    unawaited(_controller.init());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final groups = _controller.galleryGroups.where((group) => !_controller.isGroupZero(group.id)).toList();
        final enabled = groups.where((group) => group.enabled).toList();
        final disabled = groups.where((group) => !group.enabled).toList();
        return AvesScaffold(
          appBar: AppBar(title: Text(l10n.visibleRangeGroupsManage)),
          body: ListView(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 8),
                child: Text(l10n.visibleRangeGroupsManageHint, style: Theme.of(context).textTheme.bodyMedium),
              ),
              if (enabled.isNotEmpty) _sectionHeader(context, l10n.visibleRangeGroupsEnabled),
              for (final group in enabled) _buildGroupRow(context, group),
              if (disabled.isNotEmpty) _sectionHeader(context, l10n.visibleRangeGroupsDisabled),
              for (final group in disabled) _buildGroupRow(context, group),
            ],
          ),
        );
      },
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 20, 16, 4),
      child: Text(title, style: Theme.of(context).textTheme.titleSmall),
    );
  }

  Widget _buildGroupRow(BuildContext context, VisibleRange group) {
    final l10n = context.l10n;
    final canEdit = _controller.initialized && _controller.canEdit;
    final name = visibleRangeGroupName(context, group);
    final summary = visibleRangeGroupSummary(context, range: group, groupName: group.name, isNone: false);
    return ListTile(
      leading: Icon(group.enabled ? AIcons.visibleRangeActive : AIcons.visibleRangeInactive),
      title: Text(name),
      subtitle: summary.isEmpty ? null : Text(summary),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(AIcons.copy),
            tooltip: l10n.visibleRangeGroupDuplicate,
            onPressed: canEdit ? () => unawaited(duplicateVisibleRangeGroup(context, group)) : null,
          ),
          Switch(
            value: group.enabled,
            onChanged: canEdit ? (value) => unawaited(_controller.setGalleryGroupEnabled(group.id, value)) : null,
          ),
        ],
      ),
    );
  }
}
