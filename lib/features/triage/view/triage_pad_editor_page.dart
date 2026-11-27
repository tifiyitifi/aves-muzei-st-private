import 'dart:async';

import 'package:aves/features/triage/model/triage_action.dart';
import 'package:aves/features/triage/model/triage_pad.dart';
import 'package:aves/features/triage/services/triage_pad_service.dart';
import 'package:aves/features/triage/view/triage_action_labels.dart';
import 'package:aves/model/filters/covered/stored_album.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/dialogs/pick_dialogs/album_pick_page.dart';
import 'package:aves/widgets/filter_grids/common/enums.dart';
import 'package:aves_model/aves_model.dart';
import 'package:material_ui/material_ui.dart';

/// Creates or edits one pad.
///
/// Buttons are deliberately a flat ordered list: the viewer renders the same
/// order, and a long-press drag here is the only way the order changes.
class TriagePadEditorPage extends StatefulWidget {
  static const routeName = '/settings/triage/pad';

  final TriagePad? pad;

  const new({super.key, this.pad});

  @override
  State<TriagePadEditorPage> createState() => _TriagePadEditorPageState();
}

class _TriagePadEditorPageState extends State<TriagePadEditorPage> {
  static const _service = TriagePadService();
  static const int _maxButtons = 9;

  late final TextEditingController _nameController;
  late final TriagePad _pad;
  late final List<TriageButton> _buttons;
  bool _saving = false;

  bool get _isNew => widget.pad == null;

