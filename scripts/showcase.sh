#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
GRUB_DIR="$REPO_DIR/grub/evernight"
GRUB_PREVIEW="$GRUB_DIR/preview.png"
EVANESCIA_WALL="/home/dion/Pictures/Wallpapers/evanescia-honkai-star-rail-4k-wallpaper-uhdpaper.com-455@5@s.jpg"
OUT_MP4="$HOME/Videos/showcase.mp4"
OUT_GIF="$HOME/Videos/showcase.gif"
BODY_MP4="/tmp/showcase-body.mp4"
PALETTE_PNG="/tmp/showcase-palette.png"
SHOWCASE_WS=9

MAKE_GIF=0
NO_LOCK=0
for arg in "$@"; do
  case "$arg" in
    --gif) MAKE_GIF=1 ;;
    --no-lock) NO_LOCK=1 ;;
    *) echo "Usage: $0 [--no-lock] [--gif]" >&2; exit 2 ;;
  esac
done

ORIG_WS="$(hyprctl activeworkspace -j | jq -r '.id')"
ORIG_WALL="$(caelestia shell wallpaper get 2>/dev/null || cat "$HOME/.local/state/caelestia/wallpaper/path.txt" 2>/dev/null || true)"
ORIG_MEDIA="$(playerctl status 2>/dev/null || true)"
REC_PID=""
SDDM_PID=""
WS_PIDS=()
FOOT_PIDS=()

move_cursor() {
  hyprctl dispatch "hl.dsp.cursor.move({ x = $1, y = $2 })" >/dev/null 2>&1 || true
}

close_open_drawers() {
  local d state
  for d in session launcher dashboard utilities sidebar; do
    state="$(caelestia shell drawers isOpen "$d" 2>/dev/null || true)"
    if [ "$state" = "true" ] || [ "$state" = "1" ]; then
      caelestia shell drawers toggle "$d" >/dev/null 2>&1 || true
    fi
  done
}

flash_drawer() {
  local name="$1" hold="$2"
  caelestia shell drawers toggle "$name" >/dev/null
  sleep "$hold"
  caelestia shell drawers toggle "$name" >/dev/null
  sleep 0.3
}

kill_pids() {
  if [ "$#" -gt 0 ]; then
    kill "$@" 2>/dev/null || true
  fi
}

cleanup() {
  if [ -n "$REC_PID" ] && kill -0 "$REC_PID" 2>/dev/null; then
    kill -INT "$REC_PID" 2>/dev/null || true
    wait "$REC_PID" 2>/dev/null || true
  fi
  [ -n "$SDDM_PID" ] && kill "$SDDM_PID" 2>/dev/null || true
  [ "${#FOOT_PIDS[@]}" -gt 0 ] && kill_pids "${FOOT_PIDS[@]}"
  [ "${#WS_PIDS[@]}" -gt 0 ] && kill_pids "${WS_PIDS[@]}"
  pkill -f 'keybinds-cheatsheet\.py' 2>/dev/null || true
  caelestia shell lock unlock >/dev/null 2>&1 || true
  close_open_drawers
  if [ "$ORIG_MEDIA" = "Paused" ]; then
    playerctl pause >/dev/null 2>&1 || true
  fi
  if [ -n "$ORIG_WALL" ] && [ -f "$ORIG_WALL" ]; then
    if [ "$(caelestia shell wallpaper get 2>/dev/null || true)" != "$ORIG_WALL" ]; then
      caelestia wallpaper -f "$ORIG_WALL" >/dev/null 2>&1 || true
    fi
  fi
  rm -f "$BODY_MP4" "$PALETTE_PNG"
  hyprctl dispatch "hl.dsp.focus({ workspace = $ORIG_WS })" >/dev/null 2>&1 || true
}
trap cleanup EXIT INT TERM

# Prep WS 8 (btop) & WS 7 (thunar), then clean WS 9
hyprctl dispatch "hl.dsp.focus({ workspace = 8 })" >/dev/null
foot -o font='JetBrainsMono Nerd Font:size=9' btop >/dev/null 2>&1 &
WS_PIDS+=($!)
sleep 0.5

