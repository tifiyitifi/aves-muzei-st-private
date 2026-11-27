import 'package:aves/features/triage/model/triage_layout.dart';
import 'package:equatable/equatable.dart';

/// One triage wheel: a layout plus one batch preset per slot.
///
/// A slot stores a preset id, not a copied action chain: editing the preset in
/// Batch settings changes every button bound to it. An empty string is a
/// deliberate empty slot.
class TriagePad extends Equatable {
  static const List<String> defaultSeedPresetIds = ['triage-1', 'triage-2', 'triage-3'];

  final String id;
  final String name;
  final TriagePadLayout layout;

  /// Flat slot list, in ring order.
  final List<String> slots;

  const new({
    required this.id,
    required this.layout,
    required this.slots,
    this.name = '',
  });

  static int _sequence = 0;

  static String newId() => 'p${DateTime.now().microsecondsSinceEpoch}_${_sequence++}';

  int get buttonCount => slots.where((slot) => slot.isNotEmpty).length;

  /// Keeps the bound presets when the shape of the wheel changes.
  ///
  /// The resize is per ring: changing how many buttons a ring holds never
  /// shifts the bindings of another ring. A dropped ring takes its own slots
  /// with it.
  TriagePad copyWith({String? name, TriagePadLayout? layout, List<String>? slots}) {
    final nextLayout = layout ?? this.layout;
    final source = slots ?? this.slots;
    final fromOffsets = this.layout.ringOffsets;
    final resized = <String>[];
    for (var ring = 0; ring < nextLayout.rings; ring++) {
      final fromCount = ring < this.layout.rings ? this.layout.ringSlots[ring] : 0;
      final fromStart = ring < fromOffsets.length ? fromOffsets[ring] : source.length;
      for (var index = 0; index < nextLayout.ringSlots[ring]; index++) {
        final bound = index < fromCount && fromStart + index < source.length ? source[fromStart + index] : '';
        resized.add(bound);
      }
    }
    return TriagePad(id: id, name: name ?? this.name, layout: nextLayout, slots: List.unmodifiable(resized));
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'layout': layout.toJson(),
    'slots': slots,
  };

  static TriagePad? tryFromJson(Map<Object?, Object?> json) {
    final id = json['id'] as String?;
    if (id == null || id.isEmpty) return null;
    final layout = json['layout'] is Map ? TriagePadLayout.tryFromJson(json['layout'] as Map<Object?, Object?>) : const TriagePadLayout();
    final rawSlots = json['slots'];
    final slots = rawSlots is Iterable ? rawSlots.whereType<String>().toList(growable: false) : <String>[];
    // A pad from the first manual prototype has `buttons` and no slots; the
    // three seeded buckets are a better start than an empty wheel.
    final source = slots.isEmpty ? List<String>.from(defaultSeedPresetIds) : slots;
    final resized = List<String>.filled(layout.slotCount, '');
    for (var index = 0; index < resized.length && index < source.length; index++) {
      resized[index] = source[index];
    }
    return TriagePad(
      id: id,
      name: json['name'] as String? ?? '',
      layout: layout,
      slots: List.unmodifiable(resized),
    );
  }

  @override
  List<Object?> get props => [id, name, layout, slots];
}
