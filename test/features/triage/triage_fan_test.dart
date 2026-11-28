import 'dart:math' as math;

import 'package:aves/features/triage/model/triage_fan.dart';
import 'package:aves/features/triage/model/triage_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const base = 225 * math.pi / 180;
  const hub = Offset(300, 500);
  const hubRadius = 82.0;
  const available = 2000.0;

  List<Offset> centres(TriageFanPlan plan, int ring, int count) => [
    for (var index = 0; index < count; index++) plan.centreAt(hub: Offset.zero, baseAngleRad: base, ring: ring, index: index, count: count),
  ];

  TriageFanPlan planFor(TriagePadLayout layout) => TriageFanPlan.fit(
    ringSlots: layout.ringSlots,
    buttonDiameter: layout.size.diameter,
    arcSpanDeg: layout.arcSpanDeg,
    hubRadius: hubRadius,
    availableRadius: available,
  );

  List<Offset> resolveFor(TriagePadLayout layout) {
    final plan = planFor(layout);
    return TriageFanGeometry.resolve(plan: plan, layout: layout, hub: hub, baseAngleRad: base, hubRadius: hubRadius, availableRadius: available);
  }

  double relativeDeg(Offset delta) {
    final value = (math.atan2(delta.dy, delta.dx) - base) * 180 / math.pi;
    return (value + 180) % 360 - 180;
  }

  void expectClear(List<Offset> slots, TriageFanPlan plan) {
    final clearance = plan.diameter + TriageFanPlan.gap * plan.scale;
    for (var index = 0; index < slots.length; index++) {
      for (var other = index + 1; other < slots.length; other++) {
        expect((slots[index] - slots[other]).distance, greaterThanOrEqualTo(clearance - 1e-6), reason: 'slots $index and $other must not overlap');
      }
    }
  }

  test('ring radii keep the buttons of a ring apart', () {
    for (final count in [2, 3, 4, 5, 6]) {
      final plan = TriageFanPlan.fit(
        ringSlots: [count],
        buttonDiameter: 64,
        arcSpanDeg: 90,
        hubRadius: 30,
        availableRadius: 2000,
      );
      expect(plan.scale, 1, reason: 'a wide screen must not shrink the ring');
      final slots = centres(plan, 0, count);
      for (var index = 1; index < slots.length; index++) {
        expect(
          (slots[index] - slots[index - 1]).distance,
          greaterThanOrEqualTo(plan.diameter + TriageFanPlan.gap - 1e-6),
          reason: '$count buttons on one ring must not touch',
        );
      }
    }
  });

  test('rings are spaced so they cannot overlap', () {
    final plan = TriageFanPlan.fit(
      ringSlots: const [6, 6, 6],
      buttonDiameter: 64,
      arcSpanDeg: 90,
      hubRadius: 30,
      availableRadius: 5000,
    );
    expect(plan.scale, 1);
    for (var ring = 1; ring < plan.rings; ring++) {
      expect(
        plan.ringRadii[ring] - plan.ringRadii[ring - 1],
        greaterThanOrEqualTo(plan.diameter + TriageFanPlan.gap - 1e-6),
      );
    }
  });

  test('a fan fitted to a small screen shrinks the buttons instead of overlapping them', () {
    final plan = TriageFanPlan.fit(
      ringSlots: const [5, 6],
      buttonDiameter: 76,
      arcSpanDeg: 90,
      hubRadius: 30,
      availableRadius: 230,
    );
    expect(plan.scale, lessThan(1));
    expect(plan.diameter, lessThan(76));
    expect(plan.ringRadii.first, greaterThanOrEqualTo(30 + plan.diameter / 2 + TriageFanPlan.hubClearance - 1e-6));
    for (var ring = 1; ring < plan.rings; ring++) {
      expect(plan.ringRadii[ring] - plan.ringRadii[ring - 1], greaterThanOrEqualTo(plan.diameter + TriageFanPlan.gap * plan.scale - 1e-6));
    }
    final slots = centres(plan, 0, 5);
    for (var index = 1; index < slots.length; index++) {
      expect((slots[index] - slots[index - 1]).distance, greaterThanOrEqualTo(plan.diameter + TriageFanPlan.gap * plan.scale - 1e-6));
    }
    expect(plan.ringRadii.last + plan.diameter / 2, lessThanOrEqualTo(230 + 1));
  });

  test('a slot without a manual placement keeps its automatic position', () {
    const layout = TriagePadLayout(ringSlots: [3]);
    final plan = planFor(layout);
    final auto = TriageFanGeometry.autoCentres(plan: plan, layout: layout, hub: hub, baseAngleRad: base);
    expect(resolveFor(layout), auto);
  });

  test('a manual placement is applied at its angle and radius', () {
    const layout = TriagePadLayout(ringSlots: [3], placements: [TriageSlotPlacement(angleDeg: 20, radius: 3)]);
    final plan = planFor(layout);
    final resolved = resolveFor(layout);
    final delta = resolved[0] - hub;
    expect(delta.distance, closeTo(3 * plan.diameter, 1e-6));
    expect(relativeDeg(delta), closeTo(20, 1e-6));
  });

  test('a stored placement that would overlap falls back to the automatic slot', () {
    const baseLayout = TriagePadLayout(ringSlots: [3]);
    final plan = planFor(baseLayout);
    final auto = TriageFanGeometry.autoCentres(plan: plan, layout: baseLayout, hub: hub, baseAngleRad: base);
    final radius = plan.ringRadii[0] / plan.diameter;
    final layout = TriagePadLayout(
      ringSlots: const [3],
      placements: [TriageSlotPlacement(angleDeg: 0, radius: radius)],
    );
    final resolved = resolveFor(layout);
    expect(resolved[0], auto[0]);
    expectClear(resolved, plan);
  });

  test('manual placements and the automatic slots never overlap', () {
    const layout = TriagePadLayout(
      ringSlots: [3],
      placements: [
        TriageSlotPlacement(angleDeg: 20, radius: 3),
        null,
        TriageSlotPlacement(angleDeg: -20, radius: 3),
      ],
    );
    final plan = planFor(layout);
    final resolved = resolveFor(layout);
    expectClear(resolved, plan);
    expect(resolved[1], TriageFanGeometry.autoCentres(plan: plan, layout: layout, hub: hub, baseAngleRad: base)[1]);
  });

  test('a manual placement outside the fan is clamped to the sector', () {
    const layout = TriagePadLayout(ringSlots: [1], arcSpanDeg: 60, placements: [TriageSlotPlacement(angleDeg: 40, radius: 4)]);
    final resolved = resolveFor(layout);
    expect(relativeDeg(resolved.single - hub), closeTo(30, 1e-6));
  });

  test('a manual placement beyond the safe radius is clamped', () {
    const layout = TriagePadLayout(ringSlots: [1], placements: [TriageSlotPlacement(angleDeg: 0, radius: 40)]);
    final plan = planFor(layout);
    final resolved = resolveFor(layout);
    expect((resolved.single - hub).distance, closeTo(available - plan.diameter / 2, 1e-6));
  });
}
