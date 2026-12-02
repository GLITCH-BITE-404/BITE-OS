#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "Re-run with sudo." >&2
    exit 1
fi

USER_HOME="$(getent passwd "${SUDO_USER:-root}" | cut -d: -f6)"
BRAND="$USER_HOME/.config/glitch/icons/icon.png"
SRC="$USER_HOME/.config/glitch/plymouth/glitch-os"
DST="/usr/share/plymouth/themes/glitch-os"

[[ -r $BRAND ]] || { echo "Brand icon not found: $BRAND" >&2; exit 1; }

echo ">> Installing BITE-OS plymouth theme to $DST"
rm -rf "$DST"
cp -r "$SRC" "$DST"
chown -R root:root "$DST"
chmod -R a+r "$DST"

echo ">> Replacing upstream brand images with BITE-OS icon"

replace_with_icon() {
    local target="$1"
    [[ -e $target ]] || return 0
    cp -f "$BRAND" "$target"
    echo "   replaced: $target"
}

replace_with_icon /usr/share/icons/cachyos.svg

for f in /usr/share/icons/hicolor/*/apps/org.cachyos.KernelManager.png \
         /usr/share/icons/hicolor/scalable/apps/org.cachyos.scx-manager.png \
         /usr/share/icons/hicolor/scalable/apps/cachyos-pi.png \
         /usr/share/icons/hicolor/scalable/apps/org.cachyos.hello.svg; do
    replace_with_icon "$f"
done

for f in /usr/share/plymouth/themes/cachyos-bootanimation/animation-*.png; do
    replace_with_icon "$f"
done

if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    echo ">> Refreshing icon cache"
    gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null || true
fi

echo ">> Activating BITE-OS theme + rebuilding initramfs"
plymouth-set-default-theme -R glitch-os

rm -f /etc/skel/.config/autostart/cachyos-hello.desktop || true

echo ">> Rewriting /etc/os-release and /etc/lsb-release"

[[ -f /etc/os-release.preglitch ]]  || cp -a /etc/os-release  /etc/os-release.preglitch  2>/dev/null || true
[[ -f /etc/lsb-release.preglitch ]] || cp -a /etc/lsb-release /etc/lsb-release.preglitch 2>/dev/null || true

cat > /etc/os-release <<'EOF'
NAME="BITE-OS"
PRETTY_NAME="BITE-OS"
ID=glitch-os
ID_LIKE=arch
BUILD_ID=rolling
ANSI_COLOR="38;2;180;80;255"
LOGO=glitch-os
EOF

cat > /etc/lsb-release <<'EOF'
DISTRIB_ID=glitch-os
DISTRIB_RELEASE="rolling"
DISTRIB_DESCRIPTION="BITE-OS"
EOF

install -Dm644 "$BRAND" /usr/share/pixmaps/glitch-os.png
install -Dm644 "$BRAND" /usr/share/icons/hicolor/scalable/apps/glitch-os.png

if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null || true
fi

echo
echo "Done. Reboot to see the BITE-OS splash."
echo
echo "Notes:"
echo " - Wallpapers were not touched."
echo " - GTK widget SVGs were not touched (they aren't logos,"
echo "   replacing them would break checkbox/radio rendering)."
echo " - On the next 'pacman -Syu', any upstream brand files we overwrote"
echo "   will be restored by their owning packages. Re-run this script,"
echo "   or remove the upstream brand packages:"
echo "   pacman -Rns cachyos-plymouth-bootanimation cachyos-hello cachyos-kernel-manager"
