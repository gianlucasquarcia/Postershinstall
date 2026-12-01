# Tasks: Remove the Previous Project Identity

**Input**: Design documents from `specs/003-remove-legacy-identity/`

**Prerequisites**: `plan.md`, `spec.md`, `research.md`, `data-model.md`, `contracts/cli.md`, and `quickstart.md`

**Tests**: Required by FR-007; add a literal-free repository audit and focused URI/manifest preservation regression coverage.

**Organization**: Tasks are grouped by the three P1 user stories in `spec.md`; repository-wide verification is the final cross-cutting phase.

## Format: checkbox, sequential task ID, optional parallel marker, optional story label, and action with path

- **[P]**: Tasks can run in parallel because they touch different files and have no dependency on incomplete tasks.
- **[US1]**, **[US2]**, or **[US3]**: Required labels for user-story tasks.
- Each task names the file or path to change or validate. The retired executable is identified by the repository audit rather than named in this file.

## Phase 1: Setup

**Purpose**: Reuse the current Bash CLI, repository layout, and test harness.

No setup changes or new dependencies are required.

---

## Phase 2: Foundational

**Purpose**: Establish a literal-free audit that verifies the zero-occurrence requirement across the whole working tree.

- [X] T001 Add `tests/test_repository_audit.sh` to scan working-tree file and directory names and regular-file contents, including hidden and ignored items, prune `.git`, audit symlink path names without following targets, fail with the path on any read error, construct the search value from a non-literal representation, and fail with offending paths; follow `data-model.md` fields `Repository Audit.Paths checked`, `Repository Audit.Contents checked`, `Repository Audit.Git metadata`, `Repository Audit.Failure condition`, `Repository Audit.Read errors`, `Repository Audit.Symlinks`, and `Repository Audit.Self-reference rule`.

**Checkpoint**: The audit test runs and reports existing matches until the user-story cleanup is complete.

---

## Phase 3: User Story 1 - Use Benchkit Exclusively (Priority: P1)

**Goal**: Keep Benchkit as the only supported command and remove the obsolete root entry point.

**Independent Test**: Run `./benchkit help`, `./benchkit version`, and the existing discovery and install-preview regressions; confirm the root executable inventory contains only the canonical command.

### Implementation for User Story 1

- [X] T002 [P] [US1] Remove the obsolete root-level compatibility executable identified by `tests/test_repository_audit.sh`; retain `./benchkit` as the sole supported executable and verify its help and version output.
- [X] T003 [P] [US1] Update current command instructions and migration text in `README.md` so they present only Benchkit and contain no retired-identity references; follow `data-model.md` fields `Project Identity.Canonical display name`, `Project Identity.Canonical command`, and `Project Identity.Supported entry points`.

**Checkpoint**: Benchkit remains usable as the sole command, and current user instructions describe only Benchkit.

---

## Phase 4: User Story 2 - Remove Obsolete Compatibility Behavior (Priority: P1)

**Goal**: Remove filename-specific APT behavior while retaining URI-based duplicate prevention and leaving existing system files untouched.

**Independent Test**: Run installer regressions with a pre-existing source under an arbitrary filename; confirm a matching repository URI is not duplicated and source/key contents do not change.

### Tests for User Story 2

- [X] T004 [US2] Replace name-specific APT fixtures and path assertions in `tests/test_install_idempotency.sh` with neutral filenames; assert the exact `benchkit-` output prefix, URI-based duplicate detection, that repository/key changes require `--add-repos` and are previewable with `--dry-run`, and byte-for-byte preservation of an existing source and key without embedding the retired identity; follow `data-model.md` fields `APT Source and Key Files.Duplicate identity`, `APT Source and Key Files.Sources inspected`, `APT Source and Key Files.New project filename prefix`, and `APT Source and Key Files.Existing system files`.

### Implementation for User Story 2

- [X] T005 [US2] Update `lib/apt_repos.sh` to check exact Benchkit source/key contents for idempotent reruns before scanning every enabled APT source by normalized repository URI; remove filename-prefix exclusions, preserve the explicit `--add-repos` opt-in for repository/key changes, and keep those changes previewable with `--dry-run`; follow `data-model.md` fields `APT Source and Key Files.Duplicate identity`, `APT Source and Key Files.Sources inspected`, and `APT Source and Key Files.New project filename prefix` (depends on T004).

