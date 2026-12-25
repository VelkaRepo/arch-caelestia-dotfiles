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

## Showcase

![Arch + Hyprland + Caelestia Showcase](assets/showcase-preview.jpg)

> Record a fresh boot-to-lock demo locally with `./scripts/showcase.sh` (outputs `~/Videos/showcase.mp4`; drag-and-drop the MP4 into GitHub's README editor to embed inline playback).

---

## Features

- **Dashboard File Shelf (`ShelfTab`)** — A 5th dashboard tab acting as a persistent drag-and-drop staging shelf (`${Paths.state}/shelf.json` with auto-pruning of deleted files, async file sizes, native Wayland drag-out, and Thunar `Send to Shelf` IPC via `caelestia shell shelf add`):
  - **10-tile Action Grid (2×5)** via external drop or card right-click / `more_horiz`: `Shelf`, `ZIP` (`7z`), `Extract` (`bsdtar`), `Shrink Image` (`ffmpeg`), `Shrink Video` (`ffmpeg`), `Copy to...` / `Move to...` (`zenity`), `Open with` (`xdg-open`), `Trash` (`gio trash`), and `ZapZap` (clipboard image/URI + focus)
  - **Hover Quick Actions**: Copy image/text/path (`wl-copy`), set wallpaper (`caelestia wallpaper -f`), extract archive, open in editor, or Trash
- **Launcher Category Pills** — Single-row 7-pill filter (`All`, `Dev`, `Web`, `Media`, `Games`, `Sys`, `Sec`) in `modules/launcher/` with `Tab`/`Shift+Tab` cycling and auto-hide/reset on search.
- **Dynamic System Theme Sync** — [`wallpaper-theme-hook.py`](config/caelestia/scripts/wallpaper-theme-hook.py) syncs Caelestia's active wallpaper palette across GTK (`adw-gtk3-dark`), Qt (`qt6ct`), and `Papirus-Dark` folder icons.
- **Dynamic SDDM Greeter** — Custom Qt6/QML SDDM theme ([`sddm/caelestia/`](sddm/caelestia/)) synced with the active wallpaper palette, including a live Caps Lock indicator badge.
- **Evernight GRUB & Plymouth Boot** — `1366×768` HSR Tactical HUD GRUB theme ([`grub/evernight/`](grub/evernight/)) generated via [`build.py`](grub/evernight/build.py) (`Pillow` + `grub-mkfont`), paired with `plymouth-theme-lonely-git`.
- **PipeWire Speaker DSP (`SEHDRA`)** — Native `filter-chain` convolver ([`config/pipewire/`](config/pipewire/)) using the HP 14-dk0xxx (`Realtek ALC236`) Windows APO IR ([`personal-pipewire-dsp`](https://github.com/VelkaRepo/personal-pipewire-dsp)), locked to `alsa_output.pci-0000_03_00.6.analog-stereo`.
- **Interactive Keybinds Cheat Sheet** — Searchable Fuzzel keybind overlay ([`keybinds-cheatsheet.py`](config/caelestia/scripts/keybinds-cheatsheet.py)) bound to `Super + /`.
- **Automated Showcase Recorder** — Deterministic boot-to-lock desktop demo script ([`scripts/showcase.sh`](scripts/showcase.sh)) using `gpu-screen-recorder`, `wtype`, and `ffmpeg`.
- **1366×768 Hyprland Lua Rules** — Proportional floating rules in [`hypr-user.lua`](config/caelestia/hypr-user.lua) for Steam sub-windows, audio/system utilities (`pavucontrol`, `nm-connection-editor`, `blueman-manager`, `qt6ct`), file pickers/portals/`zenity`, `polkit-gnome`, `satty`, `cmd-unmask`, calculators, and browser Picture-in-Picture.

---

## Custom Keybinds

> Note: `altwin:swap_alt_win` is enabled in [`hypr-user.lua`](config/caelestia/hypr-user.lua).

| Keybind | Action |
| :--- | :--- |
| `Super + /` | Toggle Keybinds Cheat Sheet (`Fuzzel`) |
| `Super + Shift + S` | Region screenshot & annotate (`grim` + `slurp` + `satty` → `wl-copy`) |
| `Super + Shift + U` | Floating `cmd-unmask` clipboard triage (`foot`) |
| `Super + Shift + -` | Move active window to `special:minimized` |
| `Super + -` | Toggle `special:minimized` scratchpad |
| `Super + Space` | Toggle floating mode on active window |

---

## Repository Structure

```text
.
├── assets/
│   └── showcase-preview.jpg   # 2x2 showcase preview collage
├── config/
│   ├── Thunar/
│   │   └── uca.xml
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
│   ├── pipewire/
│   │   ├── ir/
│   │   │   └── hp_14dk0xxx_sehdra_speaker_48k_norm.wav
│   │   └── pipewire.conf.d/
│   │       └── 99-hp-14dk0xxx-speaker-convolver.conf
│   └── quickshell-caelestia/
│       ├── modules/
│       │   ├── dashboard/
│       │   │   ├── Content.qml
│       │   │   ├── ShelfTab.qml
│       │   │   ├── Tabs.qml
│       │   │   └── Wrapper.qml
│       │   └── launcher/
│       │       ├── AppList.qml
│       │       ├── Content.qml
│       │       └── ContentList.qml
│       └── services/
│           └── Recorder.qml
├── grub/
│   └── evernight/             # 1366x768 Evernight HUD GRUB theme + build.py
├── local/
│   └── applications/
│       └── cyberchef.desktop
├── packages/
│   ├── pkglist-official.txt   # 137 official pacman packages
│   └── pkglist-aur.txt        # 33 AUR packages
├── scripts/
│   └── showcase.sh            # Automated boot-to-lock showcase recorder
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
yay -S --needed - < packages/pkglist-aur.txt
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

## Emergency Recovery (After Caelestia Upgrade)

`~/.config/quickshell/caelestia/` is a per-file symlink overlay over `/etc/xdg/quickshell/caelestia/` plus the customized files in `config/quickshell-caelestia/`. If `caelestia-shell` fails to load after `yay -Syu`:

```bash
# 1. Check the exact QML error
qs log -c caelestia

# 2. Rebuild symlinks against updated /etc/xdg/quickshell/caelestia/ (auto-backs up old dir)
~/dotfiles/sync.sh --rebuild-caelestia

# 3. Restart the shell
qs kill -c caelestia; caelestia shell -d

# 4. Fallback: boot pure upstream (bypass all custom QML overrides)
mv ~/.config/quickshell/caelestia ~/.config/quickshell/caelestia.off
qs kill -c caelestia; caelestia shell -d
# Restore later with: ~/dotfiles/sync.sh --rebuild-caelestia
```

---

## Credits

- Base shell and desktop architecture by [Caelestia Dots](https://github.com/caelestia-dots) ([Caelestia Shell](https://github.com/caelestia-dots/shell)).
