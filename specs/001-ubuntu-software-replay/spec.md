# Feature Specification: Ubuntu Software Discovery and Replay

**Feature Branch**: `001-ubuntu-software-replay`

**Created**: 2026-11-29

**Status**: Draft

**Input**: User description: "Postershinstall captures software selections from an Ubuntu system into ecosystem manifests and replays them on another Ubuntu system."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Capture Installed Software (Priority: P1)

An administrator or developer scans an existing Ubuntu machine and saves selected
applications and extensions into a set of portable manifest files. The scan does
not install, remove, or update software.

**Why this priority**: Capturing a system's selections is the first step to
reproducing its setup and provides standalone value as a documented inventory.

**Independent Test**: Run discovery against a machine or controlled test fixture
with known APT packages, Flatpak apps, Snaps, and GNOME extensions. Confirm the
expected files and entries are present, sorted, unique, and unchanged on a second
run; confirm no installed software state changed.

**Acceptance Scenarios**:

1. **Given** a supported Ubuntu system with software installed across available
   ecosystems, **When** the user runs discovery, **Then** the utility creates a
   separate manifest for APT, Flatpak, Snap, and GNOME extensions in the selected
   directory.
2. **Given** discovery has already produced manifests and the machine's installed
   selections have not changed, **When** the user runs discovery again, **Then**
   each manifest has identical content and contains no duplicate entries.
3. **Given** an optional ecosystem tool is unavailable, **When** the user runs
   discovery, **Then** the utility reports a warning and creates an empty or
   header-only manifest for that ecosystem without changing installed software.

---

### User Story 2 - Recreate Software Selections (Priority: P2)

An administrator or developer applies a saved manifest set to a fresh or existing
Ubuntu machine. The utility installs missing selections in a predictable order
and leaves already-satisfied selections alone.

**Why this priority**: Replaying selections is the core outcome after inventory
capture and reduces manual setup work on replacement or additional machines.

**Independent Test**: Provide manifests describing a known set of absent and
already-installed items in a controlled environment. Confirm missing supported
items are applied, existing items are skipped, unavailable optional ecosystems
are reported, and a second run makes no redundant package changes.

**Acceptance Scenarios**:

1. **Given** a valid manifest directory containing APT selections, **When** the
   user runs installation, **Then** the utility refreshes APT metadata once unless
   update is skipped, and installs only packages not already present.
2. **Given** a manifest contains Flatpak apps, Snaps, or extensions, **When**
   installation runs with the required ecosystem and session available, **Then**
   the utility installs missing entries in the defined ecosystem order and
   reports already-installed entries as skipped.
3. **Given** installation has completed successfully, **When** the user runs it
   again with unchanged manifests, **Then** it succeeds without reinstalling
   already-satisfied selections.
4. **Given** an optional ecosystem tool or supported desktop session is
   unavailable, **When** installation runs, **Then** the utility reports the
   limitation, continues other safe work, and includes it in the final summary.

---

### User Story 3 - Preview and Diagnose a Run (Priority: P3)

An administrator or developer previews planned changes or diagnoses a partial
run using clear status messages and a final outcome summary.

**Why this priority**: A preview and clear reporting let operators review
potential system changes and distinguish critical failures from environment-
specific skips.

**Independent Test**: Run discovery and installation in dry-run mode and verify
that planned actions are shown without writing manifests or changing software.
Then simulate a critical APT failure and an optional ecosystem failure and
confirm each is reported and handled according to its severity.

**Acceptance Scenarios**:

1. **Given** a valid operation and manifests, **When** the user supplies
   `--dry-run`, **Then** planned writes or software changes are reported and
   none are applied.
2. **Given** an APT update or required APT installation fails, **When** the
   failure occurs, **Then** the utility reports actionable context and exits
   non-zero immediately.
3. **Given** an individual optional application or extension cannot be applied,
   **When** the operation continues safely, **Then** the utility reports the
   affected item and reason, processes remaining safe items, and summarizes
   successes, skips, warnings, and failures.

### Edge Cases

- An optional ecosystem manifest is missing or empty.
- A required manifest directory or APT manifest is missing, unreadable, or
  malformed.
- Manifest files contain blank lines, comments, Windows CRLF endings, leading
  or trailing whitespace, duplicate entries, or entries with internal whitespace.
- An optional package manager or GNOME session is unavailable.
- A listed item is already installed, unavailable, or fails independently of
  other entries.
- The operator lacks required privileges for an APT or repository change.
- A dry run encounters an operation that would otherwise write a manifest,
  add a remote, or change installed software.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The utility MUST provide `discover`, `install`, `help`, and
  `version` subcommands and MUST reject invalid flags with an actionable error
  and non-zero status.
- **FR-002**: Discovery and installation MUST accept `--manifest-dir <path>`.
  When omitted, both commands MUST use `./manifests/`. Installation MUST report
  a critical error if the effective manifest directory is missing.
- **FR-003**: The utility MUST support `--dry-run`, `--verbose`, and `--no-color`
  on applicable commands. Installation MUST also support `--skip-update`.
  Discovery MUST support `--include-base-packages` to include packages otherwise
  excluded as Ubuntu base/core noise.
- **FR-004**: Discovery MUST inspect installed selections and write manifest
  data only. It MUST NOT install, remove, or update software or alter other
  system configuration.
