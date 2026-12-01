# Feature Specification: Benchkit Project Rename

**Feature Branch**: `002-project-rename`

**Created**: 2026-12-01

**Status**: Draft

**Input**: User description: "Rename the project from Postershinstall to Benchkit. Identify all affected names, paths, documentation, build configuration, and compatibility considerations. — Create the specification."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Use Benchkit as the Project Name (Priority: P1)

An administrator or developer encounters the project under its new name, Benchkit, and uses the new canonical command to discover or install software selections.

**Why this priority**: The new name and command are the central user-visible outcome of the rename.

**Independent Test**: Follow the updated quick-start instructions from a clean checkout and complete help, discovery, and installation-preview flows using the Benchkit command.

**Acceptance Scenarios**:

1. **Given** a user follows the current project instructions, **When** they invoke the documented canonical command, **Then** help, discovery, and installation-preview behavior is available under the Benchkit name.
2. **Given** a user sees the project name in its user-facing documentation and command output, **When** they identify the product, **Then** Benchkit is presented as the current name.

---

### User Story 2 - Continue Existing Postershinstall Workflows (Priority: P1)

An existing user continues to run scripts or instructions that invoke `postershinstall` and continues to use their existing manifests and APT repository configuration.

**Why this priority**: A name change should not strand existing users or make their saved software selections unusable.

**Independent Test**: Run the existing command and the new command against the same test manifests and verify equivalent results without changing the saved manifests or existing repository files.

**Acceptance Scenarios**:

1. **Given** an existing checkout or script invokes `postershinstall`, **When** the user runs a supported command, **Then** it continues to produce the same result and exit status as the corresponding Benchkit command.
2. **Given** a user has existing ecosystem manifests, **When** they use Benchkit with those manifests, **Then** the files and their contents remain readable and are not moved or rewritten automatically.
3. **Given** APT repository or key files created with the Postershinstall prefix already exist, **When** the user runs Benchkit, **Then** those files remain intact and are recognized so the rename does not create duplicate repository configuration.

---

### User Story 3 - Understand the Rename and Its Scope (Priority: P2)

A maintainer or contributor updates the project and its user-facing materials without introducing a new build or installation step.

**Why this priority**: Consistent names across documentation and verification prevent confusion and avoid regressions during the transition.

**Independent Test**: Review the rename inventory, search the current project for old-brand references, and run the existing test scripts against both command names.

**Acceptance Scenarios**:

1. **Given** a contributor consults the project documentation, **When** they look for setup, command, or test instructions, **Then** the new name and canonical command are shown, with old-name details clearly identified only where compatibility or historical context requires them.
2. **Given** the repository has no separate package or build manifest, **When** the rename is complete, **Then** users can still run the project directly without a new build step or runtime dependency.

### Edge Cases

- Both the new and legacy command files are present in the same checkout.
- Existing scripts refer to an absolute path ending in `postershinstall`.
- A user has old-prefix APT source or key files alongside files created after the rename.
- Existing manifests contain old-brand generated-by comments, or are stored in a user-selected directory whose name includes `postershinstall`.
- Documentation or test fixtures intentionally mention the previous name to explain migration or historical behavior.
- A user runs the legacy command after the canonical command has been updated or relocated.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Benchkit MUST be the canonical public name in the project title, user-facing descriptions, command help, and version output.
- **FR-002**: The project MUST provide a canonical `benchkit` command for all currently supported operations and options.
- **FR-003**: The existing `postershinstall` command MUST remain usable as a compatibility alias and MUST preserve the canonical command's behavior and exit status for supported operations.
- **FR-004**: The rename MUST preserve the current command capabilities, option names, manifest formats, default manifest location, and supported runtime requirements.
- **FR-005**: The rename MUST NOT move, delete, or automatically rewrite existing user manifests or their user-selected directory paths. Existing manifest contents MUST remain readable, including old generated-by comments.
- **FR-006**: Newly generated manifest comments and temporary artifacts MUST use Benchkit branding. Existing files in user-selected locations MUST NOT be changed merely to update their branding.
- **FR-007**: Newly created APT source and key filenames MUST begin with the exact prefix `benchkit-`. Existing `postershinstall-` APT files MUST remain intact, be treated as files belonging to this project when checking for duplicates, and MUST NOT be copied, renamed, or deleted automatically.
- **FR-008**: Existing documentation MUST identify Benchkit and its canonical command. `README.md` MUST include a clearly titled `Migration and compatibility` section naming the canonical `./benchkit` command, the `./postershinstall` compatibility command, the unchanged status of existing manifest paths and contents, and the preservation and recognition of existing `postershinstall-` APT files. References to Postershinstall MUST remain only when clearly needed for backward compatibility or historical accuracy.
- **FR-009**: Existing command and option regression scenarios MUST run through both command names and assert equivalent functional results and exit statuses. Tests MUST also verify unchanged manifest behavior and coexistence with old-prefix APT files.
- **FR-010**: The rename MUST preserve direct use from a checkout without requiring a new build step or additional runtime dependency.
- **FR-011**: The project MUST NOT require changing the user's local checkout directory or GitHub repository slug as part of this rename.

