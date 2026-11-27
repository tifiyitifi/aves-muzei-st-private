import 'dart:math' as math;

import 'package:equatable/equatable.dart';

/// How large a wheel button is drawn.
enum TriageButtonSize {
  compact(52),
  regular(64),
  large(76);

  final double diameter;

  new(this.diameter);

  static TriageButtonSize parse(String? value) {
    for (final size in values) {
      if (size.name == value) return size;
    }
    return regular;
  }
}

/// The shape and position of one sorting wheel.
///
/// The anchor is stored as a fraction of the available size, so the wheel keeps
/// its place across rotations. The view clamps it to the safe area; the model
/// only guarantees sane ranges.
class TriagePadLayout extends Equatable {
  static const int minRings = 1;
  static const int maxRings = 3;
  static const int minSlotsPerRing = 2;
  static const int maxSlotsPerRing = 5;
  static const double minArcSpan = 60;
  static const double maxArcSpan = 120;

  final int rings;
  final int slotsPerRing;
  final double arcSpanDeg;
  final TriageButtonSize size;

  /// Hub centre as a fraction of the viewer size.
  final double anchorX;
  final double anchorY;

  const new({
    this.rings = 1,
    this.slotsPerRing = 3,
    this.arcSpanDeg = 90,
    this.size = TriageButtonSize.regular,
    this.anchorX = .86,
    this.anchorY = .78,
  });

  int get slotCount => rings * slotsPerRing;

  double get arcSpanRad => arcSpanDeg * math.pi / 180;

  TriagePadLayout copyWith({
    int? rings,
    int? slotsPerRing,
    double? arcSpanDeg,
    TriageButtonSize? size,
    double? anchorX,
    double? anchorY,
  }) => TriagePadLayout(
    rings: (rings ?? this.rings).clamp(minRings, maxRings),
    slotsPerRing: (slotsPerRing ?? this.slotsPerRing).clamp(minSlotsPerRing, maxSlotsPerRing),
    arcSpanDeg: (arcSpanDeg ?? this.arcSpanDeg).clamp(minArcSpan, maxArcSpan),
    size: size ?? this.size,
    anchorX: (anchorX ?? this.anchorX).clamp(.06, .94),
    anchorY: (anchorY ?? this.anchorY).clamp(.06, .94),
  );

  Map<String, Object?> toJson() => {
    'rings': rings,
    'slotsPerRing': slotsPerRing,
    'arcSpanDeg': arcSpanDeg,
    'size': size.name,
    'anchorX': anchorX,
    'anchorY': anchorY,
  };

  static TriagePadLayout tryFromJson(Map<Object?, Object?> json) {
    double asDouble(Object? value, double fallback) => value is num ? value.toDouble() : fallback;
    int asInt(Object? value, int fallback) => value is num ? value.toInt() : fallback;
    return TriagePadLayout(
      rings: asInt(json['rings'], 1).clamp(minRings, maxRings),
      slotsPerRing: asInt(json['slotsPerRing'], 3).clamp(minSlotsPerRing, maxSlotsPerRing),
      arcSpanDeg: asDouble(json['arcSpanDeg'], 90).clamp(minArcSpan, maxArcSpan),
      size: TriageButtonSize.parse(json['size'] as String?),
      anchorX: asDouble(json['anchorX'], .86).clamp(.06, .94),
      anchorY: asDouble(json['anchorY'], .78).clamp(.06, .94),
    );
  }

  @override
  List<Object?> get props => [rings, slotsPerRing, arcSpanDeg, size, anchorX, anchorY];
}
