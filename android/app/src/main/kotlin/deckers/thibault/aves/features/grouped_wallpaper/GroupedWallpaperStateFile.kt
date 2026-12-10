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

package deckers.thibault.aves.features.grouped_wallpaper

import android.content.Context
import android.util.Log
import org.json.JSONObject
import java.io.File

/** One baked photo the renderer can show. */
data class GroupedWallpaperSlotFile(
    val id: Int,
    val entryId: Int,
    val photo: String,
    /** Display name of the photo, for the notification. */
    val title: String = "",
    /** Baked home effect; empty means the sharp [photo] is used. */
    val effectHome: String = "",
    /** Baked lock effect; empty means the sharp [photo] is used. */
    val effectLock: String = "",
    /**
     * The application URI of the photo.
     *
     * Only the app's displayed-slot snapshot needs it: the view page resolves the
     * entry from this slot when the renderer draws a generation the on-disk
     * `state.json` no longer matches.
     */
    val uri: String = "",
    /** Original photo width and height, for the view page's aspect. */
    val width: Int = 0,
    val height: Int = 0,
    /** Quarter turns the bake applied, so the view page can offer "unrotate". */
    val quarterTurns: Int = 0,
) {
    /** The file this slot draws on a surface, falling back to the sharp photo. */
    fun photoFor(lockScreen: Boolean): String {
        val effect = if (lockScreen) effectLock else effectHome
        return if (effect.isEmpty()) photo else effect
    }
}

/** One group of the notification rotation. */
data class GroupedWallpaperGroupFile(
    val id: String,
    val number: Int,
    val name: String,
)

/**
 * What the native side needs from the Dart-owned `state.json`.
 *
 * Only the fields the renderer and the notification use are read; everything is
 * optional so a file written by a newer build, or truncated by a crash, leaves
 * the wallpaper on its placeholder instead of crashing the service.
 */
