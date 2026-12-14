#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
BACKUP_ROOT="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
MODE="apply"

usage() {
  echo "Usage: ./sync.sh [--dry-run|-n | --status|-s]"
}

case "${1:-}" in
  "") ;;
  -n|--dry-run) MODE="dry-run" ;;
  -s|--status) MODE="status" ;;
  -h|--help) usage; exit 0 ;;
  *) usage >&2; exit 2 ;;
esac

[ "$#" -le 1 ] || { usage >&2; exit 2; }

drift=0

sync_pair() {
  local src_root="$1" dst_root="$2"
  local src rel dst bak

  while IFS= read -r -d '' src; do
    rel="${src#"$src_root/"}"
    dst="$dst_root/$rel"

    if [ "$MODE" = "status" ]; then
      if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
        echo "LINKED  $dst"
      elif [ -L "$dst" ]; then
        echo "WRONG   $dst -> $(readlink "$dst")"
        drift=$((drift + 1))
      elif [ -e "$dst" ]; then
        if cmp -s "$src" "$dst"; then
          echo "COPY    $dst"
        else
          echo "DRIFT   $dst"
        fi
        drift=$((drift + 1))
      else
        echo "MISSING $dst"
        drift=$((drift + 1))
      fi
      continue
    fi

    if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
      echo "SKIP    $dst"
      continue
    fi

    if [ -e "$dst" ] || [ -L "$dst" ]; then
      bak="$BACKUP_ROOT/${dst#"$HOME/"}"
      echo "BACKUP  $dst -> $bak"
      if [ "$MODE" = "apply" ]; then
        mkdir -p "$(dirname "$bak")"
        mv "$dst" "$bak"
      fi
    fi

    echo "LINK    $dst -> $src"
    if [ "$MODE" = "apply" ]; then
      mkdir -p "$(dirname "$dst")"
      ln -s "$src" "$dst"
    fi
  done < <(find "$src_root" -type f -print0 | sort -z)
}

sync_pair "$REPO_DIR/config/caelestia" "$HOME/.config/caelestia"
sync_pair "$REPO_DIR/config/quickshell-caelestia" "$HOME/.config/quickshell/caelestia"
sync_pair "$REPO_DIR/config/Thunar" "$HOME/.config/Thunar"
sync_pair "$REPO_DIR/config/pipewire" "$HOME/.config/pipewire"
sync_pair "$REPO_DIR/local/applications" "$HOME/.local/share/applications"

if [ "$MODE" = "status" ] && [ "$drift" -gt 0 ]; then
  exit 1
fi
