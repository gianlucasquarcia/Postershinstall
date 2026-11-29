#!/usr/bin/env bash
set -euo pipefail

source "$SCRIPT_DIR/lib/apt_repos.sh"

# Kernel, bootloader and driver packages are tied to the source machine's hardware.
_apt_is_machine_specific() {
    case "$1" in
        linux-image-*|linux-headers-*|linux-modules-*|linux-generic*|linux-tools-*|\
        grub-*|shim-signed|nvidia-*|libnvidia-*|xserver-xorg-video-nvidia-*)
            return 0 ;;
    esac
    return 1
}

# Print full definitions of the third-party repositories (non-Ubuntu/Debian) providing each package.
discover_apt_repos() {
    local packages_file="$1"
    local package=""
    local urls_file=""

    command -v apt-cache >/dev/null 2>&1 || return 0
    urls_file="$(mktemp "${TMPDIR:-/tmp}/postershinstall-apt-urls.XXXXXX")"
    _apt_origin_urls "$packages_file" | LC_ALL=C sort -u > "$urls_file"
    _apt_repo_entries "$urls_file"
    rm -f -- "$urls_file"
}

_apt_origin_urls() {
    local packages_file="$1"
    local package=""

    while IFS= read -r package || [[ -n "$package" ]]; do
        [[ -n "$package" ]] || continue
        { apt-cache policy "$package" 2>/dev/null || true; } | awk '
            /\*\*\*/ { seen = 1; next }
            seen && $1 ~ /^[0-9]+$/ && $2 ~ /^https?:\/\// {
                if ($2 !~ /(ubuntu|debian)\.(com|org)(\/|$)/) print $2
                exit
            }
            seen && $1 !~ /^[0-9]+$/ { exit }'
    done < "$packages_file"
}

discover_apt() {
    local include_base="${1:-0}"
    local manual_file
    local package=""
    local details=""
    local status=""
    local essential=""
    local priority=""
    local line_number=0

    if ! command -v apt-mark >/dev/null 2>&1; then
        log_error "Required APT discovery tool is missing: apt-mark"
        return 1
    fi
    if ! command -v dpkg-query >/dev/null 2>&1; then
        log_error "Required APT discovery tool is missing: dpkg-query"
        return 1
    fi

    manual_file="$(mktemp "${TMPDIR:-/tmp}/postershinstall-apt-manual.XXXXXX")"
    if ! apt-mark showmanual > "$manual_file"; then
        rm -f -- "$manual_file"
        log_error "apt-mark showmanual failed"
        return 1
    fi

    while IFS= read -r package || [[ -n "$package" ]]; do
        line_number=$((line_number + 1))
        [[ -n "$package" ]] || continue

        if ! details="$(dpkg-query -W -f='${db:Status-Status}\t${Essential}\t${Priority}\n' "$package" 2>/dev/null)"; then
            log_warn "Unable to inspect manually selected APT package at line $line_number"
            continue
        fi

        IFS=$'\t' read -r status essential priority <<< "$details"
        if [[ "$status" != installed ]]; then
            log_warn "Skipping APT selection not currently installed at line $line_number"
            continue
        fi

        if [[ "$include_base" != 1 && ( "$essential" == yes || "$priority" == required || "$priority" == important ) ]]; then
            continue
        fi

        if [[ "$include_base" != 1 ]] && _apt_is_machine_specific "$package"; then
            continue
        fi

        printf '%s\n' "$package"
    done < "$manual_file"

    rm -f -- "$manual_file"
}
