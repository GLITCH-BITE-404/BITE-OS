#!/usr/bin/env bash
set -uo pipefail
echo "[customize_airootfs] start"

if ! id bite &>/dev/null; then
    useradd -m -u 1000 -G wheel,video,audio,network,storage,input,lp -s /bin/bash bite
fi
echo 'bite:bite' | chpasswd
echo 'root:bite' | chpasswd

chown -R bite:bite /home/bite 2>/dev/null || true

install -d -m 0750 /etc/sudoers.d
cat > /etc/sudoers.d/00-bite-live <<'EOF'
bite ALL=(ALL) NOPASSWD: ALL
EOF
chmod 440 /etc/sudoers.d/00-bite-live

if [ -f /usr/share/calamares/settings_offline.conf ]; then
    cp -f /usr/share/calamares/settings_offline.conf /usr/share/calamares/settings.conf
    echo "[customize_airootfs] calamares set to OFFLINE install (unpackfs of the live system)"
fi

for f in /usr/share/calamares/settings.conf \
         /usr/share/calamares/settings_offline.conf \
         /usr/share/calamares/settings_online.conf \
         /etc/calamares/settings.conf; do
    [ -f "$f" ] || continue
    if grep -q '^branding:' "$f"; then
        sed -i -E 's/^branding:.*/branding: bite-os/' "$f"
    else
        echo 'branding: bite-os' >> "$f"
    fi
done
echo "[customize_airootfs] calamares rebranded to bite-os"

for f in /usr/share/calamares/settings.conf /usr/share/calamares/settings_offline.conf; do
    [ -f "$f" ] || continue
    grep -qE '^\s*- preservefiles' "$f" && continue
    sed -i 's/^  - umount$/  - preservefiles\n  - umount/' "$f"
done
if grep -qE '^\s*- preservefiles' /usr/share/calamares/settings.conf; then
    echo "[customize_airootfs] preservefiles: full installer log lands in /var/log/Calamares.log on every install"
else
    echo "[customize_airootfs] WARNING: could not inject preservefiles into the exec sequence (umount anchor changed?)" >&2
fi

if [ -f /etc/calamares/modules/removeuser.conf ]; then
    if grep -qE '^username:' /etc/calamares/modules/removeuser.conf; then
        sed -i -E 's/^username:.*/username: bite/' /etc/calamares/modules/removeuser.conf
    else
        echo 'username: bite' >> /etc/calamares/modules/removeuser.conf
    fi
    echo "[customize_airootfs] removeuser -> deletes the live 'bite' user from the target"
fi

for I in /etc/calamares/modules/initcpio.conf /usr/share/calamares/modules/initcpio.conf; do
    [ -f "$I" ] || continue
    if grep -qE '^kernel:' "$I"; then
        sed -i -E 's/^kernel:.*/kernel: linux-cachyos/' "$I"
    else
        echo 'kernel: linux-cachyos' >> "$I"
    fi
    echo "[customize_airootfs] initcpio: kernel -> linux-cachyos (mkinitcpio -p, skips the live archiso linux.preset) ($I)"
done
for B in /etc/calamares/modules/bootloader.conf /usr/share/calamares/modules/bootloader.conf; do
    [ -f "$B" ] || continue
    sed -i -E 's/^efiBootLoader:.*/efiBootLoader: "grub"/' "$B"
    echo "[customize_airootfs] bootloader: efiBootLoader -> grub ($B)"
done
for P in /etc/calamares/modules/partition.conf /usr/share/calamares/modules/partition.conf; do
    [ -f "$P" ] || continue
    sed -i -E 's#^(efiSystemPartition:[[:space:]]+).*#\1"/boot/efi"#' "$P"
    sed -i -E 's/^(efiSystemPartitionSize:[[:space:]]+).*/\1512M/' "$P"
    echo "[customize_airootfs] partition: ESP -> /boot/efi @ 512M ($P)"
done

TRYV3=/etc/calamares/scripts/try-v3
if [ -f "$TRYV3" ]; then
    cat > "$TRYV3" <<'TRYV3_EOF'
