#!/usr/bin/env bash
# Converts chafa's truecolor ANSI foreground/background output to Pango markup.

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

emit_text() {
    local text=$1

    if [[ -n $foreground && -n $background ]]; then
        printf '<span foreground="%s" background="%s">' "$foreground" "$background"
        escape_pango "$text"
        printf '</span>'
    elif [[ -n $foreground ]]; then
        printf '<span foreground="%s">' "$foreground"
        escape_pango "$text"
        printf '</span>'
    elif [[ -n $background ]]; then
        printf '<span background="%s">' "$background"
        escape_pango "$text"
        printf '</span>'
    else
        escape_pango "$text"
    fi
}

data=$(cat)
data=${data//$'\e[?25h'/}
data=${data//$'\e[?25l'/}

token_re=$'\e\[[0-9;]*m'
foreground=
background=

while [[ $data =~ $token_re ]]; do
    token=${BASH_REMATCH[0]}
    text=${data%%"$token"*}
    [[ -n $text ]] && emit_text "$text"

    parameters=${token:2:${#token}-3}
    IFS=';' read -ra values <<< "$parameters"
    for ((i = 0; i < ${#values[@]}; i++)); do
        case ${values[i]:-0} in
            0)
                foreground=
                background=
                ;;
            39) foreground= ;;
            49) background= ;;
            38|48)
                if [[ ${values[i + 1]} == 2 && -n ${values[i + 4]} ]]; then
                    printf -v color '#%02x%02x%02x' \
                        "$((10#${values[i + 2]}))" \
                        "$((10#${values[i + 3]}))" \
                        "$((10#${values[i + 4]}))"
                    if [[ ${values[i]} == 38 ]]; then
                        foreground=$color
                    else
                        background=$color
                    fi
                    ((i += 4))
                fi
                ;;
        esac
    done
    data=${data#*"$token"}
done

[[ -n $data ]] && emit_text "$data"
