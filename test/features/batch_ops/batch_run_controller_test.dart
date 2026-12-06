import 'dart:async';

import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_issue.dart';
import 'package:aves/features/batch_ops/model/batch_job.dart';
import 'package:aves/features/batch_ops/model/batch_paths.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/services/batch_entry_actions.dart';
import 'package:aves/features/batch_ops/services/batch_result_recorder.dart';
import 'package:aves/features/batch_ops/services/batch_run_controller.dart';
import 'package:aves/features/batch_ops/services/batch_service.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/origins.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/services/media/media_fetch_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../common.dart';
import '../../fake/android_app_service.dart';
import '../../fake/media_fetch_service.dart';

/// The controller is the only place that decides what becomes a result row and
/// what reaches the native job. Both decisions are cheap to get wrong: a video
/// or RAW source would fail every item, and a row for a failed item would offer
/// actions on a file that does not exist.
void main() {
  setUpAll(() async {
    await setUpAllServices();
  });

  tearDownAll(() async {
    await tearDownAllServices();
  });

  late _FakeBatchService service;
  late _FakeRecorder recorder;
  late BatchRunController controller;

  setUp(() {
    service = _FakeBatchService();
    recorder = _FakeRecorder();
    controller = BatchRunController(service: service, recorder: recorder);
    (getIt<MediaFetchService>() as FakeMediaFetchService).entries = {};
    (appService as FakeAppService).reset();
  });

  tearDown(() async {
    controller.dispose();
    await service.close();
  });

  test('records only items the native side finished', () async {
    await controller.run(entries: {_entry(1, 'IMG_0001.jpg')}, actions: [BatchActions.rotate()]);

    service
      ..emit(const BatchEvent(type: BatchEventType.itemStarted, index: 0, entryId: 1))
      ..emit(const BatchEvent(type: BatchEventType.itemFailed, index: 0, entryId: 1, message: 'boom'))
      ..emit(const BatchEvent(type: BatchEventType.itemDone, index: 0, entryId: 1, uri: 'content://media/10', name: 'IMG_0001.jpg'))
      ..emit(const BatchEvent(type: BatchEventType.jobDone, done: 1, failed: 1));

    await controller.recordsSettled;

    expect(recorder.recorded, hasLength(1));
    expect(recorder.recorded.single.resultUri, 'content://media/10');
    expect(recorder.recorded.single.item.uri, 'content://media/1');
    expect(controller.done, 1);
    expect(controller.failed, 1);
  });

  test('a mixed pixel-and-trash chain trashes the source, not the result', () async {
    final source = _entry(1, 'IMG_0001.jpg');
    final result = _entry(10, 'IMG_0001.jpg');
    (getIt<MediaFetchService>() as FakeMediaFetchService).entries = {result};
    final actions = _FakeEntryActions();
    final mixed = BatchRunController(service: service, recorder: recorder, entryActions: actions);

    await mixed.run(entries: {source}, actions: [BatchActions.rotate(), BatchActions.trash()]);
    service
      ..emit(const BatchEvent(type: BatchEventType.itemDone, index: 0, entryId: 1, uri: 'content://media/10', name: 'IMG_0001.jpg'))
      ..emit(const BatchEvent(type: BatchEventType.jobDone, done: 1));
    await mixed.recordsSettled;
    mixed.dispose();

    // The native result is the placement target; the trash stage still acts on
    // the original the user selected.
    expect(actions.entries.single?.uri, 'content://media/10');
    expect(actions.sources.single?.uri, 'content://media/1');
    expect(recorder.recorded.single.resultUri, 'content://media/10');
    expect(recorder.recorded.single.item.uri, 'content://media/1');
  });

  test('a share-target item reaches the recorder with the share output', () async {
    await controller.run(
      entries: {_entry(1, 'IMG_0001.jpg')},
      actions: [BatchActions.refreshTime()],
      output: const BatchOutput(relativePath: batchShareRelativeRoot, sinkId: BatchSink.shareId),
    );

    service
      ..emit(const BatchEvent(type: BatchEventType.itemDone, index: 0, entryId: 1, uri: 'content://media/10', name: 'IMG_0001_20260101.jpg'))
      ..emit(const BatchEvent(type: BatchEventType.jobDone, done: 1));

    await controller.recordsSettled;

    expect(recorder.recorded, hasLength(1));
    expect(recorder.recorded.single.outputRelativePath, batchShareRelativeRoot);
  });

  test('a skipped item is counted but never recorded', () async {
    await controller.run(entries: {_entry(1, 'IMG_0001.jpg')}, actions: [BatchActions.footerTrim()]);

    service
      ..emit(const BatchEvent(type: BatchEventType.itemSkipped, index: 0, entryId: 1, message: 'no footer band detected'))
      ..emit(const BatchEvent(type: BatchEventType.jobDone, done: 0, skipped: 1));

    await controller.settled;

    // A photo without a footer was not rewritten, so it has no result row and is
    // not an error either.
    expect(recorder.recorded, isEmpty);
    expect(controller.skipped, 1);
    expect(controller.done, 0);
    expect(controller.failed, 0);
    expect(controller.state, BatchRunState.done);
  });

  test('writes the finished names once after the whole chain', () async {
    await controller.run(entries: {_entry(1, 'IMG_0001.jpg'), _entry(2, 'IMG_0002.jpg')}, actions: [BatchActions.rotate(), BatchActions.copyName()]);

    service
      ..emit(const BatchEvent(type: BatchEventType.itemDone, index: 0, entryId: 1, uri: 'content://media/10'))
      ..emit(const BatchEvent(type: BatchEventType.itemDone, index: 1, entryId: 2, uri: 'content://media/20'))
      ..emit(const BatchEvent(type: BatchEventType.jobDone, done: 2));

    await controller.recordsSettled;
    await pumpEventQueue();

    expect((appService as FakeAppService).lastCopiedText, 'IMG_0001\n\nIMG_0002');
    expect(controller.copiedNames, 2);
  });

  test('a copy-name-only chain with no sink runs no native job and records no result', () async {
    await controller.run(
      entries: {_entry(1, 'IMG_0001.jpg'), _entry(2, 'IMG_0002.jpg')},
      actions: [BatchActions.copyName()],
      output: const BatchOutput(sinkId: BatchSink.noneId),
    );

    // The names are display text, not photos: with no output sink nothing is
    // copied and no result row is written.
    expect(service.job, isNull);
    expect(recorder.recorded, isEmpty);
    expect(controller.state, BatchRunState.done);
    expect(controller.done, 2);
    expect(controller.copiedNames, 2);
    expect((appService as FakeAppService).lastCopiedText, 'IMG_0001\n\nIMG_0002');
  });

  test('a copy-name-only chain writes no file even with a sink', () async {
    await controller.run(entries: {_entry(1, 'IMG_0001.jpg')}, actions: [BatchActions.copyName()]);

    await pumpEventQueue();

    // The clipboard is a run-level effect: it needs no output file.
    expect(service.job, isNull);
    expect(recorder.recorded, isEmpty);
    expect(controller.copiedNames, 1);
  });

  test('a copy-name-only chain in a share sink still copies', () async {
    await controller.run(
      entries: {_entry(1, 'IMG_0001.jpg')},
      actions: [BatchActions.copyName()],
      output: const BatchOutput(relativePath: batchShareRelativeRoot, sinkId: BatchSink.shareId),
    );

    expect(service.job, isNotNull);
  });

  test('an empty chain with a sink asks the native job to copy', () async {
    await controller.run(
      entries: {_entry(1, 'IMG_0001.jpg')},
      actions: const [],
      output: const BatchOutput(relativePath: batchShareRelativeRoot, sinkId: BatchSink.shareId),
    );

    expect(service.job, isNotNull);
  });

  test('a pixel action with the none sink fails without writing', () async {
    await controller.run(
      entries: {_entry(1, 'IMG_0001.jpg')},
      actions: [BatchActions.rotate()],
      output: const BatchOutput(sinkId: BatchSink.noneId),
    );

    expect(service.job, isNull);
    expect(controller.state, BatchRunState.failed);
    expect(controller.error, 'needs-sink');
  });

  test('a pixel action with a move output fails without writing', () async {
    await controller.run(
      entries: {_entry(1, 'IMG_0001.jpg')},
      actions: [BatchActions.rotate(), BatchActions.outputAlbumMove('Pictures/Target')],
      output: BatchOutput.fromOutputAction(BatchActions.outputAlbumMove('Pictures/Target'), sink: BatchSink.none()),
    );

    expect(service.job, isNull);
    expect(controller.state, BatchRunState.failed);
    expect(controller.error, 'move-with-process');
  });

  test('copy-name can pack the names one per line', () async {
    await controller.run(
      entries: {_entry(1, 'IMG_0001.jpg'), _entry(2, 'IMG_0002.jpg')},
      actions: [BatchActions.copyName(blankLineBetween: false)],
      output: const BatchOutput(sinkId: BatchSink.noneId),
    );

    await pumpEventQueue();

    expect((appService as FakeAppService).lastCopiedText, 'IMG_0001\nIMG_0002');
  });

  test('a skipped item keeps its reason for the report', () async {
    await controller.run(entries: {_entry(1, 'IMG_0001.jpg')}, actions: [BatchActions.footerTrim()]);

    service
      ..emit(const BatchEvent(type: BatchEventType.itemSkipped, index: 0, entryId: 1, message: 'no-footer-band'))
      ..emit(const BatchEvent(type: BatchEventType.jobDone, done: 0, skipped: 1));

    await controller.settled;

    expect(controller.issues, hasLength(1));
    final issue = controller.issues.single;
    expect(issue.index, 0);
    expect(issue.name, 'IMG_0001.jpg');
    expect(issue.kind, BatchIssueKind.skipped);
    expect(issue.reason, 'no-footer-band');
  });

  test('a failed item keeps its reason for the report', () async {
    await controller.run(entries: {_entry(1, 'IMG_0001.jpg'), _entry(2, 'IMG_0002.jpg')}, actions: [BatchActions.rotate()]);

    service
      ..emit(const BatchEvent(type: BatchEventType.itemFailed, index: 0, entryId: 1, message: 'decode-failed'))
      ..emit(const BatchEvent(type: BatchEventType.itemSkipped, index: 1, entryId: 2, message: 'no-footer-band'))
      ..emit(const BatchEvent(type: BatchEventType.jobDone, done: 0, failed: 1, skipped: 1));

    await controller.settled;

    expect(controller.issues.map((issue) => issue.kind), [BatchIssueKind.failed, BatchIssueKind.skipped]);
    expect(controller.issues.first.reason, 'decode-failed');
  });

  test('a Dart-stage failure reports its own reason', () async {
    final actions = _FakeEntryActions()..failures = {'content://media/2'};
    final mixed = BatchRunController(service: service, recorder: recorder, entryActions: actions);
    await mixed.run(
      entries: {_entry(1, 'IMG_0001.jpg'), _entry(2, 'IMG_0002.jpg')},
      actions: [BatchActions.copyName(), BatchActions.addTag('keep')],
    );
    mixed.dispose();

    expect(mixed.issues, hasLength(1));
    final issue = mixed.issues.single;
    expect(issue.kind, BatchIssueKind.failed);
    expect(issue.name, 'IMG_0002.jpg');
    expect(issue.reason, 'metadata');
  });

  test('a Dart-stage failure keeps its name off the clipboard', () async {
    final actions = _FakeEntryActions()..failures = {'content://media/2'};
    final mixed = BatchRunController(service: service, recorder: recorder, entryActions: actions);
    await mixed.run(
      entries: {_entry(1, 'IMG_0001.jpg'), _entry(2, 'IMG_0002.jpg')},
      actions: [BatchActions.copyName(), BatchActions.addTag('keep')],
    );
    mixed.dispose();

    // The first item finished the whole chain; the second one failed its tag
    // write, so only the first name may reach the clipboard.
    expect((appService as FakeAppService).lastCopiedText, 'IMG_0001');
    expect(mixed.copiedNames, 1);
    expect(mixed.failed, 1);
  });

  test('an all-failed run leaves the clipboard untouched', () async {
    final actions = _FakeEntryActions()..failures = {'content://media/1'};
    final mixed = BatchRunController(service: service, recorder: recorder, entryActions: actions);
    await mixed.run(entries: {_entry(1, 'IMG_0001.jpg')}, actions: [BatchActions.copyName(), BatchActions.addTag('keep')]);
    mixed.dispose();

    expect((appService as FakeAppService).lastCopiedText, isNull);
    expect(mixed.copiedNames, 0);
  });

  test('runs only on standard images, skipping videos and RAW', () async {
    final entries = {
      _entry(1, 'IMG_0001.jpg'),
      _entry(2, 'clip.mp4', mimeType: 'video/mp4'),
      _entry(3, 'IMG_0002.dng', mimeType: 'image/dng'),
    };

    await controller.run(entries: entries, actions: [BatchActions.rotate()]);

    expect(service.job, isNotNull);
    expect(service.job!.items, hasLength(1));
    expect(service.job!.items.single.uri, 'content://media/1');
    expect(controller.total, 1);
  });

  test('a failing recorder does not fail the run', () async {
    recorder.failures = 1;
    await controller.run(entries: {_entry(1, 'IMG_0001.jpg')}, actions: [BatchActions.rotate()]);

    service
      ..emit(const BatchEvent(type: BatchEventType.itemDone, index: 0, entryId: 1, uri: 'content://media/10', name: 'IMG_0001.jpg'))
      ..emit(const BatchEvent(type: BatchEventType.jobDone, done: 1));

    await controller.recordsSettled;

    // The file is on disk whatever the table says, so the run still finished.
    expect(recorder.attempts, 1);
    expect(recorder.recorded, isEmpty);
    expect(controller.state, BatchRunState.done);
    expect(controller.error, isNull);
    expect(controller.done, 1);
  });

  test('settled only completes on the terminal event', () async {
    await controller.run(entries: {_entry(1, 'IMG_0001.jpg')}, actions: [BatchActions.rotate()]);
    var settled = false;
    final waiting = controller.settled.then((_) => settled = true);

    // `run` returns before the job does, so anything short of the terminal event
    // must not release a caller that is about to dispose the controller.
    await pumpEventQueue();
    expect(settled, isFalse);

    service.emit(const BatchEvent(type: BatchEventType.jobDone, done: 1));
    await waiting;
    expect(settled, isTrue);
  });

  test('settled completes after a stream error', () async {
    await controller.run(entries: {_entry(1, 'IMG_0001.jpg')}, actions: [BatchActions.rotate()]);

    service.emitError(StateError('channel closed'));

    await controller.settled;
    expect(controller.state, BatchRunState.failed);
    expect(controller.error, contains('channel closed'));
  });

  test('settled completes when nothing can run', () async {
    // A video-only selection never subscribes, so the terminal state has to be
    // reported by the failure path itself.
    await controller.run(entries: {_entry(2, 'clip.mp4', mimeType: 'video/mp4')}, actions: [BatchActions.rotate()]);

    await controller.settled;
    expect(controller.state, BatchRunState.failed);
    expect(controller.error, 'no-image');
  });

  test('waiting for settled still delivers the last record', () async {
    final hold = Completer<void>();
    recorder.hold = hold;
    await controller.run(entries: {_entry(1, 'IMG_0001.jpg')}, actions: [BatchActions.rotate()]);

    service
      ..emit(const BatchEvent(type: BatchEventType.itemDone, index: 0, entryId: 1, uri: 'content://media/10', name: 'IMG_0001.jpg'))
      ..emit(const BatchEvent(type: BatchEventType.jobDone, done: 1));

    // The native side can report the terminal event before the recorder has
    // written the last row: the caller must keep waiting for the queue.
    await controller.settled;
    expect(recorder.recorded, isEmpty);
    hold.complete();
    await controller.recordsSettled;
    expect(recorder.recorded, hasLength(1));
  });
}

