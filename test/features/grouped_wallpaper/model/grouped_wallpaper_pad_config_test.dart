import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_pad_config.dart';
import 'package:flutter_test/flutter_test.dart';

/// The view page pad's config: fixed slots, the mandatory menu action, the
/// adaptive shape and the bottom-bar rule.
void main() {
  group('defaults', () {
    test('the historical staircase is kept, with share copy and history in their gaps', () {
      const config = GroupedWallpaperPadConfig.defaultConfig;
      expect(config.slots, GroupedWallpaperPadConfig.defaultSlots);
      expect(config.slots[2], GroupedWallpaperPadAction.more);
      expect(config.slots[5], GroupedWallpaperPadAction.shareCopy);
      expect(config.slots[6], GroupedWallpaperPadAction.delete);
      expect(config.slots[7], GroupedWallpaperPadAction.history);
      expect(config.slots[8], isNull);
      // −1 comes before +1, like the notification bar.
      expect(config.slots[3], GroupedWallpaperPadAction.previousGroup);
      expect(config.slots[4], GroupedWallpaperPadAction.nextGroup);
      expect(config.actionCount, 8);
      expect(config.fitToActions, isFalse);
      expect(config.bottomBar, isFalse);
    });

    test('a null slot list falls back to the current default', () {
      final config = GroupedWallpaperPadConfig.safe(slots: null);
      expect(config, GroupedWallpaperPadConfig.defaultConfig);
    });

    test('an untouched legacy pad gains share copy and history', () {
      final legacy = GroupedWallpaperPadConfig.fromJsonMap({
        'slots': [for (final action in GroupedWallpaperPadConfig.legacyDefaultSlots) action?.name],
        'fitToActions': true,
        'bottomBar': false,
      });
      expect(legacy.slots, GroupedWallpaperPadConfig.defaultSlots);
      expect(legacy.slots[5], GroupedWallpaperPadAction.shareCopy);
      expect(legacy.slots[7], GroupedWallpaperPadAction.history);
      expect(legacy.fitToActions, isTrue);
    });

    test('the share-copy default gains history without losing its switches', () {
      final previous = GroupedWallpaperPadConfig.fromJsonMap({
        'slots': [for (final action in GroupedWallpaperPadConfig.shareCopyDefaultSlots) action?.name],
        'fitToActions': false,
        'bottomBar': true,
      });
      expect(previous.slots, GroupedWallpaperPadConfig.defaultSlots);
      expect(previous.slots[7], GroupedWallpaperPadAction.history);
      // The migrated default carries eight actions, so the one-row mode is off.
      expect(previous.bottomBar, isFalse);
    });

    test('the previous group-step order migrates to −1 then +1', () {
      final previous = GroupedWallpaperPadConfig.fromJsonMap({
        'slots': [for (final action in GroupedWallpaperPadConfig.groupStepOrderDefaultSlots) action?.name],
        'fitToActions': false,
        'bottomBar': false,
      });
      expect(previous.slots, GroupedWallpaperPadConfig.defaultSlots);
      expect(previous.slots[3], GroupedWallpaperPadAction.previousGroup);
      expect(previous.slots[4], GroupedWallpaperPadAction.nextGroup);
    });

    test('a customized pad is not rewritten by the migration', () {
      final custom = GroupedWallpaperPadConfig.fromJsonMap({
        'slots': [GroupedWallpaperPadAction.delete.name, GroupedWallpaperPadAction.more.name],
        'fitToActions': false,
        'bottomBar': false,
      });
      expect(custom.slots[0], GroupedWallpaperPadAction.delete);
      expect(custom.slots, isNot(GroupedWallpaperPadConfig.defaultSlots));
      expect(custom.actions, isNot(contains(GroupedWallpaperPadAction.shareCopy)));
    });
  });

  group('sanitizing', () {
    test('duplicates are dropped and the list is padded to nine slots', () {
      final config = GroupedWallpaperPadConfig.safe(
        slots: const [
          GroupedWallpaperPadAction.more,
          GroupedWallpaperPadAction.more,
          GroupedWallpaperPadAction.delete,
          GroupedWallpaperPadAction.delete,
        ],
      );
      expect(config.slots, hasLength(9));
      expect(config.actions, [GroupedWallpaperPadAction.more, GroupedWallpaperPadAction.delete]);
      expect(config.slots.take(3), [GroupedWallpaperPadAction.more, null, GroupedWallpaperPadAction.delete]);
      expect(config.slots.skip(3), everyElement(isNull));
    });

    test('a config without the menu gains it at the historical slot', () {
      final config = GroupedWallpaperPadConfig.safe(
        slots: const [GroupedWallpaperPadAction.previousPhoto, null, null, GroupedWallpaperPadAction.delete],
      );
      expect(config.slots[GroupedWallpaperPadConfig.moreSlot], GroupedWallpaperPadAction.more);
      expect(config.actions, contains(GroupedWallpaperPadAction.more));
    });

    test('a full list without the menu gives up its last action', () {
      final config = GroupedWallpaperPadConfig.safe(
        slots: [
          for (final action in GroupedWallpaperPadAction.values)
            if (action != GroupedWallpaperPadAction.more) action,
        ],
      );
      expect(config.actionCount, GroupedWallpaperPadConfig.slotCount);
      expect(config.actions, contains(GroupedWallpaperPadAction.more));
    });

    test('the menu cannot be cleared through withSlot', () {
      const config = GroupedWallpaperPadConfig.defaultConfig;
      expect(config.withSlot(GroupedWallpaperPadConfig.moreSlot, null), config);
      expect(config.withSlot(0, null).slots[0], isNull);
    });

    test('adding an action fills the first empty slot and ignores duplicates', () {
      const config = GroupedWallpaperPadConfig.defaultConfig;
      final added = config.withActionAdded(GroupedWallpaperPadAction.share);
      expect(added.slots[8], GroupedWallpaperPadAction.share);
      expect(added.withActionAdded(GroupedWallpaperPadAction.share), added);
    });

    test('a full pad cannot take another action', () {
      final full = GroupedWallpaperPadConfig.safe(
        slots: [
          for (final action in GroupedWallpaperPadAction.values)
            if (action != GroupedWallpaperPadAction.more) action,
        ],
      );
      expect(full.firstEmptySlot, isNegative);
      expect(full.withActionAdded(GroupedWallpaperPadAction.more), full);
    });
  });

  group('bottom bar', () {
    test('is offered only with at most three actions', () {
      final config = GroupedWallpaperPadConfig.safe(
        slots: const [
          GroupedWallpaperPadAction.previousPhoto,
          GroupedWallpaperPadAction.nextPhoto,
          GroupedWallpaperPadAction.more,
        ],
        bottomBar: true,
      );
      expect(config.canUseBottomBar, isTrue);
      expect(config.usesBottomBar, isTrue);

      final four = config.withActionAdded(GroupedWallpaperPadAction.delete);
      expect(four.actionCount, 4);
      expect(four.bottomBar, isFalse, reason: 'a fourth action must not leave a bar that drops one');
      expect(four.usesBottomBar, isFalse);
    });

    test('stays off when a stored config asks for it with four actions', () {
      final config = GroupedWallpaperPadConfig.safe(
        slots: const [
          GroupedWallpaperPadAction.previousPhoto,
          GroupedWallpaperPadAction.nextPhoto,
          GroupedWallpaperPadAction.more,
          GroupedWallpaperPadAction.delete,
        ],
        bottomBar: true,
      );
      expect(config.bottomBar, isFalse);
    });
  });

  group('shape', () {
    GroupedWallpaperPadConfig withActions(int count) => GroupedWallpaperPadConfig.safe(
      slots: [
        for (var i = 0; i < count - 1; i++) GroupedWallpaperPadAction.values[i + 5],
        GroupedWallpaperPadAction.more,
      ],
    );

    test('square mode always uses the fixed 3x3 box', () {
      for (final count in [1, 4, 9]) {
        final config = withActions(count);
        expect(config.shapeFor(portrait: true), const GroupedWallpaperPadShape(3, 3));
        expect(config.shapeFor(portrait: false), const GroupedWallpaperPadShape(3, 3));
      }
    });

    test('adaptive mode follows the count and the screen orientation', () {
      GroupedWallpaperPadConfig config(int count) => withActions(count).copyWith(fitToActions: true);
      expect(config(1).shapeFor(portrait: true), const GroupedWallpaperPadShape(1, 1));
      expect(config(2).shapeFor(portrait: true), const GroupedWallpaperPadShape(1, 2));
      expect(config(2).shapeFor(portrait: false), const GroupedWallpaperPadShape(2, 1));
      expect(config(3).shapeFor(portrait: true), const GroupedWallpaperPadShape(2, 2));
      expect(config(4).shapeFor(portrait: false), const GroupedWallpaperPadShape(2, 2));
      expect(config(5).shapeFor(portrait: true), const GroupedWallpaperPadShape(2, 3));
      expect(config(6).shapeFor(portrait: false), const GroupedWallpaperPadShape(3, 2));
      expect(config(7).shapeFor(portrait: true), const GroupedWallpaperPadShape(3, 3));
      expect(config(9).shapeFor(portrait: false), const GroupedWallpaperPadShape(3, 3));
    });

    test('square cells keep the gaps, adaptive cells compact them', () {
      const config = GroupedWallpaperPadConfig.defaultConfig;
      final square = config.cellsFor(const GroupedWallpaperPadShape(3, 3));
      expect(square, config.slots);

      final adaptiveConfig = config.copyWith(fitToActions: true);
      final adaptive = adaptiveConfig.cellsFor(adaptiveConfig.shapeFor(portrait: true));
      // The default has 8 actions, so the adaptive box is a full 3x3 with one
      // trailing empty cell.
      expect(adaptiveConfig.shapeFor(portrait: true), const GroupedWallpaperPadShape(3, 3));
      expect(adaptive, hasLength(9));
      expect(adaptive.take(8), adaptiveConfig.actions);
      expect(adaptive.skip(8), everyElement(isNull));

      // With 5 actions the box keeps one trailing empty cell.
      final five = config.withSlot(5, null).withSlot(6, null).withSlot(7, null).copyWith(fitToActions: true);
      final padded = five.cellsFor(five.shapeFor(portrait: true));
      expect(padded, hasLength(6));
      expect(padded.last, isNull);
    });
  });

  group('group switch picker', () {
    test('the default replaces previous and next photo', () {
      expect(GroupedWallpaperPadConfig.defaultConfig.groupSwitchSlots, [0, 1]);
    });

    test('an older stored config derives the picker slots from its actions', () {
      final config = GroupedWallpaperPadConfig.fromJsonMap({
        'slots': [GroupedWallpaperPadAction.nextPhoto.name, GroupedWallpaperPadAction.previousPhoto.name, GroupedWallpaperPadAction.more.name],
      });
      // The pair is [cancel, confirm]: previous is at slot 1, next at slot 0.
      expect(config.groupSwitchSlots, [1, 0]);
    });

    test('a slot that walks the groups cannot host the picker', () {
      final config = GroupedWallpaperPadConfig.safe(
        slots: const [
          GroupedWallpaperPadAction.nextGroup,
          GroupedWallpaperPadAction.previousGroup,
          GroupedWallpaperPadAction.more,
          GroupedWallpaperPadAction.delete,
        ],
        groupSwitchSlots: const [0, 1],
      );
      expect(config.groupSwitchSlots, [2, 3]);
    });

    test('the two picker slots are always distinct', () {
      final config = GroupedWallpaperPadConfig.safe(
        slots: const [GroupedWallpaperPadAction.delete, GroupedWallpaperPadAction.share, GroupedWallpaperPadAction.more],
        groupSwitchSlots: const [0, 0],
      );
      expect(config.groupSwitchSlots, [0, 1]);
    });

    test('reassigning a picker slot to a group step moves the picker away', () {
      final config = GroupedWallpaperPadConfig.defaultConfig.withSlot(0, GroupedWallpaperPadAction.nextGroup);
      // The pair keeps its −1/+1 order, so the inserted step takes the earlier
      // cell and the old previous step moves to the later one.
      expect(config.slots[0], GroupedWallpaperPadAction.previousGroup);
      expect(config.slots[3], GroupedWallpaperPadAction.nextGroup);
      expect(config.groupSwitchSlots, isNot(contains(0)));
      expect(config.groupSwitchSlots, hasLength(2));
    });

    test('the group-step pair is stored −1 then +1', () {
      final config = GroupedWallpaperPadConfig.safe(
        slots: const [GroupedWallpaperPadAction.nextGroup, GroupedWallpaperPadAction.more, GroupedWallpaperPadAction.previousGroup],
      );
      expect(config.slots[0], GroupedWallpaperPadAction.previousGroup);
      expect(config.slots[1], GroupedWallpaperPadAction.more);
      expect(config.slots[2], GroupedWallpaperPadAction.nextGroup);
    });

    test('a configured slot resolves through the compressed grid', () {
      final config = GroupedWallpaperPadConfig.safe(
        slots: const [
          GroupedWallpaperPadAction.delete,
          GroupedWallpaperPadAction.nextGroup,
          GroupedWallpaperPadAction.more,
          GroupedWallpaperPadAction.share,
        ],
        fitToActions: true,
        groupSwitchSlots: const [0, 3],
      );
      final shape = config.shapeFor(portrait: true);
      expect(shape, const GroupedWallpaperPadShape(2, 2));
      expect(config.groupSwitchCells(config.cellsFor(shape)), (cancel: 0, confirm: 3, extra: 0));
    });

    test('an empty configured cell falls back to a drawn cell', () {
      final config = GroupedWallpaperPadConfig.safe(
        slots: const [null, GroupedWallpaperPadAction.nextGroup, GroupedWallpaperPadAction.more, GroupedWallpaperPadAction.share],
        fitToActions: true,
        groupSwitchSlots: const [0, 1],
      );
      final shape = config.shapeFor(portrait: true);
      // Slot 0 compresses away and slot 1 is a group step: confirm takes the
      // menu's drawn cell and cancel takes the next free one.
      expect(config.groupSwitchCells(config.cellsFor(shape)), (cancel: 2, confirm: 1, extra: 0));
    });

    test('the bottom bar appends a cell when every drawn button is reserved', () {
      final config = GroupedWallpaperPadConfig.safe(
        slots: const [GroupedWallpaperPadAction.nextGroup, GroupedWallpaperPadAction.more],
      );
      final actions = config.actions.take(3).toList();
      expect(config.groupSwitchCells(actions), (cancel: 1, confirm: 2, extra: 1));
    });

    test('the picking shape reserves the two picker cells', () {
      final config = GroupedWallpaperPadConfig.safe(
        slots: const [GroupedWallpaperPadAction.nextGroup, GroupedWallpaperPadAction.more],
        fitToActions: true,
      );
      final browsing = config.shapeFor(portrait: true);
      final picking = config.shapeFor(portrait: true, extraCells: 2);
      expect(browsing.capacity, 2);
      expect(picking.capacity, greaterThanOrEqualTo(config.actionCount + 2));
    });
  });

  group('serialization', () {
    test('a config round-trips', () {
      final config = GroupedWallpaperPadConfig.safe(
        slots: const [
          GroupedWallpaperPadAction.delete,
          null,
          GroupedWallpaperPadAction.more,
          GroupedWallpaperPadAction.share,
        ],
        fitToActions: true,
        bottomBar: false,
        groupSwitchSlots: const [3, 0],
      );
      expect(GroupedWallpaperPadConfig.tryParse(config.encode()), config);
    });

    test('null, empty and corrupt values read as absent', () {
      expect(GroupedWallpaperPadConfig.tryParse(null), isNull);
      expect(GroupedWallpaperPadConfig.tryParse(''), isNull);
      expect(GroupedWallpaperPadConfig.tryParse('{'), isNull);
      expect(GroupedWallpaperPadConfig.tryParse('[]'), isNull);
    });

    test('unknown actions become empty slots and the menu is restored', () {
      final config = GroupedWallpaperPadConfig.fromJsonMap({
        'slots': ['delete', 'not-an-action', 'more', 42],
        'fitToActions': true,
        'bottomBar': true,
      });
      expect(config.slots[0], GroupedWallpaperPadAction.delete);
      expect(config.slots[1], isNull);
      expect(config.slots[2], GroupedWallpaperPadAction.more);
      expect(config.slots[3], isNull);
      expect(config.fitToActions, isTrue);
      expect(config.slots, hasLength(9));
    });
  });
}
