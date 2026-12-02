package deckers.thibault.aves.features.batch

import android.graphics.Color
import android.graphics.RectF
import com.dot.gallery.feature_node.presentation.edit.adjustments.Crop
import com.dot.gallery.feature_node.presentation.edit.adjustments.Flip
import com.dot.gallery.feature_node.presentation.edit.adjustments.Rotate90CW
import com.dot.gallery.feature_node.presentation.edit.adjustments.filters.ImageFilterTypes
import com.dot.gallery.feature_node.presentation.edit.adjustments.varfilter.VariableFilterTypes

/**
 * One batch tool: a small, pure translation from settings to pipeline work.
 *
 * Tools do not decode, encode or write. They only describe what the runner must
 * do, which is what lets the runner keep one decode/encode per image even when
 * several tools are chained (the Aves equivalent of digiKam's `BatchTool`).
 */
interface BatchTool {
    val id: String
    fun apply(pipeline: BatchPipeline, settings: Map<String, Any?>)
}

object BatchToolRegistry {
    private val tools = listOf(
        RefraRecipeTool,
        RefraFilterTool,
        RefraAdjustTool,
        RefraRotateTool,
        RefraFlipTool,
        RefraCropTool,
        ImageResizeTool,
        ImageConvertTool,
        FooterLabelTool,
        FooterTrimTool,
        FileTimeTool,
        ClipboardNameTool,
    ).associateBy { it.id }

    fun get(id: String): BatchTool? = tools[id]

    fun ids(): Set<String> = tools.keys
}

private object RefraRecipeTool : BatchTool {
    override val id = "refra.recipe"

    override fun apply(pipeline: BatchPipeline, settings: Map<String, Any?>) {
        val rawOps = settings["ops"] as? List<*> ?: return
        val ops = rawOps.mapNotNull { raw ->
            (raw as? Map<*, *>)?.let(BatchJobParser::stringKeyedMap)
        }
        pipeline.adjustments.addAll(AdjustmentCodec.decode(ops))
    }
}

private object RefraFilterTool : BatchTool {
    override val id = "refra.filter"

    override fun apply(pipeline: BatchPipeline, settings: Map<String, Any?>) {
        // A known tool with an unknown setting must fail the item, not silently
        // produce an image without the requested adjustment.
        val name = settings["name"] as? String ?: throw IllegalArgumentException("filter tool needs a name")
        val type = ImageFilterTypes.values().firstOrNull { it.name.equals(name, ignoreCase = true) }
            ?: throw IllegalArgumentException("unknown filter name=$name")
        if (type == ImageFilterTypes.Original) return
        val intensity = (settings["intensity"] as? Number)?.toFloat() ?: 1f
        pipeline.adjustments.add(AdjustmentCodec.filterAdjustment(type.createImageFilter(), intensity))
    }
}

private object RefraAdjustTool : BatchTool {
    override val id = "refra.adjust"

    override fun apply(pipeline: BatchPipeline, settings: Map<String, Any?>) {
        val name = settings["name"] as? String ?: throw IllegalArgumentException("adjust tool needs a name")
        val type = VariableFilterTypes.values().firstOrNull { it.name.equals(name, ignoreCase = true) }
            ?: throw IllegalArgumentException("unknown adjust name=$name")
        val value = (settings["value"] as? Number)?.toFloat() ?: type.createDefaultFilter().value
        pipeline.adjustments.add(type.createFilter(value))
    }
}

private object RefraRotateTool : BatchTool {
    override val id = "refra.rotate"

    override fun apply(pipeline: BatchPipeline, settings: Map<String, Any?>) {
        val angle = (settings["angle"] as? Number)?.toFloat() ?: 90f
        pipeline.adjustments.add(Rotate90CW(angle))
    }
}

private object RefraFlipTool : BatchTool {
    override val id = "refra.flip"

    override fun apply(pipeline: BatchPipeline, settings: Map<String, Any?>) {
        pipeline.adjustments.add(Flip(horizontal = settings["horizontal"] == true))
    }
}

private object RefraCropTool : BatchTool {
    override val id = "refra.crop"

    override fun apply(pipeline: BatchPipeline, settings: Map<String, Any?>) {
        val rect = (settings["rect"] as? List<*>)?.mapNotNull { (it as? Number)?.toFloat() }
            ?: throw IllegalArgumentException("crop tool needs a rect")
        if (rect.size != 4) throw IllegalArgumentException("crop rect needs 4 coordinates, got ${rect.size}")
        pipeline.adjustments.add(Crop(RectF(rect[0], rect[1], rect[2], rect[3])))
    }
}

private object ImageResizeTool : BatchTool {
    override val id = "image.resize"

    override fun apply(pipeline: BatchPipeline, settings: Map<String, Any?>) {
        val maxLongEdge = (settings["maxLongEdge"] as? Number)?.toInt()?.takeIf { it > 0 }
        val percent = (settings["percent"] as? Number)?.toInt()?.takeIf { it in 1..100 }
        if (maxLongEdge == null && percent == null) return
        pipeline.resize = ResizeSpec(maxLongEdge = maxLongEdge, percent = percent)
    }
}

private object ImageConvertTool : BatchTool {
    override val id = "image.convert"

