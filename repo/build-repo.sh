#!/usr/bin/env bash
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$HERE/x86_64"
DISTRO="$(cd "$HERE/.." && pwd)"
CACHES=(/var/cache/pacman/pkg "$HOME/.cache/paru/clone")
mkdir -p "$REPO"

# Packages ship to other machines: never build with the host's -march=native.
export MAKEPKG_CONF="$HERE/makepkg-portable.conf"
[ -f "$MAKEPKG_CONF" ] || { echo "!! $MAKEPKG_CONF missing" >&2; exit 1; }

mem_kb="$(awk '/MemAvailable/{print $2}' /proc/meminfo)"
JOBS=$(( mem_kb / 1572864 ))
[ "$JOBS" -lt 1 ] && JOBS=1
[ "$JOBS" -gt "$(nproc)" ] && JOBS="$(nproc)"
export MAKEFLAGS="-j$JOBS" CMAKE_BUILD_PARALLEL_LEVEL="$JOBS"
echo "==> portable makepkg config, $JOBS parallel jobs"

REBUILD_FOREIGN=0
[ "${1:-}" = "--rebuild-foreign" ] && REBUILD_FOREIGN=1

LOCAL_PKGS=(yaml-cpp-0.8 quickshell-git caelestia-shell serpantinum-core serpantinum-audio serpantinum-gamma)

declare -A PINS=(
    [libcava]="1.0.0-1"
    [qt6-m3shapes-git]="r41.32ad9ce-1"
)

is_pinned() { [ -n "${PINS[$1]+x}" ]; }

find_pkg() {
    local name="$1" hit="" want="${PINS[$1]:-}"
    if [ -n "$want" ]; then
        for c in "$REPO" "${CACHES[@]}"; do
            hit="$(find "$c" -maxdepth 2 -name "${name}-${want}-*.pkg.tar.*" ! -name '*.sig' \
                   ! -name '*-x86_64_v3.pkg.tar.*' ! -name '*-x86_64_v4.pkg.tar.*' 2>/dev/null \
                   | sort -V | tail -1)"
            [ -n "$hit" ] && { echo "$hit"; return 0; }
        done
        return 1
    fi
    for c in "${CACHES[@]}"; do
        hit="$(find "$c" -maxdepth 2 -name "${name}-*.pkg.tar.*" ! -name '*.sig' \
               ! -name '*-x86_64_v3.pkg.tar.*' ! -name '*-x86_64_v4.pkg.tar.*' 2>/dev/null \
               | sort -V | tail -1)"
        [ -n "$hit" ] && { echo "$hit"; return 0; }
    done
    return 1
}

pkglist() { (cd "$1" && makepkg --packagelist 2>/dev/null | grep -v -- '-debug-'); }

echo "==> 1/4  Building the bite-os package"
rm -f "$DISTRO/pkg/bite-os/"bite-os-*.pkg.tar.*
bash "$DISTRO/tools/fetch-bundled-toys.sh"
( cd "$DISTRO/pkg/bite-os" && makepkg -f --noconfirm ) || {
    echo "!! makepkg failed for bite-os" >&2; exit 1; }
BITE_PKG="$(pkglist "$DISTRO/pkg/bite-os" | grep -E '/bite-os-[^/]*\.pkg\.tar' | head -1)"
[ -n "$BITE_PKG" ] && [ -f "$BITE_PKG" ] || { echo "!! freshly built bite-os package not found" >&2; exit 1; }
rm -f "$REPO/"bite-os-*.pkg.tar.*
cp "$BITE_PKG" "$REPO/"
echo "   -> $(basename "$BITE_PKG")"

echo "==> 2/4  Building pinned local packages"
missing=()
for p in "${LOCAL_PKGS[@]}"; do
    dir="$DISTRO/pkg/$p"
    want="$(pkglist "$dir" | head -1)"
    cached="$REPO/$(basename "${want:-none}")"
    if [ "$REBUILD_FOREIGN" -eq 0 ] && [ -f "$cached" ] && [ "$cached" -nt "$dir/PKGBUILD" ]; then
        echo "   cached  $p"; continue
    fi
    find "$REPO" -maxdepth 1 -name "${p}-[0-9r]*.pkg.tar.*" -delete
    if ( cd "$dir" && nice -n 19 makepkg -f --noconfirm --nodeps ) >"$DISTRO/repo/build-$p.log" 2>&1; then
        pkglist "$dir" | xargs -r cp -t "$REPO/"
        echo "   built   $p"
    else
        missing+=("$p"); echo "   FAIL    $p  (see repo/build-$p.log)"
    fi
done

echo "==> 3/4  Collecting foreign packages"
while read -r p; do
    [ -z "$p" ] && continue
    if is_pinned "$p"; then
        if f="$(find_pkg "$p")"; then
            cp "$f" "$REPO/"; echo "   ok    $p  (pinned ${PINS[$p]})"
        else
            missing+=("$p"); echo "   FAIL  $p  (pinned ${PINS[$p]} not found)"
        fi
        continue
    fi
    if [ "$REBUILD_FOREIGN" -eq 0 ] || [[ "$p" == *-bin ]]; then
        if f="$(find_pkg "$p")"; then
            cp "$f" "$REPO/"; echo "   ok    $p"; continue
        fi
        echo "   build $p"
    else
        echo "   build $p  (--rebuild-foreign)"
    fi
    nice -n 19 paru -S --rebuild --noconfirm --skipreview "$p" >/dev/null 2>&1
    if f="$(find_pkg "$p")"; then
        cp "$f" "$REPO/"; echo "   ok    $p  (built)"
    else
        missing+=("$p"); echo "   FAIL  $p"
    fi
done < "$HERE/foreign-packages.txt"

echo "==> 4/4  Indexing the repo"
ls -t "$REPO"/bite-os-*.pkg.tar.* 2>/dev/null | tail -n +2 | xargs -r rm -f
rm -f "$REPO"/bite-os.db* "$REPO"/bite-os.files*
repo-add "$REPO/bite-os.db.tar.gz" "$REPO/"*.pkg.tar.*
rm -f "$REPO/bite-os.db" && cp "$REPO/bite-os.db.tar.gz" "$REPO/bite-os.db"

echo
echo "Local repo: $REPO  ($(find "$REPO" -name '*.pkg.tar.*' ! -name '*.sig' | wc -l) packages)"
if [ ${#missing[@]} -gt 0 ]; then
    echo "!! Could not get: ${missing[*]}"
    exit 1
fi
echo "✓ All packages collected. Next: sudo bash build-iso.sh"
