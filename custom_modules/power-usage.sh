#!/usr/bin/env bash

if [[ $(</sys/class/power_supply/AC/online) == 1 ]]; then
    printf '%s\n' '{"text":"  AC","class":"charging","tooltip":"Running on external power"}'
    exit 0
fi

current=$(</sys/class/power_supply/BAT0/current_now)
voltage=$(</sys/class/power_supply/BAT0/voltage_now)
watts=$(bc <<< "scale=1; $current * $voltage / 1000000000000")

printf '{"text":"  %s W","class":"discharging","tooltip":"Running on battery\\nEstimated system draw: %s W"}\n' \
    "$watts" "$watts"
