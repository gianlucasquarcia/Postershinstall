#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp_dir="$(mktemp -d)"
stub_dir="$tmp_dir/bin"
manifest_dir="$tmp_dir/manifests"
runtime_dir="$tmp_dir/session-runtime"
mkdir -p -- "$stub_dir" "$manifest_dir"
mkdir -p -- "$runtime_dir"
export MOCK_LOG="$tmp_dir/commands.log"
export APT_INSTALLED_FILE="$tmp_dir/apt-installed"
export FLATPAK_INSTALLED_FILE="$tmp_dir/flatpak-installed"
export FLATPAK_REMOTES_FILE="$tmp_dir/flatpak-remotes"
export SNAP_INSTALLED_FILE="$tmp_dir/snap-installed"
export GNOME_INSTALLED_FILE="$tmp_dir/gnome-installed"
export GNOME_ENABLED_FILE="$tmp_dir/gnome-enabled"
export MOCK_RUNTIME_UID
MOCK_RUNTIME_UID="$(id -u)"
export XDG_RUNTIME_DIR="$runtime_dir"
touch "$MOCK_LOG" "$APT_INSTALLED_FILE" "$FLATPAK_INSTALLED_FILE" \
    "$FLATPAK_REMOTES_FILE" "$SNAP_INSTALLED_FILE" "$GNOME_INSTALLED_FILE" \
    "$GNOME_ENABLED_FILE"

cleanup() {
    rm -r -- "$tmp_dir"
}
trap cleanup EXIT

cat > "$stub_dir/apt-get" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
printf 'apt-get %s\n' "$*" >> "$MOCK_LOG"
case "$1" in
    update)
        [[ "${MOCK_APT_UPDATE_FAIL:-0}" == 0 ]] || exit 1
        ;;
    install)
        [[ "${MOCK_APT_INSTALL_FAIL:-0}" == 0 ]] || exit 1
        pkg="${@: -1}"
        [[ "$pkg" != "${MOCK_APT_MISSING:-}" ]] || exit 100
        printf '%s\n' "$pkg" >> "$APT_INSTALLED_FILE"
        ;;
    *) exit 2 ;;
esac
STUB

cat > "$stub_dir/apt-cache" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
if [[ "$2" == "${MOCK_APT_MISSING:-}" ]]; then
    printf '%s:\n  Installed: (none)\n  Candidate: (none)\n' "$2"
else
    printf '%s:\n  Installed: (none)\n  Candidate: 1.0\n' "$2"
fi
STUB

cat > "$stub_dir/dpkg-query" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
pkg=""
for arg in "$@"; do pkg="$arg"; done
if grep -Fqx -- "$pkg" "$APT_INSTALLED_FILE"; then
    printf 'install ok installed\n'
else
    printf 'un is not-installed\n'
fi
STUB

cat > "$stub_dir/sudo" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
[[ "$1" == -n ]] || exit 2
shift
if [[ "$1" == true ]]; then exit 0; fi
exec "$@"
STUB

cat > "$stub_dir/flatpak" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
printf 'flatpak %s\n' "$*" >> "$MOCK_LOG"
case "$1" in
    remotes)
        cat "$FLATPAK_REMOTES_FILE"
        ;;
    remote-add)
        printf '%s\n' flathub >> "$FLATPAK_REMOTES_FILE"
        ;;
    list)
        cat "$FLATPAK_INSTALLED_FILE"
        ;;
    install)
        [[ "${MOCK_FLATPAK_INSTALL_FAIL:-0}" == 0 ]] || exit 1
        printf '%s\n' "${@: -1}" >> "$FLATPAK_INSTALLED_FILE"
        ;;
    *) exit 2 ;;
esac
STUB

cat > "$stub_dir/snap" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
printf 'snap %s\n' "$*" >> "$MOCK_LOG"
case "$1" in
    list)
        if (($# == 2)); then
            grep -Fqx -- "$2" "$SNAP_INSTALLED_FILE"
        else
            cat "$SNAP_INSTALLED_FILE"
        fi
        ;;
    install)
        pkg="${@: -1}"
        printf '%s\n' "$pkg" >> "$SNAP_INSTALLED_FILE"
        ;;
    *) exit 2 ;;
esac
STUB

cat > "$stub_dir/gnome-extensions" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
printf 'gnome-extensions %s\n' "$*" >> "$MOCK_LOG"
case "$1" in
    list)
        file="$GNOME_INSTALLED_FILE"
        [[ " $* " == *" --enabled "* ]] && file="$GNOME_ENABLED_FILE"
        cat "$file"
        ;;
    enable)
        printf '%s\n' "$2" >> "$GNOME_ENABLED_FILE"
        ;;
    *) exit 2 ;;
