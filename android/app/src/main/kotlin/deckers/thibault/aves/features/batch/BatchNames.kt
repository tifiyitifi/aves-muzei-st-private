package deckers.thibault.aves.features.batch

import java.util.Locale

/**
 * The file-name rules shared by the footer label and the clipboard tool.
 *
 * Kept in one place so `IMG_1234.jpg` reads as `IMG_1234` in both surfaces, while
 * a dot that is not a known image extension (`2024.05.vacation`) is left alone.
 * The set is deliberately the same one the writer uses to decide whether a
 * result name already has an extension.
 */
object BatchNames {
    /** Extensions a name may already end with, so none is treated as a stem. */
    val KNOWN_EXTENSIONS = setOf("jpg", "jpeg", "png", "webp", "heic", "heif", "avif", "jxl", "bmp", "gif", "tif", "tiff", "dng")

    /** Drops one known image extension from the end, leaving every other dot. */
    fun stripKnownExtension(name: String): String {
        val dot = name.lastIndexOf('.')
        if (dot <= 0 || dot == name.length - 1) return name
        val extension = name.substring(dot + 1).lowercase(Locale.US)
        return if (KNOWN_EXTENSIONS.contains(extension)) name.substring(0, dot) else name
    }

    /** The clipboard text for one run, one finished item per line. */
    fun formatCopiedNames(names: List<String>, includeExtension: Boolean): String =
        names.joinToString("\n") { name ->
            if (includeExtension) name else stripKnownExtension(name)
        }
}
