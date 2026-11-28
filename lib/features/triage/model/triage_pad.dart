import 'package:aves/features/triage/model/triage_layout.dart';
import 'package:equatable/equatable.dart';

/// One triage wheel: a layout plus one batch preset per slot.
///
/// A slot stores a preset id, not a copied action chain: editing the preset in
/// Batch settings changes every button bound to it. An empty string is a
/// deliberate empty slot. [advance] is parallel to [slots]: a false value keeps
/// the wheel on the entry after that button runs, a true value lets the wheel
/// move on.
class TriagePad extends Equatable {
  static const List<String> defaultSeedPresetIds = ['triage-1', 'triage-2', 'triage-3'];

  final String id;
  final String name;
  final TriagePadLayout layout;

  /// Flat slot list, in ring order.
  final List<String> slots;

  /// Per-button advance flags, aligned with [slots].
  ///
  /// An empty list is the legacy shape and means every button advances. The
  /// stored JSON always carries the full list, so a saved all-true pad can never
  /// be mistaken for a pad from before per-button advance.
  final List<bool> advance;

  const new({
    required this.id,
    required this.layout,
    required this.slots,
    this.name = '',
    this.advance = const [],
  });

  static int _sequence = 0;

  static String newId() => 'p${DateTime.now().microsecondsSinceEpoch}_${_sequence++}';

  int get buttonCount => slots.where((slot) => slot.isNotEmpty).length;

  /// Whether the button at [index] advances after it runs.
  bool advancesAt(int index) => index >= 0 && index < advance.length ? advance[index] : true;

  /// The flags aligned with [slots].
  ///
  /// This is also what equality and JSON use, so an omitted list and an explicit
  /// all-true list mean the same pad.
  List<bool> get advanceFlags => List<bool>.generate(slots.length, advancesAt);

  /// Whether any bound button stays on the entry.
  ///
  /// That is the condition for the wheel to offer a Next control; an empty slot
  /// never asks for one.
  bool get hasStayButton {
    for (var index = 0; index < slots.length; index++) {
      if (slots[index].isNotEmpty && !advancesAt(index)) return true;
    }
    return false;
  }

  /// Keeps the bound presets and their advance flags when the shape of the wheel
  /// changes.
  ///
  /// The resize is per ring: changing how many buttons a ring holds never
  /// shifts the bindings or the flags of another ring. A dropped ring takes its
  /// own slots and flags with it.
  TriagePad copyWith({String? name, TriagePadLayout? layout, List<String>? slots}) {
    final nextLayout = layout ?? this.layout;
    final sourceSlots = slots ?? this.slots;
    final sourceAdvance = advance;
    final fromOffsets = this.layout.ringOffsets;
    final resizedSlots = <String>[];
    final resizedAdvance = <bool>[];
    for (var ring = 0; ring < nextLayout.rings; ring++) {
      final fromCount = ring < this.layout.rings ? this.layout.ringSlots[ring] : 0;
      final fromStart = ring < fromOffsets.length ? fromOffsets[ring] : sourceSlots.length;
      for (var index = 0; index < nextLayout.ringSlots[ring]; index++) {
        final sourceIndex = fromStart + index;
        final kept = index < fromCount && sourceIndex < sourceSlots.length;
        resizedSlots.add(kept ? sourceSlots[sourceIndex] : '');
        resizedAdvance.add(kept && sourceIndex < sourceAdvance.length ? sourceAdvance[sourceIndex] : true);
      }
    }
    return TriagePad(
      id: id,
      name: name ?? this.name,
      layout: nextLayout,
      slots: List.unmodifiable(resizedSlots),
      advance: List.unmodifiable(resizedAdvance),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'layout': layout.toJson(),
    'slots': slots,
    // Always written: a missing list means "from before per-button advance" and
    // takes the legacy global value, while an explicit list is the user's
    // per-button choice.
    'advance': advanceFlags,
  };

  static TriagePad? tryFromJson(Map<Object?, Object?> json, {bool defaultAdvance = true}) {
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
    final hasAdvance = json.containsKey('advance');
    final rawAdvance = json['advance'];
    final advance = List<bool>.generate(layout.slotCount, (index) {
      if (!hasAdvance) return defaultAdvance;
      if (rawAdvance is Iterable && index < rawAdvance.length) {
        final value = rawAdvance.elementAt(index);
        return value is bool ? value : true;
      }
      return true;
    });
    return TriagePad(
      id: id,
      name: json['name'] as String? ?? '',
      layout: layout,
      slots: List.unmodifiable(resized),
      advance: List.unmodifiable(advance),
    );
  }

  @override
  List<Object?> get props => [id, name, layout, slots, advanceFlags];
}
