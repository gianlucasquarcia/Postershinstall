#!/usr/bin/env bash
set -euo pipefail

install_snap() {
    local entries_file="$1"
    local classic_file="$2"
    local package=""
    local has_classic=0

    [[ -s "$entries_file" ]] || return 0

    if ! command -v snap >/dev/null 2>&1; then
        log_warn "snap is unavailable; requested packages were skipped"
        while IFS= read -r package || [[ -n "$package" ]]; do
            [[ -n "$package" ]] && log_skip "Snap package skipped: $package"
        done < "$entries_file"
        return 0
    fi

    if ! snap list >/dev/null 2>&1; then
        log_warn "snapd is unavailable; requested packages were skipped"
        while IFS= read -r package || [[ -n "$package" ]]; do
            [[ -n "$package" ]] && log_skip "Snap package skipped: $package"
        done < "$entries_file"
        return 0
    fi

    while IFS= read -r package || [[ -n "$package" ]]; do
        [[ -n "$package" ]] || continue

        if snap list "$package" >/dev/null 2>&1; then
            log_already "Snap package is already installed: $package"
            continue
        fi

        if [[ -r "$classic_file" ]] && grep -Fqx -- "$package" "$classic_file"; then
            has_classic=1
        else
            has_classic=0
        fi
        if [[ "$has_classic" == 1 ]]; then
            if ! run_cmd snap install --classic "$package"; then
                log_warn "Unable to install Snap package: $package"
                continue
            fi
        elif ! run_cmd snap install "$package"; then
            log_warn "Unable to install Snap package: $package"
            continue
        fi
        if [[ "$DRY_RUN" != 1 ]]; then
            log_ok "Installed Snap package: $package"
        fi
    done < "$entries_file"
}