data class GroupedWallpaperFileState(
    val generation: Int,
    val status: String,
    val groupId: String,
    val groupNumber: Int,
    val groupName: String,
    val count: Int,
    val current: Int,
    /** The older usage record, or -1 at the end of the walk. */
    val previous: Int,
    /** The newer record, or the fresh photo a forward step will show. */
    val next: Int,
    val slots: List<GroupedWallpaperSlotFile>,
    val doubleTap: String,
    val threeFinger: String,
    /**
     * Whether the user lets the wallpaper show its notification bar.
     *
     * Off means no bar and no foreground service at all, not a hidden one: the
     * setting answers "may this wallpaper keep a notification around", so the
     * service must post nothing. It mirrors [notificationSurfaces] and is kept
     * for a state written before the multi-select.
     */
    val notification: Boolean = true,
    /**
     * Where the user lets the bar appear.
     *
     * An empty set is "nowhere"; a single surface keeps the bar (and therefore
     * the foreground service) only while that surface is showing. The service
     * checks the keyguard, not this field alone, because the same state is drawn
     * on both surfaces.
     */
    val notificationSurfaces: Set<String> = setOf(NOTIFICATION_SURFACE_LOCK, NOTIFICATION_SURFACE_SHADE),
    /**
     * Which button set the bar shows while the phone is unlocked.
     *
     * `"group"` offers the group actions, anything else the wallpaper actions.
     * The lock screen ignores it and always offers the group actions, because
     * leaving the group on screen is what the lock protects.
     */
    val notificationActions: String = NOTIFICATION_ACTIONS_WALLPAPER,
    /**
     * How many photos the usage history keeps; `0` means recording is off.
     *
     * The bar greys its "previous" button through [canPrevious]; with recording
     * off the engine stops stepping back and no new history is written.
     */
    val historyLimit: Int = 200,
    /**
     * Whether switching the playing group is locked.
     *
     * The bar greys its previous/next group buttons: the app's own guard refuses
     * the command anyway, so an enabled button would only do nothing.
     */
    val switchLocked: Boolean = false,
    /**
     * The group the switch lock was set on, or empty when nothing is locked.
     *
     * The bar compares it with the group on screen, so a lock set elsewhere is
     * never reported as this group's own.
     */
    val switchLockedGroupId: String = "",
    /**
     * The rotation the bar cycles, in display order.
     *
     * The notification switches groups itself, so a tap changes the bar before
     * the app has baked the next frame; [name] is display text, not an ARB key.
     */
    val groups: List<GroupedWallpaperGroupFile> = emptyList(),
    /**
     * Whether "previous" has another recorded photo to step back to.
     *
     * The rewind stack lives in `state.json`; the bar only needs this flag to
     * grey the button, exactly when the engine would refuse the step.
     */
    val canPrevious: Boolean = false,
    /**
     * The state deliberately names the frame to draw.
     *
     * The renderer normally keeps the slot on screen when a newer state still
     * queues it after `current` (a promotion it made itself). A history step, a
     * group change and a restarted walk look the same in the queue, so this flag
     * tells it to honor `current` instead of keeping the old frame.
     */
    val navigated: Boolean = false,
    /**
     * Position of the current photo in the rewind stack.
     *
     * Only part of the bar's content key: it tells the user which record is on
     * screen, while [previous] and [next] decide what the buttons can do.
     */
    val rewindCursor: Int = 0,
    /**
     * How long a photo change fades, in milliseconds; `0` switches instantly.
     *
     * The app owns the preference: the renderer only animates, and it still
     * respects the system's animation switch.
     */
    val transitionMs: Int = DEFAULT_TRANSITION_MS,
    /**
     * How many baked frames the renderer keeps on the GPU.
     *
     * The app owns the switch; the renderer only trades memory for an instant
     * tap. The frame on screen is kept whatever this says.
     */
    val frameRetention: GroupedFrameRetention = GroupedFrameRetention.DEFAULT,
    /**
     * Whether the frames were baked with the home-screen scroll effect.
     *
     * It makes a frame `surface.height × aspect` wide, which is the case the
     * retention switch's `auto` value exists for: those frames are the expensive
     * ones to keep. Absent means a file written before the layout was recorded,
     * whose frames were surface-sized.
     */
    val scrollEffect: Boolean = false,
    /**
     * The single frame the lock screen draws when the group splits its surfaces.
     *
     * It is already the final decoy image (lock effects baked in), so the
     * renderer uploads [GroupedWallpaperSlotFile.photo] as-is and the notification
     * describes this photo instead of the home one. Null when the surfaces are
     * joined, in which case the lock screen draws [currentSlot]'s lock effect.
     */
    val lock: GroupedWallpaperSlotFile? = null,
    /** The range the decoy was baked from; empty when the surfaces are joined. */
    val lockRangeId: String = "",
) {
    fun slot(id: Int): GroupedWallpaperSlotFile? = slots.firstOrNull { it.id == id }

    /**
     * The slot to draw, or null when there is nothing to draw.
     *
     * `emptyGroup` and `unavailable` keep the slots the previous group baked:
     * Dart records the new group but deliberately leaves the frame on screen, so
     * an empty result or a failed sync does not blank the wallpaper. A first-run
     * `unavailable` has no slot, so it still draws nothing.
     */
    val currentSlot: GroupedWallpaperSlotFile?
        get() = if (status == STATUS_READY || status == STATUS_LOCKED || status == STATUS_DISABLED || status == STATUS_EMPTY_GROUP || status == STATUS_UNAVAILABLE) slot(current) else null

    /** Whether a forward step has a queued frame to show. */
    val canPromote: Boolean
        get() = (status == STATUS_READY || status == STATUS_LOCKED) && count > 1 && next >= 0

    /**
     * Whether the bar's "previous" has a queued frame to show.
     *
     * A legacy `locked` state still navigates: the range lock protects editing,
     * not the photos, and no build writes that status any more.
     */
    val canRegress: Boolean
        get() = (status == STATUS_READY || status == STATUS_LOCKED) && count > 1 && previous >= 0 && canPrevious

    /** Whether the unlocked bar offers the group actions by default. */
    val prefersGroupActions: Boolean
        get() = notificationActions == NOTIFICATION_ACTIONS_GROUP

    /** Whether the bar may be posted while the keyguard is showing. */
    val notificationOnLockScreen: Boolean
        get() = NOTIFICATION_SURFACE_LOCK in notificationSurfaces

    /** Whether the bar may be posted in the unlocked notification shade. */
    val notificationInShade: Boolean
        get() = NOTIFICATION_SURFACE_SHADE in notificationSurfaces

    companion object {
        const val STATUS_READY = "ready"
        const val STATUS_LOCKED = "locked"
        const val STATUS_DISABLED = "disabled"
        const val STATUS_EMPTY_GROUP = "emptyGroup"
        const val STATUS_UNAVAILABLE = "unavailable"

        const val ACTION_NONE = "none"
        const val ACTION_NEXT_ARTWORK = "nextArtwork"
        const val ACTION_VIEW_ARTWORK = "viewArtwork"

        /** The bar's default button sets, as `state.json` spells them. */
        const val NOTIFICATION_ACTIONS_WALLPAPER = "wallpaper"
        const val NOTIFICATION_ACTIONS_GROUP = "group"

        /** The notification surfaces, as `state.json` spells them. */
        const val NOTIFICATION_SURFACE_LOCK = "lock"
        const val NOTIFICATION_SURFACE_SHADE = "shade"

        /** The Dart default, for a file written before the setting existed. */
        const val DEFAULT_TRANSITION_MS = 300

        /** A corrupt or hand-edited file must not animate for a minute. */
        const val MAX_TRANSITION_MS = 2_000
    }
}

