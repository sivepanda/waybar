#!/bin/bash

power_state=$(cat /sys/bus/pci/devices/0000:01:00.0/power_state)
echo "DEBUG: [$power_state]" >&2
echo "DEBUG: match=$([ "$power_state" = "D3cold" ] && echo yes || echo no)" >&2

ac=$(cat /sys/class/power_supply/AC/online 2>/dev/null || echo "0")
if [ "$ac" = "1" ]; then
    watts="AC"
else
    curr=$(cat /sys/class/power_supply/BAT0/current_now 2>/dev/null || echo "0")
    volt=$(cat /sys/class/power_supply/BAT0/voltage_now 2>/dev/null || echo "0")
    watts="$(echo "scale=1; $curr * $volt / 1000000000000" | bc)W"
fi

if [ "$power_state" = "D3cold" ]; then
    echo '{"text": "󰤂 Off | '"$watts"'", "class": "custom-gpu", "tooltip": "GPU suspended (D3cold)\nSystem draw: '"$watts"'"}'
    exit 0
fi

users=$(fuser /dev/nvidia0 2>/dev/null | wc -w)

if [ "$users" -le 0 ]; then
    echo '{"text": "󰾂 Idle | '"$watts"'", "class": "custom-gpu", "tooltip": "GPU awake but idle\nSystem draw: '"$watts"'"}'
    exit 0
fi

read -r clock temp busy name driver < <(
    nvidia-smi --query-gpu=clocks.current.graphics,temperature.gpu,utilization.gpu,name,driver_version \
    --format=csv,noheader,nounits | sed 's/, */,/g' | tr ',' ' '
)

IFS=',' read -r clock temp busy name driver < <(
    nvidia-smi --query-gpu=clocks.current.graphics,temperature.gpu,utilization.gpu,name,driver_version \
    --format=csv,noheader,nounits | sed 's/, */,/g'
)
clock=$(echo "scale=1; $clock / 1000" | bc)

echo '{"text": "'"$clock"'GHz | '"$temp"'°C | '"$busy"'%", "class": "custom-gpu", "tooltip": "<b>'"$name"'</b>\nDriver: '"$driver"'\nSystem draw: '"$watts"'"}'
