#!/usr/bin/env bash

query=$(nvidia-smi \
    --query-gpu=temperature.gpu,utilization.gpu,clocks.current.graphics,name,driver_version \
    --format=csv,noheader,nounits 2>/dev/null) || {
    printf '%s\n' '{"text":"󰢮  N/A","class":"off","tooltip":"NVIDIA GPU information is unavailable"}'
    exit 0
}

IFS=',' read -r temp busy clock name driver <<< "$query"
temp=${temp// /}
busy=${busy// /}
clock=${clock// /}
name=${name# }
driver=${driver// /}

printf '{"text":"󰢮  %s%%","class":"active","tooltip":"<b>%s</b>\\nUsage: %s%%\\nGraphics clock: %s MHz\\nTemperature: %s°C\\nDriver: %s"}\n' \
    "$busy" "$name" "$busy" "$clock" "$temp" "$driver"