/**
 * The shared directory of the grouped wallpaper.
 *
 * It is separate from Muzei's `filesDir/muzei_wallpaper`, so the two live
 * wallpapers can never read each other's state, and it is created on demand so
 * the renderer can run before Flutter ever wrote a frame.
 */
object GroupedWallpaperStateFile {
    private const val TAG = "AvesGroupedWallpaper"

    const val DIR_NAME = "grouped_wallpaper"
    const val STATE_FILE_NAME = "state.json"
    const val RUNTIME_FILE_NAME = "runtime.json"

    /**
     * A lock tapped on the bar while the app was not listening.
     *
     * The lock itself is persisted by the app (AppMeta), which the native side
     * cannot write, so the tap is recorded here and adopted on the next start.
     */
    const val LOCK_REQUEST_FILE_NAME = "lock_request.json"

    /**
     * The pre-unlock snapshot, in device-protected storage.
     *
     * The service is `directBootAware`, so it starts before the first unlock,
     * when [root] (credential-encrypted) is unreadable. Dart mirrors the frame
     * the lock screen draws into this directory after every bake, and the
     * renderer draws it until the real state becomes readable.
     */
    const val BOOT_DIR_NAME = "grouped_wallpaper_boot"
    const val BOOT_PHOTO_FILE_NAME = "boot.webp"

    fun root(context: Context): File = File(context.filesDir, DIR_NAME)

    fun bootRoot(context: Context): File = File(context.createDeviceProtectedStorageContext().filesDir, BOOT_DIR_NAME)

    fun ensureBootRoot(context: Context): File {
        val root = bootRoot(context)
        if (!root.exists()) root.mkdirs()
        return root
    }

    /** The pre-unlock frame, or null when none was mirrored yet. */
    fun bootPhotoFile(context: Context): File? = File(bootRoot(context), BOOT_PHOTO_FILE_NAME).takeIf { it.isFile }

    fun stateFile(context: Context): File = File(root(context), STATE_FILE_NAME)

    fun runtimeFile(context: Context): File = File(root(context), RUNTIME_FILE_NAME)

    fun ensureRoot(context: Context): File {
        val root = root(context)
        if (!root.exists()) root.mkdirs()
        return root
    }

    /** Resolves a photo path of [state], or null when the file is missing. */
    fun photoFile(context: Context, photo: String): File? {
        if (photo.isEmpty()) return null
        val file = File(root(context), photo)
        return file.takeIf { it.isFile }
    }

    fun read(context: Context): GroupedWallpaperFileState? {
        val file = stateFile(context)
        if (!file.isFile) return null
        return try {
            val raw = file.readText()
            if (raw.isBlank()) return null
            val json = JSONObject(raw)
            val version = json.optInt("version", -1)
            val status = json.optString("status", "")
            if (status.isEmpty()) return null
            when (version) {
                1 -> readV1(json, status)
                2, 3, 4, 5, 6, 7 -> readQueued(json, status)
                else -> {
                    Log.w(TAG, "ignoring state.json of another version")
                    null
                }
            }
        } catch (e: Exception) {
            // A half-written file must never take the wallpaper service down.
            Log.w(TAG, "failed to read state.json", e)
            null
        }
    }

