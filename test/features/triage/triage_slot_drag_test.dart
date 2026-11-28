import 'dart:math' as math;

import 'package:aves/features/triage/model/triage_fan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const base = 225 * math.pi / 180;
  const hub = Offset(300, 500);
  const span = 90 * math.pi / 180;
  const minRadius = 128.0;
  const maxRadius = 500.0;
  const clearance = 74.0;

  Offset pointAt(double degrees, double radius) {
    final angle = base + degrees * math.pi / 180;
    return hub + Offset(math.cos(angle), math.sin(angle)) * radius;
  }

  double relativeDeg(Offset delta) {
    final value = (math.atan2(delta.dy, delta.dx) - base) * 180 / math.pi;
    return (value + 180) % 360 - 180;
  }

  test('a drag candidate is clamped to the fan sector', () {
    final resolved = TriageFanGeometry.resolveCandidate(
      candidate: hub + const Offset(0, -500),
      hub: hub,
      baseAngleRad: base,
      arcSpanRad: span,
      minRadius: minRadius,
      maxRadius: maxRadius,
      others: const [],
      clearance: clearance,
    );
    expect(resolved, isNotNull);
    expect(relativeDeg(resolved! - hub), closeTo(45, 1e-6));
    expect((resolved - hub).distance, closeTo(maxRadius, 1e-6));
  });

  test('a drag candidate inside the hub is pushed to the inner radius', () {
    final resolved = TriageFanGeometry.resolveCandidate(
      candidate: hub,
      hub: hub,
      baseAngleRad: base,
      arcSpanRad: span,
      minRadius: minRadius,
      maxRadius: maxRadius,
      others: const [],
      clearance: clearance,
    );
    expect(resolved, isNotNull);
    expect((resolved! - hub).distance, closeTo(minRadius, 1e-6));
  });

  test('a drag candidate that would overlap is pushed out', () {
    final other = pointAt(0, minRadius);
    final resolved = TriageFanGeometry.resolveCandidate(
      candidate: other,
      hub: hub,
      baseAngleRad: base,
      arcSpanRad: span,
      minRadius: minRadius,
      maxRadius: maxRadius,
      others: [other],
      clearance: clearance,
    );
    expect(resolved, isNotNull);
    expect((resolved! - other).distance, greaterThanOrEqualTo(clearance - 1e-6));
  });

  test('a drag candidate that still overlaps after pushing is rejected', () {
    final other = pointAt(0, minRadius);
    final resolved = TriageFanGeometry.resolveCandidate(
      candidate: other,
      hub: hub,
      baseAngleRad: base,
      arcSpanRad: span,
      minRadius: minRadius,
      maxRadius: minRadius,
      others: [other],
      clearance: clearance,
    );
    expect(resolved, isNull);
  });
}
