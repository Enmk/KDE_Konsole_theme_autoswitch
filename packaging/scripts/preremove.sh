#!/bin/sh
# Disable the globally-enabled user service before the unit file is removed.
set -e
if command -v systemctl >/dev/null 2>&1; then
    systemctl --global disable konsole-theme-sync.service >/dev/null 2>&1 || true
fi
exit 0
