#!/usr/bin/env sh
# Prune the build caches Flutter writes but never reclaims, and collect the
# built APKs outside build/.
#
# Flutter writes one .dart_tool/flutter_build/<config-hash>/ directory per build
# configuration (flavor x mode x abi split x target file) and one
# build/test_cache/<define-hash>.dill kernel per `flutter test` invocation, and
# it never deletes the entry of a configuration it is not building right now.
# Once the configuration changes again that entry is stale: nothing will ever
# read it, so only the newest ones are kept.
#
# Anything the next build regenerates on its own (Gradle intermediates,
# android/.gradle, build/<plugin>/) is deliberately left alone: deleting it
# would not keep the disk smaller, only make the next build slower.
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$SCRIPT_DIR/.."

# A cache entry written this recently may still belong to a running build.
FRESH_MINS=2

die() {
    echo "error: $*" >&2
    exit 1
}

usage() {
    cat <<'EOF'
Usage: scripts/clean_build_cache.sh [options]

Delete stale build caches and collect the built APKs into dist/<version>/.

Options:
  --dry-run             Print what would be deleted, then exit
  --keep N              Keep the N newest flutter_build configurations (default: 2)
  --keep-test-dills N   Keep the N newest test kernel caches (default: 1)
  --keep-dist N         Keep the N newest dist/<version>/ directories (default: 3,
                        0 keeps every version)
  --apk-dir DIR         Collect APKs under DIR instead of dist
  --no-apks             Do not touch the built APKs
  --tests-only          Only prune build/test_cache
  -h, --help            Show this help
EOF
}

DRY_RUN=false
KEEP_CONFIGS=2
KEEP_DILLS=1
KEEP_DIST=3
APK_DIR=dist
COLLECT_APKS=true
TESTS_ONLY=false

while [ "$#" -gt 0 ]; do
    case "$1" in
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        --keep)
            [ "$#" -ge 2 ] || die "--keep needs a value"
            KEEP_CONFIGS=$2
            shift 2
            ;;
        --keep-test-dills)
            [ "$#" -ge 2 ] || die "--keep-test-dills needs a value"
            KEEP_DILLS=$2
            shift 2
            ;;
        --keep-dist)
            [ "$#" -ge 2 ] || die "--keep-dist needs a value"
            KEEP_DIST=$2
            shift 2
            ;;
        --apk-dir)
            [ "$#" -ge 2 ] || die "--apk-dir needs a value"
            APK_DIR=$2
            shift 2
            ;;
        --no-apks)
            COLLECT_APKS=false
            shift
            ;;
        --tests-only)
            TESTS_ONLY=true
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            die "unknown argument: $1"
            ;;
    esac
done

case "$KEEP_CONFIGS" in
    ''|*[!0-9]*) die "--keep must be a number" ;;
esac
case "$KEEP_DILLS" in
    ''|*[!0-9]*) die "--keep-test-dills must be a number" ;;
esac
case "$KEEP_DIST" in
    ''|*[!0-9]*) die "--keep-dist must be a number" ;;
esac

TOTAL_KB=0
ENTRIES=0
LIST_FILE=$(mktemp)
trap 'rm -f "$LIST_FILE"' EXIT INT TERM

kb_of() {
    if [ -e "$1" ]; then
        _kb=$(du -sk "$1" 2>/dev/null | cut -f1)
        [ -n "$_kb" ] || _kb=0
    else
        _kb=0
    fi
    printf '%s' "$_kb"
}

mb_of() {
    printf '%s MB' "$(($1 / 1024))"
}

is_fresh() {
    [ -n "$(find "$1" -maxdepth 0 -mmin "-$FRESH_MINS" 2>/dev/null)" ]
}

# Keep the N newest entries matching a glob under a directory, delete the rest.
# $1 directory, $2 glob, $3 keep count, $4 label
prune_stale() {
    _base=$1
    _glob=$2
    _keep=$3
    _label=$4
    [ -d "$_base" ] || return 0
    # The entries are hash names, so word splitting on the glob is safe here.
    # shellcheck disable=SC2086
    ls -1dt "$_base"/$_glob 2>/dev/null > "$LIST_FILE" || :
    _index=0
    _freed=0
    _deleted=0
    while IFS= read -r _entry; do
        [ -n "$_entry" ] || continue
        _index=$((_index + 1))
        if [ "$_index" -le "$_keep" ]; then
            continue
        fi
        if is_fresh "$_entry"; then
            echo "skip (written in the last ${FRESH_MINS}min): $_entry" >&2
            continue
        fi
        _size=$(kb_of "$_entry")
        if [ "$DRY_RUN" = true ]; then
            echo "  would delete $_entry ($(mb_of "$_size"))"
        else
            if ! rm -rf -- "$_entry"; then
                echo "warning: could not delete $_entry" >&2
                continue
            fi
            echo "  deleted $_entry ($(mb_of "$_size"))"
        fi
        _freed=$((_freed + _size))
        _deleted=$((_deleted + 1))
    done < "$LIST_FILE"
    echo "$_label: $_deleted stale entries, $(mb_of "$_freed")"
    TOTAL_KB=$((TOTAL_KB + _freed))
    ENTRIES=$((ENTRIES + _deleted))
}

