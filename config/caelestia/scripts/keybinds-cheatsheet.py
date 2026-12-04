#!/usr/bin/env python3
"""Human-readable Hyprland + Caelestia keybinds cheat sheet popup (PyQt6)."""

import json
import re
import sys
from pathlib import Path

from PyQt6 import QtCore, QtGui, QtWidgets

HYPR_VARS = Path.home() / ".config/hypr/variables.lua"
HYPR_USER_VARS = Path.home() / ".config/caelestia/hypr-vars.lua"
HYPR_KEYBINDS = Path.home() / ".config/hypr/hyprland/keybinds.lua"
HYPR_USER = Path.home() / ".config/caelestia/hypr-user.lua"

MOD_LABELS = {
    "CTRL": "Ctrl",
    "CONTROL": "Ctrl",
    "SUPER": "Alt",
    "SHIFT": "Shift",
    "ALT": "Win",
}
MOD_ORDER = ["Ctrl", "Alt", "Shift", "Win"]

KEY_LABELS = {
    "SUPER_L": "Tap",
    "RETURN": "Enter",
    "PERIOD": ".",
    "COMMA": ",",
    "MINUS": "-",
    "EQUAL": "=",
    "BACKSLASH": "\\",
    "SLASH": "/",
    "SPACE": "Space",
    "ESCAPE": "Esc",
    "DELETE": "Del",
    "BACKSPACE": "Backspace",
    "PAGE_UP": "PgUp",
    "PAGE_DOWN": "PgDn",
    "TAB": "Tab",
    "PRINT": "Print",
    "MOUSE_DOWN": "Scroll Down",
    "MOUSE_UP": "Scroll Up",
    "MOUSE:272": "Left Click",
    "MOUSE:273": "Right Click",
    "XF86AUDIOMUTE": "Mute Audio",
    "XF86AUDIOMICMUTE": "Mute Mic",
    "XF86AUDIORAISEVOLUME": "Volume +",
    "XF86AUDIOLOWERVOLUME": "Volume -",
    "XF86AUDIOPLAY": "Play/Pause",
    "XF86AUDIOPAUSE": "Play/Pause",
    "XF86AUDIONEXT": "Next Track",
    "XF86AUDIOPREV": "Prev Track",
    "XF86AUDIOSTOP": "Stop Media",
    "XF86MONBRIGHTNESSUP": "Brightness +",
    "XF86MONBRIGHTNESSDOWN": "Brightness -",
}