esac
STUB

cat > "$stub_dir/gdbus" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
printf 'gdbus %s\n' "$*" >> "$MOCK_LOG"
[[ "${MOCK_GDBUS_FAIL:-0}" == 0 ]] || exit 1
case "${MOCK_GDBUS_RESULT:-successful}" in
    successful)
        printf '%s\n' "${@: -1}" >> "$GNOME_INSTALLED_FILE"
        printf "('successful',)\n"
        ;;
    cancelled)
        printf "('cancelled',)\n"
        ;;
    *) printf "('error',)\n" ;;
esac
STUB

cat > "$stub_dir/stat" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
[[ "$1" == -c && "$2" == '%u' && "$3" == -- && "$4" == "$XDG_RUNTIME_DIR" ]] || exit 2
printf '%s\n' "$MOCK_RUNTIME_UID"
STUB

chmod +x "$stub_dir/"*
export PATH="$stub_dir:$PATH"
export XDG_CURRENT_DESKTOP=GNOME
export DBUS_SESSION_BUS_ADDRESS=mock-session

printf '%s\n' present > "$APT_INSTALLED_FILE"
printf '%s\n' org.example.present > "$FLATPAK_INSTALLED_FILE"
printf '%s\n' zeta > "$SNAP_INSTALLED_FILE"
printf '%s\n' local@example.org disabled@example.org > "$GNOME_INSTALLED_FILE"
printf '%s\n' local@example.org > "$GNOME_ENABLED_FILE"
printf '%s\n' present missing > "$manifest_dir/apt.list"
printf '%s\n' org.example.present org.example.missing > "$manifest_dir/flatpak.list"
printf '%s\n' zeta classicapp > "$manifest_dir/snap.list"
printf '%s\n' classicapp > "$manifest_dir/snap-classic.list"
printf '%s\n' local@example.org disabled@example.org remote@example.org > "$manifest_dir/gnome-extensions.list"

"$ROOT/postershinstall" install --manifest-dir "$manifest_dir" --no-color >"$tmp_dir/first-run.log"
grep -q ' INFO Executing command:.*apt-get update' "$tmp_dir/first-run.log"
grep -q ' INFO Executing command:.*flatpak remote-add' "$tmp_dir/first-run.log"
grep -q ' INFO Executing command:.*snap install --classic classicapp' "$tmp_dir/first-run.log"
grep -q ' INFO Executing command:.*gnome-extensions enable remote@example.org' "$tmp_dir/first-run.log"
grep -q ' INFO Requesting GNOME Shell to install extension: remote@example.org' "$tmp_dir/first-run.log"
grep -q ' OK \[OK\] Installed GNOME extension: remote@example.org' "$tmp_dir/first-run.log"
grep -q '^apt-get install .*missing$' "$MOCK_LOG"
grep -q '^flatpak install .*org.example.missing$' "$MOCK_LOG"
grep -q '^snap install --classic classicapp$' "$MOCK_LOG"
grep -q 'gdbus .*InstallRemoteExtension remote@example.org' "$MOCK_LOG"
grep -q 'gnome-extensions enable disabled@example.org' "$MOCK_LOG"
grep -q 'gnome-extensions enable remote@example.org' "$MOCK_LOG"

first_install_count="$(grep -Ec '^(apt-get install|flatpak install|snap install|gdbus .*InstallRemoteExtension)' "$MOCK_LOG")"
"$ROOT/postershinstall" install --manifest-dir "$manifest_dir" --no-color
second_install_count="$(grep -Ec '^(apt-get install|flatpak install|snap install|gdbus .*InstallRemoteExtension)' "$MOCK_LOG")"
[[ "$first_install_count" -eq 4 ]]
[[ "$second_install_count" -eq "$first_install_count" ]]

