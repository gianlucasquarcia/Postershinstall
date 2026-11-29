#!/usr/bin/env bash
set -euo pipefail

source "$SCRIPT_DIR/lib/install_apt.sh"
source "$SCRIPT_DIR/lib/install_flatpak.sh"
source "$SCRIPT_DIR/lib/install_snap.sh"
source "$SCRIPT_DIR/lib/install_gnome.sh"

_install_cleanup() {
    local directory="$1"
    local file=""
    for file in "$directory"/*; do
        [[ -f "$file" ]] && rm -f -- "$file"
    done
    rmdir -- "$directory"
}

_load_optional_manifest() {
    local source_file="$1"
    local target_file="$2"

    if [[ ! -e "$source_file" ]]; then
        : > "$target_file"
        return 0
    fi
    if [[ ! -f "$source_file" || ! -r "$source_file" ]]; then
        log_warn "Optional manifest is not a readable file: $source_file"
        : > "$target_file"
        return 0
    fi
    if ! read_manifest "$source_file" > "$target_file"; then
        log_warn "Unable to read optional manifest: $source_file"
        : > "$target_file"
    fi
}

install_run() {
    local manifest_dir="$1"
    local temp_dir
    local package=""
    local filtered_classic=""
    local strict_failure=0

    log_verbose "Loading requested selections from $manifest_dir"
    if [[ ! -d "$manifest_dir" || ! -r "$manifest_dir" ]]; then
        log_error "Required manifest directory is missing or unreadable: $manifest_dir"
        return 1
    fi
    if [[ ! -f "$manifest_dir/apt.list" || ! -r "$manifest_dir/apt.list" ]]; then
        log_error "Required APT manifest is missing or unreadable: $manifest_dir/apt.list"
        return 1
    fi

    if ! temp_dir="$(mktemp -d "${TMPDIR:-/tmp}/postershinstall-install.XXXXXX")"; then
        log_error "Unable to create temporary installation workspace"
        return 1
    fi
    if ! read_manifest "$manifest_dir/apt.list" > "$temp_dir/apt.list"; then
        _install_cleanup "$temp_dir"
        log_error "Unable to read required APT manifest: $manifest_dir/apt.list"
        return 1
    fi
    _load_optional_manifest "$manifest_dir/apt-repos.list" "$temp_dir/apt-repos.list"
    _load_optional_manifest "$manifest_dir/flatpak.list" "$temp_dir/flatpak.list"
    _load_optional_manifest "$manifest_dir/snap.list" "$temp_dir/snap.list"
    _load_optional_manifest "$manifest_dir/snap-classic.list" "$temp_dir/snap-classic.list"
    _load_optional_manifest "$manifest_dir/gnome-extensions.list" "$temp_dir/gnome-extensions.list"

    filtered_classic="$temp_dir/snap-classic.filtered"
    : > "$filtered_classic"
    while IFS= read -r package || [[ -n "$package" ]]; do
        [[ -n "$package" ]] || continue
        if grep -Fqx -- "$package" "$temp_dir/snap.list"; then
            printf '%s\n' "$package" >> "$filtered_classic"
        else
            log_warn "Ignoring classic-confinement metadata for an unlisted Snap package"
        fi
    done < "$temp_dir/snap-classic.list"

    if ! install_apt "$temp_dir/apt.list" "$SKIP_UPDATE" "$temp_dir/apt-repos.list"; then
        log_recap
        log_info "Run aborted after a critical APT failure; remaining items were not attempted."
        log_summary
        _install_cleanup "$temp_dir"
        return 1
    fi
    install_flatpak "$temp_dir/flatpak.list"
    install_snap "$temp_dir/snap.list" "$filtered_classic"
    install_gnome "$temp_dir/gnome-extensions.list"

    if [[ "$STRICT" == 1 && ( "$RUN_WARNED" -gt 0 || "$RUN_SKIPPED" -gt 0 || "$RUN_FAILED" -gt 0 ) ]]; then
        strict_failure=1
    fi

    log_recap
    log_summary
    _install_cleanup "$temp_dir"
    [[ "$strict_failure" == 0 ]]
}