#!/bin/bash
# BITE-OS safe rewrite of cachyos-calamares' try-v3.
# Upstream unconditionally `mv`d /etc/pacman.conf to .bak and swapped in
# /etc/pacman-more.conf to enable CPU-arch (v3/v4/znver) repos. On BITE-OS's
# archiso base that split config does not exist, so the original failed its
# seds, WIPED the target's pacman.conf with the mv, then died exit 1 — aborting
# the install. This version is a strict no-op unless a real, non-empty
# /etc/pacman-more.conf is present, and never moves pacman.conf away unless it
# can be replaced.
set -u

pacman_conf="/etc/pacman.conf"
pacman_conf_cachyos="/etc/pacman-more.conf"
pacman_conf_path_backup="${pacman_conf}.bak"

# Safety guard: without CachyOS's split config there is nothing to swap, and
# BITE-OS already ships a correct pacman.conf. Exit cleanly so the step passes.
if [ ! -s "$pacman_conf_cachyos" ]; then
    echo "try-v3: no $pacman_conf_cachyos present — keeping existing pacman.conf (BITE-OS repos already set)."
    exit 0
fi

# A real pacman-more.conf exists -> preserve upstream CachyOS arch behaviour.
check_v3="$(/lib/ld-linux-x86-64.so.2 --help 2>/dev/null | grep 'x86-64-v3 (' | awk '{print $1}')"
check_v4="$(/lib/ld-linux-x86-64.so.2 --help 2>/dev/null | grep 'x86-64-v4 (' | awk '{print $1}')"
check_znver4_znver5="$(gcc -march=native -Q --help=target 2>&1 | head -n 37 | grep -E '(znver4|znver5)')"

if [ -n "$check_znver4_znver5" ]; then
    echo "znver4 or znver5 is supported"
    sed -i 's/#<disabled_znver4>//g' "$pacman_conf_cachyos"
    sed -i '/disabled_v[34]/d' "$pacman_conf_cachyos"
elif [ "$check_v4" = "x86-64-v4" ]; then
    echo "x86-64-v4 is supported"
    sed -i 's/#<disabled_v4>//g' "$pacman_conf_cachyos"
    sed -i '/disabled_v3/d' "$pacman_conf_cachyos"
    sed -i '/disabled_znver4/d' "$pacman_conf_cachyos"
elif [ "$check_v3" = "x86-64-v3" ]; then
    echo "x86-64-v3 is supported"
    sed -i 's/#<disabled_v3>//g' "$pacman_conf_cachyos"
    sed -i '/disabled_znver4/d' "$pacman_conf_cachyos"
    sed -i '/disabled_v4/d' "$pacman_conf_cachyos"
else
    echo "x86-64-v3/v4 not detected — using baseline CachyOS repos"
fi

# Only swap if the source is still present and non-empty after the seds, so we
# can never strand the target without a pacman.conf.
if [ -s "$pacman_conf_cachyos" ]; then
    echo "backup old config"
    mv -f "$pacman_conf" "$pacman_conf_path_backup"
    echo "CachyOS repo config applied"
    mv -f "$pacman_conf_cachyos" "$pacman_conf"
fi
exit 0
TRYV3_EOF
    chmod +x "$TRYV3"
    echo "[customize_airootfs] try-v3 replaced with BITE-OS safe rewrite (can neither wipe pacman.conf nor abort on missing /etc/pacman-more.conf)"
fi
for C in /etc/calamares/modules/shellprocess-before.conf \
         /usr/share/calamares/modules/shellprocess-before.conf; do
    [ -f "$C" ] || continue
    sed -i 's#command: "/usr/local/bin/remove-nvidia"#command: "-/usr/local/bin/remove-nvidia"#' "$C"
    sed -i 's#command: "/usr/local/bin/removeun"#command: "-/usr/local/bin/removeun"#' "$C"
    echo "[customize_airootfs] shellprocess@before: missing CachyOS helpers (remove-nvidia/removeun) made non-fatal ($C)"
