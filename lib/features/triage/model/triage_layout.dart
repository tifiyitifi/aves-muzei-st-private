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

/// The shape of one triage wheel.
///
/// The anchor is stored as a fraction of the available size, so the wheel keeps
/// its place across rotations. The view clamps it to the safe area; the model
/// only guarantees sane ranges.
class TriagePadLayout extends Equatable {
  static const int minRings = 1;
  static const int maxRings = 3;
  static const int minSlotsPerRing = 1;
  static const int maxSlotsPerRing = 6;
  static const double minArcSpan = 60;

  /// A quarter turn. The fan has to stay clear of the session controls below the
  /// hub, so it can never sweep past the half-plane it is oriented in.
  static const double maxArcSpan = 90;

  /// Buttons per ring, innermost first.
  final List<int> ringSlots;
  final double arcSpanDeg;
  final TriageButtonSize size;

  /// Hub centre as a fraction of the viewer size.
  final double anchorX;
  final double anchorY;

  const new({
    this.ringSlots = const [3],
    this.arcSpanDeg = 90,
    this.size = TriageButtonSize.regular,
    this.anchorX = .86,
    this.anchorY = .78,
  });

  int get rings => ringSlots.length;

  int get slotCount {
    var count = 0;
    for (final slots in ringSlots) {
      count += slots;
    }
    return count;
  }

  double get arcSpanRad => arcSpanDeg * math.pi / 180;

  /// Offset of each ring's first slot in the flat slot list.
  List<int> get ringOffsets {
    final offsets = <int>[];
    var offset = 0;
    for (final count in ringSlots) {
      offsets.add(offset);
      offset += count;
    }
    return offsets;
  }

  TriagePadLayout copyWith({
    List<int>? ringSlots,
    double? arcSpanDeg,
    TriageButtonSize? size,
    double? anchorX,
    double? anchorY,
  }) => TriagePadLayout(
    ringSlots: _normalizeRings(ringSlots ?? this.ringSlots),
    arcSpanDeg: (arcSpanDeg ?? this.arcSpanDeg).clamp(minArcSpan, maxArcSpan),
    size: size ?? this.size,
    anchorX: (anchorX ?? this.anchorX).clamp(.06, .94),
    anchorY: (anchorY ?? this.anchorY).clamp(.06, .94),
  );

  /// Adds or drops rings, keeping the counts of the remaining ones.
  TriagePadLayout withRings(int count) {
    final target = count.clamp(minRings, maxRings);
    final next = [...ringSlots];
    while (next.length > target) {
      next.removeLast();
    }
    while (next.length < target) {
      next.add(3);
    }
    return copyWith(ringSlots: next);
  }

  TriagePadLayout withRingSlots(int ring, int count) {
    if (ring < 0 || ring >= ringSlots.length) return this;
    final next = [...ringSlots];
    next[ring] = count.clamp(minSlotsPerRing, maxSlotsPerRing);
    return copyWith(ringSlots: next);
  }

  static List<int> _normalizeRings(List<int> value) {
    final counts = [for (final count in value) count.clamp(minSlotsPerRing, maxSlotsPerRing)];
    if (counts.isEmpty) counts.add(3);
    return List.unmodifiable(counts.length > maxRings ? counts.sublist(0, maxRings) : counts);
  }

  Map<String, Object?> toJson() => {
    'ringSlots': ringSlots,
    'arcSpanDeg': arcSpanDeg,
    'size': size.name,
    'anchorX': anchorX,
    'anchorY': anchorY,
  };

  static TriagePadLayout tryFromJson(Map<Object?, Object?> json) {
    double asDouble(Object? value, double fallback) => value is num ? value.toDouble() : fallback;
    int asInt(Object? value, int fallback) => value is num ? value.toInt() : fallback;
    final rawRings = json['ringSlots'];
    List<int>? rings;
    if (rawRings is Iterable) {
      final counts = [for (final value in rawRings) if (value is num) value.toInt()];
      if (counts.isNotEmpty) rings = counts;
    }
    // A pad saved before per-ring counts carried one count for every ring.
    rings ??= List.filled(asInt(json['rings'], 1).clamp(minRings, maxRings), asInt(json['slotsPerRing'], 3));
    return TriagePadLayout(
      ringSlots: _normalizeRings(rings),
      arcSpanDeg: asDouble(json['arcSpanDeg'], 90).clamp(minArcSpan, maxArcSpan),
      size: TriageButtonSize.parse(json['size'] as String?),
      anchorX: asDouble(json['anchorX'], .86).clamp(.06, .94),
      anchorY: asDouble(json['anchorY'], .78).clamp(.06, .94),
    );
  }

  @override
  List<Object?> get props => [ringSlots, arcSpanDeg, size, anchorX, anchorY];
}
