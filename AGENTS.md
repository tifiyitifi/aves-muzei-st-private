# AGENTS.md

Aves — a Flutter/Android gallery and metadata explorer app. This is an application, not a library, and it is a **fork** of `deckerst/aves` (upstream does not accept PRs, see `README.md`). The root is the app and `plugins/*` are members of a single pub workspace.

Read the critical rules first, then the toolchain and workflow sections.

## Critical rules

- Never push to `upstream`. Never commit on `main`. Do development on `avest-dev` (the visible-range/wallpaper line), branching from `muzei-dev` when it needs the latest Muzei work.
- New features go in `lib/features/<feature>/`, not scattered into upstream-owned trees.
- New code logs through the fork logger in `lib/features/logging/`, not raw `debugPrint`.
- Never hardcode user-facing strings: every new string ships its `app_en.arb` key (other locales are translated later).
- Never change a database schema version without a matching migration and test.
- Run code generation after any Drift/Freezed change; generated files are committed.
- Never commit a flavor swap or generated `lib/l10ngen/`.
- Do not refactor, rename, or reformat upstream/adapted code beyond what the task needs.
- No placeholders or `TODO`s: `./flutterw analyze` and `./flutterw test` must pass.

## Remotes & push policy

- `upstream` = `deckerst/aves` (**public, third-party**). It is used **only to pull/fetch code**. **Never push to it** — its push URL is intentionally set to `DISABLE`, so a push attempt fails.
- `origin` = `tifiyitifi/aves-muzei-st-private` (**private**). All work is pushed here.
- Keep `main` an unmodified mirror of `upstream/main`; do development on `avest-dev` instead of committing on `main`. `muzei-dev` stays the integration branch for the Muzei wallpaper work that `avest-dev` is built on.

## Fork discipline & feature layout

This repo is a fork, so keeping the diff against `upstream` small matters more than any local style preference — it decides whether upstream updates stay mergeable.

- Put every **new feature** in `lib/features/<feature>/` as a self-contained slice (`model/`, `services/`, `widgets/`, plus `view/`, `provider/`, `db/` as needed).
- A feature slice is production code only: put its tests in `test/features/<feature>/`, mirroring `lib/features/<feature>/`. Never place test files inside the slice.
- Touch upstream-owned trees (`lib/model`, `lib/services`, `lib/widgets`, `lib/view`, `lib/convert`, ...) only for the minimum cross-cutting wiring (DI/`get_it` registration, a route, a settings entry point).
- Keep changes additive and localized so a fork slice can be dropped cleanly if upstream ships the same capability.
- Inside a feature slice, package by **domain/feature**, not by technical layer: no shared `tables/`, `dao/`, `models/` catch-alls. Each domain gets its own subdirectory that owns its table, queries and mapping, and exposes a small domain-typed interface. Adding a capability adds a slice, not edits spread across several shared files.
- Track each feature's documentation in `docs/features/<feature>/` (spec, design, rule register, recurrences, decisions); start from `docs/README.md`, and update the register in the same change as the behaviour.

## Feature documentation (SDD / TDD / BDD)

Every fork slice is specified, its rules are registered, and its tests are its acceptance criteria. The template and the coverage-token contract live in `docs/README.md`; this section is what makes them mandatory.

**SDD — the spec is the source of truth.**

- A feature's requirements live in `docs/features/<feature>/spec.md` as EARS sentences: `WHEN <trigger>, THE SYSTEM SHALL <response>`. One observable behaviour per sentence.
- `design.md` holds the mechanism (pipeline, data model, invariants, anti-patterns); it explains *how*, never replaces the *what* in `spec.md`.
- `decisions/` is append-only: a reversed decision keeps its text and gains a `Superseded by` line. Never delete a decision to hide a reversal.
- `README.md` carries status, scope, version facts and the code map; `tasks.md` and `recurrences.md` are optional until they have content.
- `docs/README.md` indexes every slice. A new slice lands with its docs directory, its index row and its rule-check wrapper in the same change; a slice deliberately left undocumented is listed with an exemption reason, not omitted.
- A behaviour change updates `spec.md` and `rules.md` in the same commit as the code. A fix that ships without a rule is invisible to the next change.

**BDD — style only, no Gherkin runner.**

