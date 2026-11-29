#!/usr/bin/env bash
set -euo pipefail

discover_snap() {
    local classic_file="$1"
    local snap_output=""

    : > "$classic_file"
    if ! command -v snap >/dev/null 2>&1; then
        log_warn "Snap is unavailable; writing empty Snap manifests"
        return 0
    fi

    if ! snap_output="$(LC_ALL=C snap list 2>/dev/null)"; then
        log_warn "Snap discovery failed; writing empty Snap manifests"
        return 0
    fi

    printf '%s\n' "$snap_output" |
        awk -v classic_file="$classic_file" '
            NR == 1 { next }
            {
                name = $1
                notes = $NF
                if (name == "bare" || name == "snapd" || name == "core" ||
                    name ~ /^core[0-9]+$/ || name ~ /^gnome-/ ||
                    name == "gtk-common-themes") {
                    next
                }
                print name
                if (notes ~ /classic/) {
                    print name >> classic_file
                }
            }
        '
}
