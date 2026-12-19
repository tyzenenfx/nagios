#!/bin/bash
export LC_ALL=C

WARN_WEB=${1:-500}
CRIT_WEB=${2:-1000}
WARN_SYN=${3:-100}
CRIT_SYN=${4:-250}
WARN_CW=${5:-200}
CRIT_CW=${6:-500}

WEB_EST=$(/usr/sbin/ss -Htan state established '( sport = :80 or sport = :443 )' 2>/dev/null | wc -l)
SYN_RECV=$(/usr/sbin/ss -Htan state syn-recv 2>/dev/null | wc -l)
CLOSE_WAIT=$(/usr/sbin/ss -Htan state close-wait 2>/dev/null | wc -l)

PERF="web_est=${WEB_EST};${WARN_WEB};${CRIT_WEB};0 syn_recv=${SYN_RECV};${WARN_SYN};${CRIT_SYN};0 close_wait=${CLOSE_WAIT};${WARN_CW};${CRIT_CW};0"
MSG="Web_Est=${WEB_EST} SYN_RECV=${SYN_RECV} CLOSE_WAIT=${CLOSE_WAIT} | ${PERF}"

if (( WEB_EST >= CRIT_WEB || SYN_RECV >= CRIT_SYN || CLOSE_WAIT >= CRIT_CW )); then
    echo "CRITICAL - $MSG"
    exit 2
elif (( WEB_EST >= WARN_WEB || SYN_RECV >= WARN_SYN || CLOSE_WAIT >= WARN_CW )); then
    echo "WARNING - $MSG"
    exit 1
else
    echo "OK - $MSG"
    exit 0
fi
