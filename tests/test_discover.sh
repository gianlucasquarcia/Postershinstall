#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
CLI_PATH="${CLI_PATH:-$ROOT/benchkit}"
tmp_dir="$(mktemp -d)"
stub_dir="$tmp_dir/bin"
manifest_dir="$tmp_dir/output manifests"
export MOCK_LOG="$tmp_dir/commands.log"
mkdir -p -- "$stub_dir"

cleanup() {
    rm -r -- "$tmp_dir"
}
trap cleanup EXIT

[[ -x "$CLI_PATH" ]] || {
    printf 'CLI is not executable: %s\n' "$CLI_PATH" >&2
    exit 1
}
help_output="$("$CLI_PATH" help)"
grep -q 'benchkit discover' <<<"$help_output"
version_output="$("$CLI_PATH" version)"
grep -q '^Benchkit version ' <<<"$version_output"

cat > "$stub_dir/apt-mark" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
printf 'apt-mark %s\n' "$*" >> "$MOCK_LOG"
[[ "$*" == showmanual ]] || exit 2
printf '%s\n' curl basepkg dockerpkg linux-image-6.8.0 nvidia-driver-580 grub-efi-amd64
STUB

cat > "$stub_dir/dpkg-query" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
printf 'dpkg-query %s\n' "$*" >> "$MOCK_LOG"
pkg=""
for arg in "$@"; do
    pkg="$arg"
done
case "$*" in
    *Status-Status*)
        case "$pkg" in
            basepkg) printf 'installed\tyes\trequired\n' ;;
            *) printf 'installed\tno\toptional\n' ;;
        esac
        ;;
    *)
        exit 2
        ;;
esac
STUB

cat > "$stub_dir/apt-cache" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
[[ "$1" == policy ]] || exit 2
if [[ "$2" == dockerpkg ]]; then
    url=https://download.docker.com/linux/ubuntu
else
    url=http://it.archive.ubuntu.com/ubuntu
fi
printf '%s:\n  Installed: 1.0\n  Candidate: 1.0\n  Version table:\n *** 1.0 500\n        500 %s resolute/stable amd64 Packages\n        100 /var/lib/dpkg/status\n' "$2" "$url"
STUB

cat > "$stub_dir/flatpak" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
printf 'flatpak %s\n' "$*" >> "$MOCK_LOG"
[[ "$*" == 'list --app --columns=application' ]] || exit 2
[[ "${MOCK_FLATPAK_FAIL:-0}" == 0 ]] || exit 1
printf '%s\n' org.example.zeta org.example.alpha org.example.zeta
STUB

cat > "$stub_dir/snap" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
printf 'snap %s\n' "$*" >> "$MOCK_LOG"
[[ "$*" == list ]] || exit 2
cat <<'ROWS'
Name       Version  Rev  Tracking       Publisher  Notes
zeta       1.0      1    latest/stable  vendor     -
core22     2024     1    latest/stable  canonical  base
classicapp 1.0      2    latest/stable  vendor     classic
ROWS
STUB

cat > "$stub_dir/gnome-extensions" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
printf 'gnome-extensions %s\n' "$*" >> "$MOCK_LOG"
[[ "$*" == 'list --user' ]] || exit 2
printf '%s\n' zeta@example.org alpha@example.org
STUB

export APT_SOURCES_DIR="$tmp_dir/sources.list.d"
mkdir -p -- "$APT_SOURCES_DIR"
printf 'fake-keyring' > "$tmp_dir/docker.asc"
printf 'Types: deb\nURIs: https://download.docker.com/linux/ubuntu\nSuites: resolute\nComponents: stable\nSigned-By: %s\n' \
    "$tmp_dir/docker.asc" > "$APT_SOURCES_DIR/docker.sources"

chmod +x "$stub_dir/"*
export PATH="$stub_dir:$PATH"
export XDG_CURRENT_DESKTOP=GNOME

"$CLI_PATH" discover --manifest-dir "$manifest_dir" --no-color
cp "$manifest_dir/apt.list" "$tmp_dir/apt.first"
cp "$manifest_dir/flatpak.list" "$tmp_dir/flatpak.first"
cp "$manifest_dir/snap.list" "$tmp_dir/snap.first"
cp "$manifest_dir/snap-classic.list" "$tmp_dir/classic.first"
cp "$manifest_dir/gnome-extensions.list" "$tmp_dir/gnome.first"
"$CLI_PATH" discover --manifest-dir "$manifest_dir" --no-color
cmp -s "$tmp_dir/apt.first" "$manifest_dir/apt.list"
cmp -s "$tmp_dir/flatpak.first" "$manifest_dir/flatpak.list"
cmp -s "$tmp_dir/snap.first" "$manifest_dir/snap.list"
cmp -s "$tmp_dir/classic.first" "$manifest_dir/snap-classic.list"
cmp -s "$tmp_dir/gnome.first" "$manifest_dir/gnome-extensions.list"

grep -qx 'curl' "$manifest_dir/apt.list"
! grep -qx 'basepkg' "$manifest_dir/apt.list"
for hw in linux-image-6.8.0 nvidia-driver-580 grub-efi-amd64; do
    ! grep -qx "$hw" "$manifest_dir/apt.list"
done
grep -qx 'dockerpkg' "$manifest_dir/apt.list"
grep -qx "https://download.docker.com/linux/ubuntu|resolute|stable|asc|$(printf 'fake-keyring' | base64 -w0)" "$manifest_dir/apt-repos.list"
! grep -q 'ubuntu.com' "$manifest_dir/apt-repos.list"
grep -qx 'org.example.alpha' "$manifest_dir/flatpak.list"
! grep -qx 'core22' "$manifest_dir/snap.list"
grep -qx 'classicapp' "$manifest_dir/snap-classic.list"
grep -qx 'alpha@example.org' "$manifest_dir/gnome-extensions.list"
if grep -Eq 'apt-get (install|update)|flatpak (install|remote-add)|snap install|gnome-extensions (enable|install)' "$MOCK_LOG"; then
    printf 'discovery invoked a software mutation\n' >&2
    exit 1
fi

"$CLI_PATH" discover --manifest-dir "$manifest_dir" --include-base-packages --no-color
grep -qx 'basepkg' "$manifest_dir/apt.list"
grep -qx 'nvidia-driver-580' "$manifest_dir/apt.list"

export MOCK_FLATPAK_FAIL=1
"$CLI_PATH" discover --manifest-dir "$manifest_dir" --no-color 2>"$tmp_dir/optional.log"
grep -q 'flatpak' "$tmp_dir/optional.log"
[[ "$(grep -vc '^#' "$manifest_dir/flatpak.list")" -eq 0 ]]

dry_manifest_dir="$tmp_dir/dry-run manifests"
"$CLI_PATH" discover --manifest-dir "$dry_manifest_dir" --dry-run --no-color >"$tmp_dir/dry-run.log" 2>&1
[[ ! -e "$dry_manifest_dir" ]]
grep -q '\[DRY-RUN\] Would write manifest:' "$tmp_dir/dry-run.log"
grep -q '\[DRY-RUN\].*curl' "$tmp_dir/dry-run.log"
grep -q 'Summary:.*planned=' "$tmp_dir/dry-run.log"

printf 'discovery tests passed\n'
