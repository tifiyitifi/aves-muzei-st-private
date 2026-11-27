import 'dart:convert';

import 'package:aves/features/triage/model/triage_action.dart';
import 'package:aves/features/triage/model/triage_pad.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TriageAction', () {
    test('an action survives a JSON round trip', () {
      final actions = [
        TriageAction.moveTo('/storage/emulated/0/Pictures/Travel'),
        TriageAction.addTag('Travel'),
        TriageAction.removeTag('Travel'),
        TriageAction.setRating(5),
        TriageAction.setRating(null),
        TriageAction.setFavourite(true),
        TriageAction.setFavourite(false),
        TriageAction.deleteToBin(),
        TriageAction.keep(),
        TriageAction.skip(),
        TriageAction.restoreTags({'Travel', 'Family'}),
        TriageAction.restoreRating(3),
        TriageAction.restoreFavourite(true),
        TriageAction.restoreFromBin('/storage/emulated/0/DCIM/Camera'),
      ];

      for (final action in actions) {
        final decoded = TriageAction.tryFromJson(jsonDecode(jsonEncode(action.toJson())) as Map);
        expect(decoded, action, reason: action.kind.name);
      }
    });

    test('a tag step restores the previous tag set', () {
      final inverse = TriageAction.restoreTags({'a', 'b'});
      expect(inverse.kind, TriageActionKind.restoreTags);
      expect(inverse.tags, {'a', 'b'});
      expect(inverse.isInverse, isTrue);
      expect(inverse.isEntryAction, isFalse);
    });

    test('a move action points at its destination', () {
      final action = TriageAction.moveTo('/storage/emulated/0/Pictures/Travel');
      expect(action.kind, TriageActionKind.moveTo);
      expect(action.target, '/storage/emulated/0/Pictures/Travel');
      expect(action.isEntryAction, isTrue);
      expect(action.isInverse, isFalse);
    });

    test('an unknown action is rejected instead of becoming a guess', () {
      expect(TriageAction.tryFromJson({'kind': 'madeUp'}), isNull);
    });
  });

  group('TriagePad', () {
    test('a pad survives a JSON round trip', () {
      final pad = TriagePad(
        id: 'p1',
        name: 'Travel',
        buttons: [
          TriageButton(id: 'b1', action: TriageAction.moveTo('/storage/emulated/0/Pictures/Travel')),
          TriageButton(id: 'b2', label: 'Keep', action: TriageAction.keep()),
        ],
      );

      final decoded = TriagePad.tryFromJson(jsonDecode(jsonEncode(pad.toJson())) as Map);
      expect(decoded, pad);
    });

    test('a pad keeps button order', () {
      final pad = TriagePad(
        id: 'p1',
        buttons: [
          TriageButton(id: 'b1', action: TriageAction.moveTo('/a')),
          TriageButton(id: 'b2', action: TriageAction.addTag('x')),
          TriageButton(id: 'b3', action: TriageAction.keep()),
        ],
      );
      final decoded = TriagePad.tryFromJson(jsonDecode(jsonEncode(pad.toJson())) as Map);
      expect(decoded!.buttons.map((button) => button.id), ['b1', 'b2', 'b3']);
    });
  });
}
