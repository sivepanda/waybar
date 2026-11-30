#!/bin/bash

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cache_dir="/tmp/waybar-plyr"
mkdir -p "$cache_dir"
url_cache="$cache_dir/arturl"
art_cache="$cache_dir/art.txt"

# Escape &, <, > to HTML-safe entities
escape() {
    sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'
}

# Showtime can stay on the bus without answering, which makes each bare playerctl
# call wait out a 25s D-Bus timeout. The limit covers any other player that hangs.
pc() { timeout 2 playerctl --ignore-player=org.gnome.Showtime "$@" 2>/dev/null; }

# Get player status
status=$(pc status)

if [ "$status" = "Playing" ]; then
    artist=$(pc metadata artist)
    title=$(pc metadata title)
    arturl=$(pc metadata mpris:artUrl)
    player=$(pc -l | head -n 1)

    # Fallbacks
    artist=${artist:-"Unknown Artist"}
    title=${title:-"Unknown Title"}
    glyphs=$(printf '%s' "$artist$title" | tr -cd '[:alnum:]' | tr '[:lower:]' '[:upper:]')
    cache_key="$arturl|$glyphs"

    art=""
    if [ -n "$arturl" ]; then
        if [ "$(cat "$url_cache" 2>/dev/null)" = "$cache_key" ] && [ -s "$art_cache" ]; then
            art=$(cat "$art_cache")
        else
            art_img="$cache_dir/art_src"
            if [[ "$arturl" == file://* ]]; then
                cp "${arturl#file://}" "$art_img" 2>/dev/null
            else
                # Drop partial downloads so a cut-off image never gets cached
                curl -s --max-time 3 -o "$art_img" "$arturl" 2>/dev/null || rm -f "$art_img"
            fi
            if [ -s "$art_img" ]; then
                art=$(chafa -f symbols -c full --fg-only --symbols "[$glyphs]" -w 9 -s 40x20 "$art_img" 2>/dev/null | "$script_dir/ansi2pango.sh")
                rm -f "$art_img"
                if [ -n "$art" ]; then
                    printf '%s' "$cache_key" > "$url_cache"
                    printf '%s' "$art" > "$art_cache"
                fi
            fi
        fi
    fi

    artist=$(echo "$artist" | escape)
    title=$(echo "$title" | escape)
    text="$artist - $title"

    tooltip="$text"
    [ -n "$art" ] && tooltip="<tt>$art</tt>"

    icon="default"
    [[ "$player" == *spotify* ]] && icon="spotify"

    jq -nc \
        --arg text "$text" \
        --arg class "$status" \
        --arg alt "$player" \
        --arg tooltip "$tooltip" \
        --arg icon "$icon" \
        '{text: $text, class: $class, alt: $alt, tooltip: $tooltip, icon: $icon}'

elif [ "$status" = "Paused" ]; then
    jq -nc '{"text": "Paused", "class": "paused", "icon": "default"}'
else
    jq -nc \
        --arg text "" \
        --arg class "stopped" \
        --arg alt "notplaying" \
        --arg tooltip "" \
        --arg icon "notplaying" \
        '{text: $text, class: $class, alt: $alt, tooltip: $tooltip, icon: $icon}'
fi
