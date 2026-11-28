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

  test('a pad preserves per-button advance flags through its JSON', () {
    const pad = TriagePad(
      id: 'p',
      layout: TriagePadLayout(ringSlots: [3]),
      slots: ['a', 'b', 'c'],
      advance: [true, false, true],
    );
    final decoded = TriagePad.tryFromJson(pad.toJson());
    expect(decoded, pad);
    expect(decoded!.advancesAt(1), isFalse);
  });

  test('a legacy pad takes the global auto-advance value for every button', () {
    final legacy = {
      'id': 'p',
      'layout': {
        'ringSlots': [3],
      },
      'slots': ['a', 'b', 'c'],
    };
    final pad = TriagePad.tryFromJson(legacy, defaultAdvance: false);
    expect(pad, isNotNull);
    expect(pad!.advanceFlags, [false, false, false]);
  });

  test('an explicit advance list wins over the legacy default', () {
    final json = {
      'id': 'p',
      'layout': {
        'ringSlots': [2],
      },
      'slots': ['a', 'b'],
      'advance': [true, true],
    };
    final pad = TriagePad.tryFromJson(json, defaultAdvance: false);
    expect(pad, isNotNull);
    expect(pad!.advanceFlags, [true, true]);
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
    const pad = TriagePad(
      id: 'p',
      layout: TriagePadLayout(ringSlots: [2, 3]),
      slots: ['a', 'b', 'c', 'd', 'e'],
    );
    final wider = pad.copyWith(layout: pad.layout.withRingSlots(1, 5));
    expect(wider.slots, ['a', 'b', 'c', 'd', 'e', '', '']);
    final narrower = wider.copyWith(layout: wider.layout.withRingSlots(0, 1));
    expect(narrower.slots, ['a', 'c', 'd', 'e', '', '']);
    expect(narrower.layout.ringSlots, [1, 5]);
  });

  test("resizing keeps each button's advance flag in its ring", () {
    const pad = TriagePad(
      id: 'p',
      layout: TriagePadLayout(ringSlots: [2, 2]),
      slots: ['a', 'b', 'c', 'd'],
      advance: [true, false, false, true],
    );
    final wider = pad.copyWith(layout: pad.layout.withRingSlots(0, 3));
    expect(wider.slots, ['a', 'b', '', 'c', 'd']);
    expect(wider.advanceFlags, [true, false, true, false, true]);
    final narrower = wider.copyWith(layout: wider.layout.withRingSlots(0, 1));
    expect(narrower.slots, ['a', 'c', 'd']);
    expect(narrower.advanceFlags, [true, false, true]);
  });

  test('only a bound stay button asks for Next', () {
    const emptyStay = TriagePad(
      id: 'p',
      layout: TriagePadLayout(ringSlots: [3]),
      slots: ['a', '', 'c'],
      advance: [true, false, true],
    );
    expect(emptyStay.hasStayButton, isFalse);
    const boundStay = TriagePad(
      id: 'p',
      layout: TriagePadLayout(ringSlots: [3]),
      slots: ['a', 'b', 'c'],
      advance: [true, false, true],
    );
    expect(boundStay.hasStayButton, isTrue);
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

  test('a pad preserves manual slot placements through its JSON', () {
    const pad = TriagePad(
      id: 'p',
      layout: TriagePadLayout(
        ringSlots: [3, 2],
        placements: [
          TriageSlotPlacement(angleDeg: -20, radius: 2.5),
          null,
          TriageSlotPlacement(angleDeg: 30, radius: 3.75),
          null,
          null,
        ],
      ),
      slots: ['a', 'b', 'c', 'd', 'e'],
    );
    final decoded = TriagePad.tryFromJson(pad.toJson());
    expect(decoded, pad);
    expect(decoded!.layout.placementAt(0)!.angleDeg, -20);
    expect(decoded.layout.placementAt(2)!.radius, 3.75);
  });

  test('a pad saved before manual placements reads them as automatic', () {
    final legacy = {
      'id': 'p',
      'layout': {
        'ringSlots': [3],
        'arcSpanDeg': 90,
      },
      'slots': ['a', 'b', 'c'],
    };
    final pad = TriagePad.tryFromJson(legacy);
    expect(pad, isNotNull);
    expect(pad!.layout.placementAt(0), isNull);
    expect(pad.layout.placements.every((placement) => placement == null), isTrue);
  });

  test('resizing a layout keeps the manual placements of the surviving slots', () {
    const pad = TriagePad(
      id: 'p',
      layout: TriagePadLayout(
        ringSlots: [2, 3],
        placements: [
          TriageSlotPlacement(angleDeg: -10, radius: 2),
          null,
          null,
          TriageSlotPlacement(angleDeg: 25, radius: 3),
          null,
        ],
      ),
      slots: ['a', 'b', 'c', 'd', 'e'],
    );
    final wider = pad.copyWith(layout: pad.layout.withRingSlots(1, 5));
    expect(wider.layout.placements.length, 7);
    expect(wider.layout.placementAt(0)!.angleDeg, -10);
    expect(wider.layout.placementAt(3)!.angleDeg, 25);
    final narrower = wider.copyWith(layout: wider.layout.withRingSlots(0, 1));
    expect(narrower.layout.placementAt(0)!.angleDeg, -10);
    expect(narrower.layout.placementAt(1), isNull);
    expect(narrower.layout.placementAt(2)!.angleDeg, 25);
    final single = narrower.copyWith(layout: narrower.layout.withRings(1));
    expect(single.layout.rings, 1);
    expect(single.layout.placementAt(0), const TriageSlotPlacement(angleDeg: -10, radius: 2));
    expect(single.layout.placementAt(1), isNull);
  });

  test('a stored placement outside the fan is clamped', () {
    final layout = TriagePadLayout.tryFromJson({
      'ringSlots': [3],
      'placements': [
        {'angleDeg': 80, 'radius': -2},
        {'radius': 3},
        {'angleDeg': double.infinity, 'radius': 2},
      ],
    });
    expect(layout.placementAt(0)!.angleDeg, TriageSlotPlacement.maxAngleDeg);
    expect(layout.placementAt(0)!.radius, 0);
    expect(layout.placementAt(1), isNull);
    expect(layout.placementAt(2), isNull);
  });

  test('resetting the placements returns the wheel to the automatic fan', () {
    const layout = TriagePadLayout(ringSlots: [3], placements: [TriageSlotPlacement(angleDeg: 10, radius: 2)]);
    final reset = layout.resetPlacements();
    expect(reset.placementAt(0), isNull);
    expect(reset.toJson().containsKey('placements'), isFalse);
  });

  test('a layout that never had a manual placement equals a normalized empty one', () {
    const plain = TriagePadLayout(ringSlots: [3]);
    final normalized = plain.copyWith(placements: List<TriageSlotPlacement?>.filled(3, null));
    expect(normalized, plain);
    expect(normalized.toJson().containsKey('placements'), isFalse);
  });
}
