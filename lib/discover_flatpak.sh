#!/usr/bin/env bash
set -euo pipefail

discover_flatpak() {
    local applications=""

    if ! command -v flatpak >/dev/null 2>&1; then
        log_warn "flatpak is unavailable; writing an empty Flatpak manifest"
        return 0
    fi

    if ! applications="$(flatpak list --app --columns=application 2>/dev/null)"; then
        log_warn "flatpak application discovery failed; writing an empty Flatpak manifest"
        return 0
    fi

    if [[ -n "$applications" ]]; then
        printf '%s\n' "$applications"
    fi
}