# Move the APKs produced by the last build out of build/, which the next build
# overwrites, then drop the duplicate copies Gradle leaves under
# build/app/outputs/apk/.
collect_apks() {
    _src=build/app/outputs/flutter-apk
    [ -d "$_src" ] || return 0
    _version=$(sed -n 's/^version: *//p' pubspec.yaml | head -n 1 | tr -d '\r')
    [ -n "$_version" ] || die "cannot read version from pubspec.yaml"
    _dest=$APK_DIR/$_version
    if [ "$DRY_RUN" = false ]; then
        mkdir -p "$_dest"
    fi
    _found=0
    _size_total=0
    for _apk in "$_src"/*.apk; do
        [ -f "$_apk" ] || continue
        _found=$((_found + 1))
        _apk_kb=$(kb_of "$_apk")
        _size_total=$((_size_total + _apk_kb))
        if [ "$DRY_RUN" = true ]; then
            echo "  would move $_apk to $_dest/"
            continue
        fi
        mv -f -- "$_apk" "$_dest/" || die "cannot move $_apk to $_dest"
    done
    # A checksum without its APK is left over from a build whose APK is gone.
    for _sha in "$_src"/*.apk.sha1; do
        [ -f "$_sha" ] || continue
        _apk_name=$(basename "$_sha" .sha1)
        if [ -f "$_dest/$_apk_name" ]; then
            if [ "$DRY_RUN" = false ]; then
                mv -f -- "$_sha" "$_dest/" || die "cannot move $_sha to $_dest"
            fi
        elif [ "$DRY_RUN" = false ]; then
            rm -f -- "$_sha"
        fi
    done
    if [ "$_found" -eq 0 ]; then
        echo "apks: nothing to collect"
    elif [ "$DRY_RUN" = true ]; then
        echo "apks: would collect $_found file(s) into $_dest/ ($(mb_of "$_size_total"))"
    else
        echo "apks: collected $_found file(s) into $_dest/"
    fi

    _dupes=build/app/outputs/apk
    [ -d "$_dupes" ] || return 0
    _size=$(kb_of "$_dupes")
    if [ "$DRY_RUN" = true ]; then
        echo "  would delete $_dupes ($(mb_of "$_size"))"
        TOTAL_KB=$((TOTAL_KB + _size))
    else
        if rm -rf -- "$_dupes"; then
            echo "apks: dropped the duplicate copies in $_dupes ($(mb_of "$_size"))"
            TOTAL_KB=$((TOTAL_KB + _size))
        else
            echo "warning: could not delete $_dupes" >&2
        fi
    fi
}

if [ "$TESTS_ONLY" = false ] && [ "$COLLECT_APKS" = true ]; then
    collect_apks
fi

if [ "$TESTS_ONLY" = false ]; then
    prune_stale .dart_tool/flutter_build '*/' "$KEEP_CONFIGS" "flutter_build"
fi
prune_stale build/test_cache/build '*.dill*' "$KEEP_DILLS" "test_cache"

if [ "$TESTS_ONLY" = false ] && [ "$COLLECT_APKS" = true ] && [ "$KEEP_DIST" -gt 0 ]; then
    prune_stale "$APK_DIR" '*/' "$KEEP_DIST" "dist"
fi

echo
if [ "$DRY_RUN" = true ]; then
    echo "dry run: would reclaim $(mb_of "$TOTAL_KB") from $ENTRIES stale entries"
else
    echo "reclaimed $(mb_of "$TOTAL_KB") from $ENTRIES stale entries"
fi
du -sk .dart_tool/flutter_build 2>/dev/null | awk '{ printf "remaining %-18s %5d MB\n", "flutter_build", $1 / 1024 }'
du -sk build/test_cache 2>/dev/null | awk '{ printf "remaining %-18s %5d MB\n", "test_cache", $1 / 1024 }'
df -Pk . | awk 'NR == 2 { printf "%-28s %5d MB\n", "free on drive", $4 / 1024 }'
