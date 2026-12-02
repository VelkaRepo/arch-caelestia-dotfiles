#!/usr/bin/env python3
"""Caelestia wallpaper postHook: sync Qt5ct/Qt6ct palette, GTK, and Papirus folder color."""

import colorsys
import json
import math
import os
import shutil
import subprocess
import time
from pathlib import Path

SCHEME_FILE = Path.home() / ".local/state/caelestia/scheme.json"
QT5_DIR = Path.home() / ".config/qt5ct"
QT6_DIR = Path.home() / ".config/qt6ct"
LOCAL_PAPIRUS_DARK = Path.home() / ".local/share/icons/Papirus-Dark"
LOCAL_PAPIRUS = Path.home() / ".local/share/icons/Papirus"
GTK3_DIR = Path.home() / ".config/gtk-3.0"
GTK4_DIR = Path.home() / ".config/gtk-4.0"
SDDM_THEME_DIR = Path("/usr/share/sddm/themes/caelestia")
WALLPAPER_CURRENT = Path.home() / ".local/state/caelestia/wallpaper/current"

TRANSITION_CSS = """
/* Smooth live-reload transitions */
window, .thunar, .thunar *, box, paned, scrolledwindow, treeview, iconview, headerbar, button, entry {
    transition: background-color 350ms ease, color 350ms ease, border-color 350ms ease;
}
"""

# Representative hex colors for papirus-folders --theme Papirus-Dark
PAPIRUS_COLORS: dict[str, str] = {
    "adwaita": "#3584e4",
    "black": "#3f3f3f",
    "blue": "#4877b1",
    "bluegrey": "#607d8b",
    "breeze": "#3daee9",
    "brown": "#8d6e63",
    "carmine": "#a31e39",
    "cyan": "#00bcd4",
    "darkcyan": "#008b8b",
    "deeporange": "#ff5722",
    "green": "#66bb6a",
    "grey": "#8e8e8e",
    "indigo": "#5c6bc0",
    "magenta": "#ba68c8",
    "nordic": "#81a1c1",
    "orange": "#ee923a",
    "palebrown": "#c5b39e",
    "paleorange": "#f3c79b",
    "pink": "#f06292",
    "red": "#e25252",
    "teal": "#16a085",
    "violet": "#7e57c2",
    "white": "#e4e4e4",
    "yaru": "#e95420",
    "yellow": "#fbc02d",
}


def load_colours() -> dict[str, str]:
    env_colours = os.environ.get("SCHEME_COLOURS")
    if env_colours:
        try:
            return json.loads(env_colours)
        except json.JSONDecodeError:
            pass
    if SCHEME_FILE.exists():
        return json.loads(SCHEME_FILE.read_text(encoding="utf-8")).get("colours", {})
    return {}


