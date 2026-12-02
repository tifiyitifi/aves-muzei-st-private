package deckers.thibault.aves.features.batch

import android.content.Context
import android.util.Log
import kotlinx.coroutines.CancellationException

/**
 * Runs one job item by item.
 *
 * A failed item never aborts the run: the user asked for partial completion, so
 * interrupting a 20-image job leaves the finished copies finished and reports the
 * rest as failed/cancelled. Cancellation is checked before each item, never in
 * the middle of a write.
 *
 * The copy-name tool is reported per finished item instead of written here: the
 * Dart controller still has to apply placement and metadata, and only the names
 * that survive that stage may reach the clipboard. The controller writes the
 * single newline-separated list once the whole chain has settled.
 */
class BatchExecutor(
    private val context: Context,
    private val job: BatchJob,
    private val isCancelled: () -> Boolean,
    private val emit: (Map<String, Any?>) -> Unit,
) {
    suspend fun run() {
        emit(mapOf("type" to "jobStarted", "jobId" to job.jobId, "itemCount" to job.items.size))
        var done = 0
        var failed = 0
        var skipped = 0
        var cancelled = false

        for ((index, item) in job.items.withIndex()) {
            if (isCancelled()) {
                cancelled = true
                break
            }
            emit(mapOf("type" to "itemStarted", "index" to index, "entryId" to item.entryId))
            try {
                val pipeline = BatchPipeline()
                for (tool in job.tools) {
                    BatchToolRegistry.get(tool.id)?.apply(pipeline, tool.settings)
                }
                when (val outcome = RefraBakeRunner(context).run(item, pipeline, job.output)) {
                    is BatchItemOutcome.Done -> {
                        done++
                        val event = mutableMapOf<String, Any?>(
                            "type" to "itemDone",
                            "index" to index,
                            "entryId" to item.entryId,
                            "uri" to outcome.file.uri,
                            "path" to outcome.file.path,
                            "name" to outcome.file.displayName,
                            "size" to outcome.file.sizeBytes,
                            "mimeType" to outcome.file.mimeType,
                        )
                        pipeline.copyName?.let { spec ->
                            event["clipboardName"] = BatchNames.formatCopiedName(item.displayName, spec.includeExtension)
                        }
                        emit(event)
                    }
                    is BatchItemOutcome.Skipped -> {
                        skipped++
                        emit(
                            mapOf(
                                "type" to "itemSkipped",
                                "index" to index,
                                "entryId" to item.entryId,
                                "message" to outcome.reason,
                            ),
                        )
                    }
                    is BatchItemOutcome.Failed -> {
                        failed++
                        emit(
                            mapOf(
                                "type" to "itemFailed",
                                "index" to index,
                                "entryId" to item.entryId,
                                "message" to outcome.reason,
                            ),
                        )
                    }
                }
            } catch (e: CancellationException) {
                throw e
            } catch (e: Throwable) {
                failed++
                Log.w("AvesBatch", "batch item $index failed", e)
                emit(
                    mapOf(
                        "type" to "itemFailed",
                        "index" to index,
                        "entryId" to item.entryId,
                        "message" to BatchIssueReason.ERROR,
                    ),
                )
            }
        }

        emit(
            mapOf(
                "type" to "jobDone",
                "jobId" to job.jobId,
                "done" to done,
                "failed" to failed,
                "skipped" to skipped,
                "cancelled" to (cancelled || isCancelled()),
            ),
        )
    }
}