# Variable name -> (Category, Description)
VAR_DESCRIPTIONS: dict[str, tuple[str, str]] = {
    "kbLauncher": ("System", "Toggle App Launcher"),
    "kbSession": ("System", "Open Session Menu (Power/Logout)"),
    "kbShowSidebar": ("System", "Toggle Sidebar & Notifications"),
    "kbClearNotifs": ("System", "Clear all notifications"),
    "kbShowPanels": ("System", "Toggle all panels (Launcher/Dashboard/OSD)"),
    "kbLock": ("System", "Lock screen"),
    "kbRestoreLock": ("System", "Restart shell & lock screen"),
    "kbSleep": ("System", "Suspend / Hibernate"),
    "kbTerminal": ("App", "Open Terminal"),
    "kbBrowser": ("App", "Open Browser (Zen)"),
    "kbEditor": ("App", "Open Code Editor"),
    "kbFileExplorer": ("App", "Open File Explorer"),
    "kbAudioSettings": ("App", "Open Audio Settings"),
    "kbCloseWindow": ("Window", "Close active window"),
    "kbWindowFullscreen": ("Window", "Toggle Fullscreen"),
    "kbWindowBorderedFullscreen": ("Window", "Toggle Maximized (Bordered)"),
    "kbToggleWindowFloating": ("Window", "Toggle Floating window"),
    "kbPinWindow": ("Window", "Pin window across all workspaces"),
    "kbCenterWindow": ("Window", "Center floating window"),
    "kbNormalizeWindow": ("Window", "Reset size & center window"),
    "kbWindowPip": ("Window", "Picture-in-Picture (PiP) mode"),
    "kbMoveWindow": ("Window", "Move window (drag)"),
    "kbResizeWindow": ("Window", "Resize window (drag)"),
    "kbWindowDecreaseWidth": ("Window", "Decrease window width"),
    "kbWindowIncreaseWidth": ("Window", "Increase window width"),
    "kbWindowDecreaseHeight": ("Window", "Decrease window height"),
    "kbWindowIncreaseHeight": ("Window", "Increase window height"),
    "kbWindowCycleNext": ("Window", "Focus next window"),
    "kbWindowCyclePrev": ("Window", "Focus previous window"),
    "kbToggleGroup": ("Window", "Toggle window group (tabs)"),
    "kbUngroup": ("Window", "Remove window from group"),
    "kbGroupLockActive": ("Window", "Lock active window group"),
    "kbWindowGroupCycleNext": ("Window", "Next tab in window group"),
    "kbWindowGroupCyclePrev": ("Window", "Previous tab in window group"),
    "kbSpecialWs": ("Workspace", "Toggle Special Workspace"),
    "kbSystemMonitorWs": ("Workspace", "Toggle System Monitor Workspace"),
    "kbMusicWs": ("Workspace", "Toggle Music Workspace"),
    "kbCommunicationWs": ("Workspace", "Toggle Communication Workspace"),
    "kbTodoWs": ("Workspace", "Toggle Todo Workspace"),
    "kbMoveWinToWsSpecial": ("Workspace", "Move window to Special Workspace"),
    "kbMoveWinFromWsSpecial": ("Workspace", "Move window out of Special Workspace"),
    "kbNextWs": ("Workspace", "Switch to next Workspace"),
    "kbPrevWs": ("Workspace", "Switch to previous Workspace"),
    "kbNextWsGroup": ("Workspace", "Switch to next Workspace Group"),
    "kbPrevWsGroup": ("Workspace", "Switch to previous Workspace Group"),
    "kbMoveWinToWsNext": ("Workspace", "Move window to next Workspace"),
    "kbMoveWinToWsPrev": ("Workspace", "Move window to previous Workspace"),
    "kbScreenshot": ("Screenshot", "Full-screen screenshot (Caelestia)"),
    "kbScreenshotFreeze": ("Screenshot", "Freeze-screen region screenshot (Caelestia)"),
    "kbScreenshotRegion": ("Screenshot", "Region screenshot"),
    "kbRecord": ("Screenshot", "Record screen"),
    "kbRecordSound": ("Screenshot", "Record screen with audio"),
    "kbRecordRegion": ("Screenshot", "Record screen region"),
    "kbColorPicker": ("Screenshot", "Color picker (hyprpicker)"),
    "kbMediaToggle": ("Media", "Play / Pause media"),
    "kbMediaNext": ("Media", "Next track"),
    "kbMediaPrev": ("Media", "Previous track"),
    "kbMediaStop": ("Media", "Stop media"),
    "kbVolumeMute": ("Media", "Mute / Unmute audio"),
    "kbClipboard": ("Clipboard", "Open clipboard history (cliphist)"),
    "kbClipboardDel": ("Clipboard", "Delete item from clipboard history"),
    "kbClipboardPasteLatest": ("Clipboard", "Paste latest clipboard item"),
    "kbEmoji": ("Clipboard", "Open Emoji picker"),
}

WS_LOOP_PATTERNS = [
    ("kbGoToWs", "Workspace", "Switch to Workspace 1-10"),
    ("kbGoToWsGroup", "Workspace", "Switch to Workspace Group 1-10"),
    ("kbMoveWinToWs", "Workspace", "Move window to Workspace 1-10"),
    ("kbMoveWinToWsSilent", "Workspace", "Move window silently to Workspace 1-10"),
    ("kbMoveWinToWsGroup", "Workspace", "Move window to Workspace Group 1-10"),
]


def format_combo(raw: str) -> str:
    tokens = [t.strip() for t in raw.split("+") if t.strip()]
    mods: list[str] = []
    keys: list[str] = []
    for tok in tokens:
        up = tok.upper()
        if up in MOD_LABELS:
            label = MOD_LABELS[up]
            if label not in mods:
                mods.append(label)
        else:
            keys.append(KEY_LABELS.get(up, tok.upper() if len(tok) == 1 else tok))

    mods.sort(key=lambda m: MOD_ORDER.index(m) if m in MOD_ORDER else 99)
    if mods == ["Alt"] and keys == ["Tap"]:
        return "Alt (Tap)"
    return " + ".join(mods + keys)


