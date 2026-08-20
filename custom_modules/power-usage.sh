#!/bin/bash

power_state=$(cat /sys/bus/pci/devices/0000:01:00.0/power_state)

ac=$(cat /sys/class/power_supply/AC/online 2>/dev/null || echo "0")
if [ "$ac" = "1" ]; then
    watts="AC"
else
    curr=$(cat /sys/class/power_supply/BAT0/current_now 2>/dev/null || echo "0")
    volt=$(cat /sys/class/power_supply/BAT0/voltage_now 2>/dev/null || echo "0")
    watts="$(echo "scale=1; $curr * $volt / 1000000000000" | bc)W"
fi

echo '{"text": "󰤂 Off | '"$watts"'", "class": "batt-usage", "tooltip": "System draw: '"$watts"'"}'


