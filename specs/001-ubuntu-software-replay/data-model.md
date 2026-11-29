# Data Model: Ubuntu Software Discovery and Replay

## Entities

### Manifest Set

A collection of per-ecosystem files in one directory, used as discovery output
or installation input.

| Field | Description | Validation |
|---|---|---|
| Directory | User-selected or default `./manifests/` location | Must be readable for installation; discovery must be able to create/write it |
| `apt.list` | APT package names | Required for installation; entries normalized, unique, and sorted |
| `flatpak.list` | Flatpak application IDs | Optional for installation; entries normalized, unique, and sorted |
| `snap.list` | Snap package names | Optional for installation; entries normalized, unique, and sorted |
| `snap-classic.list` | Names in `snap.list` requiring classic confinement | Optional; every entry must also occur in `snap.list` |
| `gnome-extensions.list` | GNOME Shell extension UUIDs | Optional for installation; entries normalized, unique, and sorted |
| `apt-repos.list` | Third-party repository definitions | Optional; applied only with `--add-repos`; each entry has five valid `|`-separated fields |

### Repository Definition

A third-party APT repository recorded by discovery.

| Field | Description | Validation |
|---|---|---|
| URI | Repository base URL | `http(s)://` with a restricted character set |
| Suites / Components | Comma-separated suite and component names | Restricted character set; no whitespace |
| Key type | `gpg` (binary) or `asc` (armored) | Must be one of the two |
| Key | Base64-encoded public signing key | Must decode to a non-empty keyring |
| State | Already configured, planned, added, skipped, or failed | A repository already defined by any other source file is never redefined |

### Manifest Entry

A non-empty, non-comment line that identifies one software selection.

| Field | Description | Validation |
|---|---|---|
| Ecosystem | APT, Flatpak, Snap, or GNOME extension | Must correspond to the containing list |
| Identifier | Package name, application ID, Snap name, or extension UUID | Trim surrounding whitespace and CR; reject internal whitespace; do not evaluate as shell syntax |
| Classic confinement | Snap-only boolean represented by membership in `snap-classic.list` | Classic entries must also exist in `snap.list` |

Readers ignore blank lines and lines whose first non-whitespace character is
`#`. Writers sort and deduplicate entries deterministically and use a stable
header so repeated discovery of an unchanged host produces byte-identical
files.

### Run

One invocation of `discover` or `install`.

| Field | Description |
|---|---|
| Mode | Discovery or installation |
| Manifest directory | Input/output path selected by `--manifest-dir` or the default |
| Dry-run | Whether planned writes or system changes are only previewed |
| Strict | Installation-only policy that returns non-zero after requested non-critical work is skipped or fails |
| Verbose / no-color | Output detail and formatting preferences |
| Add repos | Installation-only opt-in to configure `apt-repos.list` repositories |
| Outcomes | Counts of completed, already-satisfied, skipped, warned, and failed items |
| Recap | Per-item records of ecosystem, outcome, and reason, printed before the summary |
| Result | Successful, degraded, or critically failed |

### Software Selection

An item found on the source host or requested by a manifest entry. Each
selection has one ecosystem identifier and a normalized name. Installation
tracks it as already satisfied, planned, applied, skipped, or failed for the
current run; the on-disk manifest remains the user's desired-state input.

| Field | Description | Validation |
|---|---|---|
| Ecosystem identifier | APT, Flatpak, Snap, or GNOME extension | Must match the source manifest and ecosystem-specific validation |
| Normalized name | The package name, app ID, Snap name, or extension UUID | Must be a single valid identifier with no internal whitespace |
| State | Already satisfied, planned, applied, skipped, or failed | Must reflect the current run; already-satisfied selections are not reapplied |

## Relationships and State

- A manifest set contains zero or more entries per ecosystem; `apt.list` must
  exist for an installation run, while other ecosystem files may be absent.
- Each run consumes one manifest set at most. Discovery produces/replaces a
  manifest set; installation reads it without modifying it.
- A run moves from started to processing and then completed, degraded, or
  critically failed. Critical APT and required-input failures stop processing;
  non-critical failures are recorded while safe remaining work continues.
- A remote GNOME extension moves from requested to user-confirmed/installed
  and then enabled, or to cancelled/failed and reported as a non-critical
  outcome. Remote installation is available only in the active desktop
  user's GNOME Shell session.
- Dry-run changes the operation state to preview-only: it may inspect the host
  and manifests but must not write manifest files or alter software or sources.