done
for C in /etc/calamares/modules/shellprocess.conf \
         /usr/share/calamares/modules/shellprocess.conf; do
    [ -f "$C" ] || continue
    sed -i 's#command: "/usr/local/bin/dmcheck"#command: "-/usr/local/bin/dmcheck"#' "$C"
    sed -i 's#command: "/etc/calamares/scripts/shell-setup ${USER}"#command: "-/etc/calamares/scripts/shell-setup ${USER}"#' "$C"
    sed -i 's#command: "/etc/calamares/scripts/bootloader-post-setup"#command: "-/etc/calamares/scripts/bootloader-post-setup"#' "$C"
    echo "[customize_airootfs] shellprocess(post): dmcheck/shell-setup/bootloader-post-setup all made non-fatal ($C)"
    if ! grep -q 'mkinitcpio.conf.d/archiso.conf' "$C"; then
        sed -i 's#    - "-rm /etc/systemd/system/etc-pacman.d-gnupg.mount"#    - "-rm -f /etc/mkinitcpio.conf.d/archiso.conf /etc/mkinitcpio.d/linux.preset /boot/vmlinuz-linux /boot/initramfs-linux.img /boot/initramfs-linux-fallback.img"\n    - "mkinitcpio -P"\n    - "-rm /etc/systemd/system/etc-pacman.d-gnupg.mount"#' "$C"
        echo "[customize_airootfs] shellprocess(post): purges live archiso linux.preset/archiso.conf + stock linux kernel, then rebuilds a clean target initramfs ($C)"
    fi
    if ! grep -q '99-bite-os-autologin.conf' "$C"; then
        sed -i 's#    - "-rm /etc/systemd/system/etc-pacman.d-gnupg.mount"#    - "-rm -f /etc/sddm.conf.d/99-bite-os-autologin.conf /etc/sddm.conf.d/00-live-autologin.conf"\n    - "-rm -f /usr/share/wayland-sessions/bite-os-install.desktop /usr/local/bin/bite-os-installer-session /usr/local/bin/bite-os-kiosk /usr/local/bin/bite-os-launch-installer /usr/local/bin/install-bite-os"\n    - "-rm -f /etc/sudoers.d/00-bite-live"\n    - "-rm -f /var/lib/sddm/state.conf"\n    - "-systemctl enable sddm.service"\n    - "-rm /etc/systemd/system/etc-pacman.d-gnupg.mount"#' "$C"
        echo "[customize_airootfs] shellprocess(post): strips live autologin/installer/sudoers + stale sddm state from the target (deterministic, pre-first-boot) ($C)"
    fi
    if ! grep -q 'graphical.target /etc/systemd/system/default.target' "$C"; then
        sed -i 's#    - "-rm /etc/systemd/system/etc-pacman.d-gnupg.mount"#    - "-rm -f /etc/systemd/system/default.target"\n    - "-ln -sf /usr/lib/systemd/system/graphical.target /etc/systemd/system/default.target"\n    - "-ln -sf /usr/lib/systemd/system/sddm.service /etc/systemd/system/display-manager.service"\n    - "-mkdir -p /etc/systemd/system/graphical.target.wants"\n    - "-ln -sf /usr/lib/systemd/system/sddm.service /etc/systemd/system/graphical.target.wants/sddm.service"\n    - "-rm -rf /etc/systemd/system/getty@tty1.service.d"\n    - "-rm /etc/systemd/system/etc-pacman.d-gnupg.mount"#' "$C"
        echo "[customize_airootfs] shellprocess(post): force graphical.target default + sddm display-manager + drop leaked root tty1 autologin on the target ($C)"
    fi
    if ! grep -q 'bite-os-verify-install' "$C"; then
        sed -i 's#    - "-rm /etc/systemd/system/etc-pacman.d-gnupg.mount"#    - "-rm /etc/systemd/system/etc-pacman.d-gnupg.mount"\n    - "-/usr/local/bin/bite-os-verify-install"#' "$C"
        echo "[customize_airootfs] shellprocess(post): added bite-os-verify-install user/password sanity check ($C)"
    fi
    if ! grep -q 'bite-os-apply-skel' "$C"; then
        sed -i 's#    - "-/usr/local/bin/bite-os-verify-install"#    - "-/usr/local/bin/bite-os-apply-skel"\n    - "-/usr/local/bin/bite-os-verify-install"#' "$C"
        echo "[customize_airootfs] shellprocess(post): added bite-os-apply-skel rice guarantee ($C)"
    fi
done

BPS=/etc/calamares/scripts/bootloader-post-setup
if [ -f "$BPS" ] && ! grep -q 'BITE-OS: removable grub fallback' "$BPS"; then
    cat >> "$BPS" <<'BPS_EOF'

