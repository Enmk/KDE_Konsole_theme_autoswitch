#!/usr/bin/env bash
# Runs inside a distro container: installs the package, verifies the file
# layout, checks script syntax, exercises konsole-set-profile against mocked
# KDE tools, then uninstalls. Usage: in-container.sh deb|rpm
set -u

TYPE=${1:?usage: in-container.sh deb|rpm}
REPO=/work
DIST=$REPO/dist
FAILS=0

green() { printf '\033[32m%s\033[0m' "$1"; }
red()   { printf '\033[31m%s\033[0m' "$1"; }
pass()  { printf '  %s %s\n' "$(green PASS)" "$1"; }
fail()  { printf '  %s %s\n' "$(red FAIL)" "$1"; FAILS=$((FAILS + 1)); }
check() { if eval "$2"; then pass "$1"; else fail "$1"; fi; }
soft()  { if eval "$2"; then printf '  %s %s\n' "$(green 'ok ')" "$1"; \
          else printf '  ~~  %s (skipped/na)\n' "$1"; fi; }

PRETTY_NAME=unknown
# shellcheck disable=SC1091
. /etc/os-release 2>/dev/null || true
echo "==== $PRETTY_NAME ($TYPE) ===="

echo "-- install --"
case $TYPE in
    deb) dpkg -i "$DIST"/*.deb ;;
    rpm) rpm -i "$DIST"/*.noarch.rpm ;;
    *)   echo "unknown type: $TYPE"; exit 2 ;;
esac || { echo "PACKAGE INSTALL FAILED"; exit 2; }

echo "-- file layout --"
check "konsole-set-profile installed & executable" '[ -x /usr/bin/konsole-set-profile ]'
check "konsole-theme-sync installed & executable"  '[ -x /usr/bin/konsole-theme-sync ]'
check "systemd user unit installed"                '[ -f /usr/lib/systemd/user/konsole-theme-sync.service ]'
check "config shipped to /etc/xdg"                 '[ -f /etc/xdg/konsole-theme-sync.conf ]'
check "profile with space in name installed"       '[ -f "/usr/share/konsole/default dark.profile" ]'
check "color scheme installed"                     '[ -f /usr/share/konsole/Breeze.colorscheme ]'

echo "-- script syntax --"
check "konsole-set-profile parses" 'bash -n /usr/bin/konsole-set-profile'
check "konsole-theme-sync parses"  'bash -n /usr/bin/konsole-theme-sync'

echo "-- functional (mocked qdbus6 + kwriteconfig6) --"
BIND=$(mktemp -d)
cp "$REPO/tests/mocks/qdbus6" "$REPO/tests/mocks/kwriteconfig6" "$BIND/"
chmod +x "$BIND"/qdbus6 "$BIND"/kwriteconfig6
MOCK_CALL_LOG=$(mktemp); export MOCK_CALL_LOG
PATH="$BIND:$PATH" konsole-set-profile 'default dark' || true
grep_log() { grep -q "$1" "$MOCK_CALL_LOG"; }
if grep_log "DefaultProfile default dark.profile"; then \
   pass "persisted default (kwriteconfig DefaultProfile)"; else \
   fail "persisted default (kwriteconfig DefaultProfile)"; fi
if grep_log "/Windows/1 setDefaultProfile default dark"; then \
   pass "live default set on running window (setDefaultProfile)"; else \
   fail "live default set on running window (setDefaultProfile)"; fi
if grep_log "/Sessions/1 setProfile default dark"; then \
   pass "open session switched (setProfile)"; else \
   fail "open session switched (setProfile)"; fi

echo "-- systemd global-enable (informational) --"
if command -v systemctl >/dev/null 2>&1; then
    soft "unit globally enabled by postinstall" \
         '[ -L /etc/systemd/user/graphical-session.target.wants/konsole-theme-sync.service ]'
else
    echo "  ~~  no systemctl in image; postinstall no-ops by design"
fi

echo "-- uninstall --"
case $TYPE in
    deb) dpkg -r konsole-theme-sync ;;
    rpm) rpm -e konsole-theme-sync ;;
esac
check "binaries removed on uninstall" '[ ! -e /usr/bin/konsole-set-profile ]'
check "unit removed on uninstall"     '[ ! -e /usr/lib/systemd/user/konsole-theme-sync.service ]'

echo
if [ "$FAILS" -eq 0 ]; then
    echo "RESULT: ALL PASS ($PRETTY_NAME)"
else
    echo "RESULT: $FAILS FAILURE(S) ($PRETTY_NAME)"; exit 1
fi
