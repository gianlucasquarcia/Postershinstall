# Manifest Format Contract

## Files

| File | One entry per line |
|---|---|
| `apt.list` | APT package name |
| `flatpak.list` | Flatpak application ID |
| `snap.list` | Snap package name |
| `snap-classic.list` | Snap package names requiring classic confinement |
| `gnome-extensions.list` | Installed GNOME extension UUID |
| `apt-repos.list` | Third-party APT repository definition |

The four core files are separate plain-text files. `snap-classic.list` is
optional metadata. `apt-repos.list` is optional and is applied only by
`install --add-repos`.

`apt-repos.list` entries contain no whitespace and have five `|`-separated
fields: `uri|suites|components|gpg-or-asc|base64-key`, where suites and
components are comma-separated and the key is the base64-encoded public keyring
(`gpg` binary or `asc` armored). Only non-Ubuntu/Debian repositories providing
discovered packages with a readable signing key are recorded. Installation
validates every field before writing anything.

`apt.list` excludes Essential and Priority `required`/`important` packages and
hardware-specific kernel, bootloader, and driver packages (`linux-image-*`,
`linux-headers-*`, `linux-modules-*`, `linux-generic*`, `linux-tools-*`,
`grub-*`, `shim-signed`, `nvidia-*`, `libnvidia-*`) unless discovery was run
with `--include-base-packages`.

## Parsing and Normalization

- Blank lines and lines whose first non-whitespace character is `#` are ignored.
- CRLF endings are accepted; the trailing carriage return is removed.
- Leading and trailing whitespace is removed. An entry containing internal
  whitespace is invalid, is reported, and is not passed to a package manager.
- Entries are interpreted as data only and are never evaluated as shell code.
- Duplicate entries are collapsed. Writers emit a deterministic sorted,
  deduplicated representation with a stable header.
- A `snap-classic.list` entry must match an entry in `snap.list`.

Installation requires readable `apt.list`; absent Flatpak, Snap, GNOME extension,
or Snap metadata files mean that no entries or metadata of that kind are
requested. Unreadable or malformed required manifests are critical errors.

Discovery may atomically replace generated manifest files after collecting
results. It must not mutate software state. Installation must never rewrite
these source files. Dry-run discovery previews file content without writing it.
