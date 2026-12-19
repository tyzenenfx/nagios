#!/bin/bash
export LC_ALL=C

CNF="/usr/local/nagios/etc/.my.cnf"
WARN_PCT=${1:-75}     # % of max_connections
CRIT_PCT=${2:-90}
WARN_RUN=${3:-25}     # Threads_running
CRIT_RUN=${4:-50}
LONG_SEC=${5:-30}     # Query running longer than 30s
WARN_LONG=${6:-3}
CRIT_LONG=${7:-10}

MYSQL_BIN=$(command -v mysql)
if [[ -z "$MYSQL_BIN" ]]; then
    echo "UNKNOWN - mysql client not found"
    exit 3
fi

MAX_CONN=$($MYSQL_BIN --defaults-extra-file="$CNF" -Nse "SHOW VARIABLES LIKE 'max_connections';" 2>/dev/null | awk '{print $2}')
if [[ -z "$MAX_CONN" ]]; then
    echo "CRITICAL - Unable to connect to MySQL"
    exit 2
fi

THREADS_CONN=$($MYSQL_BIN --defaults-extra-file="$CNF" -Nse "SHOW GLOBAL STATUS LIKE 'Threads_connected';" | awk '{print $2}')
THREADS_RUN=$($MYSQL_BIN --defaults-extra-file="$CNF" -Nse "SHOW GLOBAL STATUS LIKE 'Threads_running';" | awk '{print $2}')
LONG_Q=$($MYSQL_BIN --defaults-extra-file="$CNF" -Nse "SELECT COUNT(*) FROM information_schema.PROCESSLIST WHERE COMMAND != 'Sleep' AND TIME >= ${LONG_SEC};")
LOCKED_Q=$($MYSQL_BIN --defaults-extra-file="$CNF" -Nse "SELECT COUNT(*) FROM information_schema.PROCESSLIST WHERE STATE LIKE '%lock%';")

CONN_PCT=$(( THREADS_CONN * 100 / MAX_CONN ))
PERF="conn_pct=${CONN_PCT}%;${WARN_PCT};${CRIT_PCT};0;100 threads_conn=${THREADS_CONN} threads_run=${THREADS_RUN};${WARN_RUN};${CRIT_RUN};0 long_queries=${LONG_Q};${WARN_LONG};${CRIT_LONG};0 locked=${LOCKED_Q}"
MSG="Conns=${THREADS_CONN}/${MAX_CONN} (${CONN_PCT}%) Running=${THREADS_RUN} Long(>${LONG_SEC}s)=${LONG_Q} Locked=${LOCKED_Q} | ${PERF}"

if (( CONN_PCT >= CRIT_PCT || THREADS_RUN >= CRIT_RUN || LONG_Q >= CRIT_LONG )); then
    echo "CRITICAL - $MSG"
    exit 2
elif (( CONN_PCT >= WARN_PCT || THREADS_RUN >= WARN_RUN || LONG_Q >= WARN_LONG )); then
    echo "WARNING - $MSG"
    exit 1
else
    echo "OK - $MSG"
    exit 0
fi
