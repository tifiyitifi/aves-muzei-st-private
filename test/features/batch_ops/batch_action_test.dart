import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_job.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BatchAction', () {
    test('round-trips a filter action through JSON', () {
      final action = BatchActions.filter('Vintage', intensity: 0.5);
      final restored = BatchAction.tryFromJson(action.toJson());

      expect(restored, isNotNull);
      expect(restored!.kind, BatchToolKind.filter);
      expect(restored.settings['name'], 'Vintage');
      expect(restored.settings['intensity'], 0.5);
      expect(restored.enabled, isTrue);
    });

    test('keeps the disabled flag through JSON', () {
      final action = BatchActions.rotate(angle: 180).copyWith(enabled: false);
      final restored = BatchAction.tryFromJson(action.toJson());

      expect(restored, isNotNull);
      expect(restored!.enabled, isFalse);
      expect(restored.kind, BatchToolKind.rotate);
    });

    test('ignores an unknown action kind', () {
      expect(BatchAction.tryFromJson({'kind': 'nope', 'settings': {}}), isNull);
    });

    test('tool spec uses the native tool id', () {
      expect(BatchActions.rotate(angle: 180).toToolSpec(), {
        'id': 'refra.rotate',
        'settings': {'angle': 180.0},
      });
    });

    test('footer defaults to the automatic file name', () {
      final action = BatchActions.footer();
      expect(action.kind, BatchToolKind.footer);
      expect(action.settings.containsKey('text'), isFalse);
      expect(action.settings['bandPercent'], 8);
      expect(action.settings['edge'], 'bottom');
      expect(action.settings['rotation'], 'clockwise');
    });

    test('a side band defaults to the matching rotation', () {
      expect(BatchActions.footer(edge: BandEdge.left).settings['rotation'], 'counterclockwise');
      expect(BatchActions.footer(edge: BandEdge.right).settings['rotation'], 'clockwise');
      expect(BatchActions.footer(edge: BandEdge.left, rotation: BandRotation.clockwise).settings['rotation'], 'clockwise');
    });

    test('old edge and atTop settings still parse', () {
      expect(BandEdge.parse(null, atTop: true), BandEdge.top);
      expect(BandEdge.parse(null), BandEdge.bottom);
      expect(BandEdge.parseEdges('both'), {BandEdge.top, BandEdge.bottom});
      expect(BandEdge.parseEdges(['left', 'right']), {BandEdge.left, BandEdge.right});
      expect(BandEdge.parseEdges(<String>[]), isEmpty);
    });

    test('footer drops the extension unless it is asked for', () {
      expect(BatchActions.footer().settings['includeExtension'], isFalse);

      final restored = BatchAction.tryFromJson(BatchActions.footer(includeExtension: true).toJson());
      expect(restored, isNotNull);
      expect(restored!.settings['includeExtension'], isTrue);
    });

    test('footer trim defaults to per-image detection', () {
      final action = BatchActions.footerTrim();
      expect(action.kind, BatchToolKind.footerTrim);
      expect(action.settings['edges'], ['bottom']);
      expect(action.settings['autoDetect'], isTrue);
      expect(action.settings['tolerancePercent'], 8);
      expect(action.settings['maxLabelLinePercent'], 10);
      expect(action.toToolSpec()['id'], 'decorate.footer.trim');
    });

    test('footer trim keeps a custom label line height', () {
      final restored = BatchAction.tryFromJson(BatchActions.footerTrim(maxLabelLinePercent: 18).toJson());
      expect(restored, isNotNull);
      expect(restored!.settings['maxLabelLinePercent'], 18);
    });

    test('file and metadata actions run in Dart, pixel tools stay native', () {
      final move = BatchActions.moveTo('Pictures/aves_batch_results/1');
      expect(move.kind, BatchToolKind.fileMove);
      expect(move.stage, BatchActionStage.placement);
      expect(move.runsInDart, isTrue);

      final copy = BatchActions.copyTo('Pictures/trips');
      expect(copy.stage, BatchActionStage.placement);
      expect(copy.runsInDart, isTrue);

      final trash = BatchActions.trash();
      expect(trash.stage, BatchActionStage.trash);
      expect(trash.runsInDart, isTrue);

      expect(BatchActions.addTag('Trip').stage, BatchActionStage.metadata);
      expect(BatchActions.setRating(4).stage, BatchActionStage.metadata);
      expect(BatchActions.setFavourite(false).stage, BatchActionStage.metadata);
      expect(BatchActions.rotate().runsInDart, isFalse);
    });

    test('only a writing tool puts a file in the run output folder', () {
      expect(BatchActions.rotate().producesRunOutput, isTrue);
      expect(BatchActions.refreshTime().producesRunOutput, isTrue);
      expect(BatchActions.convert().producesRunOutput, isTrue);
      expect(BatchActions.footer().producesRunOutput, isTrue);

      expect(BatchActions.copyName().producesRunOutput, isFalse);
      expect(BatchActions.moveTo('Pictures/trips').producesRunOutput, isFalse);
      expect(BatchActions.copyTo('Pictures/trips').producesRunOutput, isFalse);
      expect(BatchActions.trash().producesRunOutput, isFalse);
      expect(BatchActions.addTag('Trip').producesRunOutput, isFalse);
      expect(BatchActions.setRating(4).producesRunOutput, isFalse);
      expect(BatchActions.setFavourite(true).producesRunOutput, isFalse);
      expect(BatchActions.refreshSourceTime().producesRunOutput, isFalse);
    });

    test('the source-time action runs in metadata and writes no output', () {
      final action = BatchActions.refreshSourceTime();

      expect(action.stage, BatchActionStage.metadata);
      expect(action.runsInDart, isTrue);
      expect(action.producesRunOutput, isFalse);
    });

    test('a file or tag action is not configured until its target is chosen', () {
      expect(BatchActions.moveTo('').isConfigured, isFalse);
      expect(BatchActions.copyTo('   ').isConfigured, isFalse);
      expect(BatchActions.addTag('').isConfigured, isFalse);
      expect(BatchActions.moveTo('Pictures/aves_batch_results/1').isConfigured, isTrue);
      expect(BatchActions.addTag('Trip').isConfigured, isTrue);
      expect(BatchActions.trash().isConfigured, isTrue);
    });

    test('copy-name tool copies the source stem by default', () {
      final action = BatchActions.copyName();
      expect(action.kind, BatchToolKind.copyName);
      expect(action.stage, BatchActionStage.clipboard);
      expect(action.runsInDart, isTrue);
      expect(action.producesRunOutput, isFalse);
      expect(action.settings['includeExtension'], isFalse);
      expect(action.settings['blankLineBetween'], isTrue);
      expect(action.toToolSpec()['id'], 'file.copyName');

      final restored = BatchAction.tryFromJson(BatchActions.copyName(includeExtension: true).toJson());
      expect(restored, isNotNull);
      expect(restored!.settings['includeExtension'], isTrue);
    });
  });

  group('Action order', () {
    test('a downward drag inserts after the removed item', () {
      final items = ['a', 'b', 'c'];
      reorderBatchItems(items, 0, 2);
      expect(items, ['b', 'c', 'a']);
    });

    test('an upward drag inserts at the target index', () {
      final items = ['a', 'b', 'c'];
      reorderBatchItems(items, 2, 0);
      expect(items, ['c', 'a', 'b']);
    });
  });

  group('BatchJob', () {
    test('drops disabled actions from the native job', () {
      final job = BatchJob(
        jobId: 'job',
        items: const [
          BatchItem(entryId: 1, uri: 'content://media/1', displayName: 'IMG_0001.jpg'),
        ],
        actions: [
          BatchActions.filter('Vintage'),
          BatchActions.footer().copyWith(enabled: false),
        ],
      );

      final tools = job.toMap()['tools'] as List;
      expect(tools, hasLength(1));
      expect((tools.single as Map)['id'], 'refra.filter');
    });

    test('never sends a Dart action to the native tool registry', () {
      final job = BatchJob(
        jobId: 'job',
        items: const [
          BatchItem(entryId: 1, uri: 'content://media/1', displayName: 'IMG_0001.jpg'),
        ],
        actions: [
          BatchActions.rotate(),
          BatchActions.copyName(),
          BatchActions.moveTo('Pictures/aves_batch_results/1'),
          BatchActions.addTag('Trip'),
        ],
      );

      final tools = job.toMap()['tools'] as List;
      expect(tools, hasLength(1));
      expect((tools.single as Map)['id'], 'refra.rotate');
    });

    test('a copy-name-only chain sends no native tool', () {
      final job = BatchJob(
        jobId: 'job',
        items: const [
          BatchItem(entryId: 1, uri: 'content://media/1', displayName: 'IMG_0001.jpg'),
        ],
        actions: [BatchActions.copyName()],
      );

      expect(job.toMap()['tools'], isEmpty);
    });

    test('sends the default output folder', () {
      const output = BatchOutput();
      expect(output.relativePath, 'Pictures/aves_batch_results');
      expect(output.namePattern, '{name}');
      expect(output.format, 'keep');
    });

    test('normalizes a legacy copy action into the output action', () {
      final chain = normalizeBatchActions([BatchActions.rotate(), BatchActions.copyTo('Pictures/Export')]);

      expect(chain.where((action) => action.isOutput), hasLength(1));
      final output = chain.singleWhere((action) => action.isOutput);
      expect(output.outputMode, BatchOutputMode.albumCopy);
      expect(output.outputRelativePath, 'Pictures/Export');
      expect(chain.any((action) => action.kind == BatchToolKind.fileCopy), isFalse);
    });

    test('a legacy move becomes a move output', () {
      final output = normalizeBatchActions([BatchActions.moveTo('Pictures/Target')]).single;
      expect(output.outputMode, BatchOutputMode.albumMove);
    });

    test('the output action is a Dart action and no native tool', () {
      final output = BatchActions.outputSink('share');
      expect(output.stage, BatchActionStage.output);
      expect(output.runsInDart, isTrue);
      expect(output.producesRunOutput, isFalse);

      final job = BatchJob(
        jobId: 'job',
        items: const [BatchItem(entryId: 1, uri: 'content://media/1', displayName: 'a.jpg')],
        actions: [output],
      );
      expect(job.toMap()['tools'], isEmpty);
    });

    test('an album output keeps the source time unless asked for the run time', () {
      expect(BatchActions.outputAlbumCopy('Pictures/Archive').outputUsesRunTime, isFalse);
      expect(BatchActions.outputAlbumCopy('Pictures/Archive', useRunTime: true).outputUsesRunTime, isTrue);
      expect(BatchActions.outputAlbumMove('Pictures/Archive').outputUsesRunTime, isFalse);
    });
  });
}
