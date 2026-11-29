#!/usr/bin/env bash
set -euo pipefail

# apt-repos.list entry format (one repository per line, no whitespace):
#   <uri>|<suites,comma-separated>|<components,comma-separated>|<gpg|asc>|<base64 keyring>

: "${APT_SOURCES_DIR:=/etc/apt/sources.list.d}"
: "${APT_KEYRINGS_DIR:=/etc/apt/keyrings}"

# Print "uri<TAB>suites<TAB>components<TAB>signed-by-path" for every enabled deb source.
_apt_source_definitions() {
    local exclude_own="${1:-0}"
    local file=""

    for file in "$APT_SOURCES_DIR"/*.sources "$APT_SOURCES_DIR"/*.list; do
        [[ -f "$file" && -r "$file" ]] || continue
        [[ "$exclude_own" == 1 && "${file##*/}" == postershinstall-* ]] && continue
        case "$file" in
            *.sources)
                awk '
                    function flush() {
                        if (types ~ /(^| )deb( |$)/ && uris != "" && enabled != "no") {
                            n = split(uris, u, " ")
                            for (i = 1; i <= n; i++)
                                printf "%s\t%s\t%s\t%s\n", u[i], suites, comps, signed
                        }
                        types = uris = suites = comps = signed = ""; enabled = "yes"
                    }
                    BEGIN { enabled = "yes" }
                    /^[[:space:]]*$/ { flush(); next }
                    /^[[:space:]]*#/ { next }
                    /^Types:/      { sub(/^Types:[[:space:]]*/, ""); types = $0 }
                    /^URIs:/       { sub(/^URIs:[[:space:]]*/, ""); uris = $0 }
                    /^Suites:/     { sub(/^Suites:[[:space:]]*/, ""); suites = $0 }
                    /^Components:/ { sub(/^Components:[[:space:]]*/, ""); comps = $0 }
                    /^Enabled:/    { sub(/^Enabled:[[:space:]]*/, ""); enabled = tolower($0) }
                    /^Signed-By:/  { sub(/^Signed-By:[[:space:]]*/, ""); if ($0 ~ /^\//) signed = $0 }
                    END { flush() }
                ' "$file"
                ;;
            *.list)
                awk '
                    /^[[:space:]]*deb[[:space:]]/ {
                        signed = ""; i = 2
                        if ($2 ~ /^\[/) {
                            opts = $2; i = 3
                            while (opts !~ /\]/ && i <= NF) opts = opts " " $(i++)
                            if (match(opts, /signed-by=[^] ]+/)) signed = substr(opts, RSTART + 10, RLENGTH - 10)
                        }
                        uri = $i; suite = $(i + 1); comps = ""
                        for (j = i + 2; j <= NF; j++) comps = comps (comps == "" ? "" : " ") $j
                        printf "%s\t%s\t%s\t%s\n", uri, suite, comps, signed
                    }
                ' "$file"
                ;;
        esac
    done
}

# Emit manifest entries for the third-party repositories at the given URLs.
_apt_repo_entries() {
    local urls_file="$1"
    local url=""
    local uri=""
    local suites=""
    local comps=""
    local signed=""
    local ext=""
    local key=""
    local found=0

    while IFS= read -r url || [[ -n "$url" ]]; do
        [[ -n "$url" ]] || continue
        found=0
        while IFS=$'\t' read -r uri suites comps signed; do
            [[ "${uri%/}" == "${url%/}" ]] || continue
            found=1
            if [[ -z "$signed" || ! -r "$signed" ]]; then
                log_warn "Not recording APT repository without a readable signing key: $url"
                break
            fi
            case "$signed" in
                *.asc) ext=asc ;;
                *) ext=gpg ;;
            esac
            key="$(base64 -w0 < "$signed")"
            printf '%s|%s|%s|%s|%s\n' "${uri%/}" "${suites// /,}" "${comps// /,}" "$ext" "$key"
            break
        done < <(_apt_source_definitions)
        if [[ "$found" == 0 ]]; then
            log_warn "No APT source definition found for repository: $url"
        fi
    done < "$urls_file"
}

