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
        skip_entries "Snap" "Snap package" "$entries_file" "snap is unavailable"
        return 0
    fi

    if ! snap list >/dev/null 2>&1; then
        log_warn "snapd is unavailable; requested packages were skipped"
        skip_entries "Snap" "Snap package" "$entries_file" "snapd is unavailable"
        return 0
    fi

    while IFS= read -r package || [[ -n "$package" ]]; do
        [[ -n "$package" ]] || continue

        if snap list "$package" >/dev/null 2>&1; then
            log_already "Snap package is already installed: $package"
            recap_add ALREADY Snap "$package" "already installed"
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
                recap_add FAILED Snap "$package" "snap install --classic failed (see log above)"
                continue
            fi
        elif ! run_cmd snap install "$package"; then
            log_warn "Unable to install Snap package: $package"
            recap_add FAILED Snap "$package" "snap install failed (see log above)"
            continue
        fi
        if [[ "$DRY_RUN" != 1 ]]; then
            log_ok "Installed Snap package: $package"
            recap_add INSTALLED Snap "$package" "installed with snap"
        else
            recap_add PLANNED Snap "$package" "would be installed with snap"
        fi
    done < "$entries_file"
}
