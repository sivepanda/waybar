#!/usr/bin/env bash
# Converts chafa's truecolor ANSI foreground output into Pango span markup.

escape_pango() {
    local text=$1 char
    for ((i = 0; i < ${#text}; i++)); do
        char=${text:i:1}
        case $char in
            '&') printf '%s' '&amp;' ;;
            '<') printf '%s' '&lt;' ;;
            '>') printf '%s' '&gt;' ;;
            *) printf '%s' "$char" ;;
        esac
    done
}

data=$(cat)
data=${data//$'\e[?25h'/}
data=${data//$'\e[?25l'/}

token_re=$'\e\[(38;2;[0-9]+;[0-9]+;[0-9]+|39|0)m'
color=

while [[ $data =~ $token_re ]]; do
    token=${BASH_REMATCH[0]}
    text=${data%%"$token"*}
    if [[ -n $text ]]; then
        if [[ -n $color ]]; then
            printf '<span foreground="%s">' "$color"
            escape_pango "$text"
            printf '</span>'
        else
            escape_pango "$text"
        fi
    fi

    if [[ $token == $'\e[39m' || $token == $'\e[0m' ]]; then
        color=
    else
        values=${token:2:${#token}-3}
        IFS=';' read -r _ _ red green blue <<< "$values"
        printf -v color '#%02x%02x%02x' "$((10#$red))" "$((10#$green))" "$((10#$blue))"
    fi
    data=${data#*"$token"}
done

if [[ -n $data ]]; then
    if [[ -n $color ]]; then
        printf '<span foreground="%s">' "$color"
        escape_pango "$data"
        printf '</span>'
    else
        escape_pango "$data"
    fi
fi
