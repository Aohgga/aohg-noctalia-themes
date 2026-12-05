#!/usr/bin/env bash
set -euo pipefail

config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
template="$config_home/noctalia/templates/umbriel-gtk/gtk4-buttons.css"
umbriel_config="$config_home/umbriel/config.toml"
input_file="${XDG_CACHE_HOME:-$HOME/.cache}/noctalia/umbriel-gtk/gtk4-input.css"

read_toml() {
    local file="$1" section="$2" key="$3"
    [ -f "$file" ] || return 0
    awk -v target="[$section]" -v key="$key" '
        /^\[/ {
            in_section = ($0 == target)
            next
        }
        in_section && $0 ~ "^[[:space:]]*" key "[[:space:]]*=" {
            value = $0
            sub(/^[^=]*=[[:space:]]*/, "", value)
            sub(/[[:space:]]*#.*$/, "", value)
            gsub(/^["'"'"']|["'"'"']$/, "", value)
            print value
            exit
        }
    ' "$file"
}

number() {
    case "$1" in
        ''|*[!0-9-]*) printf '%s' "${2:-0}" ;;
        *) printf '%s' "$1" ;;
    esac
}

height=$(number "$(read_toml "$umbriel_config" "appearance.title_bar" "height")" 28)
size=$(number "$(read_toml "$umbriel_config" "appearance.title_bar" "button_size")" -1)
gap=$(number "$(read_toml "$umbriel_config" "appearance.title_bar" "button_gap")" 8)
button_radius=$(number "$(read_toml "$umbriel_config" "appearance.title_bar" "button_corner_radius")" -1)
corner_radius=$(number "$(read_toml "$umbriel_config" "appearance" "corner_radius")" 10)

[ "$height" -lt 1 ] && height=28

# Mirrors titleBarButtonDiameter() in umbriel's src/scene/ssd_frame_geometry.cpp.
if [ "$size" -ge 0 ]; then
    [ "$size" -lt 1 ] && size=1
    [ "$size" -gt "$height" ] && size=$height
    diameter=$size
else
    diameter=$(( (height + 1) / 2 ))
    [ "$diameter" -lt 8 ] && diameter=8
    if [ $(( (height - diameter) % 2 )) -ne 0 ]; then
        if [ "$diameter" -gt 8 ]; then
            diameter=$(( diameter - 1 ))
        else
            diameter=$(( diameter + 1 ))
        fi
    fi
fi

# button_corner_radius < 0 follows the window corner_radius; libadwaita caps the
# radius at half the button, which turns it into a circle.
[ "$button_radius" -lt 0 ] && button_radius=$corner_radius
if [ "$button_radius" -ge $(( diameter / 2 )) ]; then
    css_radius="9999px"
else
    css_radius="${button_radius}px"
fi

[ "$gap" -lt 0 ] && gap=8

# 派生值下限 15px：14 补到 15，15/16 保持
if [ "$diameter" -lt 15 ]; then
    diameter=15
fi
gap=$(( gap + 1 ))

# client_maximize="edges" 的最大化在 umbriel 里是 maximize-to-edges，窗口圆角为 0；
# "column" 是普通最大化，保留窗口圆角。
client_maximize=$(read_toml "$umbriel_config" "layout" "client_maximize")
if [ "$client_maximize" = "edges" ]; then
    maximized_radius="0px"
else
    maximized_radius=$css_radius
fi

mkdir -p "$(dirname "$input_file")"
sed \
    -e "s/__UMBRIEL_BUTTON_SIZE__/${diameter}/g" \
    -e "s/__UMBRIEL_BUTTON_RADIUS__/${css_radius}/g" \
    -e "s/__UMBRIEL_BUTTON_GAP__/${gap}/g" \
    -e "s/__UMBRIEL_MAXIMIZED_RADIUS__/${maximized_radius}/g" \
    "$template" > "$input_file"

extras_template="$config_home/noctalia/templates/umbriel-gtk/gtk4-extras.css"
if [ -f "$extras_template" ]; then
    sed \
        -e "s/__UMBRIEL_CORNER_RADIUS__/${corner_radius}/g" \
        "$extras_template" > "$(dirname "$input_file")/gtk4-extras-input.css"
fi

printf '%s\n' "$input_file"
