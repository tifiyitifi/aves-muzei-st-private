import 'dart:math' as math;

import 'package:aves/features/triage/model/triage_fan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const base = 225 * math.pi / 180;

  List<Offset> centres(TriageFanPlan plan, int ring, int count) => [
    for (var index = 0; index < count; index++) plan.centreAt(hub: Offset.zero, baseAngleRad: base, ring: ring, index: index, count: count),
  ];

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
}
