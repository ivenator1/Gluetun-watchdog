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
    echo "Configuration file $CONFIG_FILE not found. Using defaults/failing."
    # Fallback to hardcoded defaults if you prefer, or just exit.
    # Exiting is safer.
    exit 1
fi

# Skip if system has been up for less than 2 minutes (prevents boot loops)
UPTIME=$(awk '{print int($1)}' /proc/uptime)
if [ $UPTIME -lt 120 ]; then
    exit 0
fi

# Helper for actions
run_action() {
    if [ "$DRY_RUN" = true ]; then
        echo "[DRY-RUN] Would execute: $1"
    else
        eval "$1"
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
        /usr/local/bin/sync-port.sh
    else
        echo "[DRY-RUN] Would sleep 10s and run sync-port.sh"
    fi
    exit 0
fi

# Tier 3: Independent Port Sync
# This runs regardless of restart to handle qBittorrent reboots
if [ -f "$PORT_FILE" ]; then
    run_action "/usr/local/bin/sync-port.sh"
fi
