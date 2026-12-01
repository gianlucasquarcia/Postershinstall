# Implementation Plan: Ubuntu Software Discovery and Replay

**Branch**: `001-ubuntu-software-replay` | **Date**: 2026-11-29 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/001-ubuntu-software-replay/spec.md`

## Summary

Build a modular Ubuntu CLI that captures installed APT packages, Flatpak apps,
Snaps, and GNOME extensions into deterministic manifests, then applies those
manifests idempotently. A small executable owns argument parsing and dispatch;
shared shell modules own strict-mode logging, dry-run behavior, manifest
normalization, ecosystem discovery, and ecosystem installation. Discovery must
not mutate installed software, and installation must preserve its source
manifests. Critical APT failures abort; unavailable optional backends and
per-item non-critical failures are reported and summarized. A per-item recap
states each requested item's outcome and reason. APT packages with no
installation candidate are skipped with a warning; discovery records
third-party repositories (with embedded signing keys) in `apt-repos.list`, and
installation configures them only when `--add-repos` is supplied.

The implementation will follow the feature specification and constitution:
missing optional backend tools are warned and skipped rather than installed
automatically. GNOME remote extension installation uses Shell's own
confirmation flow; it does not fetch packages through the undocumented website
API. This resolves the follow-on architecture proposal's conflicting suggestion
to bootstrap missing Flatpak/Snap tools as critical APT actions.

## Technical Context

**Language/Version**: Bash 4.3+; all scripts use `set -euo pipefail`.

**Primary Dependencies**: Ubuntu-native `apt-mark`, `dpkg-query`, `apt-get`,
`sudo`, `apt-cache`, `base64`, optional `gpg` (key fingerprints in logs), and
optional `flatpak`, `snap`, `gnome-extensions`, and `gdbus` (for
GNOME Shell's UUID-based remote-install method in an active desktop session).
No Python, jq, or additional runtime dependency.

**Storage**: Sorted, deduplicated plain-text ecosystem manifests under the
selected manifest directory; `snap-classic.list` carries Snap confinement
metadata; `apt-repos.list` carries third-party repository definitions
(`uri|suites|components|gpg-or-asc|base64-key`). Manifest writes use temporary
files and atomic replacement. Repository files written by `--add-repos` go to
`/etc/apt/sources.list.d/benchkit-*.sources` and
`/etc/apt/keyrings/benchkit-*`. Existing system files remain untouched, and
duplicate detection uses repository URI regardless of source filename.

**Testing**: Standalone shell tests under `tests/`, with temporary manifest
directories and stubbed commands placed first on `PATH`; integration scenarios
run on supported Ubuntu environments.

**Target Platform**: Ubuntu LTS; GNOME desktop for extension operations.
Headless or non-GNOME runs warn and skip extension work.

**Project Type**: Modular command-line utility.

**Performance Goals**: No fixed latency SLO. Processing time should scale with
the host's installed selections and manifest entries, without redundant
package-manager calls.

**Constraints**: Discovery does not change installed software. Installation
preserves manifests, is idempotent, and supports `--dry-run`. APT update and
required APT installation errors are critical; optional ecosystem tools and
item failures are non-critical by default. Expected non-zero command results
must be handled explicitly under strict shell mode. Package and identifier
input must be normalized and validated before use.

**Scale/Scope**: One Ubuntu host per invocation; four ecosystem lists plus
optional Snap classic metadata and APT repository definitions. No remote service or multi-host orchestration.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- **Idempotency First**: PASS. Discovery is deterministic; installation checks
  installed state and skips satisfied selections.
- **Strict Shell Safety**: PASS. All scripts use strict mode, quote expansions,
  handle expected non-zero statuses, and avoid unguarded `eval` and `rm -rf`.
- **Separation of Discovery and Installation**: PASS. Discovery reads host
  state and writes manifests only; installation consumes but does not rewrite
  manifests. APT sources are changed only with explicit `--add-repos`.
- **Canonical, Clean Manifests**: PASS. Each ecosystem has a separate sorted,
  deduplicated text list; comments, blank lines, CRLF, and optional metadata
  have defined handling.
- **Fail Loudly and Report Clearly**: PASS. Critical APT/tool/manifest errors
  abort with context; unavailable optional backends and item-level failures
  are reported, safely continued, and summarized. A package with no
  installation candidate is a non-critical skip (Constitution v1.1.0); all
  other APT failures abort.
- **Zero Hidden Magic and Auditability**: PASS. Mutations are logged with time
  and severity, and dry-run previews changes without applying them.

The follow-on architecture proposal's suggestion to install missing Flatpak or
Snap tooling is not included: the feature specification explicitly makes these
optional tools non-critical and the constitution requires environment-specific
unavailability to be reported as a skip. The proposal's user-facing command
layout and modular decomposition are retained.

Later improvements (hardware-specific package exclusion, `apt-repos.list`,
`--add-repos`, no-candidate skipping, and the per-item recap) are recorded in
spec FR-019 to FR-023 and required Constitution v1.1.0 (explicit opt-in for
APT source changes, non-critical no-candidate skips, recap).

## Project Structure

### Documentation (this feature)

```text
specs/001-ubuntu-software-replay/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   ├── cli.md
│   └── manifest-format.md
└── tasks.md
```

### Source Code (repository root)

```text
benchkit
# A compatibility launcher existed during the original rename transition
lib/
├── common.sh
├── manifests.sh
├── discover.sh
├── discover_apt.sh
├── discover_flatpak.sh
├── discover_snap.sh
├── discover_gnome.sh
├── apt_repos.sh              # Repo definition discovery and --add-repos
├── install.sh
├── install_apt.sh
├── install_flatpak.sh
├── install_snap.sh
└── install_gnome.sh
manifests/                    # Runtime default; generated data, not source
tests/
├── test_manifests.sh
├── test_discover.sh
└── test_install_idempotency.sh
```

**Structure Decision**: Use the user's proposed single-project modular Bash
layout. `benchkit` parses `discover`, `install`, `help`, and `version` and
dispatches into shared and ecosystem-specific modules through the canonical
entrypoint. The default
`manifests/` directory is created/used at runtime; machine-specific discovered
lists are data, not implementation source.

## Complexity Tracking

No constitution violations or multi-project complexity require justification.
