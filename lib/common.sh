#!/usr/bin/env bash
set -euo pipefail

: "${DRY_RUN:=0}"
: "${VERBOSE:=0}"
: "${NO_COLOR:=0}"
: "${STRICT:=0}"
: "${RUN_COMPLETED:=0}"
: "${RUN_ALREADY:=0}"
: "${RUN_SKIPPED:=0}"
: "${RUN_WARNED:=0}"
: "${RUN_FAILED:=0}"
: "${RUN_PLANNED:=0}"

RECAP_ITEMS=()

# recap_add STATUS ECOSYSTEM ITEM REASON
recap_add() {
    RECAP_ITEMS+=("$1"$'\t'"$2"$'\t'"$3"$'\t'"$4")
}

# Log a per-item skip and record it for the recap.
skip_entries() {
    local ecosystem="$1"
    local label="$2"
    local entries_file="$3"
    local reason="$4"
    local item=""

    while IFS= read -r item || [[ -n "$item" ]]; do
        [[ -n "$item" ]] || continue
        log_skip "$label skipped: $item"
        recap_add SKIPPED "$ecosystem" "$item" "$reason"
    done < "$entries_file"
}

log_recap() {
    local status=""
    local title=""
    local count=0
    local row="" row_status="" ecosystem="" item="" reason=""

    ((${#RECAP_ITEMS[@]} > 0)) || return 0
    log_info "Recap of requested items:"
    for status in INSTALLED PLANNED FAILED SKIPPED ALREADY; do
        case "$status" in
            INSTALLED) title="Installed / enabled" ;;
            PLANNED) title="Planned (dry-run)" ;;
            FAILED) title="Failed" ;;
            SKIPPED) title="Skipped" ;;
            ALREADY) title="Already present" ;;
        esac
        count=0
        for row in "${RECAP_ITEMS[@]}"; do
            IFS=$'\t' read -r row_status ecosystem item reason <<< "$row"
            [[ "$row_status" == "$status" ]] && count=$((count + 1))
        done
        ((count > 0)) || continue
        log_info "  $title ($count):"
        for row in "${RECAP_ITEMS[@]}"; do
            IFS=$'\t' read -r row_status ecosystem item reason <<< "$row"
            [[ "$row_status" == "$status" ]] || continue
            log_info "    [$ecosystem] $item - $reason"
        done
    done
}

_timestamp() {
    date '+%Y-%m-%dT%H:%M:%S%z'
}

_log_stdout() {
    local level="$1"
    local status="$2"
    shift 2
    printf '%s %s%s %s\n' "$(_timestamp)" "$level" "$status" "$*" >&1
}

_log_stderr() {
    local level="$1"
    local status="$2"
    shift 2
    printf '%s %s%s %s\n' "$(_timestamp)" "$level" "$status" "$*" >&2
}

log_info() {
    _log_stdout INFO "" "$@"
}

log_plan() {
    RUN_PLANNED=$((RUN_PLANNED + 1))
    log_info "[DRY-RUN] $*"
}

log_summary() {
    log_info "Summary: completed=$RUN_COMPLETED already=$RUN_ALREADY planned=$RUN_PLANNED skipped=$RUN_SKIPPED warned=$RUN_WARNED failed=$RUN_FAILED"
}

log_verbose() {
    if [[ "$VERBOSE" == 1 ]]; then
        _log_stdout INFO "[VERBOSE]" "$@"
    fi
}

log_ok() {
    RUN_COMPLETED=$((RUN_COMPLETED + 1))
    _log_stdout OK " [OK]" "$@"
}

log_already() {
    RUN_ALREADY=$((RUN_ALREADY + 1))
    _log_stdout INFO " [SKIP]" "$@"
}

log_skip() {
    RUN_SKIPPED=$((RUN_SKIPPED + 1))
    _log_stdout INFO " [SKIP]" "$@"
}

log_warn() {
    RUN_WARNED=$((RUN_WARNED + 1))
    _log_stderr WARN " [WARN]" "$@"
}

log_error() {
    RUN_FAILED=$((RUN_FAILED + 1))
    _log_stderr ERROR " [ERR]" "$@"
}

run_cmd() {
    local rendered=""
    local command_status=0

    if (($# == 0)); then
        log_error "run_cmd requires a command"
        return 2
    fi

    printf -v rendered '%q ' "$@"
    rendered="${rendered% }"
    if [[ "$DRY_RUN" == 1 ]]; then
        log_plan "Would run: $rendered"
        return 0
    fi

    log_info "Executing command: $rendered"
    if "$@"; then
        log_info "Command completed: $rendered"
        return 0
    else
        command_status=$?
        log_info "Command exited with status $command_status: $rendered"
        return "$command_status"
    fi
}
