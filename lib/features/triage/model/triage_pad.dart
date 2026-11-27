import 'package:aves/features/triage/model/triage_action.dart';
import 'package:equatable/equatable.dart';

/// One configurable action button of a sorting pad.
///
/// [label] is optional: an empty label renders the action's own short name
/// (folder basename, tag, star count, ...), so a pad seeded before the app is
/// localized still reads correctly.
class TriageButton extends Equatable {
  final String id;
  final String label;
  final TriageAction action;

  const new({
    required this.id,
    required this.action,
    this.label = '',
  });

  static int _sequence = 0;

  static String newId() => 'b${DateTime.now().microsecondsSinceEpoch}_${_sequence++}';

  TriageButton copyWith({String? label, TriageAction? action}) => TriageButton(
    id: id,
    label: label ?? this.label,
    action: action ?? this.action,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'action': action.toJson(),
  };

  static TriageButton? tryFromJson(Map<Object?, Object?> json) {
    final id = json['id'] as String?;
    final rawAction = json['action'];
    if (id == null || id.isEmpty || rawAction is! Map) return null;
    final action = TriageAction.tryFromJson(rawAction);
    if (action == null) return null;
    return TriageButton(
      id: id,
      label: json['label'] as String? ?? '',
      action: action,
    );
  }

  @override
  List<Object?> get props => [id, label, action];
}

/// One skinnable button pad.
///
/// A pad is the user's set of decisions for one kind of sorting session (travel,
/// screenshots, downloads, ...). The session runs one pad; editing a pad never
/// touches the entries already sorted.
class TriagePad extends Equatable {
  final String id;
  final String name;
  final List<TriageButton> buttons;

  const new({
    required this.id,
    required this.buttons,
    this.name = '',
  });

  static int _sequence = 0;

  static String newId() => 'p${DateTime.now().microsecondsSinceEpoch}_${_sequence++}';

  TriagePad copyWith({String? name, List<TriageButton>? buttons}) => TriagePad(
    id: id,
    name: name ?? this.name,
    buttons: buttons ?? this.buttons,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'buttons': buttons.map((button) => button.toJson()).toList(growable: false),
  };

  static TriagePad? tryFromJson(Map<Object?, Object?> json) {
    final id = json['id'] as String?;
    if (id == null || id.isEmpty) return null;
    final rawButtons = json['buttons'];
    final buttons = <TriageButton>[];
    if (rawButtons is Iterable) {
      for (final raw in rawButtons) {
        if (raw is! Map) continue;
        final button = TriageButton.tryFromJson(raw);
        if (button != null) buttons.add(button);
      }
    }
    return TriagePad(
      id: id,
      name: json['name'] as String? ?? '',
      buttons: List.unmodifiable(buttons),
    );
  }

  @override
  List<Object?> get props => [id, name, buttons];
}