AvesEntry _entry(int id, String name, {String mimeType = 'image/jpeg'}) {
  return AvesEntry(
    id: id,
    uri: 'content://media/$id',
    path: '/storage/emulated/0/DCIM/Camera/$name',
    contentId: id,
    pageId: null,
    mimeType: mimeType,
    width: 10,
    height: 20,
    rotationDegrees: 0,
    sizeBytes: 5,
    sourceTitle: name,
    dateAddedSecs: 1,
    dateModifiedMillis: 2,
    sourceDateTakenMillis: 3,
    durationMillis: 0,
    trashed: false,
    origin: EntryOrigins.mediaStoreContent,
  );
}

class _FakeBatchService extends Fake implements BatchService {
  final StreamController<BatchEvent> _events = StreamController<BatchEvent>(sync: true);

  BatchJob? job;

  @override
  Stream<BatchEvent> run(BatchJob job) {
    this.job = job;
    return _events.stream;
  }

  void emit(BatchEvent event) => _events.add(event);

  void emitError(Object error) => _events.addError(error);

  Future<void> close() async {
    // A single-subscription controller only finishes once a listener consumes
    // the done event. A run that never subscribed (no usable image) would leave
    // this future pending forever.
    if (!_events.hasListener) {
      unawaited(_events.close());
      return;
    }
    await _events.close();
  }

