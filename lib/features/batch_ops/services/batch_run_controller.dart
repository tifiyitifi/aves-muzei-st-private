import 'dart:async';

import 'package:aves/features/batch_ops/log.dart';
import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_job.dart';
import 'package:aves/features/batch_ops/services/batch_entry_actions.dart';
import 'package:aves/features/batch_ops/services/batch_result_recorder.dart';
import 'package:aves/features/batch_ops/services/batch_results_service.dart';
import 'package:aves/features/batch_ops/services/batch_service.dart';
import 'package:aves/features/batch_ops/services/batch_transfer_sync.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/props.dart';
import 'package:aves/services/common/services.dart';
import 'package:flutter/foundation.dart';

enum BatchRunState { idle, running, done, cancelled, failed }

/// Drives one batch job and exposes its progress to the UI.
///
/// The native side already isolates items, so the controller only mirrors the
/// counts and the last output. Cancellation is forwarded to the native job; the
/// items already written stay written. Every finished item is handed to a
/// [BatchResultRecorder], which is what makes the result actionable later.
class BatchRunController extends ChangeNotifier {
  final BatchService service;
  final BatchResultRecorder recorder;
  final BatchEntryActionsService entryActions;

  new({
    this.service = const BatchService(),
    this.recorder = batchResultsService,
    this.entryActions = const BatchEntryActionsService(),
  });

  BatchRunState _state = BatchRunState.idle;
  String? _jobId;
  StreamSubscription<BatchEvent>? _subscription;
  int _total = 0;
  int _done = 0;
  int _failed = 0;
  int _skipped = 0;
  int _dartFailed = 0;
  final Set<int> _dartFailedIndices = {};
  bool _cancelRequested = false;
  int _copiedNames = 0;
  final Map<int, String> _clipboardNames = {};
  bool _hasDartStage = false;
  String? _lastOutputUri;
  String? _error;

  List<BatchItem> _items = const [];
  List<BatchAction> _actions = const [];
  BatchOutput _output = const BatchOutput();
  Map<String, AvesEntry> _sourceByUri = const {};
  Future<void> _recordQueue = Future.value();
  final Completer<void> _settled = Completer<void>();

  BatchRunState get state => _state;
  int get total => _total;

  /// Items whose whole chain, including the Dart-side file/metadata stage,
  /// succeeded. A Dart failure moves one item from done to failed.
  int get done => (_done - _dartFailed).clamp(0, _total);
  int get failed => _failed + _dartFailed;
  int get skipped => _skipped;

  /// How many source names the run put on the clipboard, if the chain asked
  /// for them.
  int get copiedNames => _copiedNames;
  String? get lastOutputUri => _lastOutputUri;
  String? get error => _error;
  bool get isRunning => _state == BatchRunState.running;

  /// Completes when every finished item has been handed to the recorder.
  ///
  /// The native job can report `jobDone` before the last record is written, so a
  /// caller that navigates to the results page must await this first.
  Future<void> get recordsSettled => _recordQueue;

  /// Completes when the job reached a terminal state.
  ///
  /// [run] returns as soon as the stream is subscribed, so its future says
  /// nothing about the native job. A caller that is about to dispose the
  /// controller must await this instead: unsubscribing early leaves files on
  /// disk with no result row to act on.
  Future<void> get settled => _settled.future;

