#!/usr/bin/env bash

artist=$(playerctl metadata artist 2>/dev/null)
title=$(playerctl metadata title 2>/dev/null)
arturl=$(playerctl metadata mpris:artUrl 2>/dev/null)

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