- Flutter's `test()`/`testWidgets()` remains the executor. A test name is the behaviour sentence (`a failed row rewrite does not carry the album state over`), so the register can point at it without a translation layer.
- `rules.md` is the case register: one row per case with an ID, the case, the behaviour (WHEN/SHALL), why it exists, and its coverage token. Rows are grouped by domain, not by file.
- Do not add `flutter_gherkin`, `.feature` files or a second scenario runner: the register plus the test names are the BDD layer.

**TDD — a rule cannot claim coverage it does not have.**

- Behaviour changes in testable layers start with a failing test (Red → Green → Refactor). A bug fix adds the regression test that reproduces it.
- Every rule row names its evidence: `F:<test file stem>#<exact test name>`, `M` for a step only a device can verify (listed in `testing.md`), or `-:<reason>` for a behaviour the host deliberately cannot falsify. An empty or invented token fails the register check.
- Resolve the register after editing it: `pwsh -NoProfile -File scripts/check-feature-rules.ps1 -Feature <feature>`, or the feature wrapper (`check-batch-rules.ps1`, ...). It is a doc check, not part of `flutter test`.
- The whole tree is audited by `scripts/check-feature-docs.ps1`: every `lib/features/*` slice has an index row, a documented slice keeps `README.md`, `spec.md`, `rules.md` and a decision, an exemption carries a reason, and every documented register has a wrapper the index lists. `-All` resolves every register, `-Range a..b` the ones the range touched.
- `.githooks/pre-push` runs `scripts/run-feature-doc-gate.sh -Range <range>` after the privacy gate: CI has no dev-branch trigger, so the hook is the only place a register is resolved before it leaves the machine.
- When writing a rule exposes a behaviour with no test, either add the test or record why it is unfalsifiable. Do not lower the rule to match the code.
- A rule that stops being true is superseded, never deleted: keep the row and point at the row or decision that replaced it.

## Toolchain and setup

- Flutter is pinned via the `.flutter` git submodule and invoked through `./flutterw` (passsy/flutter_wrapper). The pinned version lives in `pubspec.yaml` (`flutter:` under `environment`) and `.metadata`.
- `.flutter` is uninitialized on a fresh clone; `./flutterw` auto-runs `git submodule update --init` (needs network). Running a system-wide `flutter` directly uses the wrong pinned version.
- `./flutterw` and every `scripts/*.sh` are POSIX shell scripts; there is no `.bat`/`.ps1` wrapper, so run them from a bash-like shell on Windows.
- `android/settings.gradle.kts` requires `android/local.properties` containing `flutter.sdk` (created by Flutter tooling).
- Signed builds need `android/key.properties` copied from `android/key_template.properties` (also holds `googleApiKey`). Without it, release signing is skipped.
- Debug/profile builds are signed with the shared keystore committed at `android/app/debug.keystore` (alias `androiddebugkey`, password `android`), so builds from different machines share one signature and can update each other.
- The Android `versionCode` is kept in `android/version.properties` and auto-incremented by `.githooks/pre-commit`; enable the hook once per clone with `git config core.hooksPath .githooks` (the build falls back to the pubspec build number if the file is missing).
- JDK 21 is required; Gradle downloads Temurin via the foojay toolchain resolver if absent.

## Flavors (read this before any build/run)

There are four flavors: `play`, `izzy`, `libre`, `custom` (the last is the private fork build with a distinct application id and no Crashlytics). Flavor dependencies are set by swapping the root manifest, not by conditionals:

**Only `custom` is maintained in this fork.** `play`, `izzy`, `libre` are kept for upstream parity and comparison only; no development, testing, or release work targets them. Do not switch to them for local work — the committed root is already `custom`.

