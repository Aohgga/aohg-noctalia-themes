#!/usr/bin/env bash
# yaru-nixos — 为 Yaru-dark 建薄覆盖层：应用和其他图标仍然链接到系统 Yaru，
# 只重新着色文件夹图标，并跟随 Noctalia 的 primary。
#
# 性能：骨架只建一次；之后配色变化只重染 places 里的文件夹 PNG。
# 使用 ImageMagick mogrify 按目录批处理，而不是每张图起一个进程。
set -euo pipefail
: "${USER:=$(id -un)}"

CONFIG_DIR="$(cd "$(dirname "$0")" && pwd)"
COLOR_FILE="$CONFIG_DIR/colors-final"
[[ -f "$COLOR_FILE" ]] || exit 0

mapfile -t lines <"$COLOR_FILE"
TARGET="${lines[0]//[# ]/}"
[[ ${#TARGET} -ge 6 ]] || exit 0
TARGET="${TARGET:0:6}"

PYTHON="${PYTHON:-/run/current-system/sw/bin/python3}"
[[ -x "$PYTHON" ]] || PYTHON=python3
eval "$("$PYTHON" - "$TARGET" <<'PY'
import colorsys
import sys

def hsl(value):
    value = value.lstrip('#')
    r, g, b = (int(value[i:i + 2], 16) / 255 for i in (0, 2, 4))
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    return h, s, l

# Dominant Yaru-dark default folder color in the source PNGs.
sh, ss, sl = hsl('fe7e45')
th, ts, tl = hsl(sys.argv[1])

brightness = (tl / sl) * 100
saturation = (ts / ss) * 100
delta = ((th - sh + 0.5) % 1.0) - 0.5
hue = (100 + delta * 200) % 200

print(f'BRIGHT={brightness:.4f}')
print(f'SAT={saturation:.4f}')
print(f'HUE={hue:.4f}')
PY
)"

dirs=()
IFS=: read -ra dirs <<<"${XDG_DATA_DIRS:-}"
for d in \
  "/run/current-system/sw/share" \
  "/etc/profiles/per-user/${USER}/share" \
  "$HOME/.local/state/nix/profiles/home-manager/share" \
  "$HOME/.nix-profile/share" \
  "/usr/local/share" \
  "/usr/share"; do
  dirs+=("$d")
done

find_src() {
  local v=$1 d
  for d in "${dirs[@]}"; do
    [[ -n "$d" && -d "$d/icons/$v" ]] || continue
    readlink -f "$d/icons/$v"
    return 0
  done
  return 1
}

ROOT="$(find_src Yaru-dark)" || { echo "yaru-nixos: 未找到 Yaru-dark" >&2; exit 0; }

DEST="$HOME/.local/share/icons/Yaru-dark"
SENTINEL="$DEST/.yaru-thin-src"
COLOR_SENTINEL="$DEST/.yaru-color"
PATTERN_SENTINEL="$DEST/.yaru-patterns"
PATTERN_VERSION=2

if [[ -d "$DEST" && ! -f "$SENTINEL" ]]; then
  echo "yaru-nixos: 跳过 $DEST（已存在且不是本模板建的目录）" >&2
  exit 0
fi

if [[ -f "$SENTINEL" && "$(cat "$SENTINEL")" != "$ROOT" ]]; then
  rm -rf "$DEST"
fi

MAGICK="${MAGICK:-magick}"
[[ -x "$(command -v "$MAGICK" 2>/dev/null)" ]] || {
  echo "yaru-nixos: 未找到 ImageMagick（magick）" >&2
  exit 1
}

build_skeleton() {
  local top name entry sub p pn
  mkdir -p "$DEST"
  cp -f "$ROOT/index.theme" "$DEST/index.theme"
  printf '%s' "$ROOT" >"$SENTINEL"
  for top in "$ROOT"/*; do
    [[ -e "$top" || -L "$top" ]] || continue
    name="${top##*/}"
    case "$name" in
      index.theme | icon-theme.cache) continue ;;
    esac
    if [[ -d "$top" ]]; then
      mkdir -p "$DEST/$name"
      for entry in "$top"/*; do
        [[ -e "$entry" || -L "$entry" ]] || continue
        sub="${entry##*/}"
        if [[ "$sub" == places ]]; then
          mkdir -p "$DEST/$name/places"
          for p in "$entry"/*; do
            [[ -e "$p" || -L "$p" ]] || continue
            pn="${p##*/}"
            case "$pn" in
              folder*.png | inode-directory*.png | user-home*.png | user-desktop*.png) ;;
              *) ln -sfn "$(readlink -f "$p")" "$DEST/$name/places/$pn" ;;
            esac
          done
        else
          ln -sfn "$(readlink -f "$entry")" "$DEST/$name/$sub"
        fi
      done
    else
      ln -sfn "$(readlink -f "$top")" "$DEST/$name"
    fi
  done
}

render_folders() {
  local src size dst
  local -a files
  local -a pids=()
  local fail=0
  shopt -s nullglob
  for src in "$ROOT"/*/places; do
    [[ -d "$src" ]] || continue
    size="${src%/places}"
    size="${size##*/}"
    dst="$DEST/$size/places"
    [[ -d "$dst" ]] || continue
    files=("$src"/folder*.png "$src"/inode-directory*.png "$src"/user-home*.png "$src"/user-desktop*.png)
    (( ${#files[@]} > 0 )) || continue
    for f in "${files[@]}"; do
      rm -f -- "$dst/${f##*/}"
    done
    "$MAGICK" mogrify -path "$dst" -modulate "$BRIGHT,$SAT,$HUE" "${files[@]}" &
    pids+=("$!")
  done
  shopt -u nullglob
  for pid in "${pids[@]}"; do
    wait "$pid" || fail=1
  done
  return "$fail"
}

[[ -d "$DEST" ]] || build_skeleton

if [[ -f "$COLOR_SENTINEL" && "$(cat "$COLOR_SENTINEL")" == "$TARGET" ]] &&
  [[ -f "$PATTERN_SENTINEL" && "$(cat "$PATTERN_SENTINEL")" == "$PATTERN_VERSION" ]]; then
  exit 0
fi

render_folders
printf '%s' "$TARGET" >"$COLOR_SENTINEL"
printf '%s' "$PATTERN_VERSION" >"$PATTERN_SENTINEL"

if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f -q "$DEST" 2>/dev/null || true
fi
