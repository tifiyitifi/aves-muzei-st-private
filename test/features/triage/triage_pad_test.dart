import 'package:aves/features/triage/model/triage_layout.dart';
import 'package:aves/features/triage/model/triage_pad.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a pad round-trips through its JSON', () {
    const pad = TriagePad(
      id: 'p',
      name: 'Travel',
      layout: TriagePadLayout(ringSlots: [3, 4], arcSpanDeg: 80, size: TriageButtonSize.large, anchorX: .2, anchorY: .3),
      slots: ['a', '', 'b', 'c', 'd', 'e', 'f'],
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

  test('a pad saved with one count per ring spreads it over every ring', () {
    final legacy = {
      'id': 'p',
      'layout': {'rings': 2, 'slotsPerRing': 4, 'arcSpanDeg': 90},
      'slots': ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'],
    };
    final pad = TriagePad.tryFromJson(legacy);
    expect(pad, isNotNull);
    expect(pad!.layout.ringSlots, [4, 4]);
    expect(pad.layout.slotCount, 8);
    expect(pad.slots, ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h']);
  });

  test('changing the layout resizes the slots and keeps the bound presets', () {
    const pad = TriagePad(id: 'p', layout: TriagePadLayout(), slots: ['a', 'b', 'c']);
    final wider = pad.copyWith(layout: const TriagePadLayout(ringSlots: [3, 3]));
    expect(wider.slots, ['a', 'b', 'c', '', '', '']);
    final narrower = wider.copyWith(layout: const TriagePadLayout(ringSlots: [2]));
    expect(narrower.slots, ['a', 'b']);
  });

  test("changing one ring does not move another ring's presets", () {
    const pad = TriagePad(id: 'p', layout: TriagePadLayout(ringSlots: [2, 3]), slots: ['a', 'b', 'c', 'd', 'e']);
    final wider = pad.copyWith(layout: pad.layout.withRingSlots(1, 5));
    expect(wider.slots, ['a', 'b', 'c', 'd', 'e', '', '']);
    final narrower = wider.copyWith(layout: wider.layout.withRingSlots(0, 1));
    expect(narrower.slots, ['a', 'c', 'd', 'e', '', '']);
    expect(narrower.layout.ringSlots, [1, 5]);
  });

  test('the layout clamps values that would break the wheel', () {
    final layout = const TriagePadLayout().withRings(9).withRingSlots(0, 9).copyWith(arcSpanDeg: 500, anchorX: 2, anchorY: -1);
    expect(layout.rings, TriagePadLayout.maxRings);
    expect(layout.ringSlots.first, TriagePadLayout.maxSlotsPerRing);
    expect(layout.arcSpanDeg, TriagePadLayout.maxArcSpan);
    expect(layout.anchorX, .94);
    expect(layout.anchorY, .06);
  });

  test('an empty slot is not counted as a button', () {
    const pad = TriagePad(id: 'p', layout: TriagePadLayout(), slots: ['a', '', 'c']);
    expect(pad.buttonCount, 2);
  });
}