- `scripts/apply_flavor_<flavor>.sh` copies `flavors/pubspec_<flavor>.yaml` and `.lock` over the root `pubspec.yaml`/`pubspec.lock`, then runs `pub get --enforce-lockfile`.
- Always apply the matching flavor before `pub get`/`run`/`build`. Entrypoints: `lib/main_play.dart`, `lib/main_izzy.dart`, `lib/main_libre.dart`, `lib/main_custom.dart` (plus `lib/main_play_test_editor.dart` for intent debugging).
- Applying a flavor overwrites tracked root files, so `git diff` will show them; don't commit flavor swaps by accident. The committed root is `custom`, so it is `play`/`izzy`/`libre` that produce a local diff.
- Platform backends are swapped by choosing different workspace members that share the same Dart package name:
  - `aves_services_google` (play, izzy, custom) vs `aves_services_none` (libre) → imported as `aves_services_platform`.
  - `aves_report_crashlytics` (play) vs `aves_report_console` (izzy, libre, custom) → imported as `aves_report_platform`.
    - Repository-wide `flutter analyze` skips `aves_report_crashlytics` (`analysis_options.yaml`): it is a play-only backend outside the `custom` workspace, and it has no tests. Point analysis under the play flavor (`./flutterw analyze plugins/aves_report_crashlytics`) still checks it.
  - Video uses `aves_video_mpv`; `aves_video_exo` exists but is commented out in every flavor.
