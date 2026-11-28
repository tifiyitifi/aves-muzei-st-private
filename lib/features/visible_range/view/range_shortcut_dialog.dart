import 'package:aves/features/collection_paging/lens/paged_collection_lens.dart';
import 'package:aves/features/visible_range/model/range_shortcut.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/source/collection_source.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/common/providers/media_query_data_provider.dart';
import 'package:aves/widgets/dialogs/aves_dialog.dart';
import 'package:aves/widgets/dialogs/item_picker.dart';
import 'package:aves/widgets/dialogs/pick_dialogs/item_pick_page.dart';
import 'package:material_ui/material_ui.dart';

/// What the range-shortcut dialog returns.
class RangeShortcutDialogResult {
  final String label;
  final RangeShortcutBehavior behavior;
  final VisibleRangeLockPreset preset;
  final RangeShortcutWhenLocked whenLocked;
  final AvesEntry? coverEntry;

  /// Whether the user picked a different cover. On an update a false value
  /// keeps the icon already pinned instead of replacing it with the group's.
  final bool coverChanged;

  const new({
    required this.label,
    required this.behavior,
    required this.preset,
    required this.whenLocked,
    this.coverEntry,
    this.coverChanged = false,
  });
}

/// Configures one home-screen shortcut bound to a visible range.
///
/// It is fork-owned instead of extending the upstream add-shortcut dialog:
/// besides the name and cover, the shortcut owns a launch behavior, a lock
/// permission preset and an existing-lock policy, and an update must be able to
/// keep the icon it already carries.
class RangeShortcutDialog extends StatefulWidget {
  static const routeName = '/dialog/range_shortcut';

  final String defaultLabel;
  final String? initialLabel;
  final RangeShortcutSpec? initialSpec;
  final AvesEntry? initialCover;
  final CollectionSource source;
  final Set<CollectionFilter> pickFilters;
  final bool editing;

  const new({
    super.key,
    required this.defaultLabel,
    required this.source,
    required this.pickFilters,
    this.initialLabel,
    this.initialSpec,
    this.initialCover,
    this.editing = false,
  });

  @override
  State<RangeShortcutDialog> createState() => _RangeShortcutDialogState();
}

class _RangeShortcutDialogState extends State<RangeShortcutDialog> {
  late final TextEditingController _labelController;
  late RangeShortcutBehavior _behavior;
  late VisibleRangeLockPreset _preset;
  late RangeShortcutWhenLocked _whenLocked;
  late AvesEntry? _cover;
  bool _coverChanged = false;

