<div align="center">

# BITE-OS

<img src="logo-hero.jpg" alt="BITE-OS logo" width="400"/>

`// THE SYSTEM BIT YOU`

My own Linux distro. CachyOS underneath, Hyprland + Quickshell on top, and way too much time spent on making it look glitchy.

[![TikTok](https://img.shields.io/badge/TikTok-@glitchbite404-ff0050?style=flat-square&logo=tiktok)](https://www.tiktok.com/@glitchbite404)
![Base](https://img.shields.io/badge/base-CachyOS-1793d1?style=flat-square&logo=archlinux)
[![License](https://img.shields.io/badge/license-GPLv3-cba6f7?style=flat-square)](LICENSE)

[Site](https://bite-os.github.io) · [Download](#download) · [Releases](RELEASES.md) · [Laffy](LAFFY.md)

</div>

## Latest: 1.1.51 (20261231)

BITE-OS has [a site](https://bite-os.github.io) now, with looks you can browse and install, and self repair brings the whole desktop back instead of only the files. Full list is in [RELEASES.md](RELEASES.md).

If you're already on 1.1.31 or newer just hit `SUPER+U`. Older than that, read [Updating](#updating).

## Screenshots

| caelestia | serpantinum |
|:---:|:---:|
| ![caelestia settings](assets/screenshots/desktop-caelestia.png) | ![serpantinum with the Share page open](assets/screenshots/desktop-serpantinum.png) |
| ![hacker mode](assets/screenshots/hacker-mode.png) | ![matrix lock screen](assets/screenshots/lock-matrix.png) |
| hacker mode, `SUPER+B` on caelestia | the Matrix lock screen |

## What's in it

It started as me bricking my install and rebuilding it from a TTY (long story, it's in [LAFFY.md](LAFFY.md)), so a lot of it is about not being able to break it again.

- **Two desktops.** caelestia and serpantinum, both fully set up. `SUPER+ESC` swaps between them. It backs up your config before every swap, and if the new one doesn't come up in 30 seconds it switches back on its own.
- **Rice menu.** Type `rice` or open My Rice from the launcher. Save your desktop, go back to your last save, or switch.
- **Share your look.** The same menu makes one file with your whole look: wallpaper, colours, bar, widgets, lock screen, terminal. Someone else downloads it from a link or drops it in Downloads, picks the parts they want, and can undo it. It has no scripts in it, so it can't run anything on their PC.
- **Hacker mode.** `SUPER+B` on caelestia: a TTY login, the jaws bite the screen, then terminals doing random stuff over a DedSec wallpaper. Pick the colours, cursor and animations in the settings.
- **Self repair.** A check runs at login and rebuilds the config from the vault if it's wiped or broken.
- **`SUPER+U` updates everything** (kernel, apps, AUR, the rice) and puts the BITE-OS branding back after, so it doesn't turn back into plain CachyOS. Rice files you edited yourself are left alone.
- **BITE-OS Style** in the settings of both desktops: Dedsec and Matrix lock screens and glitchy menus, plus popup effects and notifications that bite onto the screen in serpantinum. All shaders, nothing runs when it's idle.
- **BITE-OS widgets** for the desktop: dedsec monitor, matrix rain, glitch clock, gacha logo, rice switcher, process top and a few more.
- **glitch-fetch**, my fastfetch replacement in bash. Rolls a random logo every time you open a terminal and lays it out based on the image shape (`sq_`, `wd_`, `tl_` prefixes).
- **Video wallpapers** through mpvpaper with VAAPI. They pause when something is fullscreen, and there's only ever one wallpaper process no matter how fast you spam the picker.
- **glitch-power**: saver / balanced / perf, which sets turbo, the governor, power-profiles-daemon and the shell animations in one go.
- **bite-toys**, a small package manager for the fun stuff. Seven toys come preinstalled. They live in their own repo: [BITE-OS-toys](https://github.com/GLITCH-BITE-404/BITE-OS-toys).

On my laptop (Intel iGPU) it idles around 5-7% CPU with a video wallpaper and stays at 144 fps. Most of that comes from zram, ananicy-cpp, direct scanout for fullscreen stuff and keeping the effects on the GPU.

## Keybinds

| What | caelestia | serpantinum |
|---|---|---|
| app launcher | tap `SUPER` | `SUPER + D` |
| terminal | `SUPER + T` (foot) | `SUPER + ENTER` (kitty) |
| files | `SUPER + E` | `SUPER + E` |
| close window | `SUPER + Q` | `ALT + F4` |
| wallpaper picker | `SUPER + W` | `SUPER + W` |
| settings | `SUPER + H` | `SUPER + H` |
| lock | `SUPER + L` | `SUPER + L` |
| update BITE-OS | `SUPER + U` | `SUPER + U` |
| switch desktop | `SUPER + ESC` | `SUPER + ESC` |
| restart a broken shell | `SUPER + SHIFT + R` | `SUPER + SHIFT + R` |

There's a keybind editor in settings if you want to change any of them.

## Download

The ISO is about 5.2 GiB so it's on archive.org instead of GitHub.

**[bite-os-1.1.36-x86_64.iso](https://archive.org/download/bite-os-1.1.36-x86_64/bite-os-1.1.36-x86_64.iso)** ([details page](https://archive.org/details/bite-os-1.1.36-x86_64))

SHA256: `a6eec7580d81a0a327cffd2e0f8ecce8fd89d10363386dafa361115c4fdf089c`

**Heads up:** this ISO comes with Hyprland 0.57, so it boots to a plain Hyprland desktop instead of BITE-OS. A new one is coming, wait for it if you can. If you already installed it, see [Stuck on a plain Hyprland desktop](#stuck-on-a-plain-hyprland-desktop).

Check it before you flash it. If the hash doesn't match, it's not my ISO:

```bash
sha256sum bite-os-1.1.36-x86_64.iso
```

## Install

1. Flash it to a USB stick (8 GB or bigger) with Ventoy, Impression or `dd`.
2. Boot it. The live session is the actual desktop, with the installer open on top, so you can try it first.
3. Go through the installer (language, keyboard, disk, user). If you close it, it's in the app launcher as "Install BITE-OS".
4. Reboot. You get the same desktop you just tried.
5. Optional: `bite-toys update && bite-toys upgrade` to get toy updates newer than the ISO.

It installs offline, no internet needed.

## Updating

`SUPER+U`, or "Update BITE-OS" in the app menu, or `bite-os-update` in a terminal. It shows what can be updated and lets you pick everything, BITE-OS only, or just the rice files. Every run is logged to `~/.local/state/bite-os/`.

BITE-OS itself is a normal pacman package (`bite-os`) from a signed `[bite-os]` repo hosted on GitHub Releases, so `sudo pacman -Syu` works too.

**New signing key (December 2026).** I lost the old repo key, so updates are now signed with a new one. If `SUPER+U` complains about a signature, run this once:

```bash
curl -sLO https://raw.githubusercontent.com/GLITCH-BITE-404/BITE-OS/main/repo/bite-os-repo.pub
sudo pacman-key --add bite-os-repo.pub
sudo pacman-key --lsign-key 36EA0F8054CE84BFE0F22CD9552A846E46ADCC41
```

### Stuck on a plain Hyprland desktop

That's the 0.57 problem. Your files are fine, Hyprland just isn't reading them. Open a terminal with `SUPER+Q` (or `CTRL+ALT+F3` and log in), get online, run the three key commands above and then:

```bash
sudo pacman -Syu
```

Log out and back in and your desktop is back.

**Installed from an ISO older than 1.1.31 (20260915)?** Those use Caelestia 1.6.1, which the current package can't run on, so you need to reinstall from the new ISO. Until then, comment out the `[bite-os]` section in `/etc/pacman.conf` and normal CachyOS updates will keep working.

## Building it

You need Arch or CachyOS with `paru`, around 25 GB free, and some patience (an hour or more the first time).

```bash
sudo pacman -S --needed base-devel archiso pacman-contrib cmake ninja qt6-shadertools \
    vulkan-headers spirv-tools wayland-protocols cli11
bash build-all.sh
```

It runs as your user and only asks for sudo for the ISO part. It builds quickshell, Caelestia and the serpantinum helpers from `pkg/`, grabs the AUR packages, and prints the ISO's size and hash at the end into `out/`. Compile jobs are capped by your free RAM so it won't freeze an 8 GB machine.

The main scripts (dot-switch, rice vault, self repair, settings watcher) are also copied into [`src/`](src/) if you just want to read them.

## License

GPLv3, see [LICENSE](LICENSE). If you fork or redistribute it, credit me (GLITCH-BITE-404), link back here, keep it open source, and don't call your fork BITE-OS. The details are in [NOTICE](NOTICE).

Hyprland, CachyOS, Calamares, caelestia, serpantinum, fonts etc. keep their own licenses.

<div align="center">

Named after my Shiba Inu, [Laffy](LAFFY.md) 🐕

</div>
