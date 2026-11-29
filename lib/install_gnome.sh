#!/usr/bin/env bash
set -euo pipefail

install_gnome() {
    local entries_file="$1"
    local package=""
    local installed=""
    local enabled=""
    local response=""
    local session_uid=""
    local session_desktop="${XDG_CURRENT_DESKTOP:-}"

    [[ -s "$entries_file" ]] || return 0

    if [[ "$session_desktop" != *GNOME* || -z "${DBUS_SESSION_BUS_ADDRESS:-}" ]]; then
        log_warn "No active GNOME desktop session is available; extension requests were skipped"
        skip_entries "GNOME" "GNOME extension" "$entries_file" "No active GNOME desktop session is available"
        return 0
    fi

    if [[ -z "${XDG_RUNTIME_DIR:-}" || ! -d "$XDG_RUNTIME_DIR" ]]; then
        log_warn "Unable to verify the active GNOME session user; extension requests were skipped"
        skip_entries "GNOME" "GNOME extension" "$entries_file" "Unable to verify the active GNOME session user"
        return 0
    fi
    if ! session_uid="$(stat -c '%u' -- "$XDG_RUNTIME_DIR" 2>/dev/null)" ||
        [[ ! "$session_uid" =~ ^[0-9]+$ ]]; then
        log_warn "Unable to verify the active GNOME session user; extension requests were skipped"
        skip_entries "GNOME" "GNOME extension" "$entries_file" "Unable to verify the active GNOME session user"
        return 0
    fi
    if [[ "$session_uid" != "$EUID" ]]; then
        log_warn "Invoking user does not match the active GNOME session user; extension requests were skipped"
        skip_entries "GNOME" "GNOME extension" "$entries_file" "Invoking user does not match the active GNOME session user"
        return 0
    fi

    if ! command -v gnome-extensions >/dev/null 2>&1; then
        log_warn "gnome-extensions is unavailable; extension requests were skipped"
        skip_entries "GNOME" "GNOME extension" "$entries_file" "gnome-extensions is unavailable"
        return 0
    fi
    if ! command -v gdbus >/dev/null 2>&1; then
        log_warn "gdbus is unavailable; remote GNOME extensions cannot be installed"
    fi

    if ! installed="$(gnome-extensions list --user 2>/dev/null)"; then
        log_warn "Unable to inspect installed GNOME extensions"
        skip_entries GNOME "GNOME extension" "$entries_file" "unable to inspect installed GNOME extensions"
        return 0
    fi
    if ! enabled="$(gnome-extensions list --enabled --user 2>/dev/null)"; then
        log_warn "Unable to inspect enabled GNOME extensions"
        skip_entries GNOME "GNOME extension" "$entries_file" "unable to inspect enabled GNOME extensions"
        return 0
    fi

    while IFS= read -r package || [[ -n "$package" ]]; do
        [[ -n "$package" ]] || continue

        if grep -Fqx -- "$package" <<< "$enabled"; then
            log_already "GNOME extension is already enabled: $package"
            recap_add ALREADY GNOME "$package" "already enabled"
            continue
        fi

        if ! grep -Fqx -- "$package" <<< "$installed"; then
            if ! command -v gdbus >/dev/null 2>&1; then
                log_warn "Unable to install GNOME extension without gdbus: $package"
                recap_add FAILED GNOME "$package" "gdbus is unavailable"
                continue
            fi
            if [[ "$DRY_RUN" == 1 ]]; then
                log_plan "Would request GNOME Shell to install extension: $package"
                log_plan "Would enable GNOME extension: $package"
                recap_add PLANNED GNOME "$package" "would be installed and enabled"
                continue
            fi
            log_info "Requesting GNOME Shell to install extension: $package"
            if ! response="$(gdbus call --session \
                --dest org.gnome.Shell \
                --object-path /org/gnome/Shell/Extensions \
                --method org.gnome.Shell.Extensions.InstallRemoteExtension \
                "$package" 2>/dev/null)"; then
                log_warn "GNOME Shell could not install extension: $package"
                recap_add FAILED GNOME "$package" "GNOME Shell could not install the extension"
                continue
            fi
            if [[ "$response" != *successful* ]]; then
                log_warn "GNOME Shell did not confirm extension installation: $package"
                recap_add FAILED GNOME "$package" "GNOME Shell did not confirm the installation (confirmation dialog declined?)"
                continue
            fi
            log_ok "Installed GNOME extension: $package"
            recap_add INSTALLED GNOME "$package" "installed via GNOME Shell"
        elif [[ "$DRY_RUN" == 1 ]]; then
            log_plan "Would enable GNOME extension: $package"
            recap_add PLANNED GNOME "$package" "would be enabled"
            continue
        fi

        if ! run_cmd gnome-extensions enable "$package"; then
            log_warn "Unable to enable GNOME extension: $package"
            recap_add FAILED GNOME "$package" "gnome-extensions enable failed"
            continue
        fi
        if [[ "$DRY_RUN" != 1 ]]; then
            log_ok "Enabled GNOME extension: $package"
            recap_add INSTALLED GNOME "$package" "enabled"
        fi
    done < "$entries_file"
}
