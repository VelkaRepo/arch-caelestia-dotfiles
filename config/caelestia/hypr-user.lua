hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")

hl.config({
  input = { kb_options = "altwin:swap_alt_win" },
  general = { gaps_in = 3, gaps_out = 6 }
})

hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd('grim -g "$(slurp)" -t ppm - | satty --filename - --copy-command wl-copy'))
hl.bind("SUPER + SHIFT + minus", hl.dsp.window.move({ workspace = "special:minimized", follow = false }))
hl.bind("SUPER + minus", hl.dsp.workspace.toggle_special("minimized"))
hl.bind("SUPER + space", hl.dsp.window.float())
hl.bind("SUPER + slash", hl.dsp.exec_cmd("pkill -f '^python3 /home/dion/.config/caelestia/scripts/keybinds-cheatsheet.py' || python3 /home/dion/.config/caelestia/scripts/keybinds-cheatsheet.py"))

hl.window_rule({ match = { title = "Keybinds Cheat Sheet" }, float = true, center = true, size = "780 500" })

-- 1. Steam Sub-windows (1366x768 proportional)
hl.window_rule({ match = { class = "steam", title = ".*(Settings|Friends List).*" }, float = true, center = true, size = "960 620" })

hl.on("window.title", function(win)
  if win.class == "steam" and win.title and (win.title:find("Settings", 1, true) or win.title:find("Friends List", 1, true)) then
    hl.dispatch(hl.dsp.window.float({ action = "on", window = win }))
    hl.dispatch(hl.dsp.window.resize({ x = 960, y = 620, window = win }))
    hl.dispatch(hl.dsp.window.center({ window = win }))
  end
end)

-- 2. Audio & System Utilities
for _, cls in ipairs({ "pavucontrol", "org.pulseaudio.pavucontrol", "nm-connection-editor", "blueman-manager", "qt6ct", "qt5ct" }) do
  hl.window_rule({ match = { class = cls }, float = true, center = true, size = "820 540" })
end

-- 3. Calculator, File Picker & System Dialogs
hl.window_rule({ match = { class = "org.gnome.Calculator" }, float = true, center = true })
hl.window_rule({ match = { class = "qalculate-gtk" }, float = true, center = true })
hl.window_rule({ match = { class = "polkit-gnome-authentication-agent-1" }, float = true, center = true })
hl.window_rule({ match = { class = ".*[Zz]enity.*" }, float = true, center = true, size = "880 560" })
hl.window_rule({ match = { title = ".*(Open File|Save File|Select).*" }, float = true, center = true, size = "880 560" })
hl.window_rule({ match = { class = ".*xdg-desktop-portal.*" }, float = true, center = true, size = "880 560" })
hl.window_rule({ match = { title = ".*xdg-desktop-portal.*" }, float = true, center = true, size = "880 560" })

-- 4. Picture-in-Picture (Browser)
hl.window_rule({ match = { title = ".*Picture[- ]in[- ][Pp]icture.*" }, float = true, pin = true, keep_aspect_ratio = true })

-- 5. Satty Screenshot Editor
hl.window_rule({ match = { class = ".*satty.*" }, float = true, center = true, size = "960 620" })

-- 6. cmd-unmask Clipboard Triage
hl.bind("SUPER + SHIFT + U", hl.dsp.exec_cmd('foot --title="cmd-unmask" sh -c \'$HOME/.local/bin/cmd-unmask -p --copy-note --show-note; printf "\\n[Enter/any key to close]"; stty -icanon -echo; dd bs=1 count=1 >/dev/null 2>&1\''))
hl.window_rule({ match = { title = "cmd-unmask" }, float = true, center = true, size = "960 620" })
