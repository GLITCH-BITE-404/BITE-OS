#!/usr/bin/env bash
set -uo pipefail

DISTRO="$(cd "$(dirname "$0")" && pwd)"
cd "$DISTRO"

c_g=$'\e[32m'; c_r=$'\e[31m'; c_y=$'\e[33m'; c_b=$'\e[1m'; c_0=$'\e[0m'
ok()   { printf '  %s✓%s %s\n' "$c_g" "$c_0" "$1"; }
bad()  { printf '  %s✗%s %s\n' "$c_r" "$c_0" "$1"; FAIL=1; }
warn() { printf '  %s!%s %s\n' "$c_y" "$c_0" "$1"; }
step() { printf '\n%s==> %s%s\n' "$c_b" "$1" "$c_0"; }
die()  { echo "${c_r}$1${c_0}" >&2; exit 1; }

# makepkg/paru refuse to run as root; only the ISO step uses sudo.
[ "$(id -u)" -eq 0 ] && die "Run as your normal user, not root."

SKEL=pkg/bite-os/payload/skel
RICES=$SKEL/.local/share/bite-os/rices
CAE=$SKEL/.config/quickshell/caelestia
SERP=$RICES/serpantinum/.local/share/serpantinum
SHYPR=$RICES/serpantinum/.config/hypr
pkgver_of() { awk -F= '/^pkgver=/{print $2; exit}' "$1/PKGBUILD"; }

step "Pre-flight"
FAIL=0

[ "$(cat "$SERP/version.txt" 2>/dev/null)" = "2.7.3" ] && ok "serpantinum 2.7.3" || bad "serpantinum tree is not 2.7.3"
[ "$(awk '/^    function (scheduleInitialCheck|checkUpdate|download|restartToUpdate|_maybeNotify)\(\) \{$/{getline; if ($1=="return;") n++} END{print n+0}' "$SERP/src/quickshell/singletons/system/Updater.qml")" = 5 ] \
    && ok "upstream self-updater disabled" || bad "serpantinum Updater.qml can self-update (would wipe BITE-OS changes)"
[ "$(pkgver_of pkg/caelestia-shell)" = "2.5.0" ] && ok "caelestia-shell 2.5.0" || bad "pkg/caelestia-shell is not 2.5.0"
diff -rq "$CAE" "$RICES/caelestia/.config/quickshell/caelestia" >/dev/null \
    && ok "caelestia live copy matches the vault copy" || bad "caelestia skel and vault copies differ"
[ -f pkg/quickshell-git/PKGBUILD ] && grep -q '#tag=$_tag' pkg/quickshell-git/PKGBUILD \
    && ok "quickshell-git pinned to $(awk -F= '/^_tag=/{print $2}' pkg/quickshell-git/PKGBUILD)" || bad "quickshell-git not pinned to a tag"

for p in serpantinum-core serpantinum-audio serpantinum-gamma; do
    [ -f "pkg/$p/PKGBUILD" ] && grep -qE "^sha256sums=\('[0-9a-f]{64}'\)" "pkg/$p/PKGBUILD" \
        && ok "$p $(pkgver_of "pkg/$p") (checksum pinned)" || bad "pkg/$p missing or unpinned"
    grep -qxF "$p" iso/packages.x86_64 && ok "ISO installs $p" || bad "iso/packages.x86_64 missing $p"
done

for f in BiteStyle.qml DedsecLockLayer.qml PopupVfx.qml PopupMotion.qml BiteNotifFx.qml; do
    [ -f "$SERP/src/quickshell/biteos/$f" ] || bad "BITE-OS Style file missing: $f"
done
grep -q 'DedsecLockLayer' "$SERP/src/quickshell/lock/LockScreen.qml" && ok "Dedsec lock layer wired" || bad "Dedsec lock layer not wired into LockScreen"
grep -q 'category: "biteos"' "$SERP/src/quickshell/widgets/WidgetRegistry.qml" && ok "BITE-OS widgets in the widget picker" || bad "BITE-OS widget category missing"
grep -q 'BiteOsTab.qml' "$SERP/src/quickshell/guide/GuidePopup.qml" && ok "BITE-OS settings tabs" || bad "BITE-OS settings tabs missing"
[ -f "$SERP/src/assets/presets/bite-os.json" ] && grep -q 'BiteDefaultPreset {}' "$SERP/src/quickshell/Shell.qml" \
    && ok "BITE-OS default preset shipped and wired" || bad "BITE-OS preset missing or not wired into Shell.qml"
grep -qiE '/home/|petah|tikva|bezeq|ipapi|"location"' "$SERP/src/assets/presets/bite-os.json" && bad "BITE-OS preset contains private data" || ok "BITE-OS preset has no private data"
find "$RICES/serpantinum/.local/state" -name first_launch.done 2>/dev/null | grep -q . && bad "serpantinum skel ships first_launch.done (default preset would never apply)" || ok "serpantinum first launch armed"
grep -q 'FakeBattery' "$SERP/src/quickshell/singletons/info/SysData.qml" && ok "bitebat hooks" || bad "FakeBattery hooks missing"
[ -f "$RICES/caelestia/.config/quickshell/caelestia/modules/nexus/pages/DotsVaultPage.qml" ] && ok "caelestia vault pages" || bad "caelestia DotsVaultPage missing"

bad_targets="$(grep -rhoE 'serpantinum msg toggle [a-z_]+' "$SHYPR" | awk '{print $4}' | sort -u \
    | grep -vxE 'network|volume|guide|settings|wallpaper|music|notifications|system|launcher|clipboard|calendar' || true)"