- **FR-005**: Discovery MUST create `apt.list`, `flatpak.list`, `snap.list`, and
  `gnome-extensions.list` as separate plain-text files, including an empty or
  header-only file when an optional backend is unavailable.
- **FR-006**: The APT manifest MUST prioritize manually selected packages and
  exclude Ubuntu base/core packages unless the user opts in. Entries MUST be
  normalized, sorted, and deduplicated.
- **FR-007**: When Flatpak is available, discovery MUST record installed
  application IDs. When Snap is available, it MUST record installed non-base
  Snap package names and preserve classic-confinement information in a
  companion manifest. When GNOME extension discovery is available, it MUST
  record installed extension UUIDs.
- **FR-008**: Installation MUST apply entries in a deterministic order: APT,
  Flatpak, Snap, then GNOME extensions. An absent optional ecosystem manifest
  MUST be treated as an empty selection. The APT manifest MUST be present and
  readable for an installation run.
- **FR-009**: Installation MUST refresh APT metadata once before APT package
  operations unless `--skip-update` is supplied. It MUST check installed state
  before applying each selection and MUST apply only missing APT packages.
- **FR-010**: Installation MUST ensure the Flathub source is available before
  applying Flatpak entries. It MUST apply missing Flatpak applications and
  MUST preserve classic confinement when applying Snap entries.
- **FR-011**: Installation MUST install and enable listed GNOME extensions only
  when a supported GNOME session and extension management capability are
  available. Otherwise, it MUST report a warning and continue other safe work.
- **FR-012**: Installation MUST report already-satisfied selections as skipped
  and MUST NOT reapply them unnecessarily on subsequent runs.
- **FR-013**: Missing required tools, insufficient privileges for critical
  operations, unreadable or malformed required manifests, APT metadata update
  failure, and required APT installation failure MUST produce an actionable
  error and a non-zero exit status. Critical failures MUST stop further
  processing immediately.
- **FR-014**: Missing optional ecosystem tools and individual Flatpak, Snap, or
  extension failures MUST be reported prominently, MUST NOT fail silently, and
  MUST NOT prevent safe processing of remaining items. By default, these
  degraded outcomes MUST be included in the final summary without aborting the
  run. An optional `--strict` flag MUST cause a non-zero final status when
  requested non-critical work is skipped or fails.
- **FR-015**: The utility MUST report structured `INFO`, `OK`, `WARN`, and
  `ERROR` statuses and provide an end-of-run summary of completed actions,
  already-satisfied items, skips, and failures. `--verbose` MUST provide
  additional operational detail; `--no-color` MUST disable color formatting.
- **FR-016**: Manifest readers MUST support blank lines and `#` comments,
  remove CRLF carriage returns and surrounding whitespace, and prevent entries
  containing internal whitespace from being passed as package or application
  names. Invalid entries MUST be reported and skipped safely.
- **FR-017**: Dry-run mode MUST clearly report planned manifest writes and
  software or source changes and MUST NOT apply any of them.
- **FR-018**: The utility MUST run on standard Ubuntu Bash environments with
  Bash 4.3 or later and MUST NOT require Python, jq, or other additional
  runtime dependencies.

### Key Entities *(include if data involved)*

- **Software selection**: An installed package, application, Snap, or extension
  identified by its ecosystem and normalized name or identifier.
- **Manifest set**: The separate ecosystem files representing selections to
  capture or apply, including optional metadata such as Snap classic status.
- **Run result**: The status of one discovery or installation operation,
  including actions, skips, warnings, failures, and summary counts.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: For an unchanged test machine, two consecutive discovery runs
  produce byte-identical manifest files with zero duplicate entries.
- **SC-002**: Discovery performs zero software installation, removal, or update
  actions in a test run.
- **SC-003**: In a test set of already-satisfied selections, a second install
  run performs zero redundant package, application, Snap, or extension
  installations.
- **SC-004**: Every simulated critical failure produces a non-zero result and
  identifies the failed operation; every simulated optional-backend or
  individual-item failure appears in the final summary.
- **SC-005**: In dry-run tests, 100% of planned actions are reported and zero
  manifest or system changes are applied.
- **SC-006**: Operators can identify completed, already-satisfied, skipped,
  and failed work from the final run summary without inspecting system logs.

## Assumptions

- The target is an Ubuntu LTS system; GNOME extension operations are available
  only in a compatible active GNOME session.
- Both commands use `./manifests/` when `--manifest-dir` is omitted.
- `apt.list` is required for installation; Flatpak, Snap, and GNOME extension
  manifests are optional and may be absent.
- Snap names remain clean one-per-line entries in `snap.list`; a companion
  `snap-classic.list` identifies entries requiring classic confinement.
- If an optional ecosystem command-line tool is unavailable, that ecosystem is
  skipped with a warning rather than automatically installing the missing
  optional tool. If Flatpak is available but its Flathub source is not, the
  utility makes the source available before applying Flatpak selections.
- Entries with internal whitespace are invalid identifiers and are skipped
  with a warning rather than being rewritten into potentially different names.
- Dry-run discovery previews manifest contents but does not write files.
- The operator has network connectivity for repository refreshes and software
  sources, and has root or sudo privileges for critical system-level changes.
- The required Bash version and absence of additional runtime dependencies are
  compatibility constraints supplied for this feature; they do not prescribe
  internal architecture or implementation details.