def hex_to_rgb(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


def closest_papirus_color(primary_hex: str) -> str:
    r1, g1, b1 = hex_to_rgb(primary_hex)
    h1, l1, s1 = colorsys.rgb_to_hls(r1 / 255.0, g1 / 255.0, b1 / 255.0)
    achromatic = {"black", "grey", "white"}

    if s1 < 0.12:
        candidates = {k: v for k, v in PAPIRUS_COLORS.items() if k in achromatic}
    else:
        candidates = {k: v for k, v in PAPIRUS_COLORS.items() if k not in achromatic}

    best_name = "violet"
    best_score = float("inf")
    for name, ref_hex in candidates.items():
        r2, g2, b2 = hex_to_rgb(ref_hex)
        h2, l2, s2 = colorsys.rgb_to_hls(r2 / 255.0, g2 / 255.0, b2 / 255.0)
        dh = min(abs(h1 - h2), 1.0 - abs(h1 - h2))
        score = (dh * 4.0) ** 2 + (s1 - s2) ** 2 * 0.3 + (l1 - l2) ** 2 * 0.2
        if score < best_score:
            best_score = score
            best_name = name
    return best_name


def argb(hex_color: str, alpha: str = "ff") -> str:
    return f"#{alpha}{hex_color.lstrip('#').lower()}"


def write_qt_palette(colours: dict[str, str]) -> None:
    # 21 QPalette roles: WindowText, Button, Light, Midlight, Dark, Mid, Text, BrightText,
    # ButtonText, Base, Window, Shadow, Highlight, HighlightedText, Link, LinkVisited,
    # AlternateBase, NoRole, ToolTipBase, ToolTipText, PlaceholderText
    text = argb(colours.get("onSurface", "f0e1ec"))
    subtext = argb(colours.get("onSurfaceVariant", "b4a7b1"))
    disabled_text = argb(colours.get("outline", "7d727b"))
    btn = argb(colours.get("surfaceContainer", "1e181d"))
    light = argb(colours.get("surfaceBright", "322a31"))
    midlight = argb(colours.get("surfaceContainerHighest", "2b232b"))
    dark = argb(colours.get("surfaceContainerLowest", "000000"))
    mid = argb(colours.get("outlineVariant", "4e454d"))
    base = argb(colours.get("surface", "110d11"))
    window = argb(colours.get("background", "110d11"))
    shadow = argb("000000")
    highlight = argb(colours.get("primaryContainer", "664868"))
    highlighted_text = argb(colours.get("onPrimaryContainer", "ffd7fe"))
    link = argb(colours.get("primary", "e1bae1"))
    link_visited = argb(colours.get("tertiary", "ffcad2"))
    alt_base = argb(colours.get("surfaceContainerLow", "171217"))
    tooltip_base = argb(colours.get("surfaceContainerHigh", "241d24"))
    placeholder = argb(colours.get("onSurfaceVariant", "b4a7b1"), "80")

    active = ", ".join([
        text, btn, light, midlight, dark, mid, text, text, btn if False else text,
        base, window, shadow, highlight, highlighted_text, link, link_visited,
        alt_base, base, tooltip_base, text, placeholder,
    ])
    disabled = ", ".join([
        disabled_text, btn, light, midlight, dark, mid, disabled_text, disabled_text, disabled_text,
        base, window, shadow, mid, disabled_text, link, link_visited,
        alt_base, base, tooltip_base, subtext, placeholder,
    ])
    inactive = active

    content = f"[ColorScheme]\nactive_colors={active}\ndisabled_colors={disabled}\ninactive_colors={inactive}\n"

    for qt_dir in (QT5_DIR, QT6_DIR):
        colors_dir = qt_dir / "colors"
        colors_dir.mkdir(parents=True, exist_ok=True)
        (colors_dir / "caelestia.conf").write_text(content, encoding="utf-8")


def apply_papirus_and_gtk(primary_hex: str, mode: str) -> str:
    is_dark = mode == "dark"
    gtk_theme = "adw-gtk3-dark" if is_dark else "adw-gtk3"
    color_scheme = "prefer-dark" if is_dark else "prefer-light"
    icon_theme = "Papirus-Dark" if is_dark else "Papirus"
    target_icon_dir = LOCAL_PAPIRUS_DARK if is_dark else LOCAL_PAPIRUS

    folder_color = closest_papirus_color(primary_hex)
    if target_icon_dir.exists():
        subprocess.run(
            ["papirus-folders", "-C", folder_color, "-t", str(target_icon_dir)],
            check=False,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        subprocess.Popen(
            ["gtk-update-icon-cache", "-f", "-t", str(target_icon_dir)],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True,
        )

    # Live-reload GTK CSS and folder icons
    subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", color_scheme], check=False)
    subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "icon-theme", "Adwaita"], check=False)
    subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "gtk-theme", "Adwaita"], check=False)
    time.sleep(0.05)
    subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "icon-theme", icon_theme], check=False)
    subprocess.run(["gsettings", "set", "org.gnome.desktop.interface", "gtk-theme", gtk_theme], check=False)

    if subprocess.run(["pgrep", "-x", "xsettingsd"], stdout=subprocess.DEVNULL).returncode == 0:
        subprocess.run(["pkill", "-HUP", "-x", "xsettingsd"], check=False)

    refresh_thunar()

    return folder_color


def refresh_thunar() -> None:
    """Restart Thunar daemon/windows so GTK3 reloads ~/.config/gtk-3.0/gtk.css & thunar.css."""
    if subprocess.run(["pgrep", "-xi", "thunar"], stdout=subprocess.DEVNULL).returncode != 0:
        return

    open_paths: list[str] = []
    try:
        raw = subprocess.check_output(["hyprctl", "-j", "clients"], text=True)
        for c in json.loads(raw):
            if "thunar" in c.get("class", "").lower():
                title = c.get("title", "")
                folder = title.removesuffix(" - Thunar").strip()
                candidate = Path(folder) if folder.startswith("/") else Path.home() / folder
                open_paths.append(str(candidate if candidate.is_dir() else Path.home()))
    except Exception:
        pass

    subprocess.run(["thunar", "-q"], check=False)
    if open_paths:
        time.sleep(0.2)
        for p in open_paths:
            subprocess.Popen(
                ["thunar", p],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                start_new_session=True,
            )


def load_scheme() -> tuple[str, dict[str, str]]:
    """Load current mode ('dark' or 'light') and colours from env or scheme.json."""
    mode = os.environ.get("SCHEME_MODE", "")
    colours = load_colours()
    if not mode and SCHEME_FILE.exists():
        data = json.loads(SCHEME_FILE.read_text(encoding="utf-8"))
        mode = data.get("mode", "dark")
        if not colours:
            colours = data.get("colours", {})
    return (mode if mode in ("dark", "light") else "dark"), colours


