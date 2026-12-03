import 'package:aves/features/batch_ops/model/batch_paths.dart';
import 'package:aves/features/batch_ops/model/tool_album_pins.dart';
import 'package:aves/features/refra_edit/model/refra_edit_paths.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('default tool album pins', () {
    test('a fresh install pins the batch, share and edit folders', () {
      const root = '/storage/emulated/0';
      final pins = defaultToolAlbumPins('$root/');

      expect(
        pins.map((filter) => filter.album).toSet(),
        {
          '$root/$batchResultsRelativeRoot',
          '$root/$batchShareRelativeRoot',
          '$root/$refraEditStagingRelativeRoot',
        },
      );
    });

    test('a stored pin list keeps the one-time results auto-pin', () {
      expect(shouldAutoPinResults(hasStoredPins: true, fromDefaults: false), isTrue);
    });

    test('the default pins never overrule an unpin', () {
      // The list started from the defaults, so the folder was already offered
      // and its removal must stick.
      expect(shouldAutoPinResults(hasStoredPins: true, fromDefaults: true), isFalse);
      // No stored list at all: the getter is already answering from the
      // defaults, so writing the results folder would freeze them.
      expect(shouldAutoPinResults(hasStoredPins: false, fromDefaults: false), isFalse);
    });
  });
}
