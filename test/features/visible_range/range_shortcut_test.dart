import 'package:aves/features/visible_range/model/range_shortcut.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:flutter_test/flutter_test.dart';

/// The pinned-intent payload a range shortcut carries.
void main() {
  test('round-trips every field', () {
    const spec = RangeShortcutSpec(
      groupId: 'group.1.0',
      behavior: RangeShortcutBehavior.toggle,
      preset: VisibleRangeLockPreset.manageable,
      whenLocked: RangeShortcutWhenLocked.switchToThis,
    );

    final decoded = RangeShortcutSpec.fromJsonString(spec.toJsonString());

    expect(decoded, spec);
  });

  test('a malformed or future payload is ignored', () {
    expect(RangeShortcutSpec.fromJsonString(null), isNull);
    expect(RangeShortcutSpec.fromJsonString(''), isNull);
    expect(RangeShortcutSpec.fromJsonString('not json'), isNull);
    expect(RangeShortcutSpec.fromJsonString('{"v":2,"groupId":"group.1.0","behavior":"lock","preset":"readOnly","whenLocked":"keep"}'), isNull);
    expect(RangeShortcutSpec.fromJsonString('{"v":1,"groupId":"","behavior":"lock","preset":"readOnly","whenLocked":"keep"}'), isNull);
    expect(RangeShortcutSpec.fromJsonString('{"v":1,"groupId":"group.1.0","behavior":"unknown","preset":"readOnly","whenLocked":"keep"}'), isNull);
    expect(RangeShortcutSpec.fromJsonString('{"v":1,"groupId":"group.1.0","behavior":"lock","preset":"unknown","whenLocked":"keep"}'), isNull);
    expect(RangeShortcutSpec.fromJsonString('{"v":1,"groupId":"group.1.0","behavior":"lock","preset":"readOnly","whenLocked":"unknown"}'), isNull);
    expect(RangeShortcutSpec.fromJsonString('{"v":1,"groupId":"group.1.0","behavior":1,"preset":"readOnly","whenLocked":"keep"}'), isNull);
  });

  test('a shortcut id is stable for one group', () {
    expect(RangeShortcutSpec.shortcutIdFor('group.1.0'), RangeShortcutSpec.shortcutIdFor('group.1.0'));
    expect(RangeShortcutSpec.shortcutIdFor('group.1.0'), isNot(RangeShortcutSpec.shortcutIdFor('group.2.0')));
    expect(const RangeShortcutSpec(groupId: 'group.1.0').shortcutId, RangeShortcutSpec.shortcutIdFor('group.1.0'));
  });

  test('only a lock that can move or remove an existing lock needs the PIN', () {
    const keep = RangeShortcutSpec(groupId: 'g', behavior: RangeShortcutBehavior.lock);
    const switchLock = RangeShortcutSpec(groupId: 'g', behavior: RangeShortcutBehavior.lock, whenLocked: RangeShortcutWhenLocked.switchToThis);
    const toggle = RangeShortcutSpec(groupId: 'g', behavior: RangeShortcutBehavior.toggle);
    const accept = RangeShortcutSpec(groupId: 'g', behavior: RangeShortcutBehavior.accept, whenLocked: RangeShortcutWhenLocked.switchToThis);

    expect(rangeShortcutNeedsPin(keep), isFalse);
    expect(rangeShortcutNeedsPin(switchLock), isTrue);
    expect(rangeShortcutNeedsPin(toggle), isTrue);
    expect(rangeShortcutNeedsPin(accept), isFalse);
  });

  test('reads the spec from intent data only when the extra is a string', () {
    const spec = RangeShortcutSpec(groupId: 'group.1.0');

    expect(RangeShortcutSpec.fromIntentData({RangeShortcutSpec.intentKey: spec.toJsonString()}), spec);
    expect(RangeShortcutSpec.fromIntentData({RangeShortcutSpec.intentKey: 42}), isNull);
    expect(RangeShortcutSpec.fromIntentData(const {}), isNull);
  });
}