    override fun apply(pipeline: BatchPipeline, settings: Map<String, Any?>) {
        pipeline.format = (settings["format"] as? String)?.takeIf { it.isNotBlank() }
        pipeline.quality = (settings["quality"] as? Number)?.toInt()?.coerceIn(1, 100)
    }
}

private object FooterLabelTool : BatchTool {
    override val id = "decorate.footer"

    override fun apply(pipeline: BatchPipeline, settings: Map<String, Any?>) {
        val edge = when ((settings["edge"] as? String)?.lowercase()) {
            "top" -> FooterEdge.TOP
            "left" -> FooterEdge.LEFT
            "right" -> FooterEdge.RIGHT
            "bottom" -> FooterEdge.BOTTOM
            else -> if (settings["atTop"] == true) FooterEdge.TOP else FooterEdge.BOTTOM
        }
        val rotation = when ((settings["rotation"] as? String)?.lowercase()) {
            "counterclockwise" -> FooterRotation.COUNTERCLOCKWISE
            "clockwise" -> FooterRotation.CLOCKWISE
            else -> defaultRotation(edge)
        }
        pipeline.footer = FooterSpec(
            text = (settings["text"] as? String)?.takeIf { it.isNotBlank() },
            bandPercent = ((settings["bandPercent"] ?: settings["bandHeightPercent"]) as? Number)?.toInt()?.let { it.coerceIn(1, 40) } ?: 8,
            textSizePercent = ((settings["textSizePercent"] as? Number)?.toInt() ?: 55).coerceIn(10, 90),
            background = (settings["background"] as? Number)?.toInt() ?: Color.WHITE,
            foreground = (settings["foreground"] as? Number)?.toInt() ?: Color.BLACK,
            edge = edge,
            rotation = rotation,
            includeExtension = settings["includeExtension"] == true,
        )
    }

    private fun defaultRotation(edge: FooterEdge): FooterRotation = when (edge) {
        FooterEdge.LEFT -> FooterRotation.COUNTERCLOCKWISE
        else -> FooterRotation.CLOCKWISE
    }
}

private object FooterTrimTool : BatchTool {
    override val id = "decorate.footer.trim"

    override fun apply(pipeline: BatchPipeline, settings: Map<String, Any?>) {
        pipeline.footerTrim = FooterTrimSpec(
            edges = parseEdges(settings["edges"] ?: settings["edge"]),
            autoDetect = settings["autoDetect"] != false,
            heightPercent = ((settings["heightPercent"] as? Number)?.toInt() ?: 8).coerceIn(1, 40),
            tolerancePercent = ((settings["tolerancePercent"] as? Number)?.toInt() ?: 8).coerceIn(0, 50),
            maxLabelLinePercent = ((settings["maxLabelLinePercent"] as? Number)?.toInt() ?: FooterBandDetector.DEFAULT_LABEL_LINE_PERCENT),
        )
    }

    /**
     * Reads the current `edges` list and the older single `edge` value.
     *
     * `both` was the only multi-edge value before the four-edge selector, so it
     * maps to top+bottom. An empty selection is a disabled tool on the Dart
     * side; defaulting to bottom here keeps a malformed job harmless.
     */
    private fun parseEdges(value: Any?): Set<FooterEdge> {
        val raw = when (value) {
            is List<*> -> value.mapNotNull { (it as? String)?.lowercase() }
            is String -> listOf(value.lowercase())
            else -> emptyList()
        }
        val edges = raw.mapNotNull { name ->
            when (name) {
                "top" -> FooterEdge.TOP
                "bottom" -> FooterEdge.BOTTOM
                "left" -> FooterEdge.LEFT
                "right" -> FooterEdge.RIGHT
                "both" -> null
                else -> null
            }
        }.toMutableSet()
        if (raw.any { it == "both" }) {
            edges += FooterEdge.TOP
            edges += FooterEdge.BOTTOM
        }
        return edges.ifEmpty { setOf(FooterEdge.BOTTOM) }
    }
}

/**
 * Marks the copy as the newest file in the MediaStore.
 *
 * This is for other apps, not for Aves: a wallpaper, chat or avatar picker that
 * lists the newest page first then shows a fresh copy without scrolling, even
 * when the photo itself is old. It intentionally leaves the capture date and
 * EXIF alone, so the result still says when the picture was taken; only the
 * modified column moves. Some providers inherit the source's dates when a file
 * is streamed in, so the timestamp is written explicitly instead of assumed.
 */
private object FileTimeTool : BatchTool {
    override val id = "file.time"

    override fun apply(pipeline: BatchPipeline, settings: Map<String, Any?>) {
        pipeline.refreshTime = settings["enabled"] != false
    }
}

/**
 * Collects the source file names of the items the run finishes.
 *
 * The tool itself writes nothing: it only asks the executor to put the collected
 * names on the clipboard once, after the loop, so a multi-item run leaves one
 * newline-separated list instead of overwriting the clipboard per item.
 */
private object ClipboardNameTool : BatchTool {
    override val id = "file.copyName"

    override fun apply(pipeline: BatchPipeline, settings: Map<String, Any?>) {
        pipeline.copyName = CopyNameSpec(includeExtension = settings["includeExtension"] == true)
    }
}
