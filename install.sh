#!/usr/bin/env bash
# install.sh — user-local install of konsole-theme-sync into ~/.local (and
# ~/.config). Rewrites the systemd unit's ExecStart to the chosen prefix,
# installs example config/profiles only if absent, retires the legacy
# path-watcher generation, and enables the user service.
set -euo pipefail

PROG=${0##*/}
SRC=$(cd -- "$(dirname -- "$(readlink -f -- "$0")")" && pwd)

PREFIX="${PREFIX:-$HOME/.local}"
ENABLE=1

usage() {
    cat >&2 <<EOF
Usage: $PROG [options]

Options:
  --prefix DIR   Install binaries under DIR/bin (default: \$HOME/.local)
  --no-enable    Do not enable/start the systemd user service
  -h, --help     Show this help
EOF
}

while (( $# )); do
    case $1 in
        --prefix)   PREFIX=${2:?}; shift ;;
        --prefix=*) PREFIX=${1#*=} ;;
        --no-enable) ENABLE=0 ;;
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

# Is a usable per-user systemd instance reachable? (Not the case in containers.)
user_systemd_ok() { systemctl --user show-environment >/dev/null 2>&1; }

echo "Installing konsole-theme-sync -> $PREFIX"

# --- binaries --------------------------------------------------------------
install -Dm755 "$SRC/bin/konsole-set-profile" "$BIN/konsole-set-profile"
install -Dm755 "$SRC/bin/konsole-theme-sync"  "$BIN/konsole-theme-sync"
log "binaries -> $BIN"

# --- systemd user unit (ExecStart rewritten to this prefix) ----------------
mkdir -p "$UNIT_DIR"
sed "s|^ExecStart=.*|ExecStart=$BIN/konsole-theme-sync|" \
    "$SRC/systemd/konsole-theme-sync.service" > "$UNIT_DIR/konsole-theme-sync.service"
log "unit -> $UNIT_DIR/konsole-theme-sync.service"

# --- config (keep existing) ------------------------------------------------
if [[ -f "$CONF_DIR/konsole-theme-sync.conf" ]]; then
    log "config exists, keeping: $CONF_DIR/konsole-theme-sync.conf"
else
    install -Dm644 "$SRC/config/konsole-theme-sync.conf" "$CONF_DIR/konsole-theme-sync.conf"
    log "config -> $CONF_DIR/konsole-theme-sync.conf"
fi

# --- example profiles / color schemes (keep existing) ----------------------
mkdir -p "$DATA_DIR"
shopt -s nullglob
for f in "$SRC"/profiles/*.profile "$SRC"/profiles/*.colorscheme; do
    base=${f##*/}
    if [[ -e "$DATA_DIR/$base" ]]; then
        log "profile exists, keeping: $base"
    else
        install -Dm644 "$f" "$DATA_DIR/$base"
        log "profile -> $DATA_DIR/$base"
    fi
done
shopt -u nullglob

# --- retire the legacy kdeglobals path-watcher generation ------------------
if user_systemd_ok; then
    systemctl --user disable --now sync-konsole-theme.path sync-konsole-theme.service 2>/dev/null || true
fi
for legacy in "$UNIT_DIR/sync-konsole-theme.path" "$UNIT_DIR/sync-konsole-theme.service" "$BIN/sync-konsole-theme"; do
    if [[ -e $legacy ]]; then rm -f "$legacy" && log "retired legacy: $legacy"; fi
done

# --- enable service --------------------------------------------------------
if (( ENABLE )) && user_systemd_ok; then
    systemctl --user daemon-reload
    systemctl --user enable --now konsole-theme-sync.service
    log "service enabled and started"
elif (( ENABLE )); then
    log "no user systemd session detected; enable later with:"
    log "  systemctl --user enable --now konsole-theme-sync.service"
fi

echo "Done. Edit $CONF_DIR/konsole-theme-sync.conf to set your profile names."