# --- BITE-OS: removable grub fallback (VirtualBox/QEMU EFI drop NVRAM entries) ---
if command -v grub-install >/dev/null 2>&1 && ! pacman -Qq limine 2>/dev/null; then
    if [ -d /sys/firmware/efi ]; then
        esp="$(findmnt -no TARGET /boot/efi 2>/dev/null)"; [ -n "$esp" ] || esp=/boot/efi
        grub-install --target=x86_64-efi --efi-directory="$esp" --bootloader-id=BITE-OS --recheck || true
        grub-install --target=x86_64-efi --efi-directory="$esp" --bootloader-id=BITE-OS --removable --recheck || true
    else
        rootdev="$(findmnt -no SOURCE / 2>/dev/null)"
        disk="/dev/$(lsblk -no PKNAME "$rootdev" 2>/dev/null | head -1)"
        [ -b "$disk" ] && grub-install --target=i386-pc --recheck "$disk" || true
    fi
    grub-mkconfig -o /boot/grub/grub.cfg || true
fi
BPS_EOF
    echo "[customize_airootfs] bootloader-post-setup: added removable grub fallback (EFI fallback path + BIOS MBR)"
fi

GRUB_THEME=/usr/share/grub/themes/cachyos
if [ -d "$GRUB_THEME" ] && [ -f /usr/share/backgrounds/bite-os/wolf_logo.png ]; then
    for bg in "$GRUB_THEME"/background.png "$GRUB_THEME"/*.png; do
        [ -f "$bg" ] || continue
        cp -f /usr/share/backgrounds/bite-os/wolf_logo.png "$bg"
    done
    echo "[customize_airootfs] GRUB theme rebranded with BITE-OS wolf"
fi

if [ -d /usr/share/plymouth/themes/bite-os ]; then
    install -d /etc/plymouth
    printf '[Daemon]\nTheme=bite-os\n' > /etc/plymouth/plymouthd.conf
    command -v plymouth-set-default-theme >/dev/null 2>&1 && plymouth-set-default-theme bite-os || true
    echo "[customize_airootfs] plymouth: default theme -> bite-os"
else
    echo "[customize_airootfs] WARN: /usr/share/plymouth/themes/bite-os missing — splash theme not set" >&2
fi

if [ -f /etc/mkinitcpio.conf ] && ! grep -qE '^HOOKS=.*plymouth' /etc/mkinitcpio.conf; then
    if grep -qE '^HOOKS=\(.*\bsystemd\b' /etc/mkinitcpio.conf; then
        sed -i -E 's/^(HOOKS=\([^)]*\bsystemd\b)/\1 sd-plymouth/' /etc/mkinitcpio.conf
    elif grep -qE '^HOOKS=\(.*\budev\b' /etc/mkinitcpio.conf; then
        sed -i -E 's/^(HOOKS=\([^)]*\budev\b)/\1 plymouth/' /etc/mkinitcpio.conf
    fi
    grep -qE '^HOOKS=.*plymouth' /etc/mkinitcpio.conf \
        && echo "[customize_airootfs] mkinitcpio HOOKS += (sd-)plymouth ($(grep -E '^HOOKS=' /etc/mkinitcpio.conf))" \
        || echo "[customize_airootfs] WARN: could not insert plymouth hook (no systemd/udev hook found)" >&2
fi

if [ -f /etc/default/grub ]; then
    if grep -qE '^GRUB_CMDLINE_LINUX_DEFAULT=' /etc/default/grub; then
        grep -qE '^GRUB_CMDLINE_LINUX_DEFAULT=.*\bsplash\b' /etc/default/grub \
            || sed -i -E 's/^(GRUB_CMDLINE_LINUX_DEFAULT=")/\1quiet splash /' /etc/default/grub
    else
        echo 'GRUB_CMDLINE_LINUX_DEFAULT="quiet splash"' >> /etc/default/grub
    fi
    echo "[customize_airootfs] grub cmdline += quiet splash ($(grep -E '^GRUB_CMDLINE_LINUX_DEFAULT=' /etc/default/grub))"
fi

GRUB_DEFAULT_FILE=/etc/default/grub
if [ -f "$GRUB_DEFAULT_FILE" ]; then
    if grep -q '^[[:space:]]*GRUB_DISTRIBUTOR=' "$GRUB_DEFAULT_FILE"; then
        sed -i -E 's/^[[:space:]]*GRUB_DISTRIBUTOR=.*/GRUB_DISTRIBUTOR="BITE-OS"/' "$GRUB_DEFAULT_FILE"
    else
        echo 'GRUB_DISTRIBUTOR="BITE-OS"' >> "$GRUB_DEFAULT_FILE"
    fi
    echo "[customize_airootfs] GRUB_DISTRIBUTOR -> BITE-OS (boot menu entries will say BITE-OS)"
