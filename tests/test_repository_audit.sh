#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd -- "$ROOT"

needle='Poster'
needle+='shinstall'
needle_lower="${needle,,}"

paths_file="$(mktemp)"
error_file="$(mktemp)"
cleanup() {
    rm -f -- "$paths_file" "$error_file"
}
trap cleanup EXIT

if ! find . -name .git -prune -o -print0 >"$paths_file" 2>"$error_file"; then
    cat "$error_file" >&2
    printf 'Unable to enumerate all repository paths.\n' >&2
    exit 1
fi

failures=0
while IFS= read -r -d '' path; do
    if [[ "${path,,}" == *"$needle_lower"* ]]; then
        printf 'Retired identity found in path: %q\n' "$path" >&2
        ((failures += 1))
    fi

    [[ -f "$path" && ! -L "$path" ]] || continue
    if LC_ALL=C grep --binary-files=text --ignore-case --fixed-strings \
        -- "$needle" "$path" >/dev/null 2>"$error_file"; then
        printf 'Retired identity found in file: %q\n' "$path" >&2
        ((failures += 1))
    else
        grep_status=$?
        if ((grep_status != 1)); then
            printf 'Unable to read repository file: %q\n' "$path" >&2
            cat "$error_file" >&2
            ((failures += 1))
        fi
    fi
done <"$paths_file"

if ((failures > 0)); then
    printf 'Repository audit failed with %d issue(s).\n' "$failures" >&2
    exit 1
fi

printf 'Repository audit passed.\n'
