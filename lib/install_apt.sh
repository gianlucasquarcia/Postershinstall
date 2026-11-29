#!/usr/bin/env bash
set -euo pipefail

_apt_run() {
    if [[ "$EUID" -eq 0 ]]; then
        run_cmd "$@"
    else
        run_cmd sudo -n "$@"
    fi
}

install_apt() {
    local entries_file="$1"
    local skip_update="$2"
    local package=""
    local has_entries=0

    [[ -s "$entries_file" ]] || return 0

    if ! command -v apt-get >/dev/null 2>&1; then
        log_error "Required APT installer is missing: apt-get"
        return 1
    fi
    if ! command -v dpkg-query >/dev/null 2>&1; then
        log_error "Required APT state checker is missing: dpkg-query"
        return 1
    fi
    if [[ "$EUID" -ne 0 ]]; then
        if ! command -v sudo >/dev/null 2>&1 || ! sudo -n true >/dev/null 2>&1; then
            log_error "APT installation requires root or working non-interactive sudo privileges"
            return 1
        fi
    fi

    while IFS= read -r package || [[ -n "$package" ]]; do
        [[ -n "$package" ]] && has_entries=1
    done < "$entries_file"
    [[ "$has_entries" == 1 ]] || return 0

    if [[ "$skip_update" != 1 ]]; then
        if ! _apt_run apt-get update; then
            log_error "apt-get update failed; check network access and configured repositories"
            return 1
        fi
    fi

    while IFS= read -r package || [[ -n "$package" ]]; do
        [[ -n "$package" ]] || continue

        if dpkg-query -W -f='${Status}' "$package" 2>/dev/null | grep -qx 'install ok installed'; then
            log_already "APT package is already installed: $package"
            continue
        fi

        if ! _apt_run env DEBIAN_FRONTEND=noninteractive apt-get install -y "$package"; then
            log_error "APT installation failed for required package: $package"
            return 1
        fi
        if [[ "$DRY_RUN" == 1 ]]; then
            continue
        fi
        log_ok "Installed APT package: $package"
    done < "$entries_file"
}
