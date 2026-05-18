#!/bin/bash

# Ensure script is run as root
if [ "$EUID" -ne 0 ]; then
  echo "Please run as root (use sudo)"
  exit
fi

echo "Installing/Updating Gluetun Watchdog..."

# Copy files to system directories
cp gluetun-watchdog.sh /usr/local/bin/
chmod +x /usr/local/bin/gluetun-watchdog.sh

cp gluetun-watchdog.service /etc/systemd/system/
cp gluetun-watchdog.timer /etc/systemd/system/

# Reload systemd and enable/restart the timer
systemctl daemon-reload
systemctl enable --now gluetun-watchdog.timer

echo "Installation/Update complete."
echo "Check status with: systemctl status gluetun-watchdog.timer"
