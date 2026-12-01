# Feature Specification: Remove the Previous Project Identity

**Feature Branch**: `003-remove-legacy-identity`

**Created**: 2026-12-01

**Status**: Draft

**Input**: User description: "Make Benchkit the sole project identity and remove every trace of the retired identity and command from current repository files."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Use Benchkit Exclusively (Priority: P1)

A user or contributor finds Benchkit as the only project identity and uses its canonical command for all supported workflows.

**Why this priority**: Removing ambiguous naming and obsolete entry points is the central outcome of this change.

**Independent Test**: Search the current repository contents and paths for the retired identity, then run the documented Benchkit command and its regression tests.

**Acceptance Scenarios**:

1. **Given** a user follows any current project instruction, **When** they identify the product or run a supported operation, **Then** they encounter only Benchkit and its canonical command.
2. **Given** the repository is checked out, **When** a user inspects its root executables, **Then** the former compatibility executable is absent and every supported workflow remains available through Benchkit.

---

### User Story 2 - Remove Obsolete Compatibility Behavior (Priority: P1)

A maintainer removes support that exists only to preserve the former command name or former APT artifact naming, while keeping normal Benchkit operation safe.

**Why this priority**: Compatibility behavior is no longer desired and must not keep the retired identity embedded in the codebase.

**Independent Test**: Run the supported workflows through Benchkit and verify that repository ownership and duplicate detection do not depend on a legacy filename prefix.

**Acceptance Scenarios**:

1. **Given** a user runs a supported operation, **When** they invoke Benchkit, **Then** it succeeds without relying on a secondary command entry point.
2. **Given** an APT repository is already enabled, **When** Benchkit checks for duplicates, **Then** it uses the repository URI across enabled source files rather than a retired filename prefix.
3. **Given** old APT files exist on a user's system, **When** the repository rename work is applied, **Then** those system files are not automatically renamed, deleted, or modified.

---

### User Story 3 - Clean Repository Content Safely (Priority: P1)

A maintainer removes the retired identity from repository-owned content without changing saved software selections or rewriting project history.

**Why this priority**: A complete source cleanup must not corrupt manifest entries or expand into unrelated repository and checkout changes.

**Independent Test**: Verify that all repository working-tree paths and file contents are free of every capitalization variant of the retired identity, while manifest entries remain unchanged.

**Acceptance Scenarios**:

1. **Given** repository-owned manifests contain a generated comment using the retired identity, **When** the cleanup is complete, **Then** the comment is updated or removed and all manifest entries remain byte-for-byte unchanged.
2. **Given** a repository-wide audit examines files and paths in the current working tree, **When** it completes, **Then** it reports zero occurrences of the retired identity.
3. **Given** the cleanup is complete, **When** a user checks the repository hosting address, local checkout path, or commit history, **Then** none has been changed by this feature.

## Edge Cases

- The retired identity appears in a different capitalization or in a filename rather than file contents.
- A hidden project file, historical design document, test fixture, generated manifest comment, or shell-test message contains the retired identity.
- An unreadable working-tree file must make the audit fail rather than be treated as clean; symlink paths are audited without following their targets.
- Existing APT sources use different filenames but configure the same repository URI.
- Existing system APT files remain after the repository cleanup and must not be automatically migrated.
- A repository-owned manifest contains comments as well as software entries; only the retired generated comment may change.
- Git history, the current remote address, and the local checkout path are outside the working-tree cleanup scope.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Benchkit MUST be the only current project identity and supported command presented in repository-owned instructions and output.
- **FR-002**: The repository MUST remove the former root-level compatibility executable and MUST expose supported operations only through the canonical Benchkit command.
- **FR-003**: The current repository working tree MUST contain zero occurrences of the retired identity in any capitalization, in either file or directory names or file contents. This includes source, tests, documentation, governance, historical specifications, fixtures, and repository-owned manifests. Version-control metadata and history are excluded.
- **FR-004**: Repository-owned manifest comments that contain the retired identity MUST be updated or removed. All non-comment manifest entries MUST remain byte-for-byte unchanged.
- **FR-005**: Newly created project APT source and key files MUST use the `benchkit-` prefix. APT duplicate detection MUST use repository URI identity across enabled source files and MUST NOT depend on any retired filename prefix.
- **FR-006**: Existing system APT source and key files MUST NOT be renamed, deleted, or modified automatically by this cleanup.
- **FR-007**: Tests and a final repository-wide audit MUST fail if the retired identity remains in any current working-tree path or file content. The audit and tests MUST NOT embed the retired identity themselves.
- **FR-008**: All supported Benchkit operations, option behavior, manifest formats, default locations, and runtime requirements MUST remain available without a new build step or runtime dependency.
- **FR-009**: This feature MUST NOT rewrite Git history, change the GitHub repository slug or remote URL, or rename the user's local checkout directory.

### Key Entities *(include if feature involves data)*

- **Repository working tree**: Current project files and paths subject to the zero-occurrence cleanup; excludes version-control metadata and history.
- **Repository-owned manifest**: A saved software-selection file whose entries remain unchanged while any obsolete generated comment is updated or removed.
- **APT source and key files**: System configuration files whose new Benchkit-generated names use the canonical prefix; existing system files are left untouched.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A final audit finds zero occurrences of the retired identity across all current working-tree paths and file contents.
- **SC-002**: 100% of existing supported command and option regression scenarios pass through the canonical Benchkit command.
- **SC-003**: 100% of non-comment entries in repository-owned manifests remain byte-for-byte unchanged after cleanup.
- **SC-004**: No repository-owned executable or command instruction exposes an obsolete entry point.
- **SC-005**: Users can complete documented workflows without acquiring a new build tool, package-installation step, or runtime dependency.
- **SC-006**: A review of the final change set confirms that no operation or tracked change alters the remote address, local checkout path, or Git history.

## Assumptions

- “Repository contents” means file and directory names and file contents in the current working tree, including hidden files; Git's internal metadata and historical commits are not working-tree content.
- Repository-owned manifests may have their generated comment changed, but their software-selection entries must remain byte-for-byte unchanged.
- Existing APT files on user systems are outside the repository cleanup and are left untouched. Duplicate detection continues to protect against configuring an already-enabled repository URI, regardless of source filename.
- Current user documentation and historical design material are both in scope; historical context must be described without spelling the retired identity.
- The GitHub repository slug, remote URL, and local checkout path are explicitly outside scope.
