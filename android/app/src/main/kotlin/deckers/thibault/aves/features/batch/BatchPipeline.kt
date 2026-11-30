package deckers.thibault.aves.features.batch

import com.dot.gallery.feature_node.domain.model.editor.Adjustment

/**
 * The footer band drawn below (or above) the processed image.
 *
 * [text] is null for the automatic mode, where the final file name is used.
 * [includeExtension] decides whether that automatic label keeps the file
 * extension: the default drops it, so `IMG_1234.jpg` reads as `IMG_1234`, while
 * a name like `2024.05.vacation` is left alone because only a known image
 * extension counts. All sizes are percentages so the band scales with the image
 * instead of looking different on every resolution.
 */
data class FooterSpec(
    val text: String?,
    val bandHeightPercent: Int,
    val textSizePercent: Int,
    val background: Int,
    val foreground: Int,
    val atTop: Boolean,
    val includeExtension: Boolean = false,
)

/** Which edge a footer band removal scans. */
enum class FooterTrimEdge { BOTTOM, TOP, BOTH }

/**
 * The solid band a filename footer left, to be cropped back off.
 *
 * [heightPercent] is only used in manual mode and has the same meaning as
 * [FooterSpec.bandHeightPercent]: the band height relative to the body left
 * behind, which makes adding and removing a footer the same percentage.
 * [autoDetect] measures every image on its own, because a batch mixes pictures
 * with different band colours and heights. [tolerancePercent] is the colour
 * distance that still counts as the band, which is what lets a re-uploaded,
 * softened footer be recognised. [maxLabelLinePercent] is the tallest a single
 * line of label text may be: a taller continuous block is read as the picture,
 * so a wrapped label stays one band while a low-contrast picture edge ends it.
 */
data class FooterTrimSpec(
    val edge: FooterTrimEdge,
    val autoDetect: Boolean,
    val heightPercent: Int,
    val tolerancePercent: Int,
    val maxLabelLinePercent: Int = FooterBandDetector.DEFAULT_LABEL_LINE_PERCENT,
)

/** Output resizing, applied after the geometry adjustments and before the footer. */
data class ResizeSpec(
    val maxLongEdge: Int?,
    val percent: Int?,
)

/**
 * Reports the source file name of each finished item to the controller.
 *
 * [includeExtension] decides whether the copied name keeps its known image
 * extension. This is a run-level side effect, not per-item pixel work: the
 * executor formats each name with `itemDone`, and the controller writes the
 * clipboard after the Dart stage of every item has settled.
 */
data class CopyNameSpec(
    val includeExtension: Boolean = false,
)

/**
 * What a chain of tools accumulates for one image.
 *
 * Tools never touch pixels themselves. They describe the work here, and
 * [RefraBakeRunner] performs a single decode, the whole adjustment replay, the
 * optional resize/footer composite, and a single encode. This is the Aves
 * equivalent of digiKam's in-memory `DImg` chain: encoding once per item keeps
 * both quality and time predictable.
 */
class BatchPipeline {
    val adjustments = mutableListOf<Adjustment>()
    var resize: ResizeSpec? = null
    var footer: FooterSpec? = null
    var footerTrim: FooterTrimSpec? = null
    var format: String? = null
    var quality: Int? = null
    var refreshTime: Boolean = false
    var copyName: CopyNameSpec? = null

    /** Whether any tool needs the decoded pixels. */
    val needsPixels: Boolean
        get() = adjustments.isNotEmpty() || resize != null || footer != null || footerTrim != null
}