  @override
  void initState() {
    super.initState();
    final source = widget.pad;
    _pad = source ?? TriagePad(id: TriagePad.newId(), buttons: const []);
    _nameController = TextEditingController(text: _pad.name);
    _buttons = List.of(_pad.buttons);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    if (_buttons.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.triageSettingsNeedButton)));
      return;
    }
    setState(() => _saving = true);
    try {
      await _service.savePad(
        _pad.copyWith(
          name: _nameController.text.trim(),
          buttons: List.unmodifiable(_buttons),
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addButton() async {
    if (_buttons.length >= _maxButtons) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.triageSettingsMaxButtons(_maxButtons))));
      return;
    }
    final kind = await _pickKind();
    if (kind == null || !mounted) return;
    final action = await _configure(kind);
    if (action == null || !mounted) return;
    setState(() {
      _buttons.add(TriageButton(id: TriageButton.newId(), action: action));
    });
  }

  Future<void> _editButton(int index) async {
    final current = _buttons[index];
    final action = await _configure(current.action.kind, initial: current.action);
    if (action == null || !mounted) return;
    setState(() {
      _buttons[index] = current.copyWith(action: action);
    });
  }

  Future<void> _renameButton(int index) async {
    final current = _buttons[index];
    final label = await _showTextDialog(
      title: context.l10n.triageSettingsButtonLabel,
      hint: context.l10n.triageSettingsButtonLabelHint,
      initial: current.label,
    );
    if (label == null || !mounted) return;
    setState(() {
      _buttons[index] = current.copyWith(label: label.trim());
    });
  }

  void _removeButton(int index) {
    setState(() => _buttons.removeAt(index));
  }

  Future<TriageActionKind?> _pickKind() {
    final kinds = <TriageActionKind>[
      .moveTo,
      .addTag,
      .removeTag,
      .setRating,
      .favourite,
      if (settings.enableBin) .deleteToBin,
      .keep,
    ];
    return showModalBottomSheet<TriageActionKind>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        top: false,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final kind in kinds)
              ListTile(
                leading: Icon(_iconForKind(kind)),
                title: Text(_labelForKind(context, kind)),
                onTap: () => Navigator.of(context).pop(kind),
              ),
          ],
        ),
      ),
    );
  }

  Future<TriageAction?> _configure(TriageActionKind kind, {TriageAction? initial}) async {
    final l10n = context.l10n;
    switch (kind) {
      case .moveTo:
        final filter = await pickAlbum(
          context: context,
          moveType: MoveType.move,
          chipTypes: {AlbumChipType.stored},
          initialGroup: null,
        );
        if (filter is! StoredAlbumFilter) return null;
        return TriageAction.moveTo(filter.album);
      case .addTag || .removeTag:
        final tag = await _showTextDialog(
          title: kind == TriageActionKind.addTag ? l10n.triageActionAddTag : l10n.triageActionRemoveTag,
          hint: l10n.triageSettingsTagHint,
          initial: initial?.target ?? '',
        );
        if (tag == null || tag.trim().isEmpty) return null;
        return kind == TriageActionKind.addTag ? TriageAction.addTag(tag.trim()) : TriageAction.removeTag(tag.trim());
      case .setRating:
        final rating = await _pickRating(initial?.rating);
        if (rating == null) return null;
        return TriageAction.setRating(rating == 0 ? null : rating);
      case .favourite:
        final favourite = await _pickFavourite(initial?.favourite ?? true);
        if (favourite == null) return null;
        return TriageAction.setFavourite(favourite);
      case .deleteToBin:
        return TriageAction.deleteToBin();
      case .keep:
        return TriageAction.keep();
      case .skip:
        return TriageAction.skip();
      case .restoreTags || .restoreRating || .restoreFavourite || .restoreFromBin:
        return null;
    }
  }

  Future<int?> _pickRating(int? initial) {
    final l10n = context.l10n;
    return showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.triageActionRating),
        children: [
          for (var value = 0; value <= 5; value++)
            SimpleDialogOption(
              onPressed: () => Navigator.of(context).pop(value),
              child: Row(
                children: [
                  Icon(value == 0 ? AIcons.ratingUnrated : AIcons.rating, color: value == (initial ?? 0) ? Theme.of(context).colorScheme.primary : null),
                  const SizedBox(width: 12),
                  Text(value == 0 ? l10n.triageRatingNone : l10n.triageRatingValue(value)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<bool?> _pickFavourite(bool initial) {
    final l10n = context.l10n;
    return showDialog<bool>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.triageActionFavourite),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(true),
            child: Row(
              children: [
                Icon(initial ? Icons.check : null),
                const SizedBox(width: 12),
                Text(l10n.triageSettingsFavouriteAdd),
              ],
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(false),
            child: Row(
              children: [
                Icon(!initial ? Icons.check : null),
                const SizedBox(width: 12),
                Text(l10n.triageSettingsFavouriteRemove),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<String?> _showTextDialog({
    required String title,
    required String hint,
    required String initial,
  }) {
    return showDialog<String>(
      context: context,
      builder: (context) => _TriageTextDialog(
        title: title,
        hint: hint,
        initial: initial,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AvesScaffold(
      appBar: AppBar(
        title: Text(_isNew ? l10n.triageSettingsNewPad : l10n.triageSettingsEditPad),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => unawaited(_save()),
            child: Text(l10n.applyButtonLabel),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => unawaited(_addButton()),
        icon: const Icon(AIcons.add),
        label: Text(l10n.triageSettingsAddButton),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: l10n.triageSettingsPadName,
                hintText: l10n.triageDefaultPadName,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                l10n.triageSettingsButtonsSection,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          ),
          Expanded(
            child: _buttons.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(l10n.triageSettingsNoButtons),
                    ),
                  )
                : ReorderableListView.builder(
                    padding: const EdgeInsets.only(bottom: 96),
                    itemCount: _buttons.length,
                    onReorderItem: (oldIndex, newIndex) {
                      setState(() {
                        final button = _buttons.removeAt(oldIndex);
                        _buttons.insert(newIndex, button);
                      });
                    },
                    itemBuilder: (context, index) {
                      final button = _buttons[index];
                      return ListTile(
                        key: ValueKey(button.id),
                        leading: Icon(triageActionIcon(button.action)),
                        title: Text(triageButtonLabel(context, button)),
                        subtitle: Text(
                          triageActionDescription(context, button.action),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => unawaited(_editButton(index)),
                        trailing: PopupMenuButton<_ButtonAction>(
                          onSelected: (action) {
                            switch (action) {
                              case .rename:
                                unawaited(_renameButton(index));
                              case .delete:
                                _removeButton(index);
                            }
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(value: _ButtonAction.rename, child: Text(l10n.triageSettingsRenameButton)),
                            PopupMenuItem(value: _ButtonAction.delete, child: Text(l10n.triageSettingsDeleteButton)),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  static IconData _iconForKind(TriageActionKind kind) => triageActionIcon(
    switch (kind) {
      .moveTo => TriageAction.moveTo(''),
      .addTag => TriageAction.addTag(''),
      .removeTag => TriageAction.removeTag(''),
      .setRating => TriageAction.setRating(null),
      .favourite => TriageAction.setFavourite(true),
      .deleteToBin => TriageAction.deleteToBin(),
      .keep => TriageAction.keep(),
      .skip => TriageAction.skip(),
      .restoreTags => TriageAction.restoreTags(const {}),
      .restoreRating => TriageAction.restoreRating(null),
      .restoreFavourite => TriageAction.restoreFavourite(false),
      .restoreFromBin => TriageAction.restoreFromBin(''),
    },
  );

  static String _labelForKind(BuildContext context, TriageActionKind kind) {
    final l10n = context.l10n;
    return switch (kind) {
      .moveTo => l10n.triageActionMove,
      .addTag => l10n.triageActionAddTag,
      .removeTag => l10n.triageActionRemoveTag,
      .setRating => l10n.triageActionRating,
      .favourite => l10n.triageActionFavourite,
      .deleteToBin => l10n.triageActionDeleteToBin,
      .keep => l10n.triageActionKeep,
      .skip => l10n.triageActionSkip,
      .restoreTags || .restoreRating || .restoreFavourite || .restoreFromBin => l10n.triageActionRestore,
    };
  }
}

enum _ButtonAction { rename, delete }

class _TriageTextDialog extends StatefulWidget {
  final String title;
  final String hint;
  final String initial;

  const new({
    required this.title,
    required this.hint,
    required this.initial,
  });

  @override
  State<_TriageTextDialog> createState() => _TriageTextDialogState();
}

class _TriageTextDialogState extends State<_TriageTextDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(hintText: widget.hint),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.cancelTooltip),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(context.l10n.applyButtonLabel),
        ),
      ],
    );
  }
}