dry_dir="$tmp_dir/dry-run"
mkdir -p -- "$dry_dir"
printf '%s\n' dry-apt > "$dry_dir/apt.list"
printf '%s\n' org.example.dry > "$dry_dir/flatpak.list"
printf '%s\n' dry-snap > "$dry_dir/snap.list"
printf '%s\n' dry@example.org > "$dry_dir/gnome-extensions.list"
cp "$APT_INSTALLED_FILE" "$tmp_dir/apt.before-dry-run"
cp "$FLATPAK_INSTALLED_FILE" "$tmp_dir/flatpak.before-dry-run"
cp "$SNAP_INSTALLED_FILE" "$tmp_dir/snap.before-dry-run"
cp "$GNOME_INSTALLED_FILE" "$tmp_dir/gnome.before-dry-run"
: > "$MOCK_LOG"
"$ROOT/postershinstall" install --manifest-dir "$dry_dir" --dry-run --no-color >"$tmp_dir/dry-run.log" 2>&1
grep -q '\[DRY-RUN\] Would run:.*apt-get update' "$tmp_dir/dry-run.log"
grep -q '\[DRY-RUN\] Would run:.*dry-apt' "$tmp_dir/dry-run.log"
grep -q '\[DRY-RUN\] Would run:.*org.example.dry' "$tmp_dir/dry-run.log"
grep -q '\[DRY-RUN\] Would run:.*dry-snap' "$tmp_dir/dry-run.log"
grep -q '\[DRY-RUN\].*dry@example.org' "$tmp_dir/dry-run.log"
grep -q 'Summary:.*planned=' "$tmp_dir/dry-run.log"
! grep -Eq '^apt-get (update|install)|^flatpak (remote-add|install)|^snap install|^gdbus .*InstallRemoteExtension|^gnome-extensions enable' "$MOCK_LOG"
cmp -s "$tmp_dir/apt.before-dry-run" "$APT_INSTALLED_FILE"
cmp -s "$tmp_dir/flatpak.before-dry-run" "$FLATPAK_INSTALLED_FILE"
cmp -s "$tmp_dir/snap.before-dry-run" "$SNAP_INSTALLED_FILE"
cmp -s "$tmp_dir/gnome.before-dry-run" "$GNOME_INSTALLED_FILE"

optional_dir="$tmp_dir/optional"
mkdir -p -- "$optional_dir"
: > "$optional_dir/apt.list"
printf '%s\n' org.example.failure > "$optional_dir/flatpak.list"
printf '%s\n' after-failure > "$optional_dir/snap.list"
printf '%s\n' cancel@example.org > "$optional_dir/gnome-extensions.list"
if MOCK_FLATPAK_INSTALL_FAIL=1 MOCK_GDBUS_RESULT=cancelled "$ROOT/postershinstall" install --manifest-dir "$optional_dir" --no-color 2>"$tmp_dir/optional-error.log"; then
    :
else
    printf 'optional Flatpak failure aborted default installation\n' >&2
    exit 1
fi
grep -q 'Unable to install Flatpak application' "$tmp_dir/optional-error.log"
grep -q 'did not confirm extension installation' "$tmp_dir/optional-error.log"
grep -q '^snap install after-failure$' "$MOCK_LOG"
if MOCK_FLATPAK_INSTALL_FAIL=1 MOCK_GDBUS_RESULT=cancelled "$ROOT/postershinstall" install --manifest-dir "$optional_dir" --strict --no-color >"$tmp_dir/strict.log" 2>&1; then
    printf 'strict mode ignored optional backend failure\n' >&2
    exit 1
fi
grep -q 'Unable to install Flatpak application' "$tmp_dir/strict.log"
grep -q 'did not confirm extension installation' "$tmp_dir/strict.log"
grep -q 'Summary:.*warned=2' "$tmp_dir/strict.log"

identity_dir="$tmp_dir/identity-mismatch"
mkdir -p -- "$identity_dir"
: > "$identity_dir/apt.list"
printf '%s\n' identity@example.org > "$identity_dir/gnome-extensions.list"
: > "$MOCK_LOG"
if MOCK_RUNTIME_UID=4294967294 "$ROOT/postershinstall" install --manifest-dir "$identity_dir" --no-color >"$tmp_dir/identity.log" 2>&1; then
    :
else
    printf 'GNOME session-user mismatch aborted installation\n' >&2
    exit 1
fi
grep -q 'does not match the active GNOME session user' "$tmp_dir/identity.log"
grep -q 'GNOME extension skipped: identity@example.org' "$tmp_dir/identity.log"
! grep -Eq '^gdbus .*InstallRemoteExtension|^gnome-extensions enable' "$MOCK_LOG"

critical_dir="$tmp_dir/critical"
mkdir -p -- "$critical_dir"
printf '%s\n' must-not-install > "$critical_dir/apt.list"
if MOCK_APT_UPDATE_FAIL=1 "$ROOT/postershinstall" install --manifest-dir "$critical_dir" --no-color 2>"$tmp_dir/update-error.log"; then
    printf 'APT update failure did not abort installation\n' >&2
    exit 1
fi
grep -q 'apt-get update failed' "$tmp_dir/update-error.log"
! grep -q '^apt-get install .*must-not-install$' "$MOCK_LOG"

: > "$MOCK_LOG"
if MOCK_APT_INSTALL_FAIL=1 "$ROOT/postershinstall" install --manifest-dir "$critical_dir" --skip-update --no-color 2>"$tmp_dir/install-error.log"; then
    printf 'APT package failure did not abort installation\n' >&2
    exit 1