  @override
  Future<void> cancel(String jobId) async {}
}

class _FakeEntryActions extends Fake implements BatchEntryActionsService {
  final List<AvesEntry?> entries = [];
  final List<AvesEntry?> sources = [];

  /// Entries whose Dart stage must fail, to reproduce a native success that the
  /// rest of the chain cannot finish.
  Set<String> failures = {};

  @override
  Future<BatchEntryActionResult> apply({
    required AvesEntry entry,
    required Iterable<BatchAction> actions,
    AvesEntry? source,
    bool resultIsProduct = false,
  }) async {
    entries.add(entry);
    sources.add(source);
    if (failures.contains(entry.uri)) return const BatchEntryActionResult.failure(message: 'metadata');
    return BatchEntryActionResult(success: true, changed: true, entry: entry);
  }
}

class _FakeRecorder extends Fake implements BatchResultRecorder {
  final List<BatchRecordedItem> recorded = [];

  /// How many of the first attempts must throw, to prove the run survives them.
  int failures = 0;
  int attempts = 0;

  /// Blocks the recorder so a test can observe the queue before it drains.
  Completer<void>? hold;

  @override
  Future<void> record(BatchRecordedItem item) async {
    attempts++;
    if (attempts <= failures) throw StateError('recorder unavailable');
    if (hold != null) await hold!.future;
    recorded.add(item);
  }
}
