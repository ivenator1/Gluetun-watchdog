# Gluetun Watchdog

A sidecar watchdog service for Gluetun LXC containers to ensure network connectivity, interface stability, and correct port forwarding propagation to qBittorrent.

## Overview

This solution addresses common issues in Proxmox LXC environments where:
1.  The VXLAN interface fails to initialize correctly on boot.
2.  Gluetun connectivity is lost intermittently.
3.  qBittorrent loses its port-forwarded port configuration on reboot.

It uses a `systemd` timer-based approach to independently monitor health and trigger remediation without modifying the core Gluetun service.

## Installation

You can install or update the watchdog by running the provided install script from the repository:

```bash
sudo ./install.sh
```

This will automatically copy the files to the correct system directories and enable the timer.

Alternatively, you can manually copy and enable them:

1. **Copy files:**
   ```bash
   sudo cp gluetun-watchdog.sh /usr/local/bin/
   sudo chmod +x /usr/local/bin/gluetun-watchdog.sh
   sudo cp gluetun-watchdog.service /etc/systemd/system/
   sudo cp gluetun-watchdog.timer /etc/systemd/system/
   ```

2. **Enable and start the service:**
   ```bash
   sudo systemctl daemon-reload
   sudo systemctl enable --now gluetun-watchdog.timer
   ```

## Monitoring

You can check the status of the timer:

```bash
systemctl status gluetun-watchdog.timer
```

View the logs for remediation actions:

```bash
tail -f /var/log/gluetun-watchdog.log
```

## How it works

The `gluetun-watchdog.timer` runs `gluetun-watchdog.sh` every 5 minutes (and 2 minutes after boot). The script follows a tiered recovery approach:

1.  **Tier 1 (Interface):** Checks `eth1`. If down, reboots the LXC.
2.  **Tier 2 (Connectivity):** Checks connectivity to the target IP. If ping fails, restarts `gluetun` and triggers `sync-port.sh`.
3.  **Tier 3 (Port Sync):** If healthy, it ensures `sync-port.sh` is run to maintain correct qBittorrent port forwarding.
