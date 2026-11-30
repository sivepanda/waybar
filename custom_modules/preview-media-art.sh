#!/usr/bin/env bash

# Showtime can stay on the bus without answering, which makes each bare playerctl
# call wait out a 25s D-Bus timeout. The limit covers any other player that hangs.
pc() { timeout 2 playerctl --ignore-player=org.gnome.Showtime "$@" 2>/dev/null; }

artist=$(pc metadata artist)
title=$(pc metadata title)
arturl=$(pc metadata mpris:artUrl)

if [[ -z $arturl ]]; then
    printf '%s\n' 'No album art is available from the active player.' >&2
    exit 1
fi

artist=${artist:-"Unknown Artist"}
title=${title:-"Unknown Title"}
source_text="$artist$title"
if (( $# )); then
    source_text="$*"
fi
glyphs=$(printf '%s' "$source_text" | tr -cd '[:alnum:]' | tr '[:lower:]' '[:upper:]')

art_img=$(mktemp)
trap 'rm -f "$art_img"' EXIT

if [[ $arturl == file://* ]]; then
    cp "${arturl#file://}" "$art_img"
else
    curl -fsSL -o "$art_img" "$arturl"
fi

chafa -f symbols -c full --fg-only --symbols "[$glyphs]" -w 9 "$art_img"
