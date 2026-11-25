import 'dart:async';

import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/features/visible_range/model/visible_range_pin.dart';
import 'package:aves/features/visible_range/model/visible_range_write_back.dart';
import 'package:aves/features/visible_range/services/visible_range_controller.dart';
import 'package:aves/features/visible_range/view/visible_range_labels.dart';
import 'package:aves/features/visible_range/view/widgets/visible_range_target_grid.dart';
import 'package:aves/features/visible_range/view/widgets/visible_range_write_back_section.dart';
import 'package:aves/features/wallpaper_lock/services/wallpaper_lock_service.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/theme/format.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/common/identity/aves_filter_chip.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the unified "pin to visible range / wallpaper" sheet.
///
/// One confirmation writes the same filters to the cross product of the chosen
/// targets, so arranging several surfaces takes a single visit. The same
/// confirmation can also write the filters back over the rules the user has
/// opened a media set with.
Future<VisibleRangePinResult?> showVisibleRangePinSheet(BuildContext context, {required Set<CollectionFilter> filters}) {
  final description = formatDateTime(DateTime.now(), settings.avesLocale, MediaQuery.alwaysUse24HourFormatOf(context));
  return showModalBottomSheet<VisibleRangePinResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => VisibleRangePinSheet(
      filters: filters,
      initialName: visibleRangeFilterLabels(context, filters),
      initialDescription: description,
    ),
  );
}

class VisibleRangePinSheet extends StatefulWidget {
  final Set<CollectionFilter> filters;
  final String initialName;
  final String initialDescription;

  /// Defaults to the process-wide controller; callers that own a controller
  /// (notably tests) can pass it so the sheet reads the same state they seeded.
  final VisibleRangeController? controller;

  const new({
    super.key,
    required this.filters,
    required this.initialName,
    required this.initialDescription,
    this.controller,
  });

  @override
  State<VisibleRangePinSheet> createState() => _VisibleRangePinSheetState();
}

class _VisibleRangePinSheetState extends State<VisibleRangePinSheet> {
  VisibleRangeController get _controller => widget.controller ?? visibleRangeController;

  late final TextEditingController _nameController = TextEditingController(text: widget.initialName);
  late final TextEditingController _descriptionController = TextEditingController(text: widget.initialDescription);
  List<VisibleRangePinTarget> _targets = const [];
  List<VisibleRangeWriteBackTarget> _appliedTargets = const [];
  final Set<String> _selectedTargets = {};

  /// One notifier for the rule selection: a tick repaints only the rows and the
  /// expected locations, not the target grids or the text fields above them.
  final ValueNotifier<Set<String>> _selectedUsages = ValueNotifier<Set<String>>(<String>{});
  VisibleRangeInjectionMode _injection = VisibleRangeInjectionMode.auto;
  VisibleRangeRuleKind? _forcedRole;
  VisibleRangePinWriteMode _writeMode = VisibleRangePinWriteMode.append;
  bool _rememberInjection = false;
  bool _loading = true;
  bool _busy = false;

  /// A group staged in this sheet has no id until the confirmation writes it.
  /// One per family keeps the choice explicit without a fake entry in [_targets],
  /// which `pinFilters` would reload and fail to resolve.
  VisibleRangeNewGroup? _newGalleryGroup;
  VisibleRangeNewGroup? _newWallpaperGroup;
  bool _galleryGroupSelected = true;
  bool _wallpaperGroupSelected = true;

  List<VisibleRangeNewGroup> get _selectedNewGroups => [
    if (_newGalleryGroup != null && _galleryGroupSelected) _newGalleryGroup!,
    if (_newWallpaperGroup != null && _wallpaperGroupSelected) _newWallpaperGroup!,
  ];

  @override
  void initState() {
    super.initState();
    _injection = _controller.pinInjectionRemembered ? _controller.pinInjectionMode : VisibleRangeInjectionMode.auto;
    _rememberInjection = _controller.pinInjectionRemembered;
    unawaited(_load());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _selectedUsages.dispose();
    super.dispose();
  }