fi

if ! grep -q '^\[cachyos\]' /etc/pacman.conf; then
    cat >> /etc/pacman.conf <<'EOF'

# CachyOS upstream (GENERIC x86_64 — no v3/v4 so it runs on every CPU).
# Needed so linux-cachyos + cachyos-* packages keep updating after install.
[cachyos]
Include = /etc/pacman.d/cachyos-mirrorlist
EOF
fi
pacman-key --populate cachyos 2>/dev/null || true
echo "[customize_airootfs] generic [cachyos] repo wired into /etc/pacman.conf ($(grep -c '^\[cachyos\]' /etc/pacman.conf) entry)"

REPO_PUBKEY=/usr/share/bite-os/bite-os-repo.pub
if [ -s "$REPO_PUBKEY" ]; then
    pacman-key --add "$REPO_PUBKEY" 2>/dev/null || true
    FPR="$(gpg --with-colons --show-keys "$REPO_PUBKEY" 2>/dev/null | awk -F: '/^fpr/{print $10; exit}')"
    [ -n "$FPR" ] && pacman-key --lsign-key "$FPR" 2>/dev/null || true
    if ! grep -q '^\[bite-os\]' /etc/pacman.conf; then
        cat >> /etc/pacman.conf <<'EOF'

# BITE-OS rice updates (signed) — delivers GLITCH-BITE-404's own changes,
# on top of the normal CachyOS/Arch upstream.
[bite-os]
SigLevel = Required
Server = https://github.com/GLITCH-BITE-404/BITE-OS/releases/download/repo
EOF
    fi
    echo "[customize_airootfs] [bite-os] signed update repo wired + key trusted"
else
    echo "[customize_airootfs] no repo signing key — skipping [bite-os] update repo (CachyOS-only updates)"
fi

BITE_PINS="caelestia-shell caelestia-shell-git libcava"
if grep -qE '^\s*IgnorePkg\s*=' /etc/pacman.conf; then
    for _p in $BITE_PINS; do
        grep -qE "^\s*IgnorePkg\s*=.*\b${_p}\b" /etc/pacman.conf \
            || sed -i -E "0,/^\s*IgnorePkg\s*=/s//& ${_p}/" /etc/pacman.conf
    done
elif grep -qE '^\s*#\s*IgnorePkg' /etc/pacman.conf; then
    sed -i -E "0,/^\s*#\s*IgnorePkg.*$/s//IgnorePkg   = ${BITE_PINS}/" /etc/pacman.conf
else
    sed -i -E "0,/^\s*\[options\]\s*$/s//&\nIgnorePkg   = ${BITE_PINS}/" /etc/pacman.conf
fi
echo "[customize_airootfs] caelestia stack pinned: $(grep -E '^\s*IgnorePkg' /etc/pacman.conf)"

