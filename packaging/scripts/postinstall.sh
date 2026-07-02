#!/bin/sh
# Enable the user service for all users' graphical sessions. --global just
# manages symlinks under /etc/systemd/user, so it works without a running
# systemd (e.g. in a build container). Best-effort.
set -e
if command -v systemctl >/dev/null 2>&1; then
    systemctl --global enable konsole-theme-sync.service >/dev/null 2>&1 || true
fi
exit 0