**Checkpoint**: APT repository identity checks are independent of source filenames, and existing system source/key files are not changed.

---

## Phase 5: User Story 3 - Clean Repository Content Safely (Priority: P1)

**Goal**: Remove every retired-identity occurrence from the current working tree without changing manifest entries or Git metadata.

**Independent Test**: Run the repository audit over hidden, ignored, and tracked working-tree content; verify zero matches and unchanged manifest entries.

### Documentation and Repository Data

- [X] T006 [P] [US3] Use the results from `tests/test_repository_audit.sh` to remove every remaining reported occurrence from repository-owned working-tree paths and contents not covered by T002-T005 or T007, including `.specify/memory/constitution.md`, `specs/001-ubuntu-software-replay/{spec.md,plan.md,research.md,contracts/cli.md,quickstart.md,tasks.md}`, and `specs/002-project-rename/{spec.md,plan.md,research.md,data-model.md,contracts/cli.md,quickstart.md,tasks.md}`; preserve useful historical and technical content and add no new occurrence to `specs/003-remove-legacy-identity/`.
- [X] T007 [P] [US3] Update or remove only obsolete generated comments in `manifests/apt.list`, `manifests/apt-repos.list`, `manifests/flatpak.list`, `manifests/snap.list`, `manifests/snap-classic.list`, and `manifests/gnome-extensions.list` when present; compare all non-comment entries before and after, and do not force-add ignored runtime data; follow `data-model.md` fields `Manifest Set.Non-comment entries`, `Manifest Set.Obsolete generated comments`, and `Manifest Set.Ignored runtime files`.

**Checkpoint**: Documentation, historical specifications, and repository-owned manifest comments are clean while selection entries remain unchanged.

---

## Phase 6: Polish & Cross-Cutting Validation

**Purpose**: Verify the complete cleanup without changing Git history or external repository metadata.

- [X] T008 Run `tests/test_repository_audit.sh`, `tests/test_manifests.sh`, `tests/test_discover.sh`, and `tests/test_install_idempotency.sh`; confirm zero working-tree matches, preserved manifest entries, and all supported Benchkit behavior; review the final change set to confirm no operation or tracked change alters Git history, the remote address, or the checkout path.

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No changes required.
- **Foundational (Phase 2)**: T001 creates the audit used to find and verify all cleanup targets.
- **User Stories (Phase 3+)**: US1, US2, and US3 depend on T001; US2's implementation T005 depends on its regression task T004.
- **Polish (Phase 6)**: T008 depends on T002-T007.

### User Story Dependencies

- **User Story 1 (P1)**: Can proceed after T001; keeps the canonical command independently usable.
- **User Story 2 (P1)**: Can proceed after T001; T005 follows T004.
- **User Story 3 (P1)**: Can proceed after T001; its global cleanup completes the zero-occurrence requirement after US1 and US2 remove their respective surfaces.

### Parallel Opportunities

- After T001, T002 and T003 can run in parallel because they change separate root paths.
- After T001, T006 and T007 can run in parallel because documentation and manifest data are separate.
- T005 follows T004; T008 follows all cleanup tasks.

## Parallel Examples

### User Story 1

```text
Task: T002 Remove the obsolete root-level compatibility executable
Task: T003 Update current command instructions in README.md
```

### User Story 2

```text
Task: T004 Add generic-filename URI duplicate coverage in tests/test_install_idempotency.sh
```

After T004 passes:

```text
Task: T005 Update URI-based source detection in lib/apt_repos.sh
```

### User Story 3

```text
Task: T006 Clean historical and governance documentation
Task: T007 Update repository-owned manifest comments without changing entries
```

## Implementation Strategy

### MVP First (User Story 1)

1. Establish the working-tree audit in T001.
2. Remove the obsolete root command and update the README in T002-T003.
3. Validate canonical help, version, discovery, and install-preview behavior.

### Incremental Delivery

1. Complete US1 so Benchkit is the only supported command.
2. Complete US2 so APT duplicate checks remain URI-based without filename-specific behavior.
3. Complete US3 to remove historical/documentation and manifest-comment occurrences.
4. Run T008 to verify the whole working tree and regression suite.

## Notes

- The audit and all new feature documents must not contain the retired identity literally.
- Existing ignored manifests are cleaned in place but remain outside version control.
- Git history, the current remote, and the local checkout path are not changed.