def update_gtk_css(colours: dict[str, str], mode: str) -> None:
    """Ensure GTK3/GTK4 gtk.css and settings.ini match the active light/dark mode."""
    is_dark = mode == "dark"
    gtk_theme = "adw-gtk3-dark" if is_dark else "adw-gtk3"
    icon_theme = "Papirus-Dark" if is_dark else "Papirus"
    prefer_dark = "1" if is_dark else "0"

    bg = f"#{colours.get('background', '110d11' if is_dark else 'fdf8fd').lstrip('#')}"
    fg = f"#{colours.get('onSurface', 'f0e1ec' if is_dark else '1d1b1e').lstrip('#')}"
    accent = f"#{colours.get('primary', 'e1bae1' if is_dark else '664868').lstrip('#')}"
    accent_fg = f"#{colours.get('onPrimary', '533655' if is_dark else 'ffffff').lstrip('#')}"

    gtk_css = (
        f"@define-color accent_color {accent};\n"
        f"@define-color accent_fg_color {accent_fg};\n"
        f"@define-color accent_bg_color {accent};\n"
        f"@define-color window_bg_color {bg};\n"
        f"@define-color window_fg_color {fg};\n"
        f"@define-color headerbar_bg_color {bg};\n"
        f"@define-color headerbar_fg_color {fg};\n"
        f"@define-color popover_bg_color {bg};\n"
        f"@define-color popover_fg_color {fg};\n"
        f"@define-color view_bg_color {bg};\n"
        f"@define-color view_fg_color {fg};\n"
        f"@define-color card_bg_color {bg};\n"
        f"@define-color card_fg_color {fg};\n"
        f"@define-color sidebar_bg_color @window_bg_color;\n"
        f"@define-color sidebar_fg_color @window_fg_color;\n"
        f"@define-color sidebar_border_color @window_bg_color;\n"
        f"@define-color sidebar_backdrop_color @window_bg_color;\n"
        f"@define-color theme_selected_bg_color alpha(@accent_color, 0.15);\n"
        f"@define-color theme_selected_fg_color @accent_color;\n"
        f"\n@import \"thunar.css\";\n"
        f"{TRANSITION_CSS}"
    )

    settings_ini = (
        "[Settings]\n"
        f"gtk-theme-name={gtk_theme}\n"
        f"gtk-icon-theme-name={icon_theme}\n"
        f"gtk-application-prefer-dark-theme={prefer_dark}\n"
    )

    for gtk_dir in (GTK3_DIR, GTK4_DIR):
        gtk_dir.mkdir(parents=True, exist_ok=True)
        (gtk_dir / "gtk.css").write_text(gtk_css, encoding="utf-8")
        (gtk_dir / "settings.ini").write_text(settings_ini, encoding="utf-8")


def sync_sddm_theme(colours: dict[str, str], mode: str) -> None:
    """Sync active wallpaper and Caelestia dynamic colors to /usr/share/sddm/themes/caelestia."""
    if not SDDM_THEME_DIR.is_dir() or not os.access(SDDM_THEME_DIR, os.W_OK):
        return

    if WALLPAPER_CURRENT.exists():
        try:
            shutil.copy2(WALLPAPER_CURRENT.resolve(), SDDM_THEME_DIR / "wallpaper.jpg")
        except OSError:
            pass

    scrim = "0.45" if mode == "dark" else "0.35"
    conf = (
        "[General]\n"
        "ScreenWidth=1366\n"
        "ScreenHeight=768\n"
        "Wallpaper=wallpaper.jpg\n"
        "Font=Rubik\n"
        "FontMono=JetBrainsMono Nerd Font\n"
        "BlurAmount=0.65\n"
        f"ScrimOpacity={scrim}\n\n"
        f"Background=#{colours.get('background', '110d11').lstrip('#')}\n"
        f"Surface=#{colours.get('surfaceContainer', '1e181d').lstrip('#')}\n"
        f"SurfaceHigh=#{colours.get('surfaceContainerHigh', '241d24').lstrip('#')}\n"
        f"Text=#{colours.get('onSurface', 'f0e1ec').lstrip('#')}\n"
        f"Subtext=#{colours.get('onSurfaceVariant', 'b4a7b1').lstrip('#')}\n"
        f"Primary=#{colours.get('primary', 'e1bae1').lstrip('#')}\n"
        f"OnPrimary=#{colours.get('onPrimary', '533655').lstrip('#')}\n"
        f"Secondary=#{colours.get('secondary', 'd7bfd5').lstrip('#')}\n"
        f"Error=#{colours.get('error', 'f97386').lstrip('#')}\n"
    )
    (SDDM_THEME_DIR / "theme.conf").write_text(conf, encoding="utf-8")


def main() -> None:
    mode, colours = load_scheme()
    if not colours:
        return
    update_gtk_css(colours, mode)
    write_qt_palette(colours)
    primary = colours.get("primary", "e1bae1")
    folder_color = apply_papirus_and_gtk(primary, mode)
    sync_sddm_theme(colours, mode)
    print(f"Synced {mode.capitalize()} GTK/Qt5ct/Qt6ct/SDDM & Papirus folder color -> {folder_color} (primary #{primary})")


if __name__ == "__main__":
    main()