  @override
  void initState() {
    super.initState();
    final spec = widget.initialSpec;
    _labelController = TextEditingController(text: widget.initialLabel?.isNotEmpty == true ? widget.initialLabel : widget.defaultLabel);
    _behavior = spec?.behavior ?? RangeShortcutBehavior.lock;
    _preset = spec?.preset ?? VisibleRangeLockPreset.readOnly;
    _whenLocked = spec?.whenLocked ?? RangeShortcutWhenLocked.keep;
    _cover = widget.initialCover;
  }

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MediaQueryDataProvider(
      child: Builder(
        builder: (context) {
          final l10n = context.l10n;
          final extent = (MediaQuery.sizeOf(context).shortestSide / 3.0).clamp(60.0, 160.0);
          final needsLock = _behavior != RangeShortcutBehavior.accept;
          final needsPin = _behavior == RangeShortcutBehavior.toggle || (_behavior == RangeShortcutBehavior.lock && _whenLocked == RangeShortcutWhenLocked.switchToThis);
          return AvesDialog(
            title: l10n.visibleRangeShortcutDialogTitle,
            scrollableContent: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: _cover != null
                          ? ItemPicker(extent: extent, entry: _cover!, onTap: _pickCover)
                          : OutlinedButton.icon(
                              onPressed: _pickCover,
                              icon: const Icon(AIcons.addShortcut),
                              label: Text(l10n.visibleRangeShortcutCoverChange),
                            ),
                    ),
                    if (widget.editing)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(l10n.visibleRangeShortcutKeepIcon, style: Theme.of(context).textTheme.bodySmall),
                      ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _labelController,
                      decoration: InputDecoration(labelText: l10n.visibleRangeShortcutName),
                      maxLength: 25,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _submit(),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(l10n.visibleRangeShortcutBehavior, style: Theme.of(context).textTheme.labelLarge),
              ),
              RadioGroup<RangeShortcutBehavior>(
                groupValue: _behavior,
                onChanged: (value) {
                  if (value != null) setState(() => _behavior = value);
                },
                child: Column(
                  children: [
                    for (final behavior in RangeShortcutBehavior.values)
                      RadioListTile<RangeShortcutBehavior>(
                        value: behavior,
                        dense: true,
                        title: Text(_behaviorLabel(context, behavior)),
                        subtitle: Text(_behaviorHint(context, behavior)),
                      ),
                  ],
                ),
              ),
              if (needsLock) ...[
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(l10n.visibleRangeShortcutPreset, style: Theme.of(context).textTheme.labelLarge),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: DropdownButton<VisibleRangeLockPreset>(
                    value: _preset,
                    isExpanded: true,
                    onChanged: (value) {
                      if (value != null) setState(() => _preset = value);
                    },
                    items: [
                      for (final preset in VisibleRangeLockPreset.values)
                        DropdownMenuItem(
                          value: preset,
                          child: Text(_presetLabel(context, preset)),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(l10n.visibleRangeShortcutWhenLocked, style: Theme.of(context).textTheme.labelLarge),
                ),
                RadioGroup<RangeShortcutWhenLocked>(
                  groupValue: _whenLocked,
                  onChanged: (value) {
                    if (value != null) setState(() => _whenLocked = value);
                  },
                  child: Column(
                    children: [
                      RadioListTile<RangeShortcutWhenLocked>(
                        value: RangeShortcutWhenLocked.switchToThis,
                        dense: true,
                        title: Text(l10n.visibleRangeShortcutWhenLockedSwitch),
                      ),
                      RadioListTile<RangeShortcutWhenLocked>(
                        value: RangeShortcutWhenLocked.keep,
                        dense: true,
                        title: Text(l10n.visibleRangeShortcutWhenLockedKeep),
                      ),
                    ],
                  ),
                ),
                if (needsPin)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
                    child: Text(
                      l10n.visibleRangeShortcutPinNote,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ],
            actions: [
              const CancelButton(),
              TextButton(
                onPressed: _labelController.text.trim().isEmpty ? null : _submit,
                child: Text(widget.editing ? l10n.visibleRangeShortcutUpdate : l10n.visibleRangeShortcutSave),
              ),
            ],
          );
        },
      ),
    );
  }

  String _behaviorLabel(BuildContext context, RangeShortcutBehavior behavior) {
    final l10n = context.l10n;
    return switch (behavior) {
      RangeShortcutBehavior.lock => l10n.visibleRangeShortcutBehaviorLock,
      RangeShortcutBehavior.toggle => l10n.visibleRangeShortcutBehaviorToggle,
      RangeShortcutBehavior.accept => l10n.visibleRangeShortcutBehaviorAccept,
    };
  }

  String _behaviorHint(BuildContext context, RangeShortcutBehavior behavior) {
    final l10n = context.l10n;
    return switch (behavior) {
      RangeShortcutBehavior.lock => l10n.visibleRangeShortcutBehaviorLockHint,
      RangeShortcutBehavior.toggle => l10n.visibleRangeShortcutBehaviorToggleHint,
      RangeShortcutBehavior.accept => l10n.visibleRangeShortcutBehaviorAcceptHint,
    };
  }

  String _presetLabel(BuildContext context, VisibleRangeLockPreset preset) {
    final l10n = context.l10n;
    return switch (preset) {
      VisibleRangeLockPreset.readOnly => l10n.visibleRangeLockSheetReadOnly,
      VisibleRangeLockPreset.manageable => l10n.visibleRangeLockSheetManageable,
      VisibleRangeLockPreset.full => l10n.visibleRangeLockSheetFull,
    };
  }

  Future<void> _pickCover() async {
    final entry = await Navigator.maybeOf(context)?.push<AvesEntry>(
      MaterialPageRoute(
        settings: const RouteSettings(name: ItemPickPage.routeName),
        builder: (context) => ItemPickPage(
          collection: PagedCollectionLens(
            source: widget.source,
            filters: widget.pickFilters,
          ),
          canRemoveFilters: false,
        ),
        fullscreenDialog: true,
      ),
    );
    if (entry != null && mounted) {
      setState(() {
        _cover = entry;
        _coverChanged = true;
      });
    }
  }

  void _submit() {
    final label = _labelController.text.trim();
    if (label.isEmpty) return;
    Navigator.maybeOf(context)?.pop<RangeShortcutDialogResult>(
      RangeShortcutDialogResult(
        label: label,
        behavior: _behavior,
        preset: _preset,
        whenLocked: _whenLocked,
        coverEntry: _cover,
        coverChanged: _coverChanged,
      ),
    );
  }
}
