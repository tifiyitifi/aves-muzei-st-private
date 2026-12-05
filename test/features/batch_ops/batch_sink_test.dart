import 'package:aves/features/batch_ops/model/batch_job.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/services/batch_cleanup_service.dart';
import 'package:aves/features/batch_ops/services/batch_sink_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// A sink is a named output with a policy: the folder and the name pattern are
/// its identity, the retention and the output time are its rules.
void main() {
  group('BatchSink', () {
    test('the seeds name the four outputs and their policies', () {
      final seeds = {for (final sink in BatchSink.seeds()) sink.id: sink};

      expect(seeds.keys, containsAll([BatchSink.resultsId, BatchSink.shareId, BatchSink.wallpaperId, BatchSink.noneId]));
      expect(seeds[BatchSink.resultsId]!.hasRetention, isFalse);
      expect(seeds[BatchSink.shareId]!.retentionDays, BatchSink.defaultRetentionDays);
      expect(seeds[BatchSink.shareId]!.capacity, BatchSink.defaultCapacity);
      expect(seeds[BatchSink.wallpaperId]!.retentionDays, BatchSink.defaultRetentionDays);
      expect(seeds[BatchSink.noneId]!.relativePath, isEmpty);
      expect(seeds[BatchSink.noneId]!.isNone, isTrue);
    });

    test('a temporary sink is actionable=false and a record sink is actionable=true', () {
      final seeds = {for (final sink in BatchSink.seeds()) sink.id: sink};

      expect(seeds[BatchSink.resultsId]!.isTemporary, isFalse);
      expect(seeds[BatchSink.resultsId]!.isActionable, isTrue);
      expect(seeds[BatchSink.shareId]!.isTemporary, isTrue);
      expect(seeds[BatchSink.shareId]!.isActionable, isFalse);
      expect(seeds[BatchSink.noneId]!.isActionable, isFalse);
    });

    test('an unknown stored output time falls back to now', () {
      expect(BatchOutputTime.parse('sourceModified'), BatchOutputTime.sourceModified);
      expect(BatchOutputTime.parse('not-a-time'), BatchOutputTime.now);
      expect(BatchOutputTime.parse(null), BatchOutputTime.now);
    });

    test('an output built from a sink carries its folder, name and time policy', () {
      final sink = BatchSink(
        id: 'custom',
        relativePath: 'Pictures/exports',
        namePattern: '{name}_{date}',
        outputTime: BatchOutputTime.sourceModified,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );

      final output = BatchOutput.fromSink(sink);

      expect(output.relativePath, 'Pictures/exports');
      expect(output.namePattern, '{name}_{date}');
      expect(output.sinkId, 'custom');
      expect(output.outputTime, BatchOutputTime.sourceModified);
    });

    test('the default kind of an entry point is its seed', () {
      expect(BatchSink.defaultIdForKind('share'), BatchSink.shareId);
      expect(BatchSink.defaultIdForKind('groupedWallpaper'), BatchSink.wallpaperId);
      expect(BatchSink.defaultIdForKind('triage'), BatchSink.noneId);
      expect(BatchSink.defaultIdForKind('batch'), BatchSink.resultsId);
    });
  });

  group('sink path gate', () {
    test('separators and case do not change containment', () {
      expect(BatchSinkService.isUnderDirectory(r'C:\work\library\Share\a.jpg', 'C:/work/library/share'), isTrue);
      expect(BatchSinkService.isUnderDirectory('/storage/emulated/0/Pictures/aves_copied_to_share/a.jpg', '/storage/emulated/0/Pictures/aves_copied_to_share'), isTrue);
    });

    test('an empty directory or a sibling prefix matches nothing', () {
      expect(BatchSinkService.isUnderDirectory('/a/b.jpg', ''), isFalse);
      expect(BatchSinkService.isUnderDirectory('/photos-other/a.jpg', '/photos'), isFalse);
    });

    test('only a direct child of the sink folder is its own result', () {
      const directory = '/storage/emulated/0/Pictures/aves_copied_to_share';
      final direct = _result('/storage/emulated/0/Pictures/aves_copied_to_share/a.jpg');
      final nested = _result('/storage/emulated/0/Pictures/aves_copied_to_share/keep/a.jpg');
      final outside = _result('/storage/emulated/0/DCIM/a.jpg');

      expect(BatchCleanupService.ownsResult(direct, directory), isTrue);
      expect(BatchCleanupService.ownsResult(nested, directory), isFalse);
      expect(BatchCleanupService.ownsResult(outside, directory), isFalse);
    });
  });
}

BatchResult _result(String path) => BatchResult(
      id: 'r',
      jobId: 'j',
      sourceEntryId: 1,
      sourceUri: 'content://media/1',
      sourcePath: '',
      sourceDirectory: '',
      sourceName: 'a.jpg',
      resultUri: 'content://media/2',
      resultPath: path,
      resultFileName: 'a.jpg',
      resultMimeType: 'image/jpeg',
      resultSizeBytes: 1,
      actionsJson: '[]',
      createdAt: DateTime(2026),
      status: BatchResultStatus.pending,
    );