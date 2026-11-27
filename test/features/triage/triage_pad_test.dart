import 'package:aves/features/triage/model/triage_layout.dart';
import 'package:aves/features/triage/model/triage_pad.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a pad round-trips through its JSON', () {
    const pad = TriagePad(
      id: 'p',
      name: 'Travel',
      layout: TriagePadLayout(rings: 2, slotsPerRing: 4, arcSpanDeg: 110, size: TriageButtonSize.large, anchorX: .2, anchorY: .3),
      slots: ['a', '', 'b', 'c', 'd', '', 'e', 'f'],
    );
    final decoded = TriagePad.tryFromJson(pad.toJson());
    expect(decoded, pad);
  });

  test('a pad from the first prototype starts from the three seeded buckets', () {
    final legacy = {'id': 'old', 'name': '', 'buttons': []};
    final pad = TriagePad.tryFromJson(legacy);
    expect(pad, isNotNull);
    expect(pad!.slots, TriagePad.defaultSeedPresetIds);
  });

  test('changing the layout resizes the slots and keeps the bound presets', () {
    const pad = TriagePad(id: 'p', layout: TriagePadLayout(), slots: ['a', 'b', 'c']);
    final wider = pad.copyWith(layout: const TriagePadLayout(rings: 2, slotsPerRing: 3));
    expect(wider.slots, ['a', 'b', 'c', '', '', '']);
    final narrower = wider.copyWith(layout: const TriagePadLayout(rings: 1, slotsPerRing: 2));
    expect(narrower.slots, ['a', 'b']);
  });

  test('the layout clamps values that would break the wheel', () {
    final layout = const TriagePadLayout().copyWith(rings: 9, slotsPerRing: 9, arcSpanDeg: 500, anchorX: 2, anchorY: -1);
    expect(layout.rings, TriagePadLayout.maxRings);
    expect(layout.slotsPerRing, TriagePadLayout.maxSlotsPerRing);
    expect(layout.arcSpanDeg, TriagePadLayout.maxArcSpan);
    expect(layout.anchorX, .94);
    expect(layout.anchorY, .06);
  });

  test('an empty slot is not counted as a button', () {
    const pad = TriagePad(id: 'p', layout: TriagePadLayout(), slots: ['a', '', 'c']);
    expect(pad.buttonCount, 2);
  });
}
