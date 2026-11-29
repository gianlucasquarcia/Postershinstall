#!/usr/bin/env bash
set -euo pipefail

source "$SCRIPT_DIR/lib/discover_apt.sh"
source "$SCRIPT_DIR/lib/discover_flatpak.sh"
source "$SCRIPT_DIR/lib/discover_snap.sh"
source "$SCRIPT_DIR/lib/discover_gnome.sh"

discover_run() {
    local manifest_dir="$1"
    local temp_dir

    log_verbose "Collecting installed software selections"
    if [[ "$DRY_RUN" != 1 && -e "$manifest_dir" && ! -d "$manifest_dir" ]]; then
        log_error "Manifest path is not a directory: $manifest_dir"
        return 1
    fi

    if ! temp_dir="$(mktemp -d "${TMPDIR:-/tmp}/postershinstall-discover.XXXXXX")"; then
        log_error "Unable to create temporary discovery workspace"
        return 1
    fi

    if ! discover_apt "$INCLUDE_BASE_PACKAGES" > "$temp_dir/apt.list"; then
        rm -f -- "$temp_dir/apt.list"
        rmdir -- "$temp_dir"
        return 1
    fi
    if ! discover_apt_repos "$temp_dir/apt.list" > "$temp_dir/apt-repos.list"; then
        rm -f -- "$temp_dir/apt.list" "$temp_dir/apt-repos.list"
        rmdir -- "$temp_dir"
        return 1
    fi
    if ! discover_flatpak > "$temp_dir/flatpak.list"; then
        rm -f -- "$temp_dir/apt.list" "$temp_dir/apt-repos.list" "$temp_dir/flatpak.list"
        rmdir -- "$temp_dir"
        return 1
    fi
    if ! discover_snap "$temp_dir/snap-classic.list" > "$temp_dir/snap.list"; then
        rm -f -- "$temp_dir/apt.list" "$temp_dir/apt-repos.list" "$temp_dir/flatpak.list" \
            "$temp_dir/snap.list" "$temp_dir/snap-classic.list"
        rmdir -- "$temp_dir"
        return 1
    fi
    if ! discover_gnome > "$temp_dir/gnome-extensions.list"; then
        rm -f -- "$temp_dir/apt.list" "$temp_dir/apt-repos.list" "$temp_dir/flatpak.list" \
            "$temp_dir/snap.list" "$temp_dir/snap-classic.list" \
            "$temp_dir/gnome-extensions.list"
        rmdir -- "$temp_dir"
        return 1
    fi

    if ! write_manifest "$manifest_dir/apt.list" < "$temp_dir/apt.list" ||
        ! write_manifest "$manifest_dir/apt-repos.list" < "$temp_dir/apt-repos.list" ||
        ! write_manifest "$manifest_dir/flatpak.list" < "$temp_dir/flatpak.list" ||
        ! write_manifest "$manifest_dir/snap.list" < "$temp_dir/snap.list" ||
        ! write_manifest "$manifest_dir/snap-classic.list" < "$temp_dir/snap-classic.list" ||
        ! write_manifest "$manifest_dir/gnome-extensions.list" < "$temp_dir/gnome-extensions.list"; then
        rm -f -- "$temp_dir/apt.list" "$temp_dir/apt-repos.list" "$temp_dir/flatpak.list" \
            "$temp_dir/snap.list" "$temp_dir/snap-classic.list" \
            "$temp_dir/gnome-extensions.list"
        rmdir -- "$temp_dir"
        return 1
    fi

    rm -f -- "$temp_dir/apt.list" "$temp_dir/apt-repos.list" "$temp_dir/flatpak.list" \
        "$temp_dir/snap.list" "$temp_dir/snap-classic.list" \
        "$temp_dir/gnome-extensions.list"
    rmdir -- "$temp_dir"
    log_summary
}
