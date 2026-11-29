#!/usr/bin/env bash
set -euo pipefail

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

        printf '%s\n' "$package"
    done < "$manual_file"

    rm -f -- "$manual_file"
}