  Future<void> run({
    required Iterable<AvesEntry> entries,
    required List<BatchAction> actions,
    BatchOutput output = const BatchOutput(),
  }) async {
    if (isRunning) return;

    final images = entries.where((entry) => entry.isImage && !entry.isRaw).toList();
    if (images.isEmpty) {
      _state = BatchRunState.failed;
      _error = 'no-image';
      _completeSettled();
      notifyListeners();
      return;
    }

    _jobId = DateTime.now().microsecondsSinceEpoch.toString();
    _actions = actions;
    _output = output;
    _sourceByUri = {for (final entry in images) entry.uri: entry};
    _items = images.map((entry) {
      final path = entry.path;
      final displayName = path != null && path.isNotEmpty ? pContext.basename(path) : (entry.bestTitle ?? 'image');
      return BatchItem(entryId: entry.id, uri: entry.uri, displayName: displayName, mimeType: entry.mimeType);
    }).toList(growable: false);

    _total = _items.length;
    _done = 0;
    _failed = 0;
    _skipped = 0;
    _dartFailed = 0;
    _dartFailedIndices.clear();
    _cancelRequested = false;
    _copiedNames = 0;
    _clipboardNames.clear();
    _hasDartStage = actions.any((action) => action.enabled && action.runsInDart);
    _lastOutputUri = null;
    _error = null;
    _state = BatchRunState.running;
    notifyListeners();

    // A chain with no pixel tool needs no native job at all. Running it directly
    // is what makes "move", "copy", "trash" and metadata presets cheap: the file
    // is not copied into the results folder first.
    if (!actions.any((action) => action.enabled && !action.runsInDart)) {
      await _runDartOnly(images, actions);
      return;
    }

    final job = BatchJob(jobId: _jobId!, items: _items, actions: actions, output: output);
    try {
      _subscription = service.run(job).listen(
        _onEvent,
        onError: (Object error, StackTrace stack) {
          batchLog.e('batch job ${job.jobId} failed', error, stack);
          _error = error.toString();
          _finish(BatchRunState.failed);
        },
        onDone: () {
          if (_state == BatchRunState.running) _finish(BatchRunState.done);
        },
        cancelOnError: true,
      );
    } catch (error, stack) {
      // A channel that refuses the request never emits, so the stream alone
      // cannot settle the run.
      batchLog.e('batch job ${job.jobId} could not start', error, stack);
      _error = error.toString();
      _finish(BatchRunState.failed);
    }
  }

  /// Applies a chain made only of Dart actions, one entry at a time.
  ///
  /// The progress stream is not involved, so the controller still has to settle
  /// itself: the progress dialog and the caller await [settled].
  Future<void> _runDartOnly(List<AvesEntry> images, List<BatchAction> actions) async {
    try {
      for (final entry in images) {
        if (_cancelRequested) break;
        final result = await entryActions.apply(entry: entry, actions: actions);
        if (_cancelRequested) break;
        if (result.success) {
          _done++;
          _lastOutputUri = result.entry?.uri ?? entry.uri;
        } else {
          _failed++;
        }
        notifyListeners();
      }
      _finish(_cancelRequested ? BatchRunState.cancelled : BatchRunState.done);
    } catch (error, stack) {
      batchLog.e('dart-only batch run failed', error, stack);
      _error = error.toString();
      _finish(BatchRunState.failed);
    }
  }

  void cancel() {
    _cancelRequested = true;
    final jobId = _jobId;
    if (jobId != null && isRunning) {
      unawaited(service.cancel(jobId));
    }
  }

  void _onEvent(BatchEvent event) {
    switch (event.type) {
      case BatchEventType.jobStarted:
        _total = event.itemCount ?? _total;
      case BatchEventType.itemStarted:
      case BatchEventType.itemProgress:
        break;
      case BatchEventType.itemDone:
        _done++;
        _lastOutputUri = event.uri ?? _lastOutputUri;
        final index = event.index;
        final clipboardName = event.clipboardName;
        if (index != null && clipboardName != null) _clipboardNames[index] = clipboardName;
        _enqueueRecord(event);
      case BatchEventType.itemFailed:
        _failed++;
        batchLog.w('batch item ${event.index} failed: ${event.message}');
      case BatchEventType.itemSkipped:
        _skipped++;
        batchLog.i('batch item ${event.index} skipped: ${event.message}');
      case BatchEventType.jobDone:
        _done = event.done ?? _done;
        _failed = event.failed ?? _failed;
        _skipped = event.skipped ?? _skipped;
        _finish(event.cancelled ? BatchRunState.cancelled : BatchRunState.done);
        // The native engine reports a finished pixel job; the Dart stage of the
        // last item may still be queued. The clipboard write goes last so a
        // metadata or placement failure can drop its name.
        _enqueueClipboardWrite();
        return;
    }
    notifyListeners();
  }

  /// Applies the Dart stage of one finished item, then records it.
  ///
  /// The native engine wrote a result (or finished the source when the chain had
  /// no pixel tool); placement and metadata run here, in item order, so a move
  /// to another album cannot race the recorder and the recorded URI is the file
  /// the user actually has.
  void _enqueueRecord(BatchEvent event) {
    final jobId = _jobId;
    final index = event.index;
    final uri = event.uri;
    if (jobId == null || index == null || uri == null || index < 0 || index >= _items.length) return;
    _recordQueue = _recordQueue.then((_) => _applyDartAndRecord(jobId, index, event, uri));
  }