    /** v1 stored one photo and no queue. */
    private fun readV1(json: JSONObject, status: String): GroupedWallpaperFileState {
        val entryId = if (json.has("entryId") && !json.isNull("entryId")) json.optInt("entryId", -1) else -1
        val photo = json.optString("photo", "")
        val slots = if (entryId >= 0 && photo.isNotEmpty()) {
            listOf(GroupedWallpaperSlotFile(id = 0, entryId = entryId, photo = photo, title = json.optString("entryTitle", "")))
        } else {
            emptyList()
        }
        return GroupedWallpaperFileState(
            generation = json.optInt("generation", 0),
            status = status,
            groupId = json.optString("groupId", ""),
            groupNumber = json.optInt("groupNumber", 0),
            groupName = json.optString("groupName", ""),
            count = json.optInt("count", 0),
            current = if (slots.isEmpty()) -1 else 0,
            previous = -1,
            next = -1,
            slots = slots,
            doubleTap = GroupedWallpaperFileState.ACTION_VIEW_ARTWORK,
            threeFinger = GroupedWallpaperFileState.ACTION_NEXT_ARTWORK,
        )
    }

    private fun readQueued(json: JSONObject, status: String): GroupedWallpaperFileState {
        val slots = mutableListOf<GroupedWallpaperSlotFile>()
        val seen = mutableSetOf<Int>()
        val rawSlots = json.optJSONArray("slots")
        if (rawSlots != null) {
            for (i in 0 until rawSlots.length()) {
                val raw = rawSlots.optJSONObject(i) ?: continue
                val id = raw.optInt("id", -1)
                val entryId = raw.optInt("entryId", -1)
                val photo = raw.optString("photo", "")
                if (id < 0 || entryId < 0 || photo.isEmpty() || !seen.add(id)) continue
                slots.add(
                    GroupedWallpaperSlotFile(
                        id = id,
                        entryId = entryId,
                        photo = photo,
                        title = raw.optString("title", ""),
                        effectHome = raw.optString("effectHome", ""),
                        effectLock = raw.optString("effectLock", ""),
                        uri = raw.optString("uri", ""),
                        width = raw.optInt("width", 0),
                        height = raw.optInt("height", 0),
                        quarterTurns = raw.optInt("quarterTurns", 0),
                    ),
                )
            }
        }
        val gestures = json.optJSONObject("gestures")
        val lock = json.optJSONObject("lock")?.let { raw ->
            val entryId = raw.optInt("entryId", -1)
            val photo = raw.optString("photo", "")
            // The decoy is one frame, not a queue slot: `id` is never used by the
            // renderer, which keys its texture on the surface instead.
            if (entryId <= 0 || photo.isEmpty()) null else GroupedWallpaperSlotFile(
                id = -1,
                entryId = entryId,
                photo = photo,
                title = raw.optString("title", ""),
            )
        }
        val groups = mutableListOf<GroupedWallpaperGroupFile>()
        val rawGroups = json.optJSONArray("groups")
        if (rawGroups != null) {
            for (i in 0 until rawGroups.length()) {
                val raw = rawGroups.optJSONObject(i) ?: continue
                val id = raw.optString("id", "")
                if (id.isEmpty()) continue
                groups.add(
                    GroupedWallpaperGroupFile(
                        id = id,
                        number = raw.optInt("number", 0),
                        name = raw.optString("name", ""),
                    ),
                )
            }
        }
        // An absent list is a file from before the multi-select: the old boolean
        // meant both surfaces (or none). A present but empty list is "nowhere".
        val rawSurfaces = json.optJSONArray("notificationSurfaces")
        val surfaces: Set<String> = if (rawSurfaces != null) {
            buildSet {
                for (i in 0 until rawSurfaces.length()) {
                    val name = rawSurfaces.optString(i, "")
                    if (name == GroupedWallpaperFileState.NOTIFICATION_SURFACE_LOCK || name == GroupedWallpaperFileState.NOTIFICATION_SURFACE_SHADE) add(name)
                }
            }
        } else {
            if (json.optBoolean("notification", true)) {
                setOf(GroupedWallpaperFileState.NOTIFICATION_SURFACE_LOCK, GroupedWallpaperFileState.NOTIFICATION_SURFACE_SHADE)
            } else {
                emptySet()
            }
        }
        return GroupedWallpaperFileState(
            generation = json.optInt("generation", 0),
            status = status,
            groupId = json.optString("groupId", ""),
            groupNumber = json.optInt("groupNumber", 0),
            groupName = json.optString("groupName", ""),
            count = json.optInt("count", 0),
            current = json.optInt("current", -1),
            previous = json.optInt("previous", -1),
            next = json.optInt("next", -1),
            slots = slots,
            doubleTap = gestures?.optString("doubleTap", GroupedWallpaperFileState.ACTION_VIEW_ARTWORK)
                ?: GroupedWallpaperFileState.ACTION_VIEW_ARTWORK,
            threeFinger = gestures?.optString("threeFinger", GroupedWallpaperFileState.ACTION_NEXT_ARTWORK)
                ?: GroupedWallpaperFileState.ACTION_NEXT_ARTWORK,
            // A file written before the setting existed means "on", which is
            // what those builds did.
            notification = surfaces.isNotEmpty(),
            notificationSurfaces = surfaces,
            // Same rule for the button set: absent means the wallpaper actions.
            notificationActions = json.optString("notificationActions", GroupedWallpaperFileState.NOTIFICATION_ACTIONS_WALLPAPER),
            historyLimit = json.optInt("historyLimit", 200),
            switchLocked = json.optBoolean("switchLocked", false),
            switchLockedGroupId = json.optString("switchLockedGroupId", ""),
            groups = groups,
            canPrevious = json.optBoolean("canPrevious", false),
            navigated = json.optBoolean("navigated", false),
            rewindCursor = json.optInt("rewindCursor", 0),
            transitionMs = json.optInt("transitionMs", GroupedWallpaperFileState.DEFAULT_TRANSITION_MS).coerceIn(0, GroupedWallpaperFileState.MAX_TRANSITION_MS),
            // Absent means a file written before the switch existed: those
            // builds kept every frame.
            frameRetention = GroupedFrameRetention.parse(json.optString("frameRetention")),
            scrollEffect = json.optBoolean("scrollEffect", false),
            lock = lock,
            lockRangeId = json.optString("lockRangeId", ""),
        )
    }