install -Dm755 /dev/stdin /usr/local/bin/bite-spaceship-power <<'SPACESHIP_EOF'
#!/usr/bin/env bash
# BITE-OS spaceship power helper (ROOT, via NOPASSWD sudo). ondemand|pinned|off
# Portable across intel_pstate + amd_pstate/generic cpufreq; every write guarded.
set -u
PSTATE=/sys/devices/system/cpu/intel_pstate
set_node() { for f in /sys/devices/system/cpu/cpu*/cpufreq/"$1"; do [ -w "$f" ] && echo "$2" > "$f" 2>/dev/null; done; return 0; }
set_turbo() {
    if [ -w "$PSTATE/no_turbo" ]; then [ "$1" = 1 ] && echo 0 > "$PSTATE/no_turbo" 2>/dev/null || echo 1 > "$PSTATE/no_turbo" 2>/dev/null; fi
    [ -w /sys/devices/system/cpu/cpufreq/boost ] && echo "$1" > /sys/devices/system/cpu/cpufreq/boost 2>/dev/null
    return 0
}
set_floor() {
    if [ -w "$PSTATE/min_perf_pct" ]; then
        [ "$1" = max ] && echo 100 > "$PSTATE/min_perf_pct" 2>/dev/null || echo 10 > "$PSTATE/min_perf_pct" 2>/dev/null
    else
        for d in /sys/devices/system/cpu/cpu*/cpufreq; do
            [ -w "$d/scaling_min_freq" ] || continue
            if [ "$1" = max ]; then [ -r "$d/cpuinfo_max_freq" ] && cat "$d/cpuinfo_max_freq" > "$d/scaling_min_freq" 2>/dev/null
            else [ -r "$d/cpuinfo_min_freq" ] && cat "$d/cpuinfo_min_freq" > "$d/scaling_min_freq" 2>/dev/null; fi
        done
    fi
    return 0
}
case "${1:-}" in
  ondemand) set_node scaling_governor powersave;   set_node energy_performance_preference performance; set_turbo 1; set_floor low ;;
  pinned)   set_node scaling_governor performance; set_node energy_performance_preference performance; set_turbo 1; set_floor max ;;
  off)      set_node scaling_governor powersave;   set_floor low ;;
  *) echo "usage: ${0##*/} ondemand|pinned|off" >&2; exit 2 ;;
esac
SPACESHIP_EOF

install -d -m 0750 /etc/sudoers.d
cat > /etc/sudoers.d/bite-spaceship <<'SUDO_EOF'
# group-based so it works for any installed username (not just the builder's)
%wheel ALL=(root) NOPASSWD: /usr/local/bin/bite-spaceship-power ondemand, /usr/local/bin/bite-spaceship-power pinned, /usr/local/bin/bite-spaceship-power off
SUDO_EOF
chmod 440 /etc/sudoers.d/bite-spaceship

cat > /etc/sudoers.d/bite-power <<'SUDO_EOF'
# BITE-OS power modes (glitch-power.sh, run from the battery/system panel):
# CPU frequency cap, governor and turbo, without a password prompt.
# Group-based so it works for any installed username.
%wheel ALL=(root) NOPASSWD: /usr/bin/cpupower frequency-set -u *, /usr/bin/cpupower frequency-set -g *, /usr/bin/tee /sys/devices/system/cpu/intel_pstate/no_turbo
SUDO_EOF
chmod 440 /etc/sudoers.d/bite-power

cat > /etc/scx_loader.toml <<'SCX_EOF'
default_sched = "scx_lavd"
default_mode = "Auto"
SCX_EOF
systemctl enable scx_loader.service 2>/dev/null || true
echo "[customize_airootfs] perf stack wired — bite-spaceship-power + power-mode sudoers + scx_lavd"

#     (pacman file conflict). Instead we carry our version as an overlay asset and
if [ -f /usr/share/bite-os/skel-config.fish ]; then
    mkdir -p /etc/skel/.config/fish
    cp -f /usr/share/bite-os/skel-config.fish /etc/skel/.config/fish/config.fish
    echo "[customize_airootfs] /etc/skel fish config -> glitch-fetch wiring (overrode cachyos-fish-config)"
else
    echo "[customize_airootfs] WARN: /usr/share/bite-os/skel-config.fish missing — new users would get the cachyos fish config" >&2
fi

#     (pacman file conflict). Force the content here, after pacstrap, so SDDM and
if [ -d /usr/share/icons/Bibata-Modern-Classic ]; then
    mkdir -p /usr/share/icons/default
    cat > /usr/share/icons/default/index.theme <<'CURSOR_EOF'
[Icon Theme]
Name=Default
Comment=BITE-OS default cursor
Inherits=Bibata-Modern-Classic
CURSOR_EOF
    echo "[customize_airootfs] system default cursor -> Bibata-Modern-Classic"
else
    echo "[customize_airootfs] WARN: Bibata-Modern-Classic not installed — default cursor left as-is" >&2
fi

for f in /usr/bin/cage /usr/local/bin/bite-os-installer-session \
         /usr/local/bin/bite-os-kiosk \
         /usr/share/wayland-sessions/bite-os-install.desktop \
         /etc/sddm.conf.d/99-bite-os-autologin.conf; do
    [ -e "$f" ] || { echo "[customize_airootfs] FATAL: missing $f" >&2; exit 1; }
