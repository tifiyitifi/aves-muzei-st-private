import 'dart:async';

import 'package:aves/features/batch_ops/log.dart';
import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_issue.dart';
import 'package:aves/features/batch_ops/model/batch_job.dart';
import 'package:aves/features/batch_ops/model/batch_names.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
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
  final List<BatchIssue> _issues = [];
  bool _hasDartStage = false;
  bool _chainSettled = false;
  bool _disposed = false;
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

  /// The items the run failed or skipped, in run order.
  ///
  /// Only the report reads this: a skipped item records no result (RUN-17), and
  /// a failed item never wrote a file. Keeping the reason in memory is what
  /// lets the completion page name the file and say why, without a schema
  /// change for rows that do not exist.
  List<BatchIssue> get issues => List.unmodifiable(_issues);

  /// Whether the native job and the Dart stage that follows it have settled.
  ///
  /// A late placement or metadata failure changes [failed] after `jobDone`; the
  /// completion page waits for this flag before deciding whether it may
  /// auto-close, so the failure is not hidden by a dialog that vanished first.
  bool get chainSettled => _chainSettled;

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

    // A process tool needs somewhere to write. The run sheet refuses this, so
    // reaching it here means a caller bypassed the gate; fail loudly rather than
    // report items as done without a result.
    final hasProcess = actions.any((action) => action.enabled && action.producesRunOutput);
    final mode = output.mode;
    if (hasProcess && (mode == BatchOutputMode.none || output.sinkId == BatchSink.noneId)) {
      _state = BatchRunState.failed;
      _error = 'needs-sink';
      _completeSettled();
      notifyListeners();
      return;
    }
    // Moving a processed result would have to decide whether the source is
    // replaced or kept; the product does not offer that combination.
    if (hasProcess && mode == BatchOutputMode.albumMove) {
      _state = BatchRunState.failed;
      _error = 'move-with-process';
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
      return BatchItem(
        entryId: entry.id,
        uri: entry.uri,
        displayName: displayName,
        mimeType: entry.mimeType,
        dateModifiedMillis: entry.dateModifiedMillis,
      );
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
    _issues.clear();
    _hasDartStage = actions.any((action) => action.enabled && action.runsInDart);
    _chainSettled = false;
    _lastOutputUri = null;
    _error = null;
    _state = BatchRunState.running;
    notifyListeners();

    // A non-`none` sink copies when the chain either writes pixels or does no
    // per-item work beyond the run-level clipboard: "copy with fresh dates" is an
    // empty chain, and "copy the names" still needs the copy. A metadata- or
    // move-only chain keeps acting on the source, so a tag preset does not
    // silently start duplicating photos when the sink changes. An explicit
    // Output action is a request of its own: it copies even without a pixel
    // tool, and its album modes place the file directly.
    final perEntryActions = actions.where((action) => action.enabled && action.runsInDart && action.stage != BatchActionStage.clipboard && action.stage != BatchActionStage.output);
    final hasOutput = actions.any((action) => action.enabled && action.isOutput && action.outputMode != BatchOutputMode.none);
    // A share/wallpaper sink has always meant "copy the bytes"; a results sink
    // only copies when the chain asks for it (a pixel tool or an explicit Output
    // action). A clipboard- or metadata-only chain therefore writes no file.
    final isTemporarySink = _output.sinkId == BatchSink.shareId || _output.sinkId == BatchSink.wallpaperId;
    if (mode == BatchOutputMode.albumMove) {
      await _runDartOnly(images, [
        for (final action in actions)
          if (!action.isOutput) action,
        BatchActions.moveTo(_output.relativePath),
      ], record: true);
      return;
    }
    if (mode == BatchOutputMode.albumCopy && !hasProcess) {
      await _runDartOnly(images, [
        for (final action in actions)
          if (!action.isOutput) action,
        BatchActions.copyTo(_output.relativePath),
      ], record: true);
      return;
    }
    final copiesSource = mode == BatchOutputMode.sink
        ? _output.sinkId != BatchSink.noneId && (hasProcess || hasOutput || (perEntryActions.isEmpty && isTemporarySink))
        : hasProcess && mode == BatchOutputMode.albumCopy;
    if (!copiesSource) {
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
  /// The clipboard is a run-level side effect: the names are collected from the
  /// items whose whole chain finished and written once after the loop, so a
  /// cancelled run still keeps the names of the items it completed. No result
  /// row is recorded because this path never writes an output file.
  ///
  /// The progress stream is not involved, so the controller still has to settle
  /// itself: the progress dialog and the caller await [settled].
  Future<void> _runDartOnly(List<AvesEntry> images, List<BatchAction> actions, {bool record = false}) async {
    final perEntryActions = actions
        .where((action) => action.enabled && action.runsInDart && action.stage != BatchActionStage.clipboard && action.stage != BatchActionStage.output)
        .toList(growable: false);
    final copiesNames = _enabledCopyNameAction() != null;
    try {
      for (var index = 0; index < images.length; index++) {
        final entry = images[index];
        if (_cancelRequested) break;
        final result = perEntryActions.isEmpty ? const BatchEntryActionResult.noop() : await entryActions.apply(entry: entry, actions: perEntryActions);
        if (_cancelRequested) break;
        if (result.success) {
          _done++;
          if (copiesNames) _collectClipboardName(index);
          final current = result.entry ?? entry;
          _lastOutputUri = current.uri;
          if (record) await _recordDartOutput(index, current);
        } else {
          _failed++;
          _addIssue(index, BatchIssueKind.failed, result.message);
        }
        notifyListeners();
      }
      if (copiesNames) await _writeClipboardNames();
      _chainSettled = true;
      _finish(_cancelRequested ? BatchRunState.cancelled : BatchRunState.done);
    } catch (error, stack) {
      batchLog.e('dart-only batch run failed', error, stack);
      _error = error.toString();
      _finish(BatchRunState.failed);
    }
  }

  /// Records an album copy/move, which the native stream never saw.
  Future<void> _recordDartOutput(int index, AvesEntry entry) async {
    final jobId = _jobId;
    if (jobId == null || index < 0 || index >= _items.length) return;
    await _record(
      BatchRecordedItem(
        jobId: jobId,
        index: index,
        item: _items[index],
        actions: _actions,
        resultUri: entry.uri,
        resultPath: entry.path,
        resultName: entry.bestTitle,
        resultSize: entry.sizeBytes,
        resultModifiedAt: entry.dateModifiedMillis,
        resultMimeType: entry.mimeType,
        outputRelativePath: _output.relativePath,
        sinkId: _output.recordSinkId,
        outputKind: _output.mode,
      ),
    );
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
        _enqueueRecord(event);
      case BatchEventType.itemFailed:
        _failed++;
        _addEventIssue(event, BatchIssueKind.failed);
        batchLog.w('batch item ${event.index} failed: ${event.message}');
      case BatchEventType.itemSkipped:
        _skipped++;
        _addEventIssue(event, BatchIssueKind.skipped);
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
        if (_hasDartStage) {
          unawaited(_settleChain());
        } else {
          // No later stage can change the failure set, so the completion page
          // may decide right away without waiting for the record queue.
          _chainSettled = true;
          notifyListeners();
        }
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
    final perEntryActions = _actions
        .where((action) => action.enabled && action.runsInDart && action.stage != BatchActionStage.clipboard && action.stage != BatchActionStage.output)
        .toList(growable: false);
    if (perEntryActions.isNotEmpty) {
      // A placement must act on the result; falling back to the source would
      // move the user's original when the result cannot be read back yet.
      final hasPlacement = perEntryActions.any((action) => action.stage == BatchActionStage.placement);
      final target = current ?? (hasPlacement ? null : source);
      if (target == null) {
        _dartFailed++;
        _dartFailedIndices.add(index);
        _addIssue(index, BatchIssueKind.failed, 'result-unavailable');
        notifyListeners();
        return;
      }
      final outcome = await entryActions.apply(entry: target, actions: perEntryActions, source: source);
      if (!outcome.success) {
        _dartFailed++;
        _dartFailedIndices.add(index);
        _addIssue(index, BatchIssueKind.failed, outcome.message);
        notifyListeners();
        return;
      }
      current = outcome.entry ?? target;
      if (current.uri != resultUri) _lastOutputUri = current.uri;
    }

    // The native success is not the whole chain, so only a name collected here
    // may join the run's clipboard list. A clipboard-only chain keeps `current`
    // unresolved instead of falling back to the source, which is what keeps the
    // recorded result pointing at the file the engine wrote.
    _collectClipboardName(index);

    // A copy leaves the processed result in the results folder and puts a second
    // file in the album. The row must point at the result: recording the copy
    // would leave the result unactionable, and the copy is outside the results
    // tree anyway.
    final copied = perEntryActions.any((action) => action.kind == BatchToolKind.fileCopy);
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
        resultModifiedAt: recorded?.dateModifiedMillis,
        resultMimeType: recorded?.mimeType ?? event.mimeType,
        outputRelativePath: _output.relativePath,
        sinkId: _output.recordSinkId,
        outputKind: _output.mode,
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
  /// The names are collected while the record queue runs, so this cannot look
  /// at [_clipboardNames] now: the enabled copy-name action decides whether the
  /// write is queued, and the write itself runs after the last item's placement
  /// and metadata stage. A failure contributes nothing, and an empty list
  /// leaves the previous clipboard content alone.
  void _enqueueClipboardWrite() {
    if (_enabledCopyNameAction() == null) return;
    _recordQueue = _recordQueue.then((_) => _writeClipboardNames());
  }

  /// Adds one finished item's source name to the run's clipboard list.
  ///
  /// Called only after the item's whole Dart stage succeeded, so an item whose
  /// placement or metadata failed contributes no name (`FR-39`). The name is
  /// always the source name, never the result the run wrote.
  void _collectClipboardName(int index) {
    final copyName = _enabledCopyNameAction();
    if (copyName == null || index < 0 || index >= _items.length) return;
    _clipboardNames[index] = batchClipboardName(
      _items[index].displayName,
      includeExtension: copyName.settings['includeExtension'] == true,
    );
  }

  Future<void> _writeClipboardNames() async {
    final indices = _clipboardNames.keys.where((index) => !_dartFailedIndices.contains(index)).toList()..sort();
    final names = [for (final index in indices) _clipboardNames[index]!];
    if (names.isEmpty) {
      _copiedNames = 0;
      notifyListeners();
      return;
    }
    // The separator is an action setting, so a profile saved before the setting
    // existed (no key) keeps the readable default rather than reverting to a
    // dense list.
    final copyName = _enabledCopyNameAction();
    final separator = copyName?.settings['blankLineBetween'] != false ? '\n\n' : '\n';
    try {
      final copied = await appService.copyToClipboard(text: names.join(separator));
      if (copied) _copiedNames = names.length;
    } catch (error, stack) {
      // The files are already written; a clipboard surface that refuses the
      // write must not turn the run into a failure.
      batchLog.w('failed to copy ${names.length} batch file names', error, stack);
    }
    notifyListeners();
  }

  BatchAction? _enabledCopyNameAction() {
    for (final action in _actions) {
      if (action.enabled && action.kind == BatchToolKind.copyName) return action;
    }
    return null;
  }

  void _finish(BatchRunState state) {
    if (_state != BatchRunState.running) return;
    _state = state;
    _completeSettled();
    notifyListeners();
  }

  /// Marks the whole chain settled once the record queue and the clipboard
  /// write are done; the completion page listens for the notification.
  Future<void> _settleChain() async {
    await _recordQueue;
    if (_chainSettled || _disposed) return;
    _chainSettled = true;
    notifyListeners();
  }

  void _addEventIssue(BatchEvent event, BatchIssueKind kind) {
    final index = event.index;
    if (index == null) return;
    _addIssue(index, kind, event.message);
  }

  void _addIssue(int index, BatchIssueKind kind, String? reason) {
    if (index < 0 || index >= _items.length) return;
    final item = _items[index];
    _issues.add(
      BatchIssue(
        index: index,
        entryId: item.entryId,
        name: item.displayName,
        kind: kind,
        reason: (reason == null || reason.trim().isEmpty) ? null : reason,
      ),
    );
  }

  void _completeSettled() {
    if (!_settled.isCompleted) _settled.complete();
  }

  @override
  void dispose() {
    // A disposed controller still has to release an awaiting caller: the job may
    // have been abandoned rather than finished.
    _disposed = true;
    _completeSettled();
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
