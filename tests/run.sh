#!/usr/bin/env bash
# Build the packages (if needed) and run the install/verify suite in a matrix
# of distro containers. Override the matrix by passing "image|type" args, e.g.
#   tests/run.sh 'ubuntu:24.04|deb' 'fedora:41|rpm'
set -euo pipefail

REPO=$(cd -- "$(dirname -- "$(readlink -f -- "$0")")/.." && pwd)
cd "$REPO"

if ! ls dist/*.deb >/dev/null 2>&1 || ! ls dist/*.noarch.rpm >/dev/null 2>&1; then
    echo "== building packages =="
    make deb rpm
fi

MATRIX=(
    "ubuntu:24.04|deb"
    "debian:12|deb"
    "fedora:41|rpm"
    "opensuse/leap:15.6|rpm"
)
(( $# )) && MATRIX=("$@")

declare -a RESULTS
overall=0

echo "== maintainer scriptlets (host, mock systemctl) =="
if tests/scriptlet-test.sh; then
    RESULTS+=("PASS  scriptlets (postinstall/preremove)")
else
    RESULTS+=("FAIL  scriptlets (postinstall/preremove)"); overall=1
fi
echo
for entry in "${MATRIX[@]}"; do
    image=${entry%%|*}; type=${entry##*|}
    echo "############################################################"
    echo "# $image ($type)"
    echo "############################################################"
    if docker run --rm -v "$REPO:/work:ro" "$image" bash /work/tests/in-container.sh "$type"; then
        RESULTS+=("$(printf 'PASS  %s' "$image")")
    else
        RESULTS+=("$(printf 'FAIL  %s' "$image")"); overall=1
    fi
    echo
done

echo "=========================== SUMMARY ==========================="
printf '  %s\n' "${RESULTS[@]}"
exit "$overall"
