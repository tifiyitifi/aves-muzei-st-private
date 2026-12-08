import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// One action the view page's control pad can carry.
///
/// The enum is the stored identity: slots are saved by [name], so renaming a
/// member would silently empty a user's pad. Add new members at the end.
enum GroupedWallpaperPadAction {
  previousPhoto,
  nextPhoto,
  more,
  nextGroup,
  previousGroup,
  delete,
  openGroups,

  /// Opens the viewer. The stored name predates the label: renaming a member
  /// would silently empty every saved pad, so it keeps its original name.
  openInGallery,
  viewWholeGroup,
  share,
  history,
  autoAdvance,
  effects,
  gestures,
  switchSurface,
  toggleNotification,
  disableWallpaper,
  toggleLock,
  about,

  /// Opens the album that contains the photo on screen.
  ///
  /// Appended at the end so every stored pad keeps its positions.
  openInAlbum,

  /// Runs the grouped wallpaper's own copy & share preset on the photo on
  /// screen. It is deliberately separate from [share], which shares the
  /// original URI directly.
  shareCopy;

  static GroupedWallpaperPadAction? tryParse(Object? value) {
    for (final action in values) {
      if (action.name == value) return action;
    }
    return null;
  }
}

/// The columns and rows the pad currently draws.
///
/// Square keeps the historical 3x3 box, including its empty cells. Adaptive
/// shapes are derived from how many actions are actually assigned, and only the
/// view page uses them; the editor always shows the fixed 9 slots.
@immutable
class GroupedWallpaperPadShape extends Equatable {
  final int columns;
  final int rows;

  const new(this.columns, this.rows);

  int get capacity => columns * rows;

  @override
  List<Object?> get props => [columns, rows];
}

/// The view page pad's 9 fixed slots, its two presentation switches and where
/// the group picker replaces two of them.
///
/// Positions are fixed rather than an ordered list, because the historical
/// staircase puts the delete button in the third row while leaving the middle
/// row's last cell empty. Compacting the slots here would move it.
///
/// The two presentation switches are independent:
/// - [fitToActions] lets the view page shrink the box to the assigned actions;
///   the editor still shows all 9 slots so the user can place an action anywhere.
/// - [bottomBar] replaces the floating pad with one row in the artwork panel when
///   at most three actions are assigned. It is forced off as soon as a fourth
///   action exists, so it cannot silently reappear after a later removal.
@immutable
class GroupedWallpaperPadConfig with Equatable {
  static const int slotCount = 9;
  static const int columns = 3;
  static const int rows = 3;

  /// The slot the historical menu button occupies.
  static const int moreSlot = 2;

  /// The two actions that walk the group rotation.
  ///
  /// They are the picker's own controls, so a slot holding one of them can
  /// never host the picker's cancel or confirm button: the walk must stay
  /// reachable while a target is being chosen.
  static bool isGroupStep(GroupedWallpaperPadAction action) =>
      action == GroupedWallpaperPadAction.previousGroup || action == GroupedWallpaperPadAction.nextGroup;

  /// The layout before the share-copy action existed. Kept only to migrate the
  /// untouched default: a stored pad that still matches it gains the new action
  /// at the middle row's last cell, while a user-customized pad keeps its own
  /// arrangement and finds the action in the editor.
  static const List<GroupedWallpaperPadAction?> legacyDefaultSlots = [
    GroupedWallpaperPadAction.previousPhoto,
    GroupedWallpaperPadAction.nextPhoto,
    GroupedWallpaperPadAction.more,
    GroupedWallpaperPadAction.nextGroup,
    GroupedWallpaperPadAction.previousGroup,
    null,
    GroupedWallpaperPadAction.delete,
    null,
    null,
  ];

  /// The default before the usage-history action existed.
  ///
  /// Kept only to migrate an untouched pad: the history action was added at the
  /// third row's middle cell, directly after the delete button.
  static const List<GroupedWallpaperPadAction?> shareCopyDefaultSlots = [
    GroupedWallpaperPadAction.previousPhoto,
    GroupedWallpaperPadAction.nextPhoto,
    GroupedWallpaperPadAction.more,
    GroupedWallpaperPadAction.nextGroup,
    GroupedWallpaperPadAction.previousGroup,
    GroupedWallpaperPadAction.shareCopy,
    GroupedWallpaperPadAction.delete,
    null,
    null,
  ];

  /// The default before the group steps were ordered −1/+1.
  ///
  /// Kept only to migrate an untouched pad: the pair used to be next then
  /// previous, which reads backwards now that the symbols are +1 and −1.
  static const List<GroupedWallpaperPadAction?> groupStepOrderDefaultSlots = [
    GroupedWallpaperPadAction.previousPhoto,
    GroupedWallpaperPadAction.nextPhoto,
    GroupedWallpaperPadAction.more,
    GroupedWallpaperPadAction.nextGroup,
    GroupedWallpaperPadAction.previousGroup,
    GroupedWallpaperPadAction.shareCopy,
    GroupedWallpaperPadAction.delete,
    GroupedWallpaperPadAction.history,
    null,
  ];