[ -z "$bad_targets" ] && ok "every serpantinum keybind opens a real popup" || bad "keybinds point at missing popups: $bad_targets"
grep -rq 'enable --now easyeffects' "$SHYPR" && bad "easyeffects still autostarts (doubles serpantinum-audio's EQ)" || ok "no easyeffects autostart"

grep -qE '^\$browser = firefox' "$SKEL/.config/hypr/variables.conf" && ok "browser -> firefox" || bad "variables.conf browser not firefox"
grep -qF 'Inherits=Bibata-Modern-Classic' iso/airootfs/root/customize_airootfs.sh && ok "Bibata default cursor" || bad "customize_airootfs missing the Bibata cursor"
# Both of these are owned by other packages; shipping them breaks the build with a file conflict.
grep -qF 'install -Dm644 cursor/index.theme' pkg/bite-os/PKGBUILD && bad "PKGBUILD installs the cursor (conflicts with default-cursors)"
[ -f "$SKEL/.config/fish/config.fish" ] && bad "skel has config.fish (conflicts with cachyos-fish-config)"
[ -f iso/airootfs/usr/local/bin/bite-os-verify-install ] && grep -qF 'bite-os-verify-install' iso/profiledef.sh \
    && ok "install verify guard" || bad "bite-os-verify-install missing or not executable"

PAY=pkg/bite-os/payload
[ -s $PAY/hypr/hyprland.lua ] && [ -s $PAY/hypr/loader.lua ] && [ -x $PAY/compat/hyprctl ] \
    && ok "hyprland config loader" || bad "hyprland loader missing (0.57+ ignores hyprland.conf)"
if command -v luac >/dev/null; then
    luac -p $PAY/hypr/*.lua && ok "loader syntax" || bad "loader has a syntax error"
fi
find "$SKEL" -name hyprland.lua | grep -q . && bad "skel ships a hyprland.lua (it would override the loader)"
[ -x $PAY/bin/bite-os-boot-guard ] && [ -s $PAY/systemd/bite-os-boot-guard.service ] && ok "boot guard" || bad "boot guard missing"
qt_here="$(pacman -Q qt6-base 2>/dev/null | awk '{print $2}')"; qt_repo="$(pacman -Si qt6-base 2>/dev/null | awk '/^Version/{print $3; exit}')"
[ "${qt_here%%-*}" = "${qt_repo%%-*}" ] && ok "Qt ${qt_here%%-*} matches the repos" \
    || bad "Qt here is $qt_here but the ISO gets $qt_repo, quickshell would be built for the wrong Qt (sudo pacman -Syu first)"

[ "$FAIL" -ne 0 ] && die "Pre-flight failed."
echo "${c_g}All checks passed.${c_0}"

step "Build prerequisites"
for c in makepkg paru mkarchiso repo-add; do
    command -v "$c" >/dev/null || die "missing $c (base-devel / paru / archiso / pacman-contrib)"
done
need=(cmake ninja git qt6-shadertools vulkan-headers spirv-tools wayland-protocols cli11)
miss="$(pacman -T "${need[@]}" 2>/dev/null || true)"
[ -z "$miss" ] || die "missing build deps: $miss  (sudo pacman -S --needed $miss)"
ok "toolchain ready"

mem_gb=$(( $(awk '/MemAvailable/{print $2}' /proc/meminfo) / 1048576 ))
[ "$mem_gb" -lt 3 ] && warn "only ${mem_gb}G RAM free — close apps; compiles run with fewer jobs"
free_gb=$(( $(df -k --output=avail "$DISTRO" | tail -1) / 1048576 ))
[ "$free_gb" -lt 25 ] && die "need ~25G free disk in $DISTRO (have ${free_gb}G)"

step "Fingerprinting every skel file version BITE-OS has shipped"
bash tools/gen-skel-hashes.sh "$DISTRO/repo/x86_64" || die "gen-skel-hashes failed"
[ -s pkg/bite-os/payload/branding/skel-hashes-past.tsv ] && ok "skel-hashes-past.tsv written" || die "skel-hashes-past.tsv empty"

step "Building the [bite-os] repo"
bash repo/build-repo.sh || die "repo build failed — see above"
BITE_VER="$(awk -F= '/^pkgver=/{v=$2} /^pkgrel=/{r=$2} END{print v"-"r}' pkg/bite-os/PKGBUILD)"
ls repo/x86_64/bite-os-"$BITE_VER"-*.pkg.tar.* >/dev/null 2>&1 && ok "bite-os $BITE_VER" || die "bite-os $BITE_VER not in repo"
for p in quickshell-git caelestia-shell serpantinum-core serpantinum-audio serpantinum-gamma vscodium-bin; do
    ls repo/x86_64/"$p"-[0-9r]*.pkg.tar.* >/dev/null 2>&1 && ok "$p" || die "$p missing from repo"
done

step "Building the ISO (sudo)"
BUILD_START=$(date +%s)
sudo nice -n 10 bash build-iso.sh || die "ISO build failed — no new ISO."

step "Done"
ISO="$(ls -t out/*.iso 2>/dev/null | head -1)"
if [ -n "$ISO" ] && [ "$(stat -c %Y "$ISO")" -ge "$BUILD_START" ]; then
    sha="$(sha256sum "$ISO" | cut -d' ' -f1)"
    echo "$sha  $(basename "$ISO")" > "$ISO.sha256"
    echo "  ISO:    $ISO"
    echo "  Size:   $(du -h "$ISO" | cut -f1)"
    echo "  SHA256: $sha"
else
    die "no fresh ISO in out/ — treat as failed."
fi
