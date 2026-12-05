import 'package:aves/features/batch_ops/log.dart';
import 'package:aves/features/batch_ops/model/batch_job.dart';
import 'package:aves/services/common/channel.dart';
import 'package:flutter/services.dart';

/// What a replace request did to its source.
enum BatchReplaceOutcome {
  /// The source bytes were not replaced; the result is untouched.
  failed,

  /// The source was replaced and the result file was consumed.
  replaced,

  /// The source was replaced, but the result file could not be renamed or
  /// deleted afterwards. The result row must survive so the leftover can be
  /// retried.
  replacedCleanupFailed,
}

/// Starts one native batch job and streams its per-item events.
class BatchService {
  static final _stream = AvesStreamsChannel('deckers.thibault/aves/batch_stream');
  static const _platform = AvesMethodChannel('deckers.thibault/aves/batch');

  const new();

  Stream<BatchEvent> run(BatchJob job) {
    try {
      return _stream.receiveBroadcastStream(job.toMap()).where((event) => event is Map).map((event) => BatchEvent.tryFromMap(event as Map<Object?, Object?>)).where((event) => event != null).cast<BatchEvent>();
    } on PlatformException catch (error, stack) {
      batchLog.w('failed to start batch job ${job.jobId}', error, stack);
      return Stream.error(error);
    }
  }

  Future<void> cancel(String jobId) async {
    try {
      await _platform.invokeMethod('cancel', <String, Object?>{'jobId': jobId});
    } on PlatformException catch (error, stack) {
      batchLog.w('failed to cancel batch job $jobId', error, stack);
    }
  }

  /// Overwrites [sourceUri] with the bytes of [resultUri].
  ///
  /// Native keeps the source row's date columns and renames the file when the
  /// result uses another name or format. The result file is consumed when
  /// possible; [BatchReplaceOutcome.replacedCleanupFailed] still means the
  /// source changed, only the leftover could not be cleaned up.
  Future<BatchReplaceOutcome> replaceWithResult({required String sourceUri, required String resultUri}) async {
    try {
      final outcome = await _platform.invokeMethod<String>('replaceWithResult', <String, Object?>{
        'sourceUri': sourceUri,
        'resultUri': resultUri,
      });
      return switch (outcome) {
        'replaced' => BatchReplaceOutcome.replaced,
        'replacedCleanupFailed' => BatchReplaceOutcome.replacedCleanupFailed,
        _ => BatchReplaceOutcome.failed,
      };
    } on PlatformException catch (error, stack) {
      batchLog.w('failed to replace $sourceUri with $resultUri', error, stack);
      return BatchReplaceOutcome.failed;
    }
  }

  /// Asks the system for write access to the files a replacement will touch.
  ///
  /// Scoped storage only lets the app overwrite files it does not own after the
  /// user grants access, so the whole selection is requested at once instead of
  /// prompting per photo. A denial is not fatal: files the app owns still write.
  Future<bool> requestWriteAccess({required List<String> uris, required List<String> mimeTypes, required bool allowPrompt}) async {
    if (uris.isEmpty) return true;
    try {
      final granted = await _platform.invokeMethod<bool>('requestWriteAccess', <String, Object?>{
        'uris': uris,
        'mimeTypes': mimeTypes,
        'allowPrompt': allowPrompt,
      });
      return granted == true;
    } on PlatformException catch (error, stack) {
      batchLog.w('failed to request write access for ${uris.length} files', error, stack);
      return false;
    }
  }

  /// Deletes a result file permanently.
  ///
  /// Consumed and superseded results must not clutter the recycle bin, so this
  /// bypasses the app's delete setting on purpose.
  Future<bool> deleteResult(String resultUri) async {
    try {
      final deleted = await _platform.invokeMethod<bool>('deleteResult', <String, Object?>{'resultUri': resultUri});
      return deleted == true;
    } on PlatformException catch (error, stack) {
      batchLog.w('failed to delete result $resultUri', error, stack);
      return false;
    }
  }

  /// Sets a file's modification time without touching its bytes.
  ///
  /// The source-time action and the undo path both write the value the caller
  /// already knows, so this is one call rather than a native clock read.
  Future<bool> setModifiedTime({required String uri, required int modifiedMillis}) async {
    try {
      final applied = await _platform.invokeMethod<bool>('setModifiedTime', <String, Object?>{
        'uri': uri,
        'modifiedMillis': modifiedMillis,
      });
      return applied == true;
    } on PlatformException catch (error, stack) {
      batchLog.w('failed to set the modification time of $uri', error, stack);
      return false;
    }
  }
}
