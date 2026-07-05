#!/bin/bash
# =====================================================================
# Linux Server Health Monitoring & Alerting System
# Author: Harinivas
# Description: Monitors CPU, memory, disk, and failed SSH logins.
#              Sends Slack/email alerts when thresholds are breached.
# =====================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"

mkdir -p "$LOG_DIR"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

log() {
    echo "[$TIMESTAMP] $1" >> "$LOG_FILE"
}

send_alert() {
    local message="$1"
    echo "[$TIMESTAMP] ALERT: $message" >> "$ALERT_LOG_FILE"

    # Slack alert
    if [[ -n "$SLACK_WEBHOOK_URL" ]]; then
        curl -s -X POST -H 'Content-type: application/json' \
            --data "{\"text\":\"🚨 *Health Alert on $(hostname)*\n$message\"}" \
            "$SLACK_WEBHOOK_URL" > /dev/null
    fi

    # Email alert
    if [[ "$ENABLE_EMAIL_ALERTS" == true ]]; then
        echo "$message" | mailx -s "Server Alert: $(hostname)" "$ALERT_EMAIL"
    fi
}

# ---------------------------------------------------------------
# 1. CPU Usage Check
# ---------------------------------------------------------------
check_cpu() {
    CPU_IDLE=$(top -bn1 | grep "Cpu(s)" | awk -F',' '{print $4}' | grep -o '[0-9.]*')
    CPU_USAGE=$(awk "BEGIN {printf \"%.0f\", 100 - $CPU_IDLE}")

    log "CPU Usage: ${CPU_USAGE}%"

    if (( CPU_USAGE > CPU_THRESHOLD )); then
        send_alert "High CPU usage detected: ${CPU_USAGE}% (threshold: ${CPU_THRESHOLD}%)"
    fi
}

# ---------------------------------------------------------------
# 2. Memory Usage Check
# ---------------------------------------------------------------
check_memory() {
    MEM_TOTAL=$(free -m | awk '/Mem:/ {print $2}')
    MEM_USED=$(free -m | awk '/Mem:/ {print $3}')
    MEM_USAGE=$(awk "BEGIN {printf \"%.0f\", ($MEM_USED/$MEM_TOTAL)*100}")

    log "Memory Usage: ${MEM_USAGE}% (${MEM_USED}MB / ${MEM_TOTAL}MB)"

    if (( MEM_USAGE > MEM_THRESHOLD )); then
        send_alert "High memory usage detected: ${MEM_USAGE}% (threshold: ${MEM_THRESHOLD}%)"
    fi
}

# ---------------------------------------------------------------
# 3. Disk Usage Check (root partition)
# ---------------------------------------------------------------
check_disk() {
    DISK_USAGE=$(df -h / | awk 'NR==2 {print $5}' | tr -d '%')

    log "Disk Usage (/): ${DISK_USAGE}%"

    if (( DISK_USAGE > DISK_THRESHOLD )); then
        send_alert "High disk usage detected on /: ${DISK_USAGE}% (threshold: ${DISK_THRESHOLD}%)"
    fi
}

# ---------------------------------------------------------------
# 4. Failed SSH Login Attempts
# ---------------------------------------------------------------
check_failed_logins() {
    if [[ -f "$AUTH_LOG" ]]; then
        FAILED_COUNT=$(grep "Failed password" "$AUTH_LOG" 2>/dev/null | grep "$(date '+%b %e')" | wc -l)
        log "Failed SSH login attempts today: ${FAILED_COUNT}"

        if (( FAILED_COUNT > FAILED_LOGIN_THRESHOLD )); then
            send_alert "Suspicious activity: ${FAILED_COUNT} failed SSH login attempts today (threshold: ${FAILED_LOGIN_THRESHOLD})"
        fi
    else
        log "Auth log not found at $AUTH_LOG — skipping login check"
    fi
}

# ---------------------------------------------------------------
# 5. Top Resource-Consuming Process
# ---------------------------------------------------------------
check_top_process() {
    TOP_PROC=$(ps -eo comm,%cpu,%mem --sort=-%cpu | head -n 2 | tail -n 1)
    log "Top CPU-consuming process: ${TOP_PROC}"
}

# ---------------------------------------------------------------
# Run all checks
# ---------------------------------------------------------------
log "----- Health check started -----"
check_cpu
check_memory
check_disk
check_failed_logins
check_top_process
log "----- Health check completed -----"