def parse_variables() -> dict[str, list[str]]:
    vars_map: dict[str, list[str]] = {}
    for path in (HYPR_VARS, HYPR_USER_VARS):
        if not path.exists():
            continue
        text = path.read_text(encoding="utf-8")
        for m in re.finditer(r'^\s*(kb\w+)\s*=\s*(\{[^}]*\}|"[^"]*")', text, re.MULTILINE):
            name, val = m.group(1), m.group(2)
            items = [item for item in re.findall(r'"([^"]*)"', val) if item.strip()]
            if items:
                vars_map[name] = items
            else:
                vars_map.pop(name, None)
    return vars_map


def describe_user_action(action: str) -> tuple[str, str]:
    a = action.lower()
    if "grim" in a or "satty" in a:
        return ("Screenshot", "Region screenshot + annotate (grim + satty)")
    if "special:minimized" in a:
        return ("Window", "Minimize window silently (special:minimized)")
    if "toggle_special" in a and "minimized" in a:
        return ("Window", "Toggle minimized windows")
    if "window.float" in a:
        return ("Window", "Toggle Floating window")
    if "keybinds-cheatsheet" in a:
        return ("System", "Show this keybinds cheat sheet")
    if "cmd-unmask" in a:
        return ("Security", "Unmask clipboard command (cmd-unmask)")
    if "exec_cmd" in a:
        cmd_m = re.search(r"""exec_cmd\(\s*['"]([^'"]+)['"]""", action)
        return ("User", cmd_m.group(1) if cmd_m else "Custom command")
    return ("User", action)


def parse_user_binds() -> list[tuple[str, str, str]]:
    results: list[tuple[str, str, str]] = []
    if not HYPR_USER.exists():
        return results

    pattern = re.compile(r'^\s*hl\.bind\(\s*"([^"]+)"\s*,\s*(.+)\)\s*$')
    for line in HYPR_USER.read_text(encoding="utf-8").splitlines():
        m = pattern.match(line)
        if not m:
            continue
        combo = format_combo(m.group(1))
        cat, desc = describe_user_action(m.group(2))
        results.append((combo, cat, desc))
    return results


def build_rows() -> list[tuple[str, str, str]]:
    vars_map = parse_variables()
    keybinds_text = HYPR_KEYBINDS.read_text(encoding="utf-8") if HYPR_KEYBINDS.exists() else ""

    # Track combo -> (category, description) so hypr-user.lua overrides cleanly
    ordered: dict[str, tuple[str, str]] = {}

    # 1. Grouped workspace 1..0 binds
    for var_name, cat, desc in WS_LOOP_PATTERNS:
        if var_name in vars_map:
            mod_str = format_combo(vars_map[var_name][0])
            ordered[f"{mod_str} + [1-9,0]"] = (cat, desc)

    # 2. Directional window focus & move from keybinds.lua
    if 'hl.dsp.focus({ direction = dir })' in keybinds_text:
        ordered["Alt + [←/→/↑/↓]"] = ("Window", "Focus window by direction")
    if 'hl.dsp.window.move({ direction = dir })' in keybinds_text:
        ordered["Alt + Shift + [←/→/↑/↓]"] = ("Window", "Move window by direction")

    # 3. Named variable binds referenced in keybinds.lua
    for var_name, (cat, desc) in VAR_DESCRIPTIONS.items():
        if var_name not in vars_map:
            continue
        if f"vars.{var_name}" not in keybinds_text:
            continue
        for raw_key in vars_map[var_name]:
            combo = format_combo(raw_key)
            ordered[combo] = (cat, desc)

    # 4. Direct/hardware binds in keybinds.lua
    direct_binds = [
        ("Ctrl + Alt + Shift + R", "System", "Kill Caelestia shell"),
        ("Ctrl + Alt + Win + R", "System", "Restart Caelestia shell"),
        ("Brightness + / -", "Media", "Adjust screen brightness"),
        ("Volume + / -", "Media", "Adjust audio volume"),
        ("Mute Mic", "Media", "Mute / Unmute microphone"),
    ]
    for combo, cat, desc in direct_binds:
        ordered[combo] = (cat, desc)

    # 5. User overrides & additions from hypr-user.lua
    for combo, cat, desc in parse_user_binds():
        ordered[combo] = (cat, desc)

    cat_order = ["System", "App", "Window", "Workspace", "Media", "Clipboard", "Screenshot", "User"]
    rows = sorted(
        ordered.items(),
        key=lambda kv: (cat_order.index(kv[1][0]) if kv[1][0] in cat_order else 99, kv[0]),
    )

    return [(combo, cat, desc) for combo, (cat, desc) in rows]


