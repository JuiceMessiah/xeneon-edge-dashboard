#!/bin/sh
# One snapshot of system counters for the Edge dashboard (read-only, kernel interfaces only).

# monotonic timestamp of this snapshot (seconds since boot), so rates use real intervals
echo "time $(cut -d' ' -f1 /proc/uptime)"

# CPU jiffies: user nice system idle iowait irq softirq steal
read -r _ u n s i w q sq st _ < /proc/stat
echo "cpu $u $n $s $i $w $q $sq $st"

# RAM (kB): total available
awk '/^MemTotal:/{t=$2} /^MemAvailable:/{a=$2} END{print "mem", t, a}' /proc/meminfo

# Discrete GPU = the card with the most VRAM
best="" bt=0
for c in /sys/class/drm/card[0-9]*/device; do
    t=$(cat "$c/mem_info_vram_total" 2>/dev/null || echo 0)
    if [ "$t" -gt "$bt" ]; then bt=$t; best=$c; fi
done
if [ -n "$best" ]; then
    echo "gpu $(cat "$best/gpu_busy_percent" 2>/dev/null || echo 0) $(cat "$best/mem_info_vram_used" 2>/dev/null || echo 0) $bt"
    for h in "$best"/hwmon/hwmon*; do
        [ -f "$h/temp1_input" ] || continue
        echo "gtemp $(cat "$h/temp1_input")"
        # game mode extras: junction/mem temp (m°C), core/mem clock (Hz), power avg/cap (µW), fan (rpm)
        r() { cat "$h/$1" 2>/dev/null || echo 0; }
        echo "gpux $(r temp2_input) $(r temp3_input) $(r freq1_input) $(r freq2_input) $(r power1_average) $(r power1_cap) $(r fan1_input)"
        break
    done
fi

# CPU temperature (AMD k10temp Tctl, falls back to Intel coretemp)
for h in /sys/class/hwmon/hwmon*; do
    case "$(cat "$h/name" 2>/dev/null)" in
        k10temp|coretemp) echo "ctemp $(cat "$h/temp1_input")"; break ;;
    esac
done

# Network: interface of the default route, rx/tx bytes
iface=$(awk '$2 == "00000000" {print $1; exit}' /proc/net/route)
if [ -n "$iface" ]; then
    sed -n "s/^ *$iface: *//p" /proc/net/dev | awk -v i="$iface" '{print "net", i, $1, $9}'
fi

# Root filesystem: size/used (bytes; on btrfs "used" is an estimate incl. snapshots)
df -B1 --output=size,used / | awk 'NR==2{print "disk", $1, $2}'

# Root disk live I/O: sectors read/written of the partition holding /
dev=$(findmnt -n -o SOURCE / | sed 's/\[.*//; s|/dev/||')
[ -n "$dev" ] && awk -v d="$dev" '$3==d{print "dio", $6, $10}' /proc/diskstats

# NVMe "Composite" temperature
for h in /sys/class/hwmon/hwmon*; do
    if [ "$(cat "$h/name" 2>/dev/null)" = nvme ]; then echo "dtemp $(cat "$h/temp1_input")"; break; fi
done
