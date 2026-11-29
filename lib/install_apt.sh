#!/usr/bin/env bash
set -euo pipefail

source "$SCRIPT_DIR/lib/apt_repos.sh"

_apt_run() {
    if [[ "$EUID" -eq 0 ]]; then
        run_cmd "$@"
    else
        run_cmd sudo -n "$@"
    fi
}

# True only when apt-cache confirms the package has no candidate in any configured repository.
_apt_unavailable() {
    local candidate=""

    command -v apt-cache >/dev/null 2>&1 || return 1
    candidate="$(apt-cache policy "$1" 2>/dev/null | awk '/Candidate:/ { print $2; exit }')" || return 1
    [[ -z "$candidate" || "$candidate" == "(none)" ]]
}

install_apt() {
    local entries_file="$1"
    local skip_update="$2"
    local repos_file="${3:-}"
    local package=""
    local has_entries=0
    local repos_hint=""
    local add_hint="; use --add-repos to configure them"

    [[ "${ADD_REPOS:-0}" != 1 ]] || add_hint=""

    if [[ -n "$repos_file" && -s "$repos_file" ]]; then
        repos_hint="$(cut -d'|' -f1 "$repos_file" | paste -sd' ' -)"
    fi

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

    if [[ "${ADD_REPOS:-0}" == 1 ]]; then
        install_apt_repos "$repos_file" || return 1
        if [[ "$APT_REPOS_CHANGED" == 1 && "$skip_update" == 1 ]]; then
            log_warn "APT repositories were added but --skip-update is set; new packages may be unavailable"
        fi
    fi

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
            recap_add ALREADY APT "$package" "already installed"
            continue
        fi

        if ! _apt_run env DEBIAN_FRONTEND=noninteractive apt-get install -y "$package"; then
            if _apt_unavailable "$package"; then
                log_warn "APT package has no installation candidate on this system; skipping: $package${repos_hint:+ (source repositories recorded in apt-repos.list: $repos_hint${add_hint})}"
                recap_add SKIPPED APT "$package" "no installation candidate in the configured repositories"
                continue
            fi
            log_error "APT installation failed for required package: $package"
            recap_add FAILED APT "$package" "apt-get install failed; run aborted"
            return 1
        fi
        if [[ "$DRY_RUN" == 1 ]]; then
            recap_add PLANNED APT "$package" "would be installed"
            continue
        fi
        log_ok "Installed APT package: $package"
        recap_add INSTALLED APT "$package" "installed with apt-get"
    done < "$entries_file"
}
