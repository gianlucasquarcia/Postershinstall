#!/usr/bin/env bash
set -euo pipefail

install_flatpak() {
    local entries_file="$1"
    local package=""
    local remotes=""
    local installed=""
    local missing_count=0

    [[ -s "$entries_file" ]] || return 0

    if ! command -v flatpak >/dev/null 2>&1; then
        log_warn "flatpak is unavailable; requested applications were skipped"
        skip_entries "Flatpak" "Flatpak application" "$entries_file" "flatpak is unavailable"
        return 0
    fi

    if ! installed="$(flatpak list --app --columns=application 2>/dev/null)"; then
        log_warn "Unable to inspect installed Flatpak applications"
        skip_entries Flatpak "Flatpak application" "$entries_file" "unable to inspect installed Flatpak applications"
        return 0
    fi

    while IFS= read -r package || [[ -n "$package" ]]; do
        [[ -n "$package" ]] || continue
        if ! grep -Fqx -- "$package" <<< "$installed"; then
            missing_count=$((missing_count + 1))
        fi
    done < "$entries_file"

    if [[ "$missing_count" -eq 0 ]]; then
        while IFS= read -r package || [[ -n "$package" ]]; do
            [[ -n "$package" ]] || continue
            log_already "Flatpak application is already installed: $package"
            recap_add ALREADY Flatpak "$package" "already installed"
        done < "$entries_file"
        return 0
    fi

    if ! remotes="$(flatpak remotes --user --columns=name 2>/dev/null)"; then
        log_warn "Unable to inspect Flatpak remotes; requested applications were skipped"
        skip_entries Flatpak "Flatpak application" "$entries_file" "unable to inspect Flatpak remotes"
        return 0
    fi
    if ! grep -Fqx flathub <<< "$remotes"; then
        if ! run_cmd flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo; then
            log_warn "Unable to add the Flathub remote; requested applications were skipped"
            skip_entries Flatpak "Flatpak application" "$entries_file" "unable to add the Flathub remote"
            return 0
        fi
    fi

    while IFS= read -r package || [[ -n "$package" ]]; do
        [[ -n "$package" ]] || continue
        if grep -Fqx -- "$package" <<< "$installed"; then
            log_already "Flatpak application is already installed: $package"
            recap_add ALREADY Flatpak "$package" "already installed"
            continue
        fi
        if ! run_cmd flatpak install --user -y --noninteractive flathub "$package"; then
            log_warn "Unable to install Flatpak application: $package"
            recap_add FAILED Flatpak "$package" "flatpak install failed (see log above)"
            continue
        fi
        if [[ "$DRY_RUN" != 1 ]]; then
            log_ok "Installed Flatpak application: $package"
            recap_add INSTALLED Flatpak "$package" "installed from flathub"
        else
            recap_add PLANNED Flatpak "$package" "would be installed from flathub"
        fi
    done < "$entries_file"
}