def load_theme() -> dict[str, str]:
    defaults = {
        "bg": "#110d11",
        "surface": "#1e181d",
        "surface_high": "#241d24",
        "text": "#f0e1ec",
        "subtext": "#b4a7b1",
        "primary": "#e1bae1",
        "primary_container": "#664868",
        "on_primary_container": "#ffd7fe",
        "outline": "#4e454d",
    }
    scheme_path = Path.home() / ".local/state/caelestia/scheme.json"
    if not scheme_path.exists():
        return defaults
    try:
        c = json.loads(scheme_path.read_text(encoding="utf-8")).get("colours", {})
        return {
            "bg": f"#{c.get('background', '110d11')}",
            "surface": f"#{c.get('surfaceContainer', '1e181d')}",
            "surface_high": f"#{c.get('surfaceContainerHigh', '241d24')}",
            "text": f"#{c.get('onSurface', 'f0e1ec')}",
            "subtext": f"#{c.get('onSurfaceVariant', 'b4a7b1')}",
            "primary": f"#{c.get('primary', 'e1bae1')}",
            "primary_container": f"#{c.get('primaryContainer', '664868')}",
            "on_primary_container": f"#{c.get('onPrimaryContainer', 'ffd7fe')}",
            "outline": f"#{c.get('outlineVariant', '4e454d')}",
        }
    except Exception:
        return defaults