  Future<void> _applyDartAndRecord(String jobId, int index, BatchEvent event, String resultUri) async {
    // `itemDone.uri` is the result the native engine wrote, not the source it
    // read: the source map is keyed by the source URI, so look it up by the
    // item's own URI. Without this, a chain that combines a pixel tool with
    // `fileTrash` would pass a null source and trash the freshly written result.
    final source = _sourceByUri[_items[index].uri];
    var current = await resolveTransferredEntry(resultUri);
    final dartActions = _actions.where((action) => action.enabled && action.runsInDart).toList(growable: false);
    if (dartActions.isNotEmpty) {
      // A placement must act on the result; falling back to the source would
      // move the user's original when the result cannot be read back yet.
      final hasPlacement = dartActions.any((action) => action.stage == BatchActionStage.placement);
      final target = current ?? (hasPlacement ? null : source);
      if (target == null) {
        _dartFailed++;
        _dartFailedIndices.add(index);
        notifyListeners();
        return;
      }
      final outcome = await entryActions.apply(entry: target, actions: dartActions, source: source);
      if (!outcome.success) {
        _dartFailed++;
        _dartFailedIndices.add(index);
        notifyListeners();
        return;
      }
      current = outcome.entry ?? target;
      if (current.uri != resultUri) _lastOutputUri = current.uri;
    }

    // A copy leaves the processed result in the results folder and puts a second
    // file in the album. The row must point at the result: recording the copy
    // would leave the result unactionable, and the copy is outside the results
    // tree anyway.
    final copied = dartActions.any((action) => action.kind == BatchToolKind.fileCopy);
    final recorded = copied ? await resolveTransferredEntry(resultUri) : current;
    await _record(
      BatchRecordedItem(
        jobId: jobId,
        index: index,
        item: _items[index],
        actions: _actions,
        resultUri: recorded?.uri ?? resultUri,
        resultPath: recorded?.path ?? event.path,
        resultName: recorded?.bestTitle ?? event.name,
        resultSize: recorded?.sizeBytes ?? event.size,
        resultMimeType: recorded?.mimeType ?? event.mimeType,
        outputRelativePath: _output.relativePath,
      ),
    );
  }

  Future<void> _record(BatchRecordedItem recorded) async {
    try {
      await recorder.record(recorded);
    } catch (error, stack) {
      // A failed record must never fail the run: the file exists either way.
      batchLog.w('failed to record batch result ${recorded.resultUri}', error, stack);
    }
  }

  /// Writes the run's clipboard list once no later stage can fail an item.
  ///
  /// The native engine reports a name only for an item whose pixel pipeline
  /// finished; [index] still has to survive placement and metadata. A chain with
  /// no Dart stage has nothing left to fail, so it writes at `jobDone`; a mixed
  /// chain waits behind the record queue, which is what makes the failure set
  /// final. A failure contributes nothing, and an empty list leaves the previous
  /// clipboard content alone.
  void _enqueueClipboardWrite() {
    if (_clipboardNames.isEmpty) return;
    if (_hasDartStage) {
      _recordQueue = _recordQueue.then((_) => _writeClipboardNames());
    } else {
      unawaited(_writeClipboardNames());
    }
  }

  Future<void> _writeClipboardNames() async {
    final indices = _clipboardNames.keys.where((index) => !_dartFailedIndices.contains(index)).toList()..sort();
    final names = [for (final index in indices) _clipboardNames[index]!];
    if (names.isEmpty) {
      _copiedNames = 0;
      notifyListeners();
      return;
    }
    try {
      final copied = await appService.copyToClipboard(text: names.join('\n'));
      if (copied) _copiedNames = names.length;
    } catch (error, stack) {
      // The files are already written; a clipboard surface that refuses the
      // write must not turn the run into a failure.
      batchLog.w('failed to copy ${names.length} batch file names', error, stack);
    }
    notifyListeners();
  }

  void _finish(BatchRunState state) {
    if (_state != BatchRunState.running) return;
    _state = state;
    _completeSettled();
    notifyListeners();
  }

  void _completeSettled() {
    if (!_settled.isCompleted) _settled.complete();
  }

  @override
  void dispose() {
    // A disposed controller still has to release an awaiting caller: the job may
    // have been abandoned rather than finished.
    _completeSettled();
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
