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

/// A manual placement of one wheel slot.
///
/// [angleDeg] is relative to the fan's base angle, which points from the hub
/// toward the screen centre; [radius] is the distance from the hub centre in
/// button diameters. The polar form, rather than screen pixels, keeps a
/// placement meaningful when the fan is scaled for another screen.
class TriageSlotPlacement extends Equatable {
  /// Half of the widest fan, so a stored angle is meaningful for every layout.
  static const double maxAngleDeg = 45;
  static const double maxRadius = 32;

  final double angleDeg;
  final double radius;

  const new({required this.angleDeg, required this.radius});

  TriageSlotPlacement clamped() => TriageSlotPlacement(
    angleDeg: angleDeg.clamp(-maxAngleDeg, maxAngleDeg),
    radius: radius.clamp(0.0, maxRadius),
  );

  Map<String, Object?> toJson() => {'angleDeg': angleDeg, 'radius': radius};

  static TriageSlotPlacement? tryFromJson(Object? value) {
    if (value is! Map) return null;
    final angle = value['angleDeg'];
    final radius = value['radius'];
    if (angle is! num || radius is! num || !angle.isFinite || !radius.isFinite) return null;
    return TriageSlotPlacement(angleDeg: angle.toDouble(), radius: radius.toDouble()).clamped();
  }

  @override
  List<Object?> get props => [angleDeg, radius];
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

  /// Manual placement per flat slot, in ring order; `null` follows the automatic
  /// fan. The list may be shorter than [slotCount] for a layout that never had a
  /// manual position.
  final List<TriageSlotPlacement?> placements;

  /// Hub centre as a fraction of the viewer size.
  final double anchorX;
  final double anchorY;

