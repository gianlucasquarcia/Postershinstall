#!/usr/bin/env bash
set -euo pipefail

discover_gnome() {
    local extensions=""

    if ! command -v gnome-extensions >/dev/null 2>&1; then
        log_warn "GNOME extension tool is unavailable; writing an empty extension manifest"
        return 0
    fi

    if ! extensions="$(gnome-extensions list --user 2>/dev/null)"; then
        log_warn "GNOME extension discovery failed; writing an empty extension manifest"
        return 0
    fi

    if [[ -n "$extensions" ]]; then
        printf '%s\n' "$extensions"
    fi
}
