import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/origins.dart';
import 'package:aves/services/common/image_op_events.dart';
import 'package:aves/widgets/common/action_mixins/entry_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  AvesEntry entry(int id) => AvesEntry(
    id: id,
    uri: 'content://$id',
    path: '/album/$id.jpg',
    contentId: 100 + id,
    pageId: null,
    mimeType: 'image/jpeg',
    width: 1,
    height: 1,
    rotationDegrees: 0,
    sizeBytes: 1,
    sourceTitle: 'item$id',
    dateAddedSecs: 1,
    dateModifiedMillis: 1,
    sourceDateTakenMillis: 1,
    durationMillis: 0,
    trashed: false,
    origin: EntryOrigins.mediaStoreContent,
  );

  MoveOpEvent op(int id, {bool deleted = false}) => MoveOpEvent(
    success: true,
    skipped: false,
    uri: 'content://$id',
    newFields: const {},
    deleted: deleted,
  );

  test('a deleted op rides with the moved entries in the viewer notification', () {
    final entries = {entry(1), entry(2)};
    final removed = movedAndDeletedEntries(
      entries: entries,
      movedOps: [op(1)],
      deletedOps: [op(2, deleted: true)],
    );
    expect(removed.map((entry) => entry.id), {1, 2});
  });

  test('a deleted-only op is enough to drop an orphaned row', () {
    final removed = movedAndDeletedEntries(
      entries: {entry(1)},
      movedOps: const [],
      deletedOps: [op(1, deleted: true)],
    );
    expect(removed.map((entry) => entry.id), {1});
  });

  test('an op for an unknown uri adds nothing', () {
    final removed = movedAndDeletedEntries(
      entries: {entry(1)},
      movedOps: [op(2)],
      deletedOps: const [],
    );
    expect(removed, isEmpty);
  });
}
