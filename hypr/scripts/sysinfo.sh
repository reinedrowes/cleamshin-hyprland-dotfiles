#!/usr/bin/env bash
# Prints live system stats for the Cleamshin island.
# Output: key=value lines (see SysInfo.qml).
export LC_ALL=C

# --- CPU usage (delta since the previous sample, no sleeping) ---
read -r t2 i2 < <(awk '/^cpu /{t=0; for (n=2; n<=NF; n++) t+=$n; printf "%d %d", t, $5+$6}' /proc/stat)
state="${XDG_RUNTIME_DIR:-/tmp}/cleamshin-cpu.prev"
if [ -r "$state" ]; then
    read -r t1 i1 < "$state"
else
    t1=$t2
    i1=$i2
fi
printf '%s %s\n' "$t2" "$i2" > "$state" 2>/dev/null || true
dt=$((t2 - t1))
di=$((i2 - i1))
if [ "$dt" -gt 0 ]; then cpu=$(((dt - di) * 100 / dt)); else cpu=0; fi

# --- CPU speed (GHz, average across cores) ---
sum=0
count=0
for f in /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq; do
    [ -r "$f" ] || continue
    sum=$((sum + $(cat "$f" 2>/dev/null || echo 0)))
    count=$((count + 1))
done
if [ "$count" -gt 0 ]; then
    ghz=$(awk -v s="$sum" -v c="$count" 'BEGIN{printf "%.2f", s / c / 1000000}')
else
    ghz=$(awk -F': ' '/cpu MHz/{s+=$2; n++} END{if (n) printf "%.2f", s/n/1000; else printf "0.00"}' /proc/cpuinfo)
fi

# --- Memory ---
read -r total avail < <(awk '/^MemTotal:/{t=$2} /^MemAvailable:/{a=$2} END{printf "%d %d", t, a}' /proc/meminfo)
used=$((total - avail))
ram=$((used * 100 / total))
ram_used=$(awk -v u="$used" 'BEGIN{printf "%.1f", u/1048576}')
ram_total=$(awk -v t="$total" 'BEGIN{printf "%.1f", t/1048576}')

# --- Temperature (hottest sensor, °C) ---
temp=0
for f in /sys/class/hwmon/hwmon*/temp*_input /sys/class/thermal/thermal_zone*/temp; do
    [ -r "$f" ] || continue
    v=$(cat "$f" 2>/dev/null) || continue
    case "$v" in ''|*[!0-9]*) continue ;; esac
    [ "$v" -gt 1000 ] || continue
    v=$((v / 1000))
    if [ "$v" -gt "$temp" ] && [ "$v" -lt 120 ]; then temp=$v; fi
done

# --- Uptime ---
up=$(cut -d. -f1 /proc/uptime)
days=$((up / 86400))
hours=$(((up % 86400) / 3600))
mins=$(((up % 3600) / 60))
if [ "$days" -gt 0 ]; then
    uptime_str="${days}d ${hours}h"
elif [ "$hours" -gt 0 ]; then
    uptime_str="${hours}h ${mins}m"
else
    uptime_str="${mins}m"
fi

kernel=$(uname -r)

ps_out=$(ps -eo comm=,%cpu= --sort=-%cpu 2>/dev/null)
processes=$(printf '%s\n' "$ps_out" | wc -l)
top_procs=$(printf '%s\n' "$ps_out" | grep -v '^ps ' | head -4 | awk '{printf "%s:%.0f,", $1, $2}')


cat <<EOF
cpu=$cpu
ghz=$ghz
ram=$ram
ramUsed=$ram_used
ramTotal=$ram_total
temp=$temp
uptime=$uptime_str
kernel=$kernel
processes=$processes
topProcs=$top_procs
EOF