  /// The targets and the write-back list are read once per open, so a group
  /// created a moment ago is already selectable.
  Future<void> _load() async {
    try {
      final targets = await _controller.loadPinTargets();
      final applied = await _controller.loadAppliedTargets();
      if (!mounted) return;
      // A locked setup accepts no new content: the gallery lock freezes every
      // gallery target, and the wallpaper lock freezes every wallpaper group.
      final groupLocked = wallpaperLockService.groupSwitchLocked;
      final galleryLocked = _controller.locked;
      setState(() {
        _targets = [
          for (final target in targets) target.copyWith(locked: target.locked || (target.isGallery ? galleryLocked : groupLocked)),
        ];
        _appliedTargets = [for (final target in applied) target.copyWith(locked: target.locked || (target.isGallery ? galleryLocked : groupLocked))];
        // Nothing starts checked: a save is an explicit choice, including when
        // the current group happens to be one of the targets.
        _loading = false;
      });
    } on StateError {
      // The controller is not initialized (a test or a very early open): an
      // empty sheet is better than a crash, and confirming stays disabled.
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  bool get _pinning => _selectedTargets.isNotEmpty || _selectedNewGroups.isNotEmpty;

  bool get _draftGroupTargetSelected => (_controller.targetSource?.targetsAreDraft ?? false) && _targets.any((target) => target.isWallpaperGroup && _selectedTargets.contains(target.id));

  /// One staged group per family: the sheet stages it, the confirmation creates
  /// it. An empty name keeps the group numbered like the page's own Add action.
  Widget _newGroupRow(BuildContext context, VisibleRangeNewGroupKind kind) {
    final l10n = context.l10n;
    final isGallery = kind == VisibleRangeNewGroupKind.gallery;
    final staged = isGallery ? _newGalleryGroup : _newWallpaperGroup;
    final selected = isGallery ? _galleryGroupSelected : _wallpaperGroupSelected;
    final locked = isGallery ? _controller.locked : wallpaperLockService.groupSwitchLocked;
    final title = isGallery ? l10n.visibleRangeGroupNew : l10n.wallpaperGroupAdd;
    final key = ValueKey(isGallery ? 'pin-new-gallery-group' : 'pin-new-wallpaper-group');
    if (staged == null) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          key: key,
          onPressed: _loading || locked ? null : () => unawaited(_stageGroup(kind)),
          icon: const Icon(Icons.add),
          label: Text(title),
        ),
      );
    }
    return Padding(
      key: ValueKey(isGallery ? 'pin-staged-gallery-group' : 'pin-staged-wallpaper-group'),
      padding: const EdgeInsets.only(top: 8),
      child: CheckboxListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        value: selected,
        onChanged: (value) => _setStagedSelection(kind, value ?? false),
        title: Text(staged.name.isEmpty ? title : staged.name),
        subtitle: Text(l10n.visibleRangePinNewGroupInactive),
        secondary: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, size: 20),
              tooltip: l10n.visibleRangePinNewGroupRename,
              onPressed: _loading || locked ? null : () => unawaited(_stageGroup(kind)),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 20),
              tooltip: l10n.visibleRangePinNewGroupRemove,
              onPressed: _loading ? null : () => _removeStagedGroup(kind),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _stageGroup(VisibleRangeNewGroupKind kind) async {
    final l10n = context.l10n;
    final isGallery = kind == VisibleRangeNewGroupKind.gallery;
    final initial = (isGallery ? _newGalleryGroup : _newWallpaperGroup)?.name ?? '';
    final title = isGallery ? l10n.visibleRangeGroupNew : l10n.wallpaperGroupAdd;
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NewGroupNameDialog(title: title, initialName: initial),
    );
    if (name == null || !mounted) return;
    final group = VisibleRangeNewGroup(kind: kind, name: name);
    setState(() {
      if (isGallery) {
        _newGalleryGroup = group;
        _galleryGroupSelected = true;
      } else {
        _newWallpaperGroup = group;
        _wallpaperGroupSelected = true;
      }
    });
  }

  void _setStagedSelection(VisibleRangeNewGroupKind kind, bool selected) {
    setState(() {
      if (kind == VisibleRangeNewGroupKind.gallery) {
        _galleryGroupSelected = selected;
      } else {
        _wallpaperGroupSelected = selected;
      }
    });
  }

  void _removeStagedGroup(VisibleRangeNewGroupKind kind) {
    setState(() {
      if (kind == VisibleRangeNewGroupKind.gallery) {
        _newGalleryGroup = null;
      } else {
        _newWallpaperGroup = null;
      }
    });
  }

  bool get _canConfirm => !_busy && (_pinning || _selectedUsages.value.isNotEmpty);

  Future<void> _confirm() async {
    if (!_canConfirm) return;
    setState(() => _busy = true);
    try {
      final pinResult = _pinning
          ? await _controller.pinFilters(
              VisibleRangePinRequest(
                filters: widget.filters,
                name: _nameController.text.trim(),
                description: _descriptionController.text.trim(),
                targetIds: {..._selectedTargets},
                injection: _injection,
                forcedRole: _forcedRole,
                writeMode: _writeMode,
                newGroups: _selectedNewGroups,
              ),
            )
          : const VisibleRangePinResult(pinned: 0, skipped: 0);
      // Unchecking the option is a write too: otherwise the stored flag would
      // stay true and the next open would restore a mode the switch says is off.
      await _controller.setPinInjection(mode: _injection, remembered: _rememberInjection);
      final writeBack = await _controller.writeBackTargets(
        usageIds: {..._selectedUsages.value},
        filters: widget.filters,
        baseName: _nameController.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(
        context,
        VisibleRangePinResult(
          pinned: pinResult.pinned,
          skipped: pinResult.skipped,
          written: writeBack.written,
          writeSkipped: writeBack.skipped,
        ),
      );
    } on StateError {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.visibleRangeManagementBlocked)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final galleryGroups = _targets.where((target) => target.kind == VisibleRangePinTargetKind.galleryGroup).toList();
    final outsideTargets = _targets.where((target) => target.kind == VisibleRangePinTargetKind.outside).toList();
    final wallpaperGroups = _targets.where((target) => target.kind == VisibleRangePinTargetKind.wallpaperGroup).toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 24, 0),
            child: Text(l10n.visibleRangePinTitle, style: theme.textTheme.titleLarge),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 24, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionLabel(context, l10n.visibleRangePinFilters),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final filter in widget.filters)
                        AvesFilterChip(
                          filter: filter,
                          showLeading: true,
                          showText: true,
                          allowGenericIcon: true,
                          useFilterColor: false,
                          heroType: HeroType.never,
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l10n.visibleRangePinName,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _descriptionController,
                    minLines: 1,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: l10n.visibleRangePinDescription,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _sectionLabel(context, l10n.visibleRangePinGroupGallery),
                  if (_loading)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(8),
                        child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)),
                      ),
                    )
                  else ...[
                    if (galleryGroups.isNotEmpty)
                      VisibleRangeTargetGrid(
                        targets: galleryGroups,
                        selectedTargetIds: _selectedTargets,
                        onToggle: _toggleTarget,
                      ),
                    _newGroupRow(context, VisibleRangeNewGroupKind.gallery),
                    if (outsideTargets.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _sectionLabel(context, l10n.visibleRangePinGroupOutside),
                      VisibleRangeTargetGrid(
                        targets: outsideTargets,
                        selectedTargetIds: _selectedTargets,
                        onToggle: _toggleTarget,
                      ),
                    ],
                    if (_controller.targetSource != null) ...[
                      const SizedBox(height: 20),
                      _sectionLabel(context, l10n.visibleRangePinGroupWallpaper),
                      if (wallpaperGroups.isNotEmpty)
                        VisibleRangeTargetGrid(
                          targets: wallpaperGroups,
                          selectedTargetIds: _selectedTargets,
                          onToggle: _toggleTarget,
                        ),
                      _newGroupRow(context, VisibleRangeNewGroupKind.wallpaper),
                    ],
                  ],
                  ValueListenableBuilder<Set<String>>(
                    valueListenable: _selectedUsages,
                    builder: (context, usages, _) => !_loading && !_pinning && usages.isEmpty ? _hint(context, l10n.visibleRangePinNoTarget) : const SizedBox.shrink(),
                  ),
                  if (!_loading && _draftGroupTargetSelected) _hint(context, l10n.wallpaperGroupDraftHint),
                  const SizedBox(height: 8),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: EdgeInsets.zero,
                    title: Text(l10n.visibleRangePinInjection),
                    subtitle: Text(l10n.visibleRangePinInjectionHint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    children: [
                      SegmentedButton<VisibleRangeInjectionMode>(
                        segments: [
                          ButtonSegment(value: VisibleRangeInjectionMode.auto, label: Text(l10n.visibleRangePinInjectionAuto)),
                          ButtonSegment(value: VisibleRangeInjectionMode.enable, label: Text(l10n.visibleRangePinInjectionEnable)),
                          ButtonSegment(value: VisibleRangeInjectionMode.park, label: Text(l10n.visibleRangePinInjectionPark)),
                        ],
                        selected: {_injection},
                        onSelectionChanged: (selection) => setState(() => _injection = selection.first),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _rememberInjection,
                        title: Text(l10n.visibleRangePinRemember),
                        subtitle: Text(l10n.visibleRangePinRememberInjectionHint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                        onChanged: (value) => setState(() => _rememberInjection = value),
                      ),
                      const SizedBox(height: 8),
                      _sectionLabel(context, l10n.visibleRangePinRole),
                      Row(
                        children: [
                          _roleButton(
                            label: Text(l10n.visibleRangePinRoleAuto),
                            selected: _forcedRole == null,
                            // Selecting auto is one tap; there is no menu step.
                            onTap: () => setState(() => _forcedRole = null),
                          ),
                          const SizedBox(width: 8),
                          PopupMenuButton<VisibleRangeRuleKind>(
                            // A menu button, not a toggle: every tap asks again,
                            // and a forced role applies to this save only.
                            padding: EdgeInsets.zero,
                            onSelected: (role) => setState(() => _forcedRole = role),
                            itemBuilder: (context) => [
                              for (final role in VisibleRangeRuleKind.values) PopupMenuItem(value: role, child: Text(_roleLabel(context, role))),
                            ],
                            child: _roleButton(
                              label: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(_forcedRole == null ? l10n.visibleRangePinRoleCustom : _roleLabel(context, _forcedRole!)),
                                  const Icon(Icons.arrow_drop_down, size: 18),
                                ],
                              ),
                              selected: _forcedRole != null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _sectionLabel(context, l10n.visibleRangePinWriteMode),
                      SegmentedButton<VisibleRangePinWriteMode>(
                        segments: [
                          ButtonSegment(value: VisibleRangePinWriteMode.append, label: Text(l10n.visibleRangePinWriteAppend)),
                          ButtonSegment(value: VisibleRangePinWriteMode.replace, label: Text(l10n.visibleRangePinWriteReplace)),
                        ],
                        selected: {_writeMode},
                        onSelectionChanged: (selection) => setState(() => _writeMode = selection.first),
                      ),
                      Padding(
                        padding: const EdgeInsetsDirectional.only(top: 8),
                        child: Text(l10n.visibleRangePinWriteModeHint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                      ),
                      const SizedBox(height: 16),
                      _sectionLabel(context, l10n.visibleRangeWriteBackSection),
                      Text(l10n.visibleRangeWriteBackHint, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                      const SizedBox(height: 8),
                      VisibleRangeWriteBackList(
                        targets: _appliedTargets,
                        selectedIds: _selectedUsages,
                        onToggle: _toggleUsage,
                        loading: _loading,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _sectionLabel(context, l10n.visibleRangeWriteBackExpected),
                  VisibleRangeExpectedWrites(
                    pinTargets: _targets,
                    selectedPinIds: _selectedTargets,
                    newGroups: _selectedNewGroups,
                    writeBackTargets: _appliedTargets,
                    selectedUsageIds: _selectedUsages,
                    forcedRole: _forcedRole,
                  ),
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
                  key: const Key('pin-cancel'),
                  onPressed: _busy ? null : () => Navigator.pop(context),
                  child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
                ),
                const SizedBox(width: 8),
                ValueListenableBuilder<Set<String>>(
                  valueListenable: _selectedUsages,
                  builder: (context, usages, _) => FilledButton(
                    key: const Key('pin-confirm'),
                    onPressed: !_busy && (_pinning || usages.isNotEmpty) ? () => unawaited(_confirm()) : null,
                    child: _busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.visibleRangePinConfirm),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _toggleTarget(VisibleRangePinTarget target) {
    setState(() {
      if (!_selectedTargets.remove(target.id)) {
        _selectedTargets.add(target.id);
      }
    });
  }

  /// A rule tick changes only the selection value: every reader of that value
  /// listens for itself, so a tap never relayouts the target grids above.
  void _toggleUsage(String usageId) {
    final next = {..._selectedUsages.value};
    if (!next.remove(usageId)) next.add(usageId);
    _selectedUsages.value = next;
  }

  /// One half of the role control. The custom half leaves [onTap] empty so the
  /// enclosing popup receives the tap and opens its menu every time.
  Widget _roleButton({required Widget label, required bool selected, VoidCallback? onTap}) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      color: selected ? colors.secondaryContainer : colors.surfaceContainerHighest,
      clipBehavior: Clip.antiAlias,
      borderRadius: const BorderRadius.all(Radius.circular(20)),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: DefaultTextStyle(
            style: theme.textTheme.labelLarge?.copyWith(color: selected ? colors.onSecondaryContainer : colors.onSurfaceVariant) ?? const TextStyle(),
            child: label,
          ),
        ),
      ),
    );
  }

  String _roleLabel(BuildContext context, VisibleRangeRuleKind role) => visibleRangeRuleKindLabel(context, role);

  Widget _sectionLabel(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 8),
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    );
  }

  Widget _hint(BuildContext context, String text) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 8),
      child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
    );
  }
}

/// The group-name field owns its controller: a dialog's exit animation keeps
/// the field mounted after `showDialog` returns, so the caller must not dispose
/// the controller it still listens to.
class _NewGroupNameDialog extends StatefulWidget {
  final String title;
  final String initialName;

  const new({required this.title, required this.initialName});

  @override
  State<_NewGroupNameDialog> createState() => _NewGroupNameDialogState();
}

class _NewGroupNameDialogState extends State<_NewGroupNameDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const Key('pin-new-group-name'),
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.visibleRangeGroupName, border: const OutlineInputBorder()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
        FilledButton(onPressed: () => Navigator.pop(context, _controller.text.trim()), child: Text(MaterialLocalizations.of(context).okButtonLabel)),
      ],
    );
  }
}
