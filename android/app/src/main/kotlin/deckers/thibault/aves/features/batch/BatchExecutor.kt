package deckers.thibault.aves.features.batch

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.util.Log
import deckers.thibault.aves.utils.LogUtils
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/**
 * Runs one job item by item.
 *
 * A failed item never aborts the run: the user asked for partial completion, so
 * interrupting a 20-image job leaves the finished copies finished and reports the
 * rest as failed/cancelled. Cancellation is checked before each item, never in
 * the middle of a write.
 *
 * The clipboard tool is a run-level side effect rather than per-item work: the
 * executor collects the source names of the items it finished and writes one
 * newline-separated list after the loop, before the terminal event. A clipboard
 * failure is logged and never turns a written file into a failed item.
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
        val copiedNames = mutableListOf<String>()
        var copyNameSpec: CopyNameSpec? = null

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
                        pipeline.copyName?.let { spec ->
                            copyNameSpec = spec
                            copiedNames.add(item.displayName)
                        }
                        emit(
                            mapOf(
                                "type" to "itemDone",
                                "index" to index,
                                "entryId" to item.entryId,
                                "uri" to outcome.file.uri,
                                "path" to outcome.file.path,
                                "name" to outcome.file.displayName,
                                "size" to outcome.file.sizeBytes,
                                "mimeType" to outcome.file.mimeType,
                            ),
                        )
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
                emit(
                    mapOf(
                        "type" to "itemFailed",
                        "index" to index,
                        "entryId" to item.entryId,
                        "message" to (e.message ?: e::class.java.simpleName),
                    ),
                )
            }
        }

        val copied = copyNameSpec?.let { spec ->
            if (copiedNames.isEmpty()) 0 else if (copyNamesToClipboard(copiedNames, spec.includeExtension)) copiedNames.size else 0
        } ?: 0

        emit(
            mapOf(
                "type" to "jobDone",
                "jobId" to job.jobId,
                "done" to done,
                "failed" to failed,
                "skipped" to skipped,
                "copiedNames" to copied,
                "cancelled" to (cancelled || isCancelled()),
            ),
        )
    }

    /**
     * Writes the collected names once, on the main thread.
     *
     * `ClipboardManager` must be touched there on older devices, so the write
     * suspends rather than posting fire-and-forget: the terminal event should
     * report the names it really copied. A `CancellationException` is rethrown so
     * a cancelled job is not reported as completed.
     */
    private suspend fun copyNamesToClipboard(names: List<String>, includeExtension: Boolean): Boolean {
        return try {
            withContext(Dispatchers.Main.immediate) {
                val clipboard = context.getSystemService(Context.CLIPBOARD_SERVICE) as? ClipboardManager
                    ?: return@withContext false
                clipboard.setPrimaryClip(ClipData.newPlainText(null, BatchNames.formatCopiedNames(names, includeExtension)))
                true
            }
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            Log.w(LOG_TAG, "failed to copy ${names.size} batch file names", e)
            false
        }
    }

    companion object {
        private val LOG_TAG = LogUtils.createTag<BatchExecutor>()
    }
}