  /// The current default: the historical staircase, share copy at the empty
  /// middle-row last cell (row 2, column 3), usage history at row 3, column 2,
  /// and the group steps ordered −1 then +1 like the notification bar.
  static const List<GroupedWallpaperPadAction?> defaultSlots = [
    GroupedWallpaperPadAction.previousPhoto,
    GroupedWallpaperPadAction.nextPhoto,
    GroupedWallpaperPadAction.more,
    GroupedWallpaperPadAction.previousGroup,
    GroupedWallpaperPadAction.nextGroup,
    GroupedWallpaperPadAction.shareCopy,
    GroupedWallpaperPadAction.delete,
    GroupedWallpaperPadAction.history,
    null,
  ];

  static const defaultConfig = GroupedWallpaperPadConfig(
    slots: defaultSlots,
    fitToActions: false,
    bottomBar: false,
    groupSwitchSlots: [0, 1],
  );

  /// Nine fixed positions; a null slot is unassigned.
  final List<GroupedWallpaperPadAction?> slots;

  /// Whether the live pad shrinks to the assigned actions.
  final bool fitToActions;

  /// Whether the live view shows one row in the artwork panel instead of the pad.
  final bool bottomBar;

  /// The two slots whose buttons give way to cancel and confirm while the pad
  /// picks a group, as `[cancel, confirm]`.
  ///
  /// Stored as positions because the editor is a position grid and the user
  /// places the picker where their thumb expects it. A slot holding a group
  /// step is never valid here (see [isGroupStep]); `-1` means the live pad has
  /// no slot to resolve and puts the button in the next free cell instead.
  final List<int> groupSwitchSlots;

  /// The raw constructor: callers that accept user input use [safe] instead.
  const new({
    required this.slots,
    this.fitToActions = false,
    this.bottomBar = false,
    this.groupSwitchSlots = const [0, 1],
  });

  /// The picker slots a pad starts with: the previous/next photo buttons.
  ///
  /// A pad without those actions falls back to its first free cells, so the
  /// picker still has a place to draw.
  static List<int> defaultGroupSwitchSlotsFor(List<GroupedWallpaperPadAction?> slots) => sanitizeGroupSwitchSlots([
    slots.indexOf(GroupedWallpaperPadAction.previousPhoto),
    slots.indexOf(GroupedWallpaperPadAction.nextPhoto),
  ], slots);

  /// Builds a valid configuration, repairing anything a hand-edited row or an
  /// older build could contain.
  factory safe({
    List<GroupedWallpaperPadAction?>? slots,
    bool fitToActions = false,
    bool bottomBar = false,
    List<int>? groupSwitchSlots,
  }) {
    final sanitized = orderGroupSteps(sanitizeSlots(slots ?? defaultSlots));
    return GroupedWallpaperPadConfig(
      slots: sanitized,
      fitToActions: fitToActions,
      // A bottom bar is a row of at most three buttons; a fourth action would
      // silently drop one, so the mode simply turns itself off.
      bottomBar: bottomBar && actionCountOf(sanitized) <= 3,
      groupSwitchSlots: sanitizeGroupSwitchSlots(groupSwitchSlots ?? defaultGroupSwitchSlotsFor(sanitized), sanitized),
    );
  }

  /// The assigned actions, in slot order: what the adaptive shape lays out and
  /// what a bottom bar shows.
  List<GroupedWallpaperPadAction> get actions => [
    for (final action in slots) ?action,
  ];

  int get actionCount => actions.length;

  /// Whether the bottom-bar switch can be offered at all.
  bool get canUseBottomBar => actionCount <= 3;

  /// Whether the live view should use the single row instead of the pad.
  bool get usesBottomBar => bottomBar && canUseBottomBar;

  /// The shape to draw for the device's current orientation.
  ///
  /// [extraCells] is room the pad must keep for buttons that are not assigned
  /// actions: while picking a group, cancel and confirm need two cells, so the
  /// shape grows to the next band instead of squeezing them out.
  GroupedWallpaperPadShape shapeFor({required bool portrait, int extraCells = 0}) {
    if (!fitToActions) return const GroupedWallpaperPadShape(columns, rows);
    return switch (actionCount + extraCells) {
      <= 1 => const GroupedWallpaperPadShape(1, 1),
      2 => portrait ? const GroupedWallpaperPadShape(1, 2) : const GroupedWallpaperPadShape(2, 1),
      <= 4 => const GroupedWallpaperPadShape(2, 2),
      <= 6 => portrait ? const GroupedWallpaperPadShape(2, 3) : const GroupedWallpaperPadShape(3, 2),
      _ => const GroupedWallpaperPadShape(3, 3),
    };
  }

