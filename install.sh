#!/bin/bash

# Ensure script is run as root
if [ "$EUID" -ne 0 ]; then
  echo "Please run as root (use sudo)"
  exit
fi

echo "Installing/Updating Gluetun Watchdog..."

# Copy script and set permissions
cp gluetun-watchdog.sh /usr/local/bin/
chmod +x /usr/local/bin/gluetun-watchdog.sh

# Install config file only if it doesn't exist to protect user settings
if [ ! -f /etc/gluetun-watchdog.conf ]; then
    echo "Installing default configuration to /etc/gluetun-watchdog.conf"
    cp gluetun-watchdog.conf.example /etc/gluetun-watchdog.conf
else
    echo "Existing /etc/gluetun-watchdog.conf found. Keeping existing configuration."
fi

# Install logrotate config
cp gluetun-watchdog.logrotate /etc/logrotate.d/gluetun-watchdog

# Install systemd files
cp gluetun-watchdog.service /etc/systemd/system/
cp gluetun-watchdog.timer /etc/systemd/system/

# Reload systemd and enable/restart the timer
systemctl daemon-reload
systemctl enable --now gluetun-watchdog.timer

echo "Installation/Update complete."
echo "Check status with: systemctl status gluetun-watchdog.timer"