### Rename Surface

The current repository scan identifies the following names and paths to account for:

- **Project command and identity**: root executable `postershinstall`, including its usage and version text; the new canonical name is `benchkit`.
- **Runtime-generated names**: temporary-file and temporary-directory templates in `lib/discover.sh`, `lib/discover_apt.sh`, `lib/install.sh`, `lib/manifests.sh`, and `lib/apt_repos.sh`; generated manifest comments in `lib/manifests.sh`; and the APT source/key prefix and self-file recognition in `lib/apt_repos.sh`.
- **User documentation**: `README.md`, including command examples, the example manifest directory, generated-file examples, and the APT repository path description.
- **Project governance**: `.specify/memory/constitution.md`, including its title and description of which scripts and changes it governs.
- **Existing design documentation**: `specs/001-ubuntu-software-replay/spec.md`, `plan.md`, `research.md`, `contracts/cli.md`, `quickstart.md`, and `tasks.md`. These should describe the current project as Benchkit while retaining old names where required to explain historical artifacts or compatibility.
- **Verification**: `tests/test_discover.sh`, `tests/test_install_idempotency.sh`, and `tests/test_manifests.sh`, including expected command paths, APT filenames, and generated comments.
- **Existing manifest data**: ecosystem files under `manifests/` may contain Postershinstall-generated comments. Their paths, entries, and formats are user data and are not rename targets.
- **Build and packaging configuration**: no separate package manifest, build file, or packaging configuration is present in the tracked project inventory. The executable and shell test scripts are the relevant launch and verification surfaces; no new build configuration is required for the rename.

### Key Entities *(include if feature involves data)*

- **Canonical command**: The Benchkit entry point that exposes the existing discovery, installation, help, and version workflows.
- **Compatibility alias**: The previous Postershinstall entry point, retained to preserve existing user invocations.
- **Manifest set**: Existing user-owned ecosystem files and their unchanged paths and formats.
- **APT source and key files**: Project-created system configuration files that use the new prefix for new files while remaining compatible with files using the old prefix.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% of the existing supported command and option regression scenarios pass through both `benchkit` and `postershinstall` with matching functional results and exit statuses; help and version text identify Benchkit through either command.
- **SC-002**: Existing manifest paths and contents remain byte-for-byte unchanged after the rename and remain usable through both command names.
- **SC-003**: Every current user-facing command example and project description uses Benchkit as the current name; every remaining Postershinstall reference is attributable to a documented compatibility or historical use.
- **SC-004**: Repeated Benchkit runs create zero duplicate project APT source definitions when old-prefix files are already configured.
- **SC-005**: Users can complete the documented entry workflow without acquiring a new build tool, package-installation step, or runtime dependency.
- **SC-006**: The `Migration and compatibility` section in `README.md` contains all four required facts from FR-008, and a documentation audit confirms 4 of 4 facts are present and accurate.

## Assumptions

- Benchkit is the exact canonical spelling and capitalization for the project name and command.
- The previous `postershinstall` command remains a compatibility alias until a separate, explicitly announced change removes it; this rename does not set a removal date.
- Existing manifest schemas, default locations, and user-chosen directory names are unchanged. Existing manifest data is not migrated or rewritten.
- New APT artifacts use the exact `benchkit-` prefix, while old-prefix files continue to be recognized and preserved to prevent duplicate configuration.
- Historical references in design artifacts may remain when they describe what existed at the time; current descriptions and instructions use Benchkit.
- Renaming the hosting repository slug, the user's local checkout directory, and any external clone URLs is outside this feature's scope.
- Since the repository has no separate build or package configuration, the rename is verified through the existing executable and shell test scripts rather than by adding a build system.