  /// Where the group picker draws cancel and confirm in [drawn].
  ///
  /// [drawn] is the list the pad actually shows: [cellsFor] for the floating
  /// pad, or the first three [actions] for the bottom bar. Each configured slot
  /// resolves through its action, so a compressed grid still finds the button
  /// the user assigned. A slot that is empty or compressed away falls back to
  /// the first cell that is neither a group step nor the other picker button.
  /// [extra] is how many cells the caller must append after [drawn] (the bottom
  /// bar has no spare cells; the picking shape reserves them for the pad).
  ({int cancel, int confirm, int extra}) groupSwitchCells(List<GroupedWallpaperPadAction?> drawn) {
    final used = <int>{};

    int? resolve(int slot) {
      if (slot < 0 || slot >= slots.length) return null;
      final action = slots[slot];
      if (action != null) {
        if (isGroupStep(action)) return null;
        final index = drawn.indexOf(action);
        return index < 0 ? null : index;
      }
      // An empty slot only has a drawn cell while the pad keeps fixed slots.
      if (!fitToActions && slot < drawn.length && drawn[slot] == null) return slot;
      return null;
    }

    int? fallback() {
      for (var i = 0; i < drawn.length; i++) {
        if (used.contains(i)) continue;
        final action = drawn[i];
        if (action != null && isGroupStep(action)) continue;
        return i;
      }
      return null;
    }

    var cancel = resolve(groupSwitchSlots[0]);
    if (cancel != null) used.add(cancel);
    var confirm = resolve(groupSwitchSlots[1]);
    if (confirm != null && used.contains(confirm)) confirm = null;
    if (confirm != null) used.add(confirm);
    cancel ??= fallback();
    if (cancel != null) used.add(cancel);
    confirm ??= fallback();
    if (confirm != null) used.add(confirm);

    var next = drawn.length;
    cancel ??= next++;
    confirm ??= next++;
    return (cancel: cancel, confirm: confirm, extra: next - drawn.length);
  }

  /// The cells to draw for [shape].
  ///
  /// Square mode keeps every fixed slot, gaps included. Adaptive mode compacts
  /// the assigned actions so a gap in the middle of the 9 slots does not leave a
  /// hole in a 2x2 box; trailing cells the shape does not need are null.
  List<GroupedWallpaperPadAction?> cellsFor(GroupedWallpaperPadShape shape) {
    final source = fitToActions ? actions : slots;
    return [
      for (var i = 0; i < shape.capacity; i++) i < source.length ? source[i] : null,
    ];
  }

  GroupedWallpaperPadConfig copyWith({
    List<GroupedWallpaperPadAction?>? slots,
    bool? fitToActions,
    bool? bottomBar,
    List<int>? groupSwitchSlots,
  }) => GroupedWallpaperPadConfig.safe(
    slots: slots ?? this.slots,
    fitToActions: fitToActions ?? this.fitToActions,
    bottomBar: bottomBar ?? this.bottomBar,
    // Reassigning a slot to a group step has to move the picker away from it,
    // which the repair in `safe` does.
    groupSwitchSlots: groupSwitchSlots ?? this.groupSwitchSlots,
  );

  /// [this] with the action at [index] replaced (or cleared).
  ///
  /// The menu action cannot be cleared here; the editor prevents it and this
  /// guard keeps a programmatic call from leaving a pad without its menu.
  GroupedWallpaperPadConfig withSlot(int index, GroupedWallpaperPadAction? action) {
    if (index < 0 || index >= slotCount) return this;
    if (action == null && slots[index] == GroupedWallpaperPadAction.more) return this;
    final next = [...slots];
    next[index] = action;
    return copyWith(slots: next);
  }

  /// The first empty slot, or -1 when every cell is assigned.
  int get firstEmptySlot => slots.indexOf(null);

  /// Assigns [action] to its first free slot, ignoring duplicates.
  GroupedWallpaperPadConfig withActionAdded(GroupedWallpaperPadAction action) {
    if (slots.contains(action)) return this;
    final index = firstEmptySlot;
    if (index < 0) return this;
    return withSlot(index, action);
  }

  Map<String, Object?> toJsonMap() => {
    'slots': [for (final action in slots) action?.name],
    'fitToActions': fitToActions,
    'bottomBar': bottomBar,
    'groupSwitchSlots': groupSwitchSlots,
  };

  String encode() => jsonEncode(toJsonMap());

