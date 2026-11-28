import 'dart:math' as math;
import 'dart:ui';

import 'package:aves/features/triage/model/triage_layout.dart';

/// Non-overlapping geometry of one expanded wheel.
///
/// Two guarantees, in this order:
///
/// 1. inside a ring, the radius is derived from the number of buttons, so
///    neighbours keep at least [gap] of clearance whatever the count is;
/// 2. the whole plan is scaled uniformly to the radius the screen can give, so a
///    small screen shrinks the buttons instead of letting them collide.
///
/// The view never clamps a single button to the edge: one button pulled inward
/// while its neighbour stays put is exactly what makes a fan overlap.
class TriageFanPlan {
  static const double gap = 10;
  static const double edgeMargin = 12;
  static const double hubClearance = 14;

  /// Radius of each ring, already scaled.
  final List<double> ringRadii;

  /// Button diameter, already scaled.
  final double diameter;
  final double scale;
  final double arcSpanRad;

  const new _({required this.ringRadii, required this.diameter, required this.scale, required this.arcSpanRad});

  factory fit({
    required List<int> ringSlots,
    required double buttonDiameter,
    required double arcSpanDeg,
    required double hubRadius,
    required double availableRadius,
  }) {
    final spanRad = arcSpanDeg.clamp(60.0, 90.0) * math.pi / 180;
    final counts = [for (final count in ringSlots) count.clamp(1, 6)];
    if (counts.isEmpty) {
      return TriageFanPlan._(ringRadii: const [], diameter: buttonDiameter, scale: 1, arcSpanRad: spanRad);
    }

    double modelRadius(int ring, double previous) {
      final count = counts[ring];
      var radius = ring == 0 ? hubRadius + buttonDiameter / 2 + hubClearance : previous + buttonDiameter + gap;
      if (count > 1) {
        // Adjacent centres sit a chord of 2r·sin(δ/2) apart; solve for the radius
        // that keeps that chord at one diameter plus one gap.
        final density = (buttonDiameter + gap) / (2 * math.sin(spanRad / (2 * (count - 1))));
        if (density > radius) radius = density;
      }
      return radius;
    }

    final raw = <double>[];
    var previous = 0.0;
    for (var ring = 0; ring < counts.length; ring++) {
      previous = modelRadius(ring, previous);
      raw.add(previous);
    }
    final outer = raw.last + buttonDiameter / 2 + edgeMargin;
    // A floor keeps the buttons visible on a screen that cannot really hold the
    // layout; scaling still preserves the spacing, so they never overlap.
    var scale = outer <= 0 ? 1.0 : (availableRadius / outer).clamp(.25, 1.0);

    List<double> build(double factor) {
      final d = buttonDiameter * factor;
      final g = gap * factor;
      final radii = <double>[];
      for (var ring = 0; ring < counts.length; ring++) {
        var radius = raw[ring] * factor;
        final floor = ring == 0 ? hubRadius + d / 2 + hubClearance : radii.last + d + g;
        if (radius < floor) radius = floor;
        radii.add(radius);
      }
      return radii;
    }

    var radii = build(scale);
    final actual = radii.last + buttonDiameter * scale / 2 + edgeMargin * scale;
    // The hub clearance might have pushed the rings out again. One correction is
    // enough for every supported layout; the spacing floor above still holds.
    if (actual > availableRadius && actual > 0) {
      scale = (scale * availableRadius / actual).clamp(.25, 1.0);
      radii = build(scale);
    }
    return TriageFanPlan._(
      ringRadii: List.unmodifiable(radii),
      diameter: buttonDiameter * scale,
      scale: scale,
      arcSpanRad: spanRad,
    );
  }

  int get rings => ringRadii.length;

  bool get isEmpty => ringRadii.isEmpty;

  /// Angle of the [index]-th of [count] buttons, centered on [baseAngleRad].
  double angleAt({required double baseAngleRad, required int index, required int count}) {
    if (count <= 1) return baseAngleRad;
    final step = arcSpanRad / (count - 1);
    return baseAngleRad + (index - (count - 1) / 2) * step;
  }

  Offset centreAt({
    required Offset hub,
    required double baseAngleRad,
    required int ring,
    required int index,
    required int count,
  }) {
    final angle = angleAt(baseAngleRad: baseAngleRad, index: index, count: count);
    return hub + Offset(math.cos(angle), math.sin(angle)) * ringRadii[ring];
  }
}

/// Final centres of a wheel's slots: the automatic fan with manual overrides.
///
/// The automatic plan is still fitted as a whole (`0009`); a manual placement is
/// an overlay that is only accepted when it stays inside the fan and clear of
/// every other button. A stale or colliding placement falls back to its
/// automatic slot instead of being clamped into a neighbour.
class TriageFanGeometry {
  const new _();