hyprctl dispatch "hl.dsp.focus({ workspace = 7 })" >/dev/null
thunar >/dev/null 2>&1 &
WS_PIDS+=($!)
sleep 0.6

hyprctl dispatch "hl.dsp.focus({ workspace = $SHOWCASE_WS })" >/dev/null
close_open_drawers
[ -s "$GRUB_PREVIEW" ] || python3 "$GRUB_DIR/build.py" >/dev/null
caelestia shell shelf add "$GRUB_DIR/source.jpg"$'\n'"$REPO_DIR/README.md" >/dev/null 2>&1 || true
sleep 0.4
caelestia shell notifs clear >/dev/null 2>&1 || true
sleep 3.0
move_cursor 1350 40

if [ "$ORIG_MEDIA" = "Paused" ]; then
  playerctl play >/dev/null 2>&1 || true
fi

# Launch SDDM before starting recorder so frame 0 has zero dead air
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/caelestia >/dev/null 2>&1 &
SDDM_PID=$!
sleep 1.2
hyprctl dispatch "hl.dsp.window.fullscreen({ mode = 'fullscreen' })" >/dev/null 2>&1 || true
sleep 0.2

mkdir -p "$HOME/Videos"
rm -f "$BODY_MP4"
gpu-screen-recorder -w eDP-1 -f 60 -a default_output -o "$BODY_MP4" >/dev/null 2>&1 &
REC_PID=$!
sleep 0.3
kill -0 "$REC_PID"

# 1. SDDM Login Screen Live
sleep 2.0
kill "$SDDM_PID" 2>/dev/null || true
wait "$SDDM_PID" 2>/dev/null || true
SDDM_PID=""
sleep 0.3

# 2. Clean desktop + Populated Workspace Slide (9 -> 8 -> 7 -> 9)
sleep 0.9
for ws in 8 7; do
  hyprctl dispatch "hl.dsp.focus({ workspace = $ws })" >/dev/null
  sleep 0.9
done
hyprctl dispatch "hl.dsp.focus({ workspace = $SHOWCASE_WS })" >/dev/null
sleep 0.35

# 3. Show All Widgets
hyprctl dispatch "hl.dsp.global('caelestia:showall')" >/dev/null
sleep 1.8
hyprctl dispatch "hl.dsp.global('caelestia:showall')" >/dev/null
sleep 0.3

# 4. Dashboard Full Tab Sweep (Dashboard -> Media -> Performance -> Weather -> Shelf)
caelestia shell shelf tab 0 >/dev/null
caelestia shell drawers toggle dashboard >/dev/null
sleep 0.95
for t in 1 2 3 4; do
  caelestia shell shelf tab "$t" >/dev/null
  if [ "$t" -eq 1 ]; then
    sleep 1.2
  else
    sleep 0.95
  fi
done
caelestia shell drawers toggle dashboard >/dev/null
sleep 0.3

# 6. Foot (fish + fastfetch) + btop + cmd-unmask floating triage
foot --title="foot-showcase-1" fish >/dev/null 2>&1 &
FOOT_PIDS+=($!)
sleep 1.4

foot --title="foot-showcase-2" -o font='JetBrainsMono Nerd Font:size=9' btop >/dev/null 2>&1 &
FOOT_PIDS+=($!)
sleep 1.6

PS_OBF='powershell -nop -w hidden -enc JABjAD0ATgBlAHcALQBPAGIAagBlAGMAdAAgAE4AZQB0AC4AVwBlAGIAQwBsAGkAZQBuAHQAOwBpAGUAeAAoACQAYwAuAEQAbwB3AG4AbABvAGEAZABTAHQAcgBpAG4AZwAoACcAaAB0AHQAcAA6AC8ALwBlAHYAaQBsAC4AYwBvAG0ALwBhAC4AcABzADEAJwApACkA'
foot --title="cmd-unmask" sh -c "printf '%s' '$PS_OBF' | wl-copy && ~/.local/bin/cmd-unmask -p --show-note; sleep 5" >/dev/null 2>&1 &
FOOT_PIDS+=($!)
sleep 2.2

