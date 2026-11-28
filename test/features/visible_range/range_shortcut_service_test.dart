import 'package:aves/features/visible_range/model/range_shortcut.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/features/visible_range/services/range_shortcut_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// The platform rows the range-shortcut service reads.
void main() {
  const spec = RangeShortcutSpec(
    groupId: 'group.1.0',
    behavior: RangeShortcutBehavior.toggle,
    preset: VisibleRangeLockPreset.manageable,
    whenLocked: RangeShortcutWhenLocked.switchToThis,
  );

  test('a platform row round-trips into a pinned shortcut', () {
    final shortcut = PinnedRangeShortcut.fromPlatformMap({
      'id': spec.shortcutId,
      'label': 'A range',
      'spec': spec.toJsonString(),
    });

    expect(shortcut, isNotNull);
    expect(shortcut!.id, spec.shortcutId);
    expect(shortcut.label, 'A range');
    expect(shortcut.spec, spec);
  });

  test('a row with a missing id or an unreadable payload is skipped', () {
    expect(PinnedRangeShortcut.fromPlatformMap(null), isNull);
    expect(PinnedRangeShortcut.fromPlatformMap('not a map'), isNull);
    expect(PinnedRangeShortcut.fromPlatformMap({'id': '', 'spec': spec.toJsonString()}), isNull);
    expect(PinnedRangeShortcut.fromPlatformMap({'id': spec.shortcutId, 'spec': 'not json'}), isNull);
    expect(PinnedRangeShortcut.fromPlatformMap({'id': spec.shortcutId}), isNull);
  });

  test('a row without a label keeps an empty one', () {
    final shortcut = PinnedRangeShortcut.fromPlatformMap({'id': spec.shortcutId, 'spec': spec.toJsonString()});

    expect(shortcut?.label, isEmpty);
  });

  test('the capability is available only with both platform answers', () {
    expect(RangeShortcutCapability.fromPlatformMap({'sdkOk': true, 'launcherSupportsPin': true}).available, isTrue);
    expect(RangeShortcutCapability.fromPlatformMap({'sdkOk': true, 'launcherSupportsPin': false}).available, isFalse);
    expect(RangeShortcutCapability.fromPlatformMap({'sdkOk': false, 'launcherSupportsPin': true}).available, isFalse);
    expect(RangeShortcutCapability.fromPlatformMap(null).available, isFalse);
  });
}