fi
grep -q 'APT installation failed' "$tmp_dir/install-error.log"

unavailable_dir="$tmp_dir/unavailable"
mkdir -p -- "$unavailable_dir"
printf '%s\n' thirdparty after-thirdparty > "$unavailable_dir/apt.list"
printf '%s\n' "https://download.docker.com/linux/ubuntu|resolute|stable|asc|$(printf 'fake-keyring' | base64 -w0)" > "$unavailable_dir/apt-repos.list"
: > "$MOCK_LOG"
MOCK_APT_MISSING=thirdparty "$ROOT/postershinstall" install --manifest-dir "$unavailable_dir" --skip-update --no-color 2>"$tmp_dir/unavailable.log"
grep -q 'no installation candidate.*thirdparty.*download.docker.com' "$tmp_dir/unavailable.log"
grep -qx 'after-thirdparty' "$APT_INSTALLED_FILE"
if MOCK_APT_MISSING=thirdparty "$ROOT/postershinstall" install --manifest-dir "$unavailable_dir" --skip-update --strict --no-color 2>/dev/null; then
    printf '%s\n' '--strict ignored an unavailable package' >&2
    exit 1
fi

MOCK_APT_MISSING=thirdparty "$ROOT/postershinstall" install --manifest-dir "$unavailable_dir" --skip-update --no-color >"$tmp_dir/recap.log" 2>&1
grep -q 'Recap of requested items' "$tmp_dir/recap.log"
grep -q 'Skipped (1):' "$tmp_dir/recap.log"
grep -q '\[APT\] thirdparty - no installation candidate' "$tmp_dir/recap.log"
grep -q 'Already present (1):' "$tmp_dir/recap.log"
export APT_SOURCES_DIR="$tmp_dir/sources.list.d" APT_KEYRINGS_DIR="$tmp_dir/keyrings"
"$ROOT/postershinstall" install --manifest-dir "$unavailable_dir" --skip-update --add-repos --dry-run --no-color >/dev/null 2>&1
[[ ! -e "$APT_SOURCES_DIR" && ! -e "$APT_KEYRINGS_DIR" ]]
MOCK_APT_MISSING=thirdparty "$ROOT/postershinstall" install --manifest-dir "$unavailable_dir" --skip-update --add-repos --no-color >/dev/null 2>&1
grep -qx 'URIs: https://download.docker.com/linux/ubuntu' "$APT_SOURCES_DIR/postershinstall-download-docker-com-linux-ubuntu.sources"
grep -qx "Signed-By: $APT_KEYRINGS_DIR/postershinstall-download-docker-com-linux-ubuntu.asc" "$APT_SOURCES_DIR/postershinstall-download-docker-com-linux-ubuntu.sources"
[[ "$(cat "$APT_KEYRINGS_DIR/postershinstall-download-docker-com-linux-ubuntu.asc")" == fake-keyring ]]
MOCK_APT_MISSING=thirdparty "$ROOT/postershinstall" install --manifest-dir "$unavailable_dir" --skip-update --add-repos --no-color >"$tmp_dir/repos-rerun.log" 2>&1
grep -q 'APT repository is already configured' "$tmp_dir/repos-rerun.log"
mkdir -p -- "$tmp_dir/other.d"
printf 'Types: deb\nURIs: https://download.docker.com/linux/ubuntu/\nSuites: resolute\nComponents: stable\nSigned-By: /elsewhere.gpg\n' > "$tmp_dir/other.d/docker.sources"
rm -r -- "$APT_SOURCES_DIR" "$APT_KEYRINGS_DIR"
mkdir -p -- "$APT_SOURCES_DIR"
cp "$tmp_dir/other.d/docker.sources" "$APT_SOURCES_DIR/docker.sources"
MOCK_APT_MISSING=thirdparty "$ROOT/postershinstall" install --manifest-dir "$unavailable_dir" --skip-update --add-repos --no-color >"$tmp_dir/repos-other.log" 2>&1
grep -q 'already configured by another source file' "$tmp_dir/repos-other.log"
[[ ! -e "$APT_SOURCES_DIR/postershinstall-download-docker-com-linux-ubuntu.sources" ]]
printf '%s\n' 'http://bad.example/x|suite|comp|gpg|!!!' > "$unavailable_dir/apt-repos.list"
MOCK_APT_MISSING=thirdparty "$ROOT/postershinstall" install --manifest-dir "$unavailable_dir" --skip-update --add-repos --no-color >"$tmp_dir/repos-bad.log" 2>&1
grep -q 'malformed APT repository' "$tmp_dir/repos-bad.log"

printf 'installer idempotency tests passed\n'