done
command -v calamares >/dev/null || { echo "[customize_airootfs] FATAL: calamares not installed" >&2; exit 1; }
command -v grub-install >/dev/null || { echo "[customize_airootfs] FATAL: grub not installed — Calamares bootloader step (efiBootLoader: grub) would fail" >&2; exit 1; }
[ -f /etc/mkinitcpio.d/linux.preset ] && [ -f /etc/mkinitcpio.d/linux-cachyos.preset ] || { echo "[customize_airootfs] FATAL: expected both linux + linux-cachyos presets (the live build needs linux.preset=archiso for the live initramfs; the installer builds only linux-cachyos and purges linux.preset on the target)" >&2; exit 1; }
for I in /etc/calamares/modules/initcpio.conf /usr/share/calamares/modules/initcpio.conf; do
    [ -f "$I" ] || continue
    grep -qE '^kernel:[[:space:]]*linux-cachyos$' "$I" || { echo "[customize_airootfs] FATAL: $I is not 'kernel: linux-cachyos' — the installer would run mkinitcpio -P and die on the live archiso linux.preset. Re-check section 3c-a." >&2; exit 1; }
done
if [ -f /etc/calamares/scripts/try-v3 ]; then
    grep -q 'BITE-OS safe rewrite' /etc/calamares/scripts/try-v3 || { echo "[customize_airootfs] FATAL: try-v3 present but NOT our safe rewrite — it would wipe the target pacman.conf. cachyos-calamares layout changed; re-check section 3c." >&2; exit 1; }
    grep -Eq '^[[:space:]]*if \[ ! -s "\$pacman_conf_cachyos" \]' /etc/calamares/scripts/try-v3 || { echo "[customize_airootfs] FATAL: try-v3 is missing its missing-file guard — re-check section 3c." >&2; exit 1; }
fi
for chk in '/usr/local/bin/remove-nvidia#shellprocess-before.conf' '/usr/local/bin/removeun#shellprocess-before.conf' '/usr/local/bin/dmcheck#shellprocess.conf'; do
    cmd="${chk%%#*}"; cfg="/etc/calamares/modules/${chk##*#}"
    [ -f "$cfg" ] || continue
    if grep -q "command: \"$cmd\"" "$cfg"; then
        echo "[customize_airootfs] FATAL: $cfg still calls $cmd un-neutralised — offline install will abort. Re-check section 3c." >&2; exit 1
    fi
done
if [ -f /etc/calamares/modules/shellprocess.conf ]; then
    grep -q 'mkinitcpio.conf.d/archiso.conf' /etc/calamares/modules/shellprocess.conf || { echo "[customize_airootfs] FATAL: shellprocess.conf did not get the archiso-initramfs cleanup injected — installed system would boot to an emergency shell. cachyos-calamares layout changed; re-check section 3c." >&2; exit 1; }
    grep -q '"mkinitcpio -P"' /etc/calamares/modules/shellprocess.conf || { echo "[customize_airootfs] FATAL: shellprocess.conf is missing the post-install 'mkinitcpio -P' rebuild — re-check section 3c." >&2; exit 1; }
    grep -q 'bite-os-apply-skel' /etc/calamares/modules/shellprocess.conf || { echo "[customize_airootfs] FATAL: shellprocess.conf is missing the bite-os-apply-skel rice guarantee — a user named 'bite' would get a home without the rice (emergency Hyprland, no dots). Re-check section 3d-1c." >&2; exit 1; }
fi
[ -x /usr/local/bin/bite-os-apply-skel ] || { echo "[customize_airootfs] FATAL: /usr/local/bin/bite-os-apply-skel missing/not executable — the post-install rice guarantee can't run" >&2; exit 1; }
if [ ! -s /etc/skel/.config/hypr/hyprland.conf ]; then
    echo "[customize_airootfs] FATAL: /etc/skel rice missing — installed users won't get BITE-OS" >&2
    exit 1
fi

if ls /usr/lib/libboost_python314.so.1.89.0 >/dev/null 2>&1; then
    ldconfig
    echo "[customize_airootfs] Boost 1.89 compat libs present; ldconfig refreshed"
else
    echo "[customize_airootfs] WARN: Boost 1.89 compat libs missing — calamares may not start" >&2
fi

echo "[customize_airootfs] done — live ISO is a Calamares kiosk; /etc/skel rice intact for installs."