kill_pids "${FOOT_PIDS[@]}"
FOOT_PIDS=()
sleep 0.3

# 7. Keybinds Cheat Sheet
python3 "$HOME/.config/caelestia/scripts/keybinds-cheatsheet.py" >/dev/null 2>&1 &
sleep 1.5
pkill -f 'keybinds-cheatsheet\.py' 2>/dev/null || true
sleep 0.3

# 8. Live Wallpaper Switch via Carousel + Material 3 Morph (Evanescia)
caelestia shell drawers toggle launcher >/dev/null
sleep 0.4
if command -v wtype >/dev/null 2>&1; then
  wtype ">wallpaper "
  sleep 0.5
  wtype -k Up
  sleep 0.7
  wtype -k Return
  sleep 0.6
fi
if [ "$(caelestia shell wallpaper get 2>/dev/null || true)" != "$EVANESCIA_WALL" ] && [ -f "$EVANESCIA_WALL" ]; then
  caelestia wallpaper -f "$EVANESCIA_WALL" >/dev/null 2>&1 || true
fi
close_open_drawers
sleep 1.0
hyprctl dispatch "hl.dsp.global('caelestia:showall')" >/dev/null
sleep 1.8
hyprctl dispatch "hl.dsp.global('caelestia:showall')" >/dev/null
sleep 0.3

# 9. Utilities & Session Drawer
flash_drawer utilities 1.3
flash_drawer session 1.1

# 10. Lock Screen Caelestia Hands-Free
if [ "$NO_LOCK" -eq 0 ]; then
  caelestia shell lock lock >/dev/null
  sleep 2.0
  caelestia shell lock unlock >/dev/null
  sleep 0.3
fi

# Stop recording & concat GRUB intro (2.0s) + body
kill -INT "$REC_PID"
wait "$REC_PID" 2>/dev/null || true
REC_PID=""

BODY_DUR="$(ffprobe -v error -show_entries format=duration -of default=nw=1:nk=1 "$BODY_MP4")"
FADE_OUT="$(awk -v d="$BODY_DUR" 'BEGIN{printf "%.2f", (d>1.2?d-1.2:0)}')"

ffmpeg -y -loglevel error \
  -loop 1 -t 2.0 -framerate 60 -i "$GRUB_PREVIEW" \
  -i "$BODY_MP4" \
  -f lavfi -t 2.0 -i "anullsrc=r=48000:cl=stereo" \
  -filter_complex "[0:v]scale=1366:768,setsar=1,fade=t=in:st=0:d=0.3,fade=t=out:st=1.7:d=0.3[v0];[1:v]scale=1366:768,fps=60,setsar=1,fade=t=in:st=0:d=0.25[v1];[1:a]afade=t=in:st=0:d=0.6,afade=t=out:st=${FADE_OUT}:d=1.2[a1];[v0][2:a][v1][a1]concat=n=2:v=1:a=1[v][a]" \
  -map "[v]" -map "[a]" -c:v libx264 -preset medium -crf 23 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart \
  "$OUT_MP4"
rm -f "$BODY_MP4"
ls -lh "$OUT_MP4"

if [ "$MAKE_GIF" -eq 1 ]; then
  ffmpeg -y -loglevel error -i "$OUT_MP4" -vf "fps=15,scale=960:-1:flags=lanczos,palettegen" "$PALETTE_PNG"
  ffmpeg -y -loglevel error -i "$OUT_MP4" -i "$PALETTE_PNG" -lavfi "fps=15,scale=960:-1:flags=lanczos[x];[x][1:v]paletteuse" "$OUT_GIF"
  rm -f "$PALETTE_PNG"
  ls -lh "$OUT_GIF"
fi
