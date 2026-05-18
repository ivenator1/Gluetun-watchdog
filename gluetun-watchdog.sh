#!/bin/bash
INTERFACE="eth1"
TARGET_IP="10.250.250.2"
PORT_FILE="/gluetun/forwarded_port"
LOG_FILE="/var/log/gluetun-watchdog.log"

# Skip if system has been up for less than 2 minutes (prevents boot loops)
UPTIME=$(awk '{print int($1)}' /proc/uptime)
if [ $UPTIME -lt 120 ]; then
    exit 0
fi

# Tier 1: Check Interface
if [ "$(cat /sys/class/net/$INTERFACE/operstate 2>/dev/null)" != "up" ]; then
    echo "$(date): Interface $INTERFACE DOWN. Rebooting..." >> $LOG_FILE
    /sbin/reboot
    exit 0
fi

# Tier 2: Check Connectivity
if ! ping -c 1 -W 2 $TARGET_IP > /dev/null 2>&1; then
    echo "$(date): Ping to $TARGET_IP failed. Restarting Gluetun..." >> $LOG_FILE
    systemctl daemon-reload
    systemctl restart gluetun
    # Important: Give it time to generate the port file, then sync
    sleep 10
    /usr/local/bin/sync-port.sh
    exit 0
fi

# Tier 3: Independent Port Sync
# This runs regardless of restart to handle qBittorrent reboots
if [ -f "$PORT_FILE" ]; then
    /usr/local/bin/sync-port.sh
fi
