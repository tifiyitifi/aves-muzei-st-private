package deckers.thibault.aves.features.batch

/**
 * One image the batch job processes.
 *
 * The job is built by Dart from the current selection, so it carries only the
 * fields the native side needs to resolve and name the source. The MediaStore
 * entry id is kept for progress/result correlation, not for lookups.
 */
data class BatchItem(
    val entryId: Long,
    val uri: String,
    val displayName: String,
    val mimeType: String?,
    /** The source's modification time, when Dart already knew it. */
    val dateModifiedMillis: Long?,
)

/** One configured tool in the job's ordered chain. */
data class BatchToolSpec(
    val id: String,
    val settings: Map<String, Any?>,
)

/**
 * Where and how the processed image is written.
 *
 * [relativePath] is a MediaStore relative path such as `Pictures/aves_batch`.
 * [namePattern] supports `{name}` (source base name) and `{date}` (the output
 * time: the run time, or the source's modification time when the sink asks to
 * keep it).
 * [format] is `keep` or an explicit encoder key (`jpeg`, `png`, `webp`, ...).
 * [outputTime] is `now` (the default) or `sourceModified`.
 */
data class BatchOutputSpec(
    val relativePath: String,
    val namePattern: String,
    val format: String,
    val quality: Int,
    val outputTime: String,
)

data class BatchJob(
    val jobId: String,
    val items: List<BatchItem>,
    val tools: List<BatchToolSpec>,
    val output: BatchOutputSpec,
)

/**
 * One file the job wrote, described from its MediaStore row.
 *
 * The Dart side records the result without a second lookup, so the fields are
 * read back right after the write rather than assumed from the name pattern.
 */
data class BatchOutputFile(
    val uri: String,
    val path: String,
    val displayName: String,
    val sizeBytes: Long,
    val mimeType: String,
)

/**
 * What happened to one item.
 *
 * A conditional tool can decide an image needs no work (a footer removal that
 * finds no band), and that is neither a success with a pointless copy nor a
 * failure: it is a skip. The executor reports it separately so a mixed batch
 * does not look like a wall of errors.
 */
sealed interface BatchItemOutcome {
    data class Done(val file: BatchOutputFile) : BatchItemOutcome

    data class Skipped(val reason: String) : BatchItemOutcome

    data class Failed(val reason: String) : BatchItemOutcome
}

/**
 * Stable reasons a batch item can carry.
 *
 * They cross the channel as-is and the Dart view localizes them; an English
 * sentence here would leak into a log and into a user-facing report that cannot
 * be translated. Unknown native failures use [ERROR].
 */
object BatchIssueReason {
    const val NO_FOOTER_BAND = "no-footer-band"
    const val DECODE_FAILED = "decode-failed"
    const val PROCESS_FAILED = "process-failed"
    const val WRITE_FAILED = "write-failed"
    const val ERROR = "error"
}

object BatchJobParser {
    const val DEFAULT_RELATIVE_PATH = "Pictures/aves_batch_results"
    const val OUTPUT_TIME_NOW = "now"
    const val OUTPUT_TIME_SOURCE_MODIFIED = "sourceModified"

    fun parse(arguments: Any?): BatchJob? {
        val args = arguments as? Map<*, *> ?: return null
        val jobId = args["jobId"] as? String ?: return null
        val rawItems = args["items"] as? List<*> ?: return null
        val rawTools = args["tools"] as? List<*> ?: return null
        val rawOutput = args["output"] as? Map<*, *> ?: return null

        val items = rawItems.mapNotNull { raw ->
            val map = raw as? Map<*, *> ?: return@mapNotNull null
            val uri = map["uri"] as? String ?: return@mapNotNull null
            BatchItem(
                entryId = (map["entryId"] as? Number)?.toLong() ?: 0L,
                uri = uri,
                displayName = map["displayName"] as? String ?: uri.substringAfterLast('/'),
                mimeType = map["mimeType"] as? String,
                dateModifiedMillis = (map["dateModifiedMillis"] as? Number)?.toLong()?.takeIf { it > 0 },
            )
        }
        if (items.isEmpty()) return null

        val tools = rawTools.mapNotNull { raw ->
            val map = raw as? Map<*, *> ?: return@mapNotNull null
            val id = map["id"] as? String ?: return@mapNotNull null
            BatchToolSpec(id = id, settings = stringKeyedMap(map["settings"]))
        }

        return BatchJob(
            jobId = jobId,
            items = items,
            tools = tools,
            output = BatchOutputSpec(
                relativePath = (rawOutput["relativePath"] as? String)?.takeIf { it.isNotBlank() } ?: DEFAULT_RELATIVE_PATH,
                namePattern = (rawOutput["namePattern"] as? String)?.takeIf { it.isNotBlank() } ?: "{name}",
                format = rawOutput["format"] as? String ?: "keep",
                quality = ((rawOutput["quality"] as? Number)?.toInt() ?: 100).coerceIn(1, 100),
                outputTime = (rawOutput["outputTime"] as? String)?.takeIf { it == OUTPUT_TIME_SOURCE_MODIFIED } ?: OUTPUT_TIME_NOW,
            ),
        )
    }

    /** Dart maps arrive with non-`String` keys in some channel versions. */
    fun stringKeyedMap(value: Any?): Map<String, Any?> {
        val map = value as? Map<*, *> ?: return emptyMap()
        return map.entries.associate { (key, value) -> key.toString() to value }
    }
}