class CheatsheetWindow(QtWidgets.QWidget):
    def __init__(self, rows: list[tuple[str, str, str]]) -> None:
        super().__init__()
        self.all_rows = rows
        self.theme = load_theme()

        self.setWindowTitle("Keybinds Cheat Sheet")
        self.setWindowFlags(
            QtCore.Qt.WindowType.FramelessWindowHint
            | QtCore.Qt.WindowType.Dialog
            | QtCore.Qt.WindowType.WindowStaysOnTopHint
        )
        self.setAttribute(QtCore.Qt.WidgetAttribute.WA_TranslucentBackground)
        self.resize(780, 500)

        outer = QtWidgets.QVBoxLayout(self)
        outer.setContentsMargins(0, 0, 0, 0)

        container = QtWidgets.QFrame()
        container.setObjectName("container")
        outer.addWidget(container)

        layout = QtWidgets.QVBoxLayout(container)
        layout.setContentsMargins(16, 14, 16, 14)
        layout.setSpacing(10)

        self.search = QtWidgets.QLineEdit()
        self.search.setPlaceholderText("Search keybinds, categories, or actions... (Esc to close)")
        self.search.textChanged.connect(self.filter_rows)
        layout.addWidget(self.search)

        self.table = QtWidgets.QTableWidget(0, 3)
        self.table.setHorizontalHeaderLabels(["Shortcut", "Category", "Action"])
        self.table.verticalHeader().setVisible(False)
        self.table.setEditTriggers(QtWidgets.QAbstractItemView.EditTrigger.NoEditTriggers)
        self.table.setSelectionBehavior(QtWidgets.QAbstractItemView.SelectionBehavior.SelectRows)
        self.table.setSelectionMode(QtWidgets.QAbstractItemView.SelectionMode.SingleSelection)
        self.table.setShowGrid(False)
        self.table.setFocusPolicy(QtCore.Qt.FocusPolicy.NoFocus)
        self.table.setVerticalScrollMode(QtWidgets.QAbstractItemView.ScrollMode.ScrollPerPixel)
        self.table.verticalScrollBar().setSingleStep(18)

        header = self.table.horizontalHeader()
        header.setSectionResizeMode(0, QtWidgets.QHeaderView.ResizeMode.Fixed)
        header.setSectionResizeMode(1, QtWidgets.QHeaderView.ResizeMode.Fixed)
        header.setSectionResizeMode(2, QtWidgets.QHeaderView.ResizeMode.Stretch)
        self.table.setColumnWidth(0, 220)
        self.table.setColumnWidth(1, 110)

        layout.addWidget(self.table)

        t = self.theme
        self.setStyleSheet(f"""
            QFrame#container {{
                background-color: {t['bg']};
                border: 1px solid {t['outline']};
                border-radius: 14px;
            }}
            QLineEdit {{
                background-color: {t['surface']};
                color: {t['text']};
                border: 1px solid {t['outline']};
                border-radius: 8px;
                padding: 8px 12px;
                font-size: 13px;
            }}
            QLineEdit:focus {{
                border: 1px solid {t['primary']};
            }}
            QTableWidget {{
                background-color: {t['surface']};
                color: {t['text']};
                border: none;
                border-radius: 8px;
                font-size: 12px;
                outline: 0;
            }}
            QTableWidget::item {{
                padding: 5px 10px;
                border-bottom: 1px solid {t['bg']};
            }}
            QTableWidget::item:selected {{
                background-color: {t['primary_container']};
                color: {t['on_primary_container']};
            }}
            QHeaderView::section {{
                background-color: {t['surface_high']};
                color: {t['subtext']};
                border: none;
                padding: 6px 10px;
                font-size: 11px;
                font-weight: bold;
            }}
            QScrollBar:vertical {{
                background: {t['surface']};
                width: 10px;
                margin: 2px 2px 2px 0px;
                border-radius: 5px;
            }}
            QScrollBar::handle:vertical {{
                background: {t['outline']};
                min-height: 28px;
                border-radius: 5px;
            }}
            QScrollBar::handle:vertical:hover {{
                background: {t['primary']};
            }}
            QScrollBar::add-line:vertical, QScrollBar::sub-line:vertical {{
                height: 0px;
            }}
        """)

        self.filter_rows("")
        self.search.setFocus()

    def filter_rows(self, query: str) -> None:
        q = query.strip().lower()
        filtered = [
            r for r in self.all_rows
            if not q or q in r[0].lower() or q in r[1].lower() or q in r[2].lower()
        ]
        self.table.setRowCount(len(filtered))
        mono = QtGui.QFont("JetBrainsMono Nerd Font", 10)
        mono.setBold(True)
        for i, (combo, cat, desc) in enumerate(filtered):
            c_item = QtWidgets.QTableWidgetItem(combo)
            c_item.setFont(mono)
            c_item.setForeground(QtGui.QColor(self.theme["primary"]))

            cat_item = QtWidgets.QTableWidgetItem(f"[{cat}]")
            cat_item.setForeground(QtGui.QColor(self.theme["subtext"]))

            d_item = QtWidgets.QTableWidgetItem(desc)

            self.table.setItem(i, 0, c_item)
            self.table.setItem(i, 1, cat_item)
            self.table.setItem(i, 2, d_item)
            self.table.setRowHeight(i, 30)

    def keyPressEvent(self, event: QtGui.QKeyEvent) -> None:
        if event.key() == QtCore.Qt.Key.Key_Escape:
            self.close()
            return
        super().keyPressEvent(event)

    def changeEvent(self, event: QtCore.QEvent) -> None:
        if event.type() == QtCore.QEvent.Type.ActivationChange and not self.isActiveWindow():
            self.close()
        super().changeEvent(event)


def build_entries() -> list[str]:
    return [f"{combo:<25} │ {f'[{cat}]':<12} {desc}" for combo, cat, desc in build_rows()]


def main() -> None:
    app = QtWidgets.QApplication(sys.argv)
    win = CheatsheetWindow(build_rows())
    win.show()
    sys.exit(app.exec())


if __name__ == "__main__":
    main()
