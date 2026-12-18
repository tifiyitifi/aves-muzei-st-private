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

package deckers.thibault.aves.features.live_wallpaper_refill

/**
 * The wall-clock grid of the automatic advance.
 *
 * The chain of one-time runs keeps its phase from an anchor instead of
 * restarting a full interval after every run: a bake takes seconds and a doze
 * delay can take minutes, so resetting would push every later change back by
 * that much. A boundary that runs late skips the rounds it missed instead of
 * bursting through them, since a round that nobody saw has nothing to catch up.
 */
internal object AutoAdvanceGrid {
    /**
     * The next grid instant strictly after [now].
     *
     * A missing anchor starts a fresh interval. An anchor more than one period
     * ahead means the wall clock moved backwards, so it is treated the same way
     * instead of hiding the boundary days away.
     */
    fun next(anchor: Long, periodMs: Long, now: Long): Long {
        if (anchor <= 0L) return now + periodMs
        if (anchor - now > periodMs) return now + periodMs
        if (anchor > now) return anchor
        return anchor + ((now - anchor) / periodMs + 1) * periodMs
    }
}