  static List<Offset> autoCentres({
    required TriageFanPlan plan,
    required TriagePadLayout layout,
    required Offset hub,
    required double baseAngleRad,
  }) {
    final centres = <Offset>[];
    for (var ring = 0; ring < layout.rings; ring++) {
      final count = layout.ringSlots[ring];
      for (var index = 0; index < count; index++) {
        centres.add(plan.centreAt(hub: hub, baseAngleRad: baseAngleRad, ring: ring, index: index, count: count));
      }
    }
    return centres;
  }

  static List<Offset> resolve({
    required TriageFanPlan plan,
    required TriagePadLayout layout,
    required Offset hub,
    required double baseAngleRad,
    required double hubRadius,
    required double availableRadius,
  }) {
    final centres = autoCentres(plan: plan, layout: layout, hub: hub, baseAngleRad: baseAngleRad);
    final minRadius = hubRadius + plan.diameter / 2 + TriageFanPlan.hubClearance;
    final maxRadius = math.max(minRadius, availableRadius - plan.diameter / 2);
    final clearance = plan.diameter + TriageFanPlan.gap * plan.scale;
    for (var slot = 0; slot < centres.length; slot++) {
      final placement = layout.placementAt(slot);
      if (placement == null) continue;
      final candidate = _fromPlacement(
        placement,
        hub: hub,
        baseAngleRad: baseAngleRad,
        plan: plan,
        minRadius: minRadius,
        maxRadius: maxRadius,
      );
      if (_overlaps(candidate, centres, slot, clearance)) continue;
      centres[slot] = candidate;
    }
    return centres;
  }

  /// The point a drag may move a button to, or `null` when it cannot fit.
  ///
  /// The point is clamped to the fan sector first, then pushed out of every
  /// button it would overlap. Pushing is repeated a few times because clearing
  /// one neighbour can bring it against another; if it still collides, the drag
  /// is refused and the view keeps the last valid position.
  static Offset? resolveCandidate({
    required Offset candidate,
    required Offset hub,
    required double baseAngleRad,
    required double arcSpanRad,
    required double minRadius,
    required double maxRadius,
    required Iterable<Offset> others,
    required double clearance,
  }) {
    final obstacles = others.toList(growable: false);
    var point = _clampToSector(
      candidate,
      hub: hub,
      baseAngleRad: baseAngleRad,
      arcSpanRad: arcSpanRad,
      minRadius: minRadius,
      maxRadius: maxRadius,
    );
    for (var pass = 0; pass < 4; pass++) {
      var moved = false;
      for (final other in obstacles) {
        final delta = point - other;
        final distance = delta.distance;
        if (distance >= clearance) continue;
        final angle = distance < 1e-6 ? math.atan2(point.dy - hub.dy, point.dx - hub.dx) : null;
        final direction = angle == null ? delta / distance : Offset(math.cos(angle), math.sin(angle));
        point = _clampToSector(
          point + direction * (clearance - distance + .5),
          hub: hub,
          baseAngleRad: baseAngleRad,
          arcSpanRad: arcSpanRad,
          minRadius: minRadius,
          maxRadius: maxRadius,
        );
        moved = true;
      }
      if (!moved) return point;
    }
    for (final other in obstacles) {
      if ((point - other).distance < clearance - 1e-6) return null;
    }
    return point;
  }

  static bool _overlaps(Offset point, List<Offset> centres, int slot, double clearance) {
    for (var index = 0; index < centres.length; index++) {
      if (index == slot) continue;
      if ((point - centres[index]).distance < clearance - 1e-6) return true;
    }
    return false;
  }

  static Offset _fromPlacement(
    TriageSlotPlacement placement, {
    required Offset hub,
    required double baseAngleRad,
    required TriageFanPlan plan,
    required double minRadius,
    required double maxRadius,
  }) {
    final spanRad = plan.arcSpanRad;
    final angle = baseAngleRad + (placement.angleDeg * math.pi / 180).clamp(-spanRad / 2, spanRad / 2);
    final radius = (placement.radius * plan.diameter).clamp(minRadius, maxRadius);
    return hub + Offset(math.cos(angle), math.sin(angle)) * radius;
  }

  static Offset _clampToSector(
    Offset point, {
    required Offset hub,
    required double baseAngleRad,
    required double arcSpanRad,
    required double minRadius,
    required double maxRadius,
  }) {
    final delta = point - hub;
    final distance = delta.distance;
    var relative = distance < 1e-6 ? 0.0 : math.atan2(delta.dy, delta.dx) - baseAngleRad;
    relative = _normalizeAngle(relative).clamp(-arcSpanRad / 2, arcSpanRad / 2);
    final radius = distance.clamp(minRadius, maxRadius);
    final angle = baseAngleRad + relative;
    return hub + Offset(math.cos(angle), math.sin(angle)) * radius;
  }

  static double _normalizeAngle(double value) {
    const twoPi = 2 * math.pi;
    return ((value + math.pi) % twoPi) - math.pi;
  }
}
