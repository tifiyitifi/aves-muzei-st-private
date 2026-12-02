package deckers.thibault.aves.features.batch

import com.dot.gallery.feature_node.domain.model.editor.Adjustment

/** Which edge a filename band is added to or removed from. */
enum class FooterEdge { TOP, BOTTOM, LEFT, RIGHT }

/** How a side band rotates its label. Top/bottom ignore it. */
enum class FooterRotation { CLOCKWISE, COUNTERCLOCKWISE }

/**
 * The filename band drawn at one edge of the processed image.
 *
 * [text] is null for the automatic mode, where the final file name is used.
 * [includeExtension] decides whether that automatic label keeps the file
 * extension: the default drops it, so `IMG_1234.jpg` reads as `IMG_1234`, while
 * a name like `2024.05.vacation` is left alone because only a known image
 * extension counts. [bandPercent] is the band thickness relative to the body
 * along the edge normal (height for top/bottom, width for left/right). All sizes
 * are percentages so the band scales with the image instead of looking different
 * on every resolution.
 *
 * [rotation] only matters for left/right: the label is rotated 90 degrees so a
 * side band reads vertically. The defaults are left counterclockwise (reads
 * bottom to top) and right clockwise (reads top to bottom).
 */
data class FooterSpec(
    val text: String?,
    val bandPercent: Int,
    val textSizePercent: Int,
    val background: Int,
    val foreground: Int,
    val edge: FooterEdge,
    val rotation: FooterRotation,
    val includeExtension: Boolean = false,
)

/**
 * The solid bands a filename band left, to be cropped back off.
 *
 * [edges] is the set of edges measured on the original image; every selected
 * edge is detected independently and the result is cropped once, so a corner is
 * not measured twice. [heightPercent] is only used in manual mode and has the
 * same meaning as [FooterSpec.bandPercent]: the band thickness relative to the
 * body left behind, which makes adding and removing a band the same percentage.
 * [autoDetect] measures every image on its own, because a batch mixes pictures
 * with different band colours and heights. [tolerancePercent] is the colour
 * distance that still counts as the band, which is what lets a re-uploaded,
 * softened footer be recognised. [maxLabelLinePercent] is the tallest a single
 * line of label text may be: a taller continuous block is read as the picture,
 * so a wrapped label stays one band while a low-contrast picture edge ends it.
 */
data class FooterTrimSpec(
    val edges: Set<FooterEdge>,
    val autoDetect: Boolean,
    val heightPercent: Int,
    val tolerancePercent: Int,
    val maxLabelLinePercent: Int = FooterBandDetector.DEFAULT_LABEL_LINE_PERCENT,
)

/** Output resizing, applied after the geometry adjustments and before the band. */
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
 * optional resize/band composite, and a single encode. This is the Aves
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
