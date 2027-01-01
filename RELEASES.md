# Releases

Newest first. Grab the ISO from the [README](README.md#download), or press `SUPER+U` if you already have it installed.

## 1.1.52 (20270101)

Fixed:
- Security: systems installed from an older ISO had SSH left on, and it let root log in with a password. This update turns SSH off on those systems
- If you use SSH yourself, turn it back on with `sudo systemctl enable --now sshd`. Root can't log in with a password anymore
- New ISO: it starts to the BITE-OS desktop again, and the installer opens by itself
- New ISO: SSH is off, and it doesn't lock itself while you install
- New ISO: it says BITE-OS in the boot menu and the installer, and you can read the installer's step names
- New ISO: closing a laptop's lid works after installing, and logs are kept after a restart

## 1.1.51 (20261231)

New:
- BITE-OS has a site, [bite-os.github.io](https://bite-os.github.io), with looks you can browse and install
- Share page: Browse looks opens the site, and Install there brings you back to that look on your desktop
- Share page: Put on site opens the upload page with your file ready to drop. Uploads aren't open yet

Changed:
- The pictures of a shared look hide your username and WiFi name

Fixed:
- Self repair put your files back but left you on a grey screen, now it starts the desktop too
- The TikTok link went to the wrong account

## 1.1.50 (20261231)

Changed:
- serpantinum 2.8.3 (from 2.7.3): plugins with a marketplace in the settings, draw on screenshots without another app, quality and frame rate for recordings, a new screen time page
- serpantinum-core 0.13.5 and serpantinum-audio 0.4.2, the versions 2.8.3 is built for
- All BITE-OS pages, widgets, effects and lock styles are still there, and the shell still restarts and locks again by itself after a crash

Fixed:
- serpantinum: the install button on the preset website did nothing
- serpantinum: the battery widget kept animating behind your windows while charging, it pauses now like the other widgets

## 1.1.49 (20261230)

Fixed:
- caelestia: menus at the bottom of the settings were cut off, they open upwards now
- caelestia: the lock screen previews and Show me use your real lock screen instead of a placeholder. Looks you share still hide your info
- caelestia: the previews wait for your wallpaper to load

## 1.1.48 (20261230)

Changed:
- The built-in effects are redone: Hex is glass plates, Scan draws a map, Blast throws sparks, and Slice, Static, Pixel and CRT off look better
- Unzip is gone, Shatter takes its place: the lock screen cracks along a jagged line and breaks like glass
- Unlock effect has a Default now, the normal fade of each desktop, and a Random button that picks another one every time
- Popup effects use your theme colors instead of always being cyan
- Unlocking opens onto your real desktop instead of black
- `bitefx` 1.1 is out too: the Bite unlock rips your lock screen apart like cloth, and most of the other effects are redone
- Cleaner lock screen: the green hacker text only shows with the Dedsec style now

Fixed:
- Upgrading `bitefx` made its effects disappear until you logged back in
- serpantinum: the BITE-OS row on the About page had no icon

## 1.1.47 (20261230)

Fixed:
- caelestia: open windows could be read behind the lock screen, they are blurred again

## 1.1.46 (20261230)

Changed:
- The BITE-OS style page is short now: every effect is one row with what you picked, click it to see the pictures. On both desktops

Fixed:
- Unlock effects were too fast, and on serpantinum the lock screen closed before they finished. They get to play now, and follow the speed setting

## 1.1.45 (20261230)

New:
- The BITE-OS style page shows the effects as small pictures of your own desktop now, hover one and it plays. On both desktops
- "Show me" plays an effect for real: a test notification, the popup effect on the settings window, or the lock screen for a moment without locking you out
- Caelestia gets the notification effects from serpantinum: Bite, Slice, Static and Pixel. The old glitch is still the default
- Speed setting for the effects: slow, normal or fast
- More effects if you want them: "Get it" on the BITE-OS style page adds the `bitefx` pack from bite-toys, 13 extra ones like fangs, lightning and VHS. Remove it and the normal ones come back
- The settings search finds the BITE-OS pages. On caelestia the search box did nothing before, it works now

Fixed:
- The About page in serpantinum's settings was empty

## 1.1.44 (20261230)

Fixed:
- `SUPER+L` and closing the lid on serpantinum could do nothing if the shell's lock screen got stuck. It checks that the screen really locked now, and uses the backup lock screen if it didn't
- `SUPER+U` could copy files from other packages into your home, like the CachyOS welcome app opening on every login. It only touches BITE-OS files now. If you still see that window, turn off its autostart switch or delete `~/.config/autostart/cachyos-hello.desktop`
- New installs started with serpantinum in Hebrew and with Russian and Hebrew keyboards. It follows your system language now and starts with the US layout, add more in the settings

## 1.1.43 (20261228)

New:
- `SUPER+B` on caelestia is a hacker mode now: a real login on a TTY, then the jaws from the boot screen bite it and you land on the DedSec wallpaper with terminals opening. Any key skips the login, `SUPER+B` again goes back
- While it's on, random stuff keeps happening: breaches, cracked passwords and a laughing skull, in popups or in the terminals. Pick which in Settings > BITE-OS style > Hacker mode
- Hacker mode has colours (yellow and black, red, green, one each...), a cursor that matches or keeps changing, and six ASCII animations, all in the same page
- Share takes your whole look now: wallpaper, colours, bar, launcher, widgets, lock screen, window style, terminal and effects
- Every look has a cover that mixes the desktop, the lock screen and a terminal. Click it to see the bar, lock screen and the rest one by one, nothing changes until you put it on
- Looks are small tiles now, press one to open it
- Putting a look on takes a second or two and doesn't restart the desktop. Undo only puts back the parts you changed
- Copy file and Open folder buttons on every look, so you can paste it straight in a chat
- Download a look from a link, in Share or with `rice get <link>`. It's checked first: only https, only settings from a fixed list, never commands, and the pictures are opened in a sandbox and saved again clean
- You choose what gets photographed when you share, and there's a remove button
- Looks stay on the desktop they were made for, a caelestia look can't switch you out of serpantinum
- Updating the package reloads Hyprland by itself, so no more `hyprland.lua` error on screen after an update
- When you try a look you pick which parts you want, the rest stays yours. On both desktops, and in `rice try`

Fixed:
- After switching to caelestia, or going back to a save, almost every `SUPER` key stopped working until you logged out
- quickshell is rebuilt for Qt 6.12.1
- Looks could miss parts of the bar and mix it with your old one
- Shared wallpapers could keep a hidden comment from the original picture

## 1.1.42 (20261227)

Fixed:
- caelestia didn't start after a full update (no bar, launcher or settings) because libcava was built for an older sndio. It's rebuilt, and pacman now stops an update that would break it like this again

## 1.1.41 (20261227)

Added:
- Save, go back and share your look from the settings on both desktops, with buttons instead of commands
- BITE-OS style on caelestia: matrix and dedsec lock screens, unlock effects, a short glitch on notifications and the power menu. Change it in settings, Rice & shell
- The power menu on caelestia has a lock button, and you hold a button to log out or power off so a wrong click does nothing
- `SUPER+H` opens and closes the settings on caelestia too

Changed:
- `SUPER+B` on caelestia is now matrix rain on the desktop. The old glitch mode was slow, so it's gone

Fixed:
- After switching desktops, notifications could end up looking like plain boxes because another program took them over
- The save buttons said "done" even when saving failed

## 1.1.40 (20261227)

Added:
- `rice` opens a simple menu: save your desktop, go back, switch, share your look, try someone else's. It's also in the launcher as My Rice
- Share your look as one small file. Clipboard, notes, location and scripts are never in it, and trying one can be undone
- `SUPER+U` shows how many updates there are and asks what you want: everything, BITE-OS only, or just the rice files
- It checks if a full update can go through before starting. If packages you hold back are in the way it tells you which ones
- It never replaces a package with an older one

Fixed:
- The `rice` command from the README didn't exist unless you typed the full path
- caelestia's special workspaces (`SUPER+D`, `SUPER+R`, `SUPER+M`) did nothing since 1.1.38 because the caelestia-cli in the repo was too old. It's 1.1.4 now
- Newer app2unit, hyprshade, pywalfox and VSCodium in the repo

## 1.1.39 (20261227)

Fixed:
- Tapping `SUPER` didn't open the launcher on caelestia with Hyprland 0.56
- `SUPER+W` on caelestia opened an empty workspace instead of the wallpaper picker
- The keybind table in the README was wrong for caelestia

## 1.1.38 (20261227)

Added:
- Works on Hyprland 0.57, which no longer reads `hyprland.conf`. Your config files, saved rices and the settings panel stay the same, BITE-OS loads them itself now
- Old `hyprctl dispatch` and `hyprctl keyword` commands still work in your scripts and keybinds on 0.57
- If the shell crashes it restarts on its own, and locks again if the screen was locked
- Boot guard: puts back a missing kernel or initramfs before you reboot into nothing. On by default for new installs, turn it on yourself with `sudo systemctl enable --now bite-os-boot-guard`
- Shell and Hyprland logs are kept in `~/.local/state/bite-os/logs`

Fixed:
- Plain Hyprland desktop after updating to 0.57 or installing the 1.1.36 ISO
- The serpantinum shell could die when you closed the lid
- caelestia locked twice when going to sleep
- `SUPER+U` refreshed the package lists before you said yes
- The Nightfox theme was empty

## 1.1.36 (20261213)

Added:
- serpantinum 2.7.3 (from 2.6.2): Bluetooth pairing in the shell, drag-to-reorder bar dock apps, localized Pictures/Videos folders, merged weather alerts, lower CPU and RAM use across popups and widgets
- serpantinum-core 0.10.0 and serpantinum-gamma 0.7.1, the versions 2.7.3 is built for
- Glitch clock widget (Split and Scan looks), RGB-split time with short glitch bursts
- Gacha logo widget, click to roll a random logo from your glitch-fetch pool
- Dedsec monitor Feed look, a live system log, with IP and MAC addresses masked so screenshots are safe to share
- Rice saves and Widget layouts are now looks of the Rice switcher widget (existing layouts keep working)
- BITE-OS widgets stay still in the widget picker and preset previews instead of animating there
- BITE-OS widgets follow the theme's accent colour instead of always being green
- BITE-OS preset ships with serpantinum: it's listed under Presets, and a new serpantinum profile gets it automatically after the welcome intro
- App theming has a Defaults button that brings back the default themed apps
- BITE-OS text boxes use a monospace font so typed text no longer overlaps with proportional theme fonts

Fixed:
- serpantinum's own updater could show "Update available" and would replace the shell with plain upstream, dropping BITE-OS changes. It is off; `SUPER+U` updates everything

## 1.1.35 (20261202)

Added:
- serpantinum 2.6.2 (from 2.2.7): lock-screen layout editor, presets, notes and snake widgets, circle usage gauges, a new audio engine with equalizer, a blue-light filter, faster system stats
- Caelestia 2.5.0 (from 2.4.0): a language setting in Nexus, smarter workspaces, optional seconds on the clock, a show-password toggle on the lock screen
- quickshell 0.3.2, built and pinned by BITE-OS
- BITE-OS widgets now have their own BITE-OS section in the widget picker
- The rice vault's Auto saves: every switch keeps a last-used copy, and the vault only changes when you save to it
- Terminal colours follow the active rice's theme
- Recovery keys that work even with a broken shell: `SUPER+SHIFT+R` restarts it, `SUPER+ESC` goes back to caelestia
- `bitebat`: show any battery level in the shell (UI only; the real battery is never touched)

Fixed:
- Folders opened in VSCodium instead of the file manager
- `SUPER+P` pointed at a popup that no longer exists
- EasyEffects no longer runs alongside the new built-in equalizer
- `build-all.sh` sizes its compile jobs to your RAM so building no longer freezes 8 GB machines
- The wallpaper picker was empty on systems whose Pictures folder isn't called "Pictures" (Hebrew and other languages)
- The Matrix widget kept the shell at high CPU and made the desktop lag, it's redrawn far more cheaply now
- BITE-OS widgets, and the snake widget, pause while windows cover the desktop

## 1.1.33 (20261011)

Added:
- BITE-OS Style tab in settings (`SUPER+H`), BITE-OS's own glitch look for the shell, with an Off / Subtle / Loud switch
- Popup effects: Blast (RGB-split outline and glitch slivers explode outward), Scan, Hex
- Popup animations: Drop, Zoom, Flip (3D), Unfold (old-TV), Swing
- Notifications that bite onto the screen (the card splits along a row of teeth and the jaws slam shut), plus Slice, Static and Pixel
- New lock screens: Dedsec (HUD, hex streams, glitching clock, red `ACCESS DENIED`) and Matrix (rain across the whole screen)
- Unlock effects: Unzip (the screen tears open while the HUD decrypts) and CRT off
- serpantinum 2.2.7: lyrics on the desktop and in the music popup, right-click desktop menu, widget presets, search in settings, emoji picker, 11 new languages

Fixed:
- The shell no longer flips right-to-left on Hebrew systems while its text stays English
- Icons sit centred again, and the RAM icon is no longer an empty box

## 1.1.31 (20260915)

Added:
- Caelestia on stable 2.4.0 (all 27 of my patches still in); the rice switcher moved to Nexus → Rice & shell
- serpantinum 2.1.5: new battery and usage widgets, dock layer and scale options
- BITE-OS desktop widgets: dedsec monitor, matrix rain, rice switcher, rice saves, widget layouts, workspace map, process top, plus a Widgets settings tab
- Widget saves (named saves and auto-save) and undo for widget changes, with automatic layout backups
- `SUPER+U` now updates the rice too, but only the files you never edited
- Media previous/next keys and `SUPER+M`

Fixed:
- Logout from serpantinum on plain Hyprland sessions
- The rice list shows your current save on top with real save times; saving an unchanged rice no longer pushes older saves out
- Settings sidebar: the BITE-OS, Keybinds and Widgets tabs are back, and About opens About
- Centred icons
- NVIDIA driver 615.71.09

## 20260910

Added:
- serpantinum 2.1.4
- A dock with its own settings tab, notification sounds, Portuguese, bar autohide (`SUPER+A`)

Fixed:
- System-monitor pills read cleanly again (no more smudged icon inside the fill)
- Edge panel could be dragged off screen
- Dock, launcher, bluetooth, Wi-Fi-after-suspend and config race-condition fixes
- The shell's update button still runs the BITE-OS updater, never upstream's installer

## 20260909

Added:
- New login screen, `bite-os-fluid`, the old theme still ships beside it
- A liquid "bottle" password field: characters float as dots, bubble up when revealed, slide off when deleted
- Live CPU, RAM, time-of-day and keyboard-layout gauges before you log in
- Account switcher, session arrows and a settings panel (reveal style, effects, lite mode)

Fixed:
- Keyboard layouts are read from your system config instead of assumed

## 20260907

Added:
- serpantinum replaces ilyamiro as the second desktop (caelestia stays the default)
- BITE-OS settings tab: save the rice, roll back, switch rices
- Keybinds settings tab: edit any shortcut in place, with snapshots and JSON checks
- Widget positions save themselves into the rice vault

Fixed:
- Workspace switching on stock Hyprland
- The shell's updater can no longer wipe your install, it runs the BITE-OS updater
- Media buttons dim when the player can't skip
- quickshell rebuilt for Qt 6.11.2 (neither shell would start before)

## 20260906

Fixed:
- The wallpaper picker applies the picture you pick (`swww` → `awww`)
- Video wallpapers come back as videos after a reboot
- Video wallpapers no longer duplicate or leave unkillable ghosts
- Switching rices no longer stacks bars and shells
- Spamming the rice-swap key is safe
- The swap shortcut no longer opens the launcher on top of you

## 20260903

Added:
- Choose which user to log in as (click the name or press ↑/↓)
- Switch User in the lock-screen power menu
- `bite-icons-fix` to repair missing icons on an existing system

Fixed:
- Weather shows real weather again and no longer needs an API key
- Keyboard layouts no longer duplicate themselves
- Blank placeholder icons in system apps
- A fresh install boots with a top bar
- The caelestia browser key opens Firefox
- Links and credits point at GLITCH-BITE-404
