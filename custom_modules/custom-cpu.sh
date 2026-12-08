#!/usr/bin/env bash

read_cpu() {
    read -r _ user nice system idle iowait irq softirq steal _ < /proc/stat
    total=$((user + nice + system + idle + iowait + irq + softirq + steal))
    inactive=$((idle + iowait))
}

read_cpu
previous_total=$total
previous_inactive=$inactive
sleep 0.1
read_cpu

delta_total=$((total - previous_total))
delta_inactive=$((inactive - previous_inactive))
if ((delta_total > 0)); then
    usage=$((100 * (delta_total - delta_inactive) / delta_total))
else
    usage=0
fi

frequency_sum=0
frequency_count=0
for frequency_file in /sys/devices/system/cpu/cpu[0-9]*/cpufreq/scaling_cur_freq; do
    [[ -r $frequency_file ]] || continue
    frequency_sum=$((frequency_sum + $(<"$frequency_file")))
    frequency_count=$((frequency_count + 1))
done

if ((frequency_count > 0)); then
    average_khz=$((frequency_sum / frequency_count))
    frequency_hundredths=$(((average_khz + 5000) / 10000))
    printf -v frequency '%d.%02d' "$((frequency_hundredths / 100))" "$((frequency_hundredths % 100))"
else
    frequency="N/A"
fi

temperature="N/A"
for hwmon in /sys/class/hwmon/hwmon*; do
    [[ -r $hwmon/name ]] || continue
    case $(<"$hwmon/name") in
        coretemp|k10temp|zenpower)
            if [[ -r $hwmon/temp1_input ]]; then
                temp_millidegrees=$(<"$hwmon/temp1_input")
                temperature=$(((temp_millidegrees + 500) / 1000))
                break
            fi
            ;;
    esac
done

printf '{"text":"  %s%%","tooltip":"<b>CPU</b>\\nUsage: %s%%\\nAverage frequency: %s GHz\\nTemperature: %s°C"}\n' \
    "$usage" "$usage" "$frequency" "$temperature"