    /**
     * Records a lock request, atomically, so the app can adopt it on the next start.
     *
     * A failed write only costs the immediate persistence: the app's own state
     * still answers the next lock tap.
     */
    fun writeLockRequest(context: Context, groupId: String) {
        try {
            val root = ensureRoot(context)
            val json = JSONObject()
                .put("groupId", groupId)
                .put("at", System.currentTimeMillis())
            val tmp = File(root, "$LOCK_REQUEST_FILE_NAME.tmp")
            tmp.writeText(json.toString())
            val target = lockRequestFile(context)
            if (!tmp.renameTo(target)) {
                target.delete()
                tmp.renameTo(target)
            }
        } catch (t: Throwable) {
            Log.w(TAG, "failed to write $LOCK_REQUEST_FILE_NAME", t)
        }
    }

    fun lockRequestFile(context: Context): File = File(root(context), LOCK_REQUEST_FILE_NAME)

    /**
     * Records the slot the renderer promoted to.
     *
     * Dart adopts it on the next refill, so the slot the renderer left behind is
     * baked again. The generation ties the record to the state it was derived
     * from: a newer state makes the record stale and it is ignored.
     */
    fun writeRuntime(context: Context, generation: Int, current: Int, next: Int, refillRequested: Boolean) {
        try {
            val root = ensureRoot(context)
            val json = JSONObject()
                .put("generation", generation)
                .put("current", current)
                .put("next", next)
                .put("refillRequested", refillRequested)
            val tmp = File(root, "$RUNTIME_FILE_NAME.tmp")
            tmp.writeText(json.toString())
            val target = runtimeFile(context)
            if (!tmp.renameTo(target)) {
                target.delete()
                tmp.renameTo(target)
            }
        } catch (t: Throwable) {
            // A lost runtime only costs one extra bake; never fail the renderer.
            Log.w(TAG, "failed to write runtime.json", t)
        }
    }
}
