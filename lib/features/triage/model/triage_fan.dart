import 'dart:math' as math;
import 'dart:ui';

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
