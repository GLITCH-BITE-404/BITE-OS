# src

Copies of the main BITE-OS scripts so you can read them without digging through `pkg/bite-os/payload`. The real ones are what ships in the package, these are just here for reference.

- `dots-switch.sh` swaps between caelestia and serpantinum, backs up first, and reverts if the new shell doesn't start within 30s
- `rice` the rice vault (`save`, `load`, `rollback`)
- `bite-os-healthcheck.sh` runs at login, rebuilds a broken config from the vault
- `settings_watcher.sh` / `serp-settings-sync.sh` turn the settings panel into hyprland config and reload it
- `keybind-edit.sh` backs the keybind editor in settings
- `shell-recover.sh` restarts serpantinum when it dies (`SUPER+SHIFT+R`)
- `bite-lock.sh` locks the screen, falls back to hyprlock or swaylock if the shell is dead
- `update_notifier.sh` checks for updates in the background
- `bite-toys` the toy manager