- The committed root `pubspec.yaml` is the **`custom`** variant (the fork's primary build) and matches `flavors/pubspec_custom.yaml`; the root `pubspec.lock` matches `flavors/pubspec_custom.lock`. Apply `play` explicitly only for upstream comparison.
- Every pub dependency lives in **all** `flavors/pubspec_<flavor>.yaml` (+ `.lock`), since a flavor swap replaces the root manifest. Add new dependencies there too, or regenerate the flavor files.

## Commands

Order matters: `pub get` → codegen (if needed) → `gen-l10n` → `analyze`/`test`/build.

- `./flutterw pub get` — a single root command resolves all workspace packages.
- Code generation (required after any Drift/Freezed change; run with the pinned SDK): `./flutterw pub run build_runner build --delete-conflicting-outputs`.
- `./flutterw gen-l10n` — **required**. `lib/l10ngen/` is generated and gitignored, and is imported by `lib/l10n/l10n.dart` and `lib/theme/styles.dart`; nothing compiles until it exists. Re-run after editing any `.arb`.
- `./flutterw analyze`
- `./flutterw test`
- Single test file: `./flutterw test test/model/filters_test.dart`
- Single test name: `./flutterw test --plain-name "some test"`
- Run: `./flutterw run -t lib/main_custom.dart --flavor custom`
- Profile build (what CI uses to type-check Android): `./flutterw build apk --profile -t lib/main_custom.dart --flavor custom`
- Local build-and-install shortcut: `scripts/build_install.sh [debug|profile|release]` — detects the connected device's ABI, builds the `custom`-flavor split APK for **that ABI only** (`--target-platform`, default mode `profile`), installs it with `adb install -r`, and verifies the ABI version-code offset against `dumpsys`. Run it from a bash-like shell; use `--serial` with multiple devices, `--codegen` after Drift/Freezed changes, and `--dry-run` to preview. `release` requires `android/key.properties` or the `AVES_*` signing env vars. Other flavors are for upstream comparison only; local installs always target `custom`.
- Build cache cleanup: `scripts/clean_build_cache.sh` — Flutter keeps one `.dart_tool/flutter_build/<config-hash>/` per build configuration and one `build/test_cache/<define-hash>.dill` per `flutter test` invocation and deletes neither, so both grow without bound. The script keeps the newest entries (`--keep`, default 2; `--keep-test-dills`, default 1), deletes the stale ones, moves the built APKs to `dist/<version>/`, and drops the duplicate copies under `build/app/outputs/apk/`. `build_install.sh` runs it after a verified install unless `--no-clean` is passed; `--tests-only` is the cheap variant to run after a test session, `--dry-run` lists what would go. It only touches this project's caches — not `.flutter`, `PUB_CACHE`, Gradle's user home or the NDK.
- Screenshots (upstream comparison only): `./flutterw drive --flavor play -t test_driver/driver_screenshots.dart --profile` (needs a connected device/emulator), then `scripts/screenshot_post_process.sh` (needs ImageMagick 6).

CI (`quality-check.yml`) has two jobs: `analyze_flutter` runs exactly `apply_flavor_custom.sh`, `gen-l10n`, `analyze`, host `sqlite3` install, `test` (the flavor step also fetches packages); `analyze_codeql` profile-builds the `custom` APK to scan Android code. Generated code is committed, so CI does not run codegen. There is no scheduled run: everything happens on push/PR.

CI (`build-custom-apk.yml`) builds a signed `custom`-flavor release APK **only on a push to the `release` branch** (manual dispatch builds too, but neither publishes nor uploads). Signing secrets: `KEYSTORE`, `STORE_PASSWORD`, `KEY_PASSWORD`, `KEY_ALIAS` (optional `GOOGLE_API_KEY`). A push to **`release`** auto-tags `v<X.Y.Z>` (skipped when the tag already exists), extracts that section from `CHANGELOG.md` via `scripts/extract_log.py`, and publishes a GitHub Release with the APK and `SHA256SUMS.txt`. So a release is created only when `X.Y.Z` is bumped.

### CI is not a build farm

Local development owns the build loop: run `./flutterw analyze`, `./flutterw test` and `./flutterw build apk ...` on your machine and make them pass. Do not push to a dev branch expecting CI to compile for you, and never add a trigger that builds the APK outside the release path — the private account's Actions storage is only 0.5 GB.

- An uploaded artifact is the expensive part, not the run: a universal `custom` APK is ~100-300 MB (three ABIs plus the mpv native libs) and the repo default keeps it for **90 days**. A few dev pushes once filled the entire quota.
- The APK artifact therefore exists only for the `release` job that consumes it in the same run, with `retention-days: 1`; dev-branch and PR triggers are commented out **on purpose** (see the workflow comments) and manual dispatch is deliberately artifact-free.
- Do not re-add a `schedule:` cron for "periodic verification" of unchanged code.

## Architecture & layering

- `lib/model` (domain), `lib/view/src` + `lib/view/view.dart` (shared enums/actions re-exported across layers), `lib/services` (platform-facing, registered via `get_it`), `lib/widgets` (UI).
- `lib/features/**` is the fork-only layer for new features, isolated from upstream-owned trees.
- Many files are deliberate adaptations of Flutter/package sources (`lib/widgets/common/basic/*`, `lib/services/common/output_buffer.dart`, etc.; the full list is in `pubspec.yaml` comments). Keep them close to upstream rather than refactoring them as ordinary app code.

## Selection (XOR-range)

Every surface that supports multi-select must support the XOR-range gesture. It is what makes picking a long run of rows one action instead of many.

- **Rules.** A tap toggles one item and moves the anchor to it. A long press while already selecting flips every item between that anchor and the pressed item, then moves the anchor to the pressed item. The interval **excludes the anchor and includes the target**, so ranging back undoes exactly what ranging forward added (both endpoints survive), and repeated ranges compose.
- **Guards.** No anchor, an endpoint missing from the visible ordered list (row filtered out or scrolled away), or a press on the anchor itself degrades to a single toggle. Unselectable rows take no part in an interval: they are skipped, never flipped through.
- **Anchor ownership.** The anchor lives in `Selection` (`lib/model/selection.dart`): `toggleSelection` moves it, `browse`/`clearSelection`/`markAll` drop it. Do **not** keep a per-page anchor — call sites only pass the visible ordered items.
- **Range logic** lives in `lib/features/selection_xor/` as an extension on `Selection`; call sites use `Selection.rangeXorTo(orderedItems, target)` and never re-implement the math.
- **The one gesture seam** is `lib/widgets/common/grid/selector.dart` (`GridSelectionGestureDetector`). Collection grids and every `FilterGridPage` (albums, tags, places, countries, states, visible range, wallpaper groups) go through it, so a tap/long-press wired there reaches all of them. Tile-level tap handlers must call `toggleSelection` (which already moves the anchor), not mutate the selection directly.
- **Paint-drag is a separate contribution, not a rival.** A long press that then moves keeps the existing additive/erase painting from the pressed row; the range flip settles only the rows between the anchor and that row. Do not "unify" the two.
- **Out of scope:** single-item pick pages and the viewer's one-entry toggle have no ordered multi-select list. Section-wide picks stay all-or-nothing. TV focus and desktop `Shift+click` ranges are not wired yet.
- **Tests** live in `test/features/selection_xor/` and must cover the interval, the degradation paths and the declared-mark path before the behaviour changes.

## Settings engine (v1 / v2)

`lib/features/meta_settings/` is the fork-only settings engine; `lib/model/settings` and `lib/widgets/settings` stay upstream-owned (v1).

- **Two independent stores, one switch.** v1 is `SharedPrefSettingsStore` (upstream `SharedPreferences`); v2 is `MetaSettingsStore` (Drift `settingsValues`, sparse overrides with a self-describing `type`). `SettingsStoreRouter` — the single `settingsStore` — delegates by the `settings_engine` gate in `SharedPreferences`; the gate key is hidden from `getKeys` and preserved across `clear`. The gate defaults to **v2**.
- **One-time seed.** `MetaSettingsSeeder` copies v1's non-internal settings into an empty v2 once (marker in `appMeta`); the two stores stay independent afterwards.
- **Switch is immediate** (`SettingsEngineController`): it reloads the newly authoritative store, replays the per-key change events so `updateStream` listeners re-apply, then notifies; `SettingsHost` swaps the surface in place.
- **The v2 surface is catalog-driven.** Adding a setting = adding a `SettingDef` to `lib/features/meta_settings/data/catalog.dart`; the generic renderer (`SettingRow`) dispatches on `SettingWidgetKind`. Keys/titles are compile-checked; `validateMetaSettingsCatalog` plus `test/features/meta_settings/catalog_test.dart` (release gate) enforce uniqueness, per-kind completeness and full-category coverage.
- **Writes** of generic `toggle`/`enumPick` defs go through `MetaSettingsEngine` → `SettingsAccess.set`; a def whose setter has internal side effects declares a `mutator` (e.g. `calendar` resets the cached locale). Enum values persist by `name`. A `custom` editor that needs multi-key or async side effects (e.g. `locale`, `autoExportPath`, the burst patterns) calls the typed setters directly, bypassing the engine and its guard.
- **Isolation:** the v2 surface never imports upstream settings code. Generic app components (`AvesScaffold`, `AvesExpansionTile`, `AIcons`, dialogs) stay shared; fork-owned copies of small tiles live in `lib/features/meta_settings/view/widgets/`, and complex editors delegate to existing sub-pages via `metaPageRegistry`.
- **Schema:** the `settingsValues` table is schema version 2 (`MigrationV2`); a schema bump needs a matching migration and upgrade test.

## Design principles (A Philosophy of Software Design)

- Complexity is dependencies plus obscurity; prefer designs that reduce both.
- Deep modules: keep a module's public interface small and domain-typed, and hide its implementation (schema, column names, SQL, serialization) inside it.
- Information hiding: a design decision lives in exactly one module; do not leak it across slices or layers.
- Pull complexity downwards: lower modules absorb the hard parts so callers and composition roots stay thin.
- Different layer, different abstraction: keep the upstream seams (`LocalMediaDb`, `SettingsStore`) separate from the backing engine's concepts.
- Prefer composition: a thin composition root wires self-contained slices; adding a capability adds a slice. Organize by feature the way Vue composables group one concern behind a small interface and are then composed, rather than spreading code across option-style buckets.

## Tech stack for new features (`lib/features/**`)

New fork-only features must reuse the existing stack, not introduce a parallel one.

- **State:** keep `provider` + `ChangeNotifier`. Expose feature state as a `ChangeNotifier` (or an immutable value held by one) and read shared state via `context.select`/`context.watch` (`Settings`, `CollectionSource`, `CollectionLens`, ...). **Do not add a second global-state library.**
- **Widgets:** `HookWidget` (`flutter_hooks`) is allowed for feature-local ephemeral state and controllers; keep `StatefulWidget` where a custom `State` lifecycle is needed. Do not retrofit existing/upstream widgets to hooks.
- **Services:** register platform-facing services with `get_it`, as the rest of the app does.
- **Logging:** consume the fork facade in `lib/features/logging/` (`Log` / `AreaKeyLog` + `LogKeys`) instead of raw `debugPrint`. Declare a feature's channel key in its own slice (e.g. `log.<feature>`) rather than adding to a shared catch-all. Do not mass-migrate existing upstream `debugPrint` call sites.
- **Models:** for **new feature** value/DTO/state models use `freezed` (+ `json_serializable` when serialized); codegen is already in the toolchain, and it removes hand-written `copyWith`/`==`/`hashCode`. Keep **entities / mutable identity-based models** (e.g. `AvesEntry`) and upstream models (`lib/model`, `aves_model`) hand-written + `equatable`; do not convert them. Use plain Dart `enum`s, and map Drift row classes to feature models via adapters (never expose Drift types to the UI).
- **Dependencies:** prefer reusing existing packages; every new dependency must also land in the flavor manifests (see Flavors).

## Persistence & database

- Persist through the app's single database layer; do not open ad-hoc SQLite connections or side files. Keep the existing `LocalMediaDb` / `SettingsStore` interfaces as the seam so the backing engine stays swappable.
- **Migrations:** never change the schema version without a matching migration and a test that upgrades from the previous version. Migrations are forward-only and verified.
- **Settings persistence migration** (SharedPreferences → database) must stay **rollback-safe**: a gate selects the authoritative source, and disabling it restores the previous behaviour losslessly. Unavailable settings rows are hidden, not merely inert.
- **Threading:** heavy database work must not run on the UI isolate.
- **Generated code:** codegen output (`*.g.dart`, `*.freezed.dart`) is committed and confined to fork-owned paths; regenerate after schema/model changes.
- Data-migrating changes need a backup/verify/rollback story before release.

## Localization

- ARB sources: `lib/l10n/app_<lang>.arb`, template `app_en.arb`; config in `l10n.yaml`. Generated output goes to `lib/l10ngen/`.
- Development is **English-only**: add every new UI string to `app_en.arb` in the same change. Other locales (`app_zh.arb`, ...) are translated **afterwards**, written directly into their ARB files.
- Never hardcode user-facing strings or build display text by concatenation; consume via `context.l10n.<key>` and use ARB placeholders with runtime args.
- When adding a platform locale also update `android/app/src/main/res/values-<lang>/strings.xml` and `lib/widgets/settings/language/locales.dart`.

## Testing

- Unit/widget tests live in `test/` (run with `./flutterw test`); integration driver tests live in `test_driver/` and run via `./flutterw drive` on a connected device/emulator (they are not picked up by `flutter test`).
- Mirror the source layout: tests for `lib/features/<feature>/` live in `test/features/<feature>/` (e.g. `lib/features/logging/log.dart` → `test/features/logging/log_test.dart`); `lib/features/**` holds production code only.
- **TDD for behaviour changes** in testable layers (`lib/model`, `lib/services` logic, `lib/utils`, filters/parsers, and `lib/features/*/model|services`): Red → Green → Refactor — write or adjust the failing test first.
- Every rule in a feature's `rules.md` must resolve to a test name, a device step or a documented exemption; see **Feature documentation (SDD / TDD / BDD)**.
- **Exempt:** UI widgets/layout, adapted third-party sources, platform channels (video/Google/report/Android native), and flavor/build config. For bug fixes, add a regression test that reproduces the bug first whenever feasible.
- Tests that need platform services must call `setUpAllServices()` / `setUpServices()` from `test/common.dart`, which registers in-memory fakes (SharedPreferences, media/db/storage services). Don't hit real platform channels.
- Database tests use an in-memory database; `test/common.dart` forces a POSIX `p.Context` so path tests behave the same on Windows.
- **Database tests on a Windows host need a full native sqlite3.** `flutter test` runs on the host VM without the plugin bundling step, so `sqlite3_flutter_libs` supplies nothing there and `test/helpers/sqlite3_loader.dart` fails loudly instead of skipping. Point `AVES_SQLITE3_DLL` at a full build, e.g. `setx AVES_SQLITE3_DLL "%LOCALAPPDATA%\aves-dev\sqlite3\sqlite3.dll"` (new shells only). Do **not** use `%SystemRoot%\System32\winsqlite3.dll`: Microsoft's build has no working `localtime` modifier, so `datetime('now','localtime')` returns NULL, every month/day section header query comes back empty, and the paged lens blocks instead of showing rows (77 collection-paging tests fail). Linux/macOS need nothing.

## Version bump checklist

From the comment in `pubspec.yaml`, in order: bump `version:` in `pubspec.yaml`, update `CHANGELOG.md`, update `whatsnew/whatsnew-en-US`, then run `scripts/apply_version_bump.sh` (regenerates changelogs + all three flavor manifests).

- The `+N` build number is derived from `android/version.properties` and is rewritten by `scripts/sync-version-code.sh` (called by `.githooks/pre-commit`, covering the root pubspec **and** every `flavors/pubspec_*.yaml`). **Never hand-edit `+N`** — only the `X.Y.Z` marketing version is manual.
- Release tags are `v<X.Y.Z>` (the `+N` part is dropped).

## Releases

Fork releases are produced from the **`release`** branch: pushing it triggers `build-custom-apk.yml`, whose `release` job auto-tags `v<X.Y.Z>`, extracts the matching `CHANGELOG.md` section (`scripts/extract_log.py`), and publishes a GitHub Release with the signed `custom` APK and `SHA256SUMS.txt`.

- A release is created **only when `X.Y.Z` is bumped** — the tag check is idempotent, so ordinary pushes to `release` only build.
- `versionCode` must increase per release for Android to upgrade. That bump happens on every commit (`.githooks/pre-commit`), so a release must include one.
- Release procedure: bump `X.Y.Z` in `pubspec.yaml` → add a `## ...[vX.Y.Z]` section to `CHANGELOG.md` → commit (hook enabled) → update `release` from `muzei-dev` → push `release`.
- The upstream `release.yml` is guarded to run only in `deckerst/aves`; the fork never uses it.

## Local privacy gate

The repository is shared and may be published; the machine it is built on is not. A real local path, a personal media title or a signing file must never reach a tracked file, a commit message, a release note or an issue.

- `scripts/check-local-paths.ps1` reads what git is about to publish: a drive path, a UNC share, a home directory, a local data file (`.ai_tmp/` except the tracked `_common/`, `key.properties`, `local.properties`, databases, APKs, logs) and any term in the gitignored `.ai_tmp/local_text/deny-list.txt`. Documented stand-in roots (`C:\work\library`, `C:/tmp/a.png`, ...) and the upstream maintainer's documented home are accepted; everything else after a drive letter is local.
- The tracked hooks run it: `.githooks/pre-commit` checks the staged change before the version bump, `commit-msg` checks the message, `pre-merge-commit` covers a merge that commits by itself, and `pre-push` checks the exact push range (the backstop for `--no-verify`). `core.hooksPath` must be `.githooks` (one-time `git config core.hooksPath .githooks`).
- Commit the hook scripts with mode `100755` (`git add --chmod=+x .githooks/commit-msg .githooks/pre-merge-commit .githooks/pre-push scripts/run-local-privacy-gate.sh`): Windows git runs a hook regardless, but a Unix clone does not.
- `scripts/setup-local-privacy-gate.ps1` scaffolds the deny list from the tracked example on first run and adds the machine account name. The filled-in list is local and gitignored; never commit it.
- `scripts/test-local-privacy-gate.ps1` runs the cases against throwaway repositories. Re-run it after changing the checker, and `scripts/check-local-paths.ps1 -All` to audit the tracked tree (an already-committed path is a warning, not a failure).
- The gate fails open when PowerShell is missing, does not read binary content (it warns instead), is not run by CI, and a `--no-verify` commit skips the commit-side hooks. The manual rule still applies: use stand-ins (`C:\work\library`, `a.mp4`, `book-a`), never the real path or title.
- Do not add a short term to the deny list: it is a case-insensitive substring, so a name inside an ordinary word blocks every edit to that file.

## AI session conventions

- Reply in the user's language (Chinese / English / mixed).
- Never write a real local path or media title into a tracked file, commit message or issue; the local privacy gate checks commits and pushes, but stand-ins are the first line of defense.
- Write every temporary artifact (commit messages, draft notes, generated lists) under `.ai_tmp/commit_info/` — the gitignored scratch space. Never create them at the repo root, and never `git add` them: `commit_msg.txt` once slipped into a commit that way.
- Never commit a flavor swap (`scripts/apply_flavor_*` output) or generated `lib/l10ngen/`.
- No placeholders, partial code, or `// TODO: implement later`; every change must compile and pass `./flutterw analyze` + `./flutterw test`.
- Comments explain the "Why"/design intent, not the "What"; concise English.

## Code conventions

- `analysis_options.yaml`: `formatter.page_width: 240`, `trailing_commas: preserve`; enforced lints include single quotes, `always_declare_return_types`, `unawaited_futures`, and `prefer_const_*`.
- Prefer `const` constructors, avoid `dynamic`, and declare explicit return types.
- New code imports through full `package:` URIs (e.g. `package:aves/features/...`), never relative paths. The only exception is a file under `test/` importing another file under `test/`, which a package URI cannot address.
