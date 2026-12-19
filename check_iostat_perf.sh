#!/bin/bash
export LC_ALL=C

WARN_IOWAIT=${1:-20}
CRIT_IOWAIT=${2:-40}
WARN_UTIL=${3:-80}
CRIT_UTIL=${4:-95}

IOSTAT_BIN=$(command -v iostat)
if [[ -z "$IOSTAT_BIN" ]]; then
    echo "UNKNOWN - iostat not found (install sysstat)"
    exit 3
fi

# Sample twice (1s interval) and parse only the 2nd sample
OUT=$($IOSTAT_BIN -cxz 1 2)

IOWAIT=$(echo "$OUT" | awk '/avg-cpu:/{c++} c==2{getline; print $4}')
# Find the busiest disk (%util is the last column in iostat -xz)
WORST_DISK=$(echo "$OUT" | awk '/Device/{d++} d==2 && $1 ~ /^(sd|nvme)/ {
    util = $NF + 0;
    if (util >= max) { max = util; dev = $1 }
} END { printf "%s %.1f", dev, max }')

DISK_NAME=$(echo "$WORST_DISK" | awk '{print $1}')
DISK_UTIL=$(echo "$WORST_DISK" | awk '{print $2}')

IOWAIT_INT=${IOWAIT%.*}
UTIL_INT=${DISK_UTIL%.*}
IOWAIT_INT=${IOWAIT_INT:-0}
UTIL_INT=${UTIL_INT:-0}

PERF="iowait=${IOWAIT}%;${WARN_IOWAIT};${CRIT_IOWAIT};0;100 max_disk_util=${DISK_UTIL}%;${WARN_UTIL};${CRIT_UTIL};0;100"
MSG="CPU_iowait=${IOWAIT}% Busiest_Disk=${DISK_NAME}(${DISK_UTIL}%) | ${PERF}"

if (( IOWAIT_INT >= CRIT_IOWAIT || UTIL_INT >= CRIT_UTIL )); then
    echo "CRITICAL - $MSG"
    exit 2
elif (( IOWAIT_INT >= WARN_IOWAIT || UTIL_INT >= WARN_UTIL )); then
    echo "WARNING - $MSG"
    exit 1
else
    echo "OK - $MSG"
    exit 0
fi
