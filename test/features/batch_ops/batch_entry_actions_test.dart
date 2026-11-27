import 'package:aves/features/batch_ops/model/batch_applied_change.dart';
import 'package:aves/features/batch_ops/services/batch_entry_actions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a source move is undone by moving it back', () {
    final change = placementChange(
      copy: false,
      resultIsProduct: false,
      newUri: 'content://media/10',
      previousDirectory: '/storage/emulated/0/DCIM/Camera',
    );

    expect(change, isNotNull);
    expect(change!.kind, BatchAppliedChangeKind.moveBack);
    expect(change.entryUri, 'content://media/10');
    expect(change.directory, '/storage/emulated/0/DCIM/Camera');
  });

  test('a copy is undone by deleting the copy', () {
    final change = placementChange(
      copy: true,
      resultIsProduct: false,
      newUri: 'content://media/11',
      previousDirectory: '/storage/emulated/0/DCIM/Camera',
    );

    expect(change, isNotNull);
    expect(change!.kind, BatchAppliedChangeKind.deleteFile);
    expect(change.uri, 'content://media/11');
  });

  test('a produced output that is then moved is undone by deleting the final file', () {
    final change = placementChange(
      copy: false,
      resultIsProduct: true,
      newUri: 'content://media/12',
      previousDirectory: '/storage/emulated/0/Pictures/aves_batch_results',
    );

    expect(change, isNotNull);
    expect(change!.kind, BatchAppliedChangeKind.deleteFile);
    expect(change.uri, 'content://media/12');
  });

  test('a move without a source directory has no inverse', () {
    final change = placementChange(
      copy: false,
      resultIsProduct: false,
      newUri: 'content://media/13',
      previousDirectory: null,
    );

    expect(change, isNull);
  });
}
