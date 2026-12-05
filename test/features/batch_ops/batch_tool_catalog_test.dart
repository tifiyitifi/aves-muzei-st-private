import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/view/batch_tool_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

/// The default chain order is a product choice, not an implementation detail: a
/// fresh install most often wants a fresh date or a filename band. The user can
/// drag any row afterwards, and that order is persisted separately.
void main() {
  test('the default order starts with the source time and the two footer tools', () {
    expect([for (final info in batchRunnableCatalog.take(3)) info.kind], [BatchToolKind.refreshSourceTime, BatchToolKind.footer, BatchToolKind.footerTrim]);
  });

  test('the legacy output-time tool is resolvable but not offered', () {
    expect(batchRunnableCatalog.map((info) => info.kind), isNot(contains(BatchToolKind.refreshTime)));
    expect(batchToolInfo(BatchToolKind.refreshTime).kind, BatchToolKind.refreshTime);
  });

  test('every runnable kind appears exactly once', () {
    final kinds = [for (final info in batchRunnableCatalog) info.kind];
    expect(kinds.toSet(), hasLength(kinds.length));
  });

  test('the copy-name tool follows the footer tools', () {
    final index = batchRunnableCatalog.indexWhere((info) => info.kind == BatchToolKind.copyName);
    expect(index, 3);
  });

  test('the file and metadata actions are runnable and follow the common tools', () {
    final kinds = [for (final info in batchRunnableCatalog) info.kind];
    for (final kind in [
      BatchToolKind.fileMove,
      BatchToolKind.fileCopy,
      BatchToolKind.fileTrash,
      BatchToolKind.tagAdd,
      BatchToolKind.tagRemove,
      BatchToolKind.rating,
      BatchToolKind.favourite,
    ]) {
      expect(kinds, contains(kind));
    }
    expect(kinds.indexOf(BatchToolKind.fileMove), greaterThan(kinds.indexOf(BatchToolKind.copyName)));
    expect(kinds.indexOf(BatchToolKind.favourite), greaterThan(kinds.indexOf(BatchToolKind.fileTrash)));
  });
}
