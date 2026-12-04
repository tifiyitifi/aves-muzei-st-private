import 'package:aves/features/batch_ops/model/batch_names.dart';
import 'package:flutter_test/flutter_test.dart';

/// The clipboard name rule is pure text, but it is easy to get wrong: a wrong
/// answer either leaves an extension on a copied stem or eats part of a name
/// that only contains a dot.
void main() {
  group('batchClipboardName', () {
    test('a known image extension is dropped from a copied name', () {
      expect(batchClipboardName('IMG_1234.jpg', includeExtension: false), 'IMG_1234');
      expect(batchClipboardName('IMG_1234.HEIC', includeExtension: false), 'IMG_1234');
      expect(batchClipboardName('IMG_1234.jpeg', includeExtension: false), 'IMG_1234');
    });

    test('a copied name keeps a dot that is not an image extension', () {
      expect(batchClipboardName('2024.05.vacation', includeExtension: false), '2024.05.vacation');
      expect(batchClipboardName('no-extension', includeExtension: false), 'no-extension');
      expect(batchClipboardName('photo.', includeExtension: false), 'photo.');
    });

    test('a copied name keeps the extension when the tool asks for it', () {
      expect(batchClipboardName('IMG_0001.jpg', includeExtension: true), 'IMG_0001.jpg');
      expect(batchClipboardName('2024.05.vacation', includeExtension: true), '2024.05.vacation');
    });
  });
}
