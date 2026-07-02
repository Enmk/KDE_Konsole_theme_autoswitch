#!/usr/bin/env bash
# uninstall.sh — remove a user-local konsole-theme-sync install. By default it
# leaves your config and installed profiles in place; pass --purge to remove
# them too.
set -euo pipefail

PROG=${0##*/}
PREFIX="${PREFIX:-$HOME/.local}"
PURGE=0

usage() {
    cat >&2 <<EOF
Usage: $PROG [options]

Options:
  --prefix DIR   Prefix binaries were installed under (default: \$HOME/.local)
  --purge        Also remove config and the example profiles/color schemes
  -h, --help     Show this help
EOF
}

while (( $# )); do
    case $1 in
        --prefix)   PREFIX=${2:?}; shift ;;
        --prefix=*) PREFIX=${1#*=} ;;
        --purge)    PURGE=1 ;;
        -h|--help)  usage; exit 0 ;;
        *) printf '%s: unknown option: %s\n' "$PROG" "$1" >&2; usage; exit 2 ;;
    esac
    shift
done

BIN="$PREFIX/bin"
UNIT_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/konsole"

log() { printf '  %s\n' "$*"; }
user_systemd_ok() { systemctl --user show-environment >/dev/null 2>&1; }

echo "Uninstalling konsole-theme-sync from $PREFIX"

if user_systemd_ok; then
    systemctl --user disable --now konsole-theme-sync.service 2>/dev/null || true
fi

rm -f "$BIN/konsole-set-profile" "$BIN/konsole-theme-sync" \
      "$UNIT_DIR/konsole-theme-sync.service"
log "removed binaries and unit"

if user_systemd_ok; then
    systemctl --user daemon-reload 2>/dev/null || true
fi

if (( PURGE )); then
    rm -f "$CONF_DIR/konsole-theme-sync.conf"
    log "removed config"
    # Only remove the example files we ship, never the user's own profiles.
    for base in "default dark.profile" "default light.profile" \
                "Breeze.colorscheme" "BlackOnWhite.colorscheme"; do
        [[ -e "$DATA_DIR/$base" ]] && rm -f "$DATA_DIR/$base" && log "removed profile: $base"
    done
else
    log "keeping config and profiles (use --purge to remove)"
fi

echo "Done."
