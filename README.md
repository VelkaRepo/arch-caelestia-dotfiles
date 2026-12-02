<div align="center">

# Arch Linux + Hyprland Dotfiles

Personal desktop overlay built on [Caelestia Shell](https://github.com/caelestia-dots/shell), tuned for `1366x768` displays.

[![Arch Linux](https://img.shields.io/badge/Arch%20Linux-1793D1?style=for-the-badge&logo=arch-linux&logoColor=white)](https://archlinux.org/)
[![Hyprland](https://img.shields.io/badge/Hyprland-58E1FF?style=for-the-badge&logo=hyprland&logoColor=black)](https://hyprland.org/)
[![Quickshell](https://img.shields.io/badge/Quickshell-QML%2FQt6-41CD52?style=for-the-badge&logo=qt&logoColor=white)](https://quickshell.outfoxxed.me/)
[![Caelestia](https://img.shields.io/badge/Caelestia-Overlay-B4BEFE?style=for-the-badge)](https://github.com/caelestia-dots/shell)
[![Display](https://img.shields.io/badge/Display-1366x768-89B4FA?style=for-the-badge)]()

</div>

---

## Features

- **Dashboard File Shelf (`ShelfTab`)** — A 5th dashboard tab acting as a session-persistent drag-and-drop staging shelf (`DropArea` + outgoing `text/uri-list` drag), complete with top-edge drag auto-open and context-aware hover quick actions:
  - **Images** (`.png`, `.jpg`, `.jpeg`, `.webp`, `.gif`): Copy image to clipboard (`wl-copy`), set as wallpaper (`caelestia wallpaper -f`)
  - **Archives** (`.zip`, `.tar`, `.gz`, `.xz`, `.7z`, `.rar`): Extract into `~/Downloads/<name>` (`bsdtar`)
  - **Text / Code / Logs** (`.txt`, `.log`, `.md`, `.json`, `.yaml`, `.yml`, `.toml`, `.py`, `.rs`, `.lua`, `.qml`, `.sh`, `.fish`, `.csv`): Open in default editor (`xdg-open`), copy file contents (`wl-copy`)
  - **Other files**: Copy file path (`wl-copy --`)
- **Dynamic System Theme Sync** — [`wallpaper-theme-hook.py`](config/caelestia/scripts/wallpaper-theme-hook.py) syncs Caelestia's active wallpaper palette across GTK (`adw-gtk3-dark`), Qt (`qt6ct`), and `Papirus-Dark` folder icons.
- **Dynamic SDDM Greeter** — Custom Qt6/QML SDDM theme ([`sddm/caelestia/`](sddm/caelestia/)) synced with the active wallpaper palette.
- **Interactive Keybinds Cheat Sheet** — Searchable Fuzzel keybind overlay ([`keybinds-cheatsheet.py`](config/caelestia/scripts/keybinds-cheatsheet.py)) bound to `Super + /`.
- **1366×768 Hyprland Lua Rules** — Proportional floating rules in [`hypr-user.lua`](config/caelestia/hypr-user.lua) for Steam sub-windows, audio/system utilities (`pavucontrol`, `nm-connection-editor`, `blueman-manager`, `qt6ct`), file pickers/portals, calculators, and browser Picture-in-Picture.

---

## Custom Keybinds

> Note: `altwin:swap_alt_win` is enabled in [`hypr-user.lua`](config/caelestia/hypr-user.lua).

| Keybind | Action |
| :--- | :--- |
| `Super + /` | Toggle Keybinds Cheat Sheet (`Fuzzel`) |
| `Super + Shift + S` | Region screenshot & annotate (`grim` + `slurp` + `satty` → `wl-copy`) |
| `Super + Shift + -` | Move active window to `special:minimized` |
| `Super + -` | Toggle `special:minimized` scratchpad |
| `Super + Space` | Toggle floating mode on active window |

---

## Repository Structure

```text
.
├── config/
│   ├── caelestia/
│   │   ├── cli.json
│   │   ├── hypr-user.lua
│   │   ├── hypr-vars.lua
│   │   ├── monitors/eDP-1
│   │   ├── scripts/
│   │   │   ├── keybinds-cheatsheet.py
│   │   │   └── wallpaper-theme-hook.py
│   │   ├── shell-tokens.json
│   │   ├── shell.json
│   │   └── user-config.fish
│   └── quickshell-caelestia/
│       └── modules/dashboard/
│           ├── Content.qml
│           ├── ShelfTab.qml
│           ├── Tabs.qml
│           └── Wrapper.qml
├── packages/
│   ├── pkglist-official.txt   # 106 official pacman packages
│   └── pkglist-aur.txt        # 26 AUR packages
├── sddm/caelestia/
│   ├── Main.qml
│   ├── metadata.desktop
│   ├── theme.conf
│   └── wallpaper.jpg
└── sync.sh                    # Idempotent per-file symlink script
```

---

## Installation

### Prerequisites

Install Arch Linux and upstream [Caelestia Shell](https://github.com/caelestia-dots/shell) before applying this overlay.

### 1. Clone the repository

```bash
git clone https://github.com/VelkaRepo/arch-caelestia-dotfiles.git ~/dotfiles
cd ~/dotfiles
```

### 2. Install packages (optional)

```bash
sudo pacman -S --needed - < packages/pkglist-official.txt
paru -S --needed - < packages/pkglist-aur.txt
```

> Optional: install [`cmd-unmask`](https://github.com/VelkaRepo/cmd-unmask) via `pipx install git+https://github.com/VelkaRepo/cmd-unmask.git` (`~/.local/bin` is added to Fish `PATH` in [`user-config.fish`](config/caelestia/user-config.fish)).

### 3. Apply the overlay

```bash
# Symlink user config, scripts, and Quickshell dashboard overlay (auto-backs up existing files)
./sync.sh

# Optional: check symlink/drift status or preview changes
./sync.sh --status
./sync.sh --dry-run

# SDDM dynamic greeter theme (requires root)
sudo cp -r sddm/caelestia /usr/share/sddm/themes/
```

### 4. Reload Caelestia Shell

```bash
caelestia shell -r
```

---

## Credits

- Base shell and desktop architecture by [Caelestia Dots](https://github.com/caelestia-dots) ([Caelestia Shell](https://github.com/caelestia-dots/shell)).