# Adding a second definition with a different Signed-By makes APT fail with a conflict.
_apt_repo_defined_elsewhere() {
    local wanted="${1%/}"
    local uri="" rest=""

    while IFS=$'\t' read -r uri rest; do
        [[ "${uri%/}" == "$wanted" ]] && return 0
    done < <(_apt_source_definitions 1)
    return 1
}

# Add the third-party repositories in $1. Sets APT_REPOS_CHANGED=1 when sources change.
install_apt_repos() {
    local repos_file="$1"
    local uri="" suites="" comps="" ext="" key=""
    local slug="" key_path="" source_path="" tmp_dir="" fingerprint=""

    APT_REPOS_CHANGED=0
    [[ -s "$repos_file" ]] || return 0

    while IFS='|' read -r uri suites comps ext key || [[ -n "$uri" ]]; do
        if [[ ! "$uri" =~ ^https?://[A-Za-z0-9./_~:+-]+$ ||
            ! "$suites" =~ ^[A-Za-z0-9._/,-]+$ ||
            ! "$comps" =~ ^[A-Za-z0-9._,-]+$ ||
            ! "$ext" =~ ^(gpg|asc)$ ||
            ! "$key" =~ ^[A-Za-z0-9+/=]+$ ]]; then
            log_warn "Skipping malformed APT repository entry in apt-repos.list: ${uri:-<empty>}"
            continue
        fi

        slug="$(printf '%s' "${uri#*://}" | tr -c 'A-Za-z0-9\n' '-' | sed 's/-*$//')"
        key_path="$APT_KEYRINGS_DIR/postershinstall-$slug.$ext"
        source_path="$APT_SOURCES_DIR/postershinstall-$slug.sources"

        if _apt_repo_defined_elsewhere "$uri"; then
            log_already "APT repository is already configured by another source file: $uri"
            continue
        fi

        tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/postershinstall-repo.XXXXXX")"
        if ! printf '%s' "$key" | base64 -d > "$tmp_dir/key" 2>/dev/null || [[ ! -s "$tmp_dir/key" ]]; then
            rm -f -- "$tmp_dir/key"; rmdir -- "$tmp_dir"
            log_warn "Skipping APT repository with an undecodable signing key: $uri"
            continue
        fi
        printf 'Types: deb\nURIs: %s\nSuites: %s\nComponents: %s\nSigned-By: %s\n' \
            "$uri" "${suites//,/ }" "${comps//,/ }" "$key_path" > "$tmp_dir/source"

        if [[ -f "$key_path" && -f "$source_path" ]] &&
            cmp -s -- "$tmp_dir/key" "$key_path" && cmp -s -- "$tmp_dir/source" "$source_path"; then
            log_already "APT repository is already configured: $uri"
            rm -f -- "$tmp_dir/key" "$tmp_dir/source"; rmdir -- "$tmp_dir"
            continue
        fi

        fingerprint=""
        if command -v gpg >/dev/null 2>&1; then
            fingerprint="$(gpg --show-keys --with-colons "$tmp_dir/key" 2>/dev/null | awk -F: '/^fpr/ { print $10 }' | paste -sd, - || true)"
        fi
        log_info "APT repository to add: $uri suites=${suites//,/ } components=${comps//,/ } key-fingerprint=${fingerprint:-unknown} source=$source_path"

        if ! _apt_run install -D -m 0644 "$tmp_dir/key" "$key_path" ||
            ! _apt_run install -D -m 0644 "$tmp_dir/source" "$source_path"; then
            rm -f -- "$tmp_dir/key" "$tmp_dir/source"; rmdir -- "$tmp_dir"
            log_error "Unable to add APT repository: $uri"
            return 1
        fi
        rm -f -- "$tmp_dir/key" "$tmp_dir/source"; rmdir -- "$tmp_dir"
        if [[ "$DRY_RUN" != 1 ]]; then
            APT_REPOS_CHANGED=1
            log_ok "Added APT repository: $uri"
        fi
    done < "$repos_file"
}