  const new({
    this.ringSlots = const [3],
    this.arcSpanDeg = 90,
    this.size = TriageButtonSize.regular,
    this.anchorX = .86,
    this.anchorY = .78,
    this.placements = const [],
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
  List<int> get ringOffsets => _ringOffsets(ringSlots);

  TriageSlotPlacement? placementAt(int slot) => slot >= 0 && slot < placements.length ? placements[slot] : null;

  int ringOfSlot(int slot) {
    var offset = 0;
    for (var ring = 0; ring < ringSlots.length; ring++) {
      if (slot < offset + ringSlots[ring]) return ring;
      offset += ringSlots[ring];
    }
    return ringSlots.length - 1;
  }

  int indexInRing(int slot) => slot - ringOffsets[ringOfSlot(slot)];

  TriagePadLayout copyWith({
    List<int>? ringSlots,
    double? arcSpanDeg,
    TriageButtonSize? size,
    double? anchorX,
    double? anchorY,
    List<TriageSlotPlacement?>? placements,
  }) {
    final rings = _normalizeRings(ringSlots ?? this.ringSlots);
    return TriagePadLayout(
      ringSlots: rings,
      arcSpanDeg: (arcSpanDeg ?? this.arcSpanDeg).clamp(minArcSpan, maxArcSpan),
      size: size ?? this.size,
      anchorX: (anchorX ?? this.anchorX).clamp(.06, .94),
      anchorY: (anchorY ?? this.anchorY).clamp(.06, .94),
      placements: _normalizePlacements(placements ?? this.placements, _slotCount(rings)),
    );
  }

  /// Adds or drops rings, keeping the counts and placements of the remaining
  /// ones.
  TriagePadLayout withRings(int count) {
    final target = count.clamp(minRings, maxRings);
    final next = [...ringSlots];
    while (next.length > target) {
      next.removeLast();
    }
    while (next.length < target) {
      next.add(3);
    }
    return copyWith(ringSlots: next, placements: _resizePlacements(placements, ringSlots, next));
  }

  TriagePadLayout withRingSlots(int ring, int count) {
    if (ring < 0 || ring >= ringSlots.length) return this;
    final next = [...ringSlots];
    next[ring] = count.clamp(minSlotsPerRing, maxSlotsPerRing);
    return copyWith(ringSlots: next, placements: _resizePlacements(placements, ringSlots, next));
  }

  /// Drops every manual placement, returning the wheel to the automatic fan.
  TriagePadLayout resetPlacements() => copyWith(placements: List<TriageSlotPlacement?>.filled(slotCount, null));

  static List<int> _normalizeRings(List<int> value) {
    final counts = [for (final count in value) count.clamp(minSlotsPerRing, maxSlotsPerRing)];
    if (counts.isEmpty) counts.add(3);
    return List.unmodifiable(counts.length > maxRings ? counts.sublist(0, maxRings) : counts);
  }

  static int _slotCount(List<int> rings) {
    var count = 0;
    for (final slots in rings) {
      count += slots;
    }
    return count;
  }

  static List<int> _ringOffsets(List<int> rings) {
    final offsets = <int>[];
    var offset = 0;
    for (final count in rings) {
      offsets.add(offset);
      offset += count;
    }
    return offsets;
  }

  static List<TriageSlotPlacement?> _normalizePlacements(List<TriageSlotPlacement?> value, int count) {
    final result = List<TriageSlotPlacement?>.filled(count, null);
    for (var index = 0; index < result.length && index < value.length; index++) {
      result[index] = value[index]?.clamped();
    }
    return List.unmodifiable(result);
  }

  static List<TriageSlotPlacement?> _resizePlacements(List<TriageSlotPlacement?> source, List<int> fromRings, List<int> toRings) {
    final result = <TriageSlotPlacement?>[];
    final fromOffsets = _ringOffsets(fromRings);
    for (var ring = 0; ring < toRings.length; ring++) {
      final fromCount = ring < fromRings.length ? fromRings[ring] : 0;
      final fromStart = ring < fromOffsets.length ? fromOffsets[ring] : source.length;
      for (var index = 0; index < toRings[ring]; index++) {
        result.add(index < fromCount && fromStart + index < source.length ? source[fromStart + index] : null);
      }
    }
    return List.unmodifiable(result);
  }

  /// Trailing empty slots are not part of the layout's identity, so a layout
  /// that never had a manual placement equals one normalized to its slot count.
  List<TriageSlotPlacement?> get _comparablePlacements {
    var end = placements.length;
    while (end > 0 && placements[end - 1] == null) {
      end--;
    }
    return end == placements.length ? placements : List<TriageSlotPlacement?>.unmodifiable(placements.sublist(0, end));
  }

  Map<String, Object?> toJson() => {
    'ringSlots': ringSlots,
    'arcSpanDeg': arcSpanDeg,
    'size': size.name,
    'anchorX': anchorX,
    'anchorY': anchorY,
    if (_comparablePlacements.isNotEmpty) 'placements': [for (final placement in _comparablePlacements) placement?.toJson()],
  };

  static TriagePadLayout tryFromJson(Map<Object?, Object?> json) {
    double asDouble(Object? value, double fallback) => value is num ? value.toDouble() : fallback;
    int asInt(Object? value, int fallback) => value is num ? value.toInt() : fallback;
    final rawRings = json['ringSlots'];
    List<int>? rings;
    if (rawRings is Iterable) {
      final counts = [
        for (final value in rawRings)
          if (value is num) value.toInt(),
      ];
      if (counts.isNotEmpty) rings = counts;
    }
    // A pad saved before per-ring counts carried one count for every ring.
    rings ??= List.filled(asInt(json['rings'], 1).clamp(minRings, maxRings), asInt(json['slotsPerRing'], 3));
    final normalizedRings = _normalizeRings(rings);
    final rawPlacements = json['placements'];
    final placements = <TriageSlotPlacement?>[];
    if (rawPlacements is Iterable) {
      for (final value in rawPlacements) {
        placements.add(TriageSlotPlacement.tryFromJson(value));
      }
    }
    return TriagePadLayout(
      ringSlots: normalizedRings,
      arcSpanDeg: asDouble(json['arcSpanDeg'], 90).clamp(minArcSpan, maxArcSpan),
      size: TriageButtonSize.parse(json['size'] as String?),
      anchorX: asDouble(json['anchorX'], .86).clamp(.06, .94),
      anchorY: asDouble(json['anchorY'], .78).clamp(.06, .94),
      placements: _normalizePlacements(placements, _slotCount(normalizedRings)),
    );
  }

  @override
  List<Object?> get props => [ringSlots, arcSpanDeg, size, anchorX, anchorY, _comparablePlacements];
}
