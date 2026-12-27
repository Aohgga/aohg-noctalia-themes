#!/usr/bin/env bash
set -euo pipefail

data_home="${XDG_DATA_HOME:-$HOME/.local/share}"
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
light_theme=noctalia-mellow-light
dark_theme=noctalia-mellow-dark
light_dir="$data_home/fcitx5/themes/$light_theme"
dark_dir="$data_home/fcitx5/themes/$dark_theme"
classicui="$config_home/fcitx5/conf/classicui.conf"
umbriel_config="$config_home/umbriel/config.toml"

[ -f "$light_dir/theme.conf" ] && [ -f "$dark_dir/theme.conf" ] || exit 0

read_toml() {
    local file="$1" section="$2" key="$3"
    [ -f "$file" ] || return 0
    awk -v target="[$section]" -v key="$key" '
        /^\[/ { in_section = ($0 == target); next }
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

corner="${1:-$(read_toml "$umbriel_config" "appearance" "corner_radius")}"
radius="$corner"

for dir in "$light_dir" "$dark_dir"; do
    for f in "$dir/panel.svg" "$dir/highlight.svg"; do
        [ -f "$f" ] || continue
        sed -i -E "s/rx=\"[0-9.]*\"/rx=\"$radius\"/g; s/ry=\"[0-9.]*\"/ry=\"$radius\"/g" "$f"
    done
done

mkdir -p "$(dirname "$classicui")"
touch "$classicui"

reload_fcitx5() {
    # fcitx5-remote -r only reloads the global config; ClassicUI's theme is
    # an addon config, so reload the classicui addon explicitly.
    if command -v busctl >/dev/null 2>&1; then
        busctl --user call org.fcitx.Fcitx5 /controller \
            org.fcitx.Fcitx.Controller1 ReloadAddonConfig s classicui \
            >/dev/null 2>&1 || true
    fi
    if command -v fcitx5-remote >/dev/null 2>&1; then
        fcitx5-remote -r >/dev/null 2>&1 || true
    fi
}

if grep -q "^Theme=$light_theme$" "$classicui" \
    && grep -q "^DarkTheme=$dark_theme$" "$classicui" \
    && grep -q "^UseDarkTheme=True$" "$classicui"; then
    reload_fcitx5
    exit 0
fi

tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT
awk -v light_theme="$light_theme" -v dark_theme="$dark_theme" '
    /^Theme=/ { print "Theme=" light_theme; theme_set = 1; next }
    /^DarkTheme=/ { print "DarkTheme=" dark_theme; dark_set = 1; next }
    /^UseDarkTheme=/ { print "UseDarkTheme=True"; use_set = 1; next }
    { print }
    END {
        if (!theme_set) print "Theme=" light_theme
        if (!dark_set) print "DarkTheme=" dark_theme
        if (!use_set) print "UseDarkTheme=True"
    }
' "$classicui" >"$tmp"
cat "$tmp" >"$classicui"
reload_fcitx5
