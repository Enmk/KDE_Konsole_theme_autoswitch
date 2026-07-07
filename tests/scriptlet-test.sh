#!/usr/bin/env bash
# Distro-independent check of the package maintainer scriptlets. The container
# base images ship no systemctl, so the enable/disable path is exercised here
# with a mock systemctl on PATH.
set -u
REPO=$(cd -- "$(dirname -- "$(readlink -f -- "$0")")/.." && pwd)
T=$(mktemp -d); LOG="$T/systemctl.log"; : > "$LOG"
cat > "$T/systemctl" <<EOF
#!/bin/sh
echo "\$*" >> "$LOG"
exit 0
EOF
chmod +x "$T/systemctl"

PATH="$T:$PATH" sh "$REPO/packaging/scripts/postinstall.sh"
PATH="$T:$PATH" sh "$REPO/packaging/scripts/preremove.sh"

fails=0
if grep -q -- "--global enable konsole-theme-sync.service" "$LOG"; then
    echo "  PASS postinstall runs 'systemctl --global enable'"
else
    echo "  FAIL postinstall did not enable"; fails=1
fi
if grep -q -- "--global disable konsole-theme-sync.service" "$LOG"; then
    echo "  PASS preremove runs 'systemctl --global disable'"
else
    echo "  FAIL preremove did not disable"; fails=1
fi
rm -rf "$T"
exit "$fails"