  /// Reads a stored configuration; null when the value is not a map at all.
  static GroupedWallpaperPadConfig? tryParse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return fromJsonMap(decoded.map((key, value) => MapEntry(key.toString(), value)));
    } catch (_) {
      // A corrupt value must not cost the user their pad.
      return null;
    }
  }

  static GroupedWallpaperPadConfig fromJsonMap(Map<String, Object?> json) {
    final rawSlots = json['slots'];
    final slots = <GroupedWallpaperPadAction?>[];
    if (rawSlots is List) {
      for (final raw in rawSlots) {
        if (slots.length >= slotCount) break;
        slots.add(GroupedWallpaperPadAction.tryParse(raw));
      }
    }
    final parsed = sanitizeSlots(slots.isEmpty ? defaultSlots : slots);
    // One-time read migration: an untouched historical pad gains share copy and
    // usage history, wherever it stopped. The switches are preserved, and a
    // customized slot list is left alone; the new actions stay in the editor.
    final migrated =
        listEquals(parsed, legacyDefaultSlots) || listEquals(parsed, shareCopyDefaultSlots) || listEquals(parsed, groupStepOrderDefaultSlots) ? defaultSlots : parsed;
    final rawGroupSwitchSlots = json['groupSwitchSlots'];
    return GroupedWallpaperPadConfig.safe(
      slots: migrated,
      fitToActions: json['fitToActions'] == true,
      bottomBar: json['bottomBar'] == true,
      // A stored picker pair is repaired against the final slots; an older
      // config has none and starts from the previous/next photo buttons.
      groupSwitchSlots: rawGroupSwitchSlots is List ? [for (final value in rawGroupSwitchSlots) if (value is int) value] : null,
    );
  }

  /// Puts the group-step pair in −1/+1 order.
  ///
  /// The two are one control read left to right, so the cell that comes first
  /// walks back and the one after it walks forward. Only which step each cell
  /// runs changes; both cells stay where the user put them.
  @visibleForTesting
  static List<GroupedWallpaperPadAction?> orderGroupSteps(List<GroupedWallpaperPadAction?> slots) {
    final next = slots.indexOf(GroupedWallpaperPadAction.nextGroup);
    final previous = slots.indexOf(GroupedWallpaperPadAction.previousGroup);
    if (next < 0 || previous < 0 || previous < next) return slots;
    final result = [...slots];
    result[next] = GroupedWallpaperPadAction.previousGroup;
    result[previous] = GroupedWallpaperPadAction.nextGroup;
    return List.unmodifiable(result);
  }

  /// Repairs the picker pair: two distinct slots that do not walk the groups.
  ///
  /// A configured index that is out of range, repeated, or assigned to a group
  /// step is dropped; the remaining places are filled from the first eligible
  /// slots. `-1` is kept only when the pad has fewer than two eligible slots,
  /// and the live pad then appends the missing button after its cells.
  @visibleForTesting
  static List<int> sanitizeGroupSwitchSlots(List<int> raw, List<GroupedWallpaperPadAction?> slots) {
    bool eligible(int index) => index >= 0 && index < slotCount && (slots[index] == null || !isGroupStep(slots[index]!));
    final result = <int>[];
    for (final index in raw) {
      if (result.length >= 2) break;
      if (!result.contains(index) && eligible(index)) result.add(index);
    }
    for (var index = 0; index < slotCount && result.length < 2; index++) {
      if (!result.contains(index) && eligible(index)) result.add(index);
    }
    while (result.length < 2) {
      result.add(-1);
    }
    return List.unmodifiable(result);
  }

  /// Repairs a slot list: 9 entries, no duplicates, and exactly one menu action.
  @visibleForTesting
  static List<GroupedWallpaperPadAction?> sanitizeSlots(List<GroupedWallpaperPadAction?> raw) {
    final result = List<GroupedWallpaperPadAction?>.filled(slotCount, null);
    final seen = <GroupedWallpaperPadAction>{};
    for (var i = 0; i < raw.length && i < slotCount; i++) {
      final action = raw[i];
      if (action == null || !seen.add(action)) continue;
      result[i] = action;
    }
    if (!seen.contains(GroupedWallpaperPadAction.more)) {
      // The historical position first, then any free cell. A full, corrupt list
      // gives up its last action rather than leaving the pad without a menu.
      var target = moreSlot;
      if (result[target] != null) target = result.indexOf(null);
      if (target < 0) target = slotCount - 1;
      result[target] = GroupedWallpaperPadAction.more;
    }
    return List.unmodifiable(result);
  }

  @visibleForTesting
  static int actionCountOf(List<GroupedWallpaperPadAction?> slots) => slots.whereType<GroupedWallpaperPadAction>().length;

  @override
  List<Object?> get props => [slots, fitToActions, bottomBar, groupSwitchSlots];
}
