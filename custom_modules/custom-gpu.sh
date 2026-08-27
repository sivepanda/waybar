#!/usr/bin/env bash

gpu_device=/sys/bus/pci/devices/0000:01:00.0
power_state=$(<"$gpu_device/power_state")

# Reading sysfs does not wake the dGPU. Never invoke nvidia-smi unless it is on.
if [[ $power_state != D0 ]]; then
    printf '{"text":"󰢮  Off","class":"off","tooltip":"NVIDIA GPU suspended (%s)"}\n' "$power_state"
    exit 0
fi

# Do not let status polling hold an otherwise unused GPU in D0.
if ! fuser -s /dev/nvidia0 2>/dev/null; then
    printf '%s\n' '{"text":"󰢮  Idle","class":"awake","tooltip":"NVIDIA GPU is idle and waiting to suspend"}'
    exit 0
fi

query=$(nvidia-smi \
    --query-gpu=temperature.gpu,utilization.gpu,clocks.current.graphics,name,driver_version \
    --format=csv,noheader,nounits 2>/dev/null) || {
    printf '%s\n' '{"text":"󰢮  On","class":"awake","tooltip":"NVIDIA GPU is powered on"}'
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
