/*
 * Copyright 2026 Aves contributors
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

package deckers.thibault.aves.features.batch

import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Test

/**
 * The clipboard tool and the footer label share one name rule. A wrong answer
 * either leaves an extension on a copied stem or eats part of a name that only
 * contains a dot, so every case is a pure string row.
 */
class BatchNamesTest {
    @Test
    fun `a known image extension is dropped`() {
        assertEquals("IMG_1234", BatchNames.stripKnownExtension("IMG_1234.jpg"))
        assertEquals("IMG_1234", BatchNames.stripKnownExtension("IMG_1234.HEIC"))
        assertEquals("IMG_1234", BatchNames.stripKnownExtension("IMG_1234.jpeg"))
    }

    @Test
    fun `a dot that is not an image extension stays`() {
        assertEquals("2024.05.vacation", BatchNames.stripKnownExtension("2024.05.vacation"))
        assertEquals("no-extension", BatchNames.stripKnownExtension("no-extension"))
        assertEquals("photo.", BatchNames.stripKnownExtension("photo."))
    }

    @Test
    fun `only the last known extension is dropped`() {
        assertEquals("photo.backup", BatchNames.stripKnownExtension("photo.backup.jpg"))
    }

    @Test
    fun `copied names are one per line and respect the extension flag`() {
        val names = listOf("IMG_0001.jpg", "IMG_0002.png", "2024.05.vacation")

        assertEquals("IMG_0001\nIMG_0002\n2024.05.vacation", BatchNames.formatCopiedNames(names, includeExtension = false))
        assertEquals("IMG_0001.jpg\nIMG_0002.png\n2024.05.vacation", BatchNames.formatCopiedNames(names, includeExtension = true))
    }
}
