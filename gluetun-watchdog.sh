#!/bin/bash

# Default configuration path
CONFIG_FILE="/etc/gluetun-watchdog.conf"

# Dry run flag
DRY_RUN=false
if [[ "$1" == "--dry-run" ]]; then
    DRY_RUN=true
    echo "Running in DRY-RUN mode. No actions will be taken."
fi

# Load configuration
if [ -f "$CONFIG_FILE" ]; then
    source "$CONFIG_FILE"
else
    # Exiting is safer if config is missing
    exit 1
fi

# Skip if system has been up for less than 2 minutes
UPTIME=$(awk '{print int($1)}' /proc/uptime)
if [ $UPTIME -lt 120 ]; then
    exit 0
fi

# Helper for actions - now logs output
run_action() {
    if [ "$DRY_RUN" = true ]; then
        echo "[DRY-RUN] Would execute: $1"
    else
        echo "$(date): Executing: $1" >> $LOG_FILE
        eval "$1" >> $LOG_FILE 2>&1
    fi
}

# Tier 1: Check Interface
if [ "$(cat /sys/class/net/$INTERFACE/operstate 2>/dev/null)" != "up" ]; then
    echo "$(date): Interface $INTERFACE DOWN." >> $LOG_FILE
    run_action "/sbin/reboot"
    exit 0
fi

# Tier 2: Check Connectivity
if ! ping -c 1 -W 2 $TARGET_IP > /dev/null 2>&1; then
    echo "$(date): Ping to $TARGET_IP failed." >> $LOG_FILE
    run_action "systemctl daemon-reload"
    run_action "systemctl restart gluetun"
    
    # Important: Give it time to generate the port file, then sync
    if [ "$DRY_RUN" = false ]; then
        sleep 10
        echo "$(date): Executing: /usr/local/bin/sync-port.sh" >> $LOG_FILE
        /usr/local/bin/sync-port.sh >> $LOG_FILE 2>&1
    else
        echo "[DRY-RUN] Would sleep 10s and run sync-port.sh"
    fi
    exit 0
fi

# Tier 3: Independent Port Sync
if [ -f "$PORT_FILE" ]; then
    run_action "/usr/local/bin/sync-port.sh"
fi
