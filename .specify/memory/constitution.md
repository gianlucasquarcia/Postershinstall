<!--
Sync Impact Report
Version change: 1.0.0 -> 1.1.0 (materially expanded guidance)
Modified principles: III (explicit opt-in for APT source changes); IV (third-party
repository metadata format defined); V (packages with no installation candidate are
non-critical; per-item recap required)
Added sections: none (Manifest Contract and Operational Workflow expanded)
Removed sections: none
Deferred TODO: ratification date requires confirmation of the original adoption date

Identity amendment: Version change 1.1.0 -> 1.1.1 (project identity wording only)
Modified: title and project-scope wording now identify Benchkit; principles and
operational requirements are unchanged
-->
# Benchkit Constitution

## Core Principles

### I. Idempotency First
Every discovery and installer run MUST be safe and non-destructive. Repeated runs MUST
converge on the same desired state without duplicating manifest entries, unnecessarily
reinstalling already-satisfied packages, or corrupting user or system configuration.

### II. Strict Shell Safety
Every shell script MUST enable `set -euo pipefail`, quote variable expansions, and
explicitly handle expected non-zero command results, including package-presence and
extension-state checks. Scripts MUST NOT use unguarded `eval` or `rm -rf`.

### III. Separation of Discovery and Installation
Discovery mode MUST inspect the Ubuntu host and write normalized manifests without
mutating installed software state. Installer mode MUST read manifests and apply their
desired software state without silently rewriting user manifests; manifest changes
during installation require an explicit request. Installer mode MUST NOT add or
change APT repositories or signing keys unless the operator explicitly opts in (for
example with `--add-repos`), and any such change MUST be previewable with `--dry-run`.

### IV. Canonical, Clean Manifests
Discovered software lists MUST be stored as separate, human-readable, sorted,
deduplicated plain-text files per ecosystem: `apt.list`, `flatpak.list`, `snap.list`,
and `gnome-extensions.list`. Third-party repository and key metadata MAY be tracked
in separate files such as `apt-repos.list`, which MAY embed the public signing key
so the repository can be reproduced. Discovery SHOULD exclude kernel, bootloader,
and driver packages tied to the source machine's hardware unless the operator opts
in. Parsers MUST accept comment lines beginning with `#` and blank lines.

### V. Fail Loudly and Report Clearly
Critical failures MUST stop execution with a non-zero exit status and actionable
context. These include missing required tools, missing sudo privilege for apt or
repository installation, unreadable or malformed expected manifests, failed
`apt-get update`, failed critical package installation, and broken resulting state.
A required APT package that has no installation candidate on the target system
(for example, one from a third-party repository that is not configured) is a
non-critical skip, not a critical failure; all other failed APT installations
remain critical.
Non-critical or environment-specific skips, including unavailable extensions or
Flatpak/Snap support, MUST be reported and MUST NOT fail silently. Already-satisfied
items MUST be reported as such. Runs MUST conclude with a summary of outcomes, including a per-item recap that
states, for each requested item, its ecosystem, its outcome, and the reason.

### VI. Zero Hidden Magic and Auditability
Every system mutation MUST be transparent and logged with timestamps and severity
levels. All mutation workflows MUST support `--dry-run`, which reports planned
changes without applying them.

## Manifest Contract

Manifest entries MUST be normalized, sorted, and unique within their ecosystem file.
Readers MUST ignore blank lines and lines whose first non-whitespace character is
`#`. An expected manifest that is unreadable or malformed is a critical error;
optional manifests MAY be absent when their ecosystem is not configured. Installer
operations MUST preserve the source manifests unless an explicit manifest-editing
request is provided.

## Operational Workflow and Reporting

Discovery MUST report findings and write only manifest data; it MUST NOT install,
remove, or update software. Installation MUST report each item as `[OK]`, `[SKIP]`,
`[WARN]`, or `[ERR]`, with critical errors ending the run immediately. Dry-run
output MUST identify planned system changes clearly and MUST not perform them.
Environment-dependent skips MUST include a reason, and the final summary MUST
distinguish completed actions, already-satisfied items, skips, and failures, and
the recap MUST list every requested item with the reason for its outcome.

## Governance

This constitution governs all Benchkit scripts and changes to their behavior.
Amendments MUST be proposed with their rationale, reviewed and approved by project
maintainers, and reflected in this document. The constitution version MUST follow
semantic versioning: MAJOR for incompatible governance changes or removals, MINOR
for new principles or materially expanded requirements, and PATCH for clarifications
or non-semantic wording changes. Code reviews and releases MUST check that affected
scripts comply with these principles; any approved exception MUST be explicit and
documented. Changes to implementation guidance do not supersede this constitution.

**Version**: 1.1.1 | **Ratified**: TODO(RATIFICATION_DATE): original adoption date unknown | **Last Amended**: 2026-12-01
