# Tasks: Benchkit Project Rename

**Input**: Design documents from `specs/002-project-rename/`

**Prerequisites**: `plan.md`, `spec.md`, `research.md`, `data-model.md`, `contracts/cli.md`, `quickstart.md`

**Tests**: Test work is included because FR-009 explicitly requires coverage for the canonical and then-available compatibility entry points, preserved manifests, and existing project-prefixed APT configuration.

**Organization**: Tasks are grouped by the three prioritized user stories in `spec.md`. Test changes precede their implementation tasks.

## Format: checkbox, sequential task ID, optional parallel marker, optional story label, and action with path

- **[P]**: Tasks can run in parallel because they touch different files and have no dependency on incomplete tasks.
- **[US1]**, **[US2]**, or **[US3]**: Required user-story label for story-phase tasks.
- Every task description identifies the file or files to change or validate.

## Phase 1: Setup

**Purpose**: Reuse the current shell CLI, repository layout, and test harness.

No setup changes are required; no build system or new dependencies are being introduced.

---

## Phase 2: Foundational

**Purpose**: Establish blocking shared infrastructure before user-story work.

No foundational changes are required. The existing entrypoint, libraries, and shell tests provide the required infrastructure.

---

## Phase 3: User Story 1 - Use Benchkit as the Project Name (Priority: P1) 🎯 MVP

**Goal**: Provide a canonical `benchkit` command and present Benchkit as the current project name without changing existing CLI behavior.

**Independent Test**: From a checkout, run `./benchkit help`, `./benchkit version`, and discovery in dry-run mode; run `bash tests/test_discover.sh` and `bash tests/test_manifests.sh`. Confirm command behavior is preserved and new output identifies Benchkit.

### Tests for User Story 1

- [X] T001 [P] [US1] Make CLI invocations selectable through `CLI_PATH` (defaulting to the root `benchkit`) and add help, version, and discovery coverage in `tests/test_discover.sh`; confirm the new checks fail before implementation.
- [X] T002 [P] [US1] Assert that newly generated manifest comments identify Benchkit in `tests/test_manifests.sh`, covering the `Manifest Set.New generated comment` definition in `data-model.md`; confirm the assertion fails before implementation.

### Implementation for User Story 1

- [X] T003 [P] [US1] Add the canonical CLI entrypoint at `benchkit`, preserving operations, options, output, and exit behavior per `data-model.md` fields `CLI Entrypoint.Canonical path`, `CLI Entrypoint.Supported operations`, `CLI Entrypoint.Arguments and options`, `CLI Entrypoint.Output and exit behavior`, `Project Identity.Canonical display name`, and `Project Identity.Canonical command`; retain `set -euo pipefail` and safely quote expansions.
- [X] T004 [P] [US1] Change newly generated temporary names and manifest comments to Benchkit in `lib/discover.sh`, `lib/discover_apt.sh`, `lib/install.sh`, and `lib/manifests.sh`; preserve paths, formats, and existing comments per `data-model.md` fields `Manifest Set.Existing file paths`, `Manifest Set.Existing entry format and contents`, `Manifest Set.Existing user-selected directory`, `Manifest Set.New generated comment`, and `Manifest Set.Existing old-brand comment`.
- [X] T005 [P] [US1] Update the project title, command examples, sample manifest directory, generated-file example, and APT filename description in `README.md`; add a `Migration and compatibility` section with all four FR-008 facts, following `Project Identity.Current user-facing documentation` in `data-model.md`.
- [X] T006 [US1] Run the canonical-entrypoint and generated-manifest regression tests in `tests/test_discover.sh` and `tests/test_manifests.sh`; confirm discovery preview does not write manifests or change installed software.

**Checkpoint**: The new command is independently usable, the README documents it, and generated manifest output uses the new name.

---

## Phase 4: User Story 2 - Continue Existing User Workflows (Priority: P1)

**Goal**: Keep existing command invocations, manifests, and APT configuration working while creating new APT files under the Benchkit prefix.

**Independent Test**: Run the same supported operation through the canonical and then-available compatibility entry points; verify matching results and exit statuses, unchanged existing manifest content, and no duplicate APT source when an existing project-prefixed file exists.

### Tests for User Story 2

- [X] T007 [P] [US2] Make CLI invocations selectable through `CLI_PATH` in `tests/test_install_idempotency.sh` and add failing checks for then-available compatibility behavior/status, unchanged manifests, an existing source file with the previous project-specific prefix, and newly created `benchkit-` filenames; cover the cited `data-model.md` fields `Project Identity.Previous-name behavior`, `Manifest Set.Existing file paths`, `Manifest Set.Existing entry format and contents`, `Manifest Set.Existing user-selected directory`, `Manifest Set.Existing old-brand comment`, and `Project-Managed APT Artifacts.Existing old-prefix files`.

### Implementation for User Story 2

- [X] T008 [P] [US2] Replace the original root CLI implementation with a compatibility launcher that used `set -euo pipefail`, safely quoted its path and `"$@"`, and delegated to `benchkit` with the same exit status; the launcher was removed by the subsequent identity cleanup, following `data-model.md` fields `CLI Entrypoint.Compatibility path`, `Project Identity.Previous command name`, and `Project Identity.Previous-name behavior` and Principle II in `.specify/memory/constitution.md`.
- [X] T009 [P] [US2] Write APT source/key files with the exact `benchkit-` prefix, recognize both old and new prefixes for duplicate detection, and rename the repository temporary-directory template to `benchkit-repo.XXXXXX` in `lib/apt_repos.sh`; preserve existing files and use repository URI identity per `data-model.md` fields `Project-Managed APT Artifacts.New source/key prefix`, `Project-Managed APT Artifacts.Existing source/key prefix`, `Project-Managed APT Artifacts.Repository identity`, `Project-Managed APT Artifacts.Existing old-prefix files`, `Project-Managed APT Artifacts.Automatic rename or deletion`, and `Project-Managed APT Artifacts.Temporary directory template`.
- [X] T010 [US2] Run the compatibility and APT idempotency tests in `tests/test_install_idempotency.sh`; confirm both command names have equivalent results and old-prefix files are neither duplicated nor modified.

**Checkpoint**: Existing invocations and APT configurations remain usable alongside newly named artifacts.

---

## Phase 5: User Story 3 - Understand the Rename and Its Scope (Priority: P2)

**Goal**: Align project governance and existing design documents with the new current name while retaining necessary historical and compatibility references.

**Independent Test**: Review the constitution and prior design artifacts, then audit remaining old-name references in those documents; every remaining reference must be historical or explicitly about compatibility.

### Documentation and Governance

- [X] T011 [P] [US3] Update the title and project-scope wording in `.specify/memory/constitution.md` to Benchkit, record the identity-only amendment in its sync impact report, and increment the constitution version by PATCH without changing its principles.
- [X] T012 [P] [US3] Update current project identity references, while retaining historical wording only where it describes prior behavior, in `specs/001-ubuntu-software-replay/spec.md`, `specs/001-ubuntu-software-replay/plan.md`, and `specs/001-ubuntu-software-replay/research.md`.
- [X] T013 [P] [US3] Update current command and project references, while retaining necessary compatibility examples, in `specs/001-ubuntu-software-replay/contracts/cli.md`, `specs/001-ubuntu-software-replay/quickstart.md`, and `specs/001-ubuntu-software-replay/tasks.md`.
- [X] T014 [US3] Audit current and historical name references in `README.md`, `.specify/memory/constitution.md`, and `specs/001-ubuntu-software-replay/`; verify the README's four FR-008 compatibility facts and confirm no instructions require renaming the local checkout or GitHub repository slug.

**Checkpoint**: Current project documentation and governance identify Benchkit consistently, with old-name references clearly scoped.

---

## Phase 6: Polish & Cross-Cutting Validation

**Purpose**: Validate that the complete rename preserves behavior and has no unexplained old-name references.

- [X] T015 Run `tests/test_discover.sh` and `tests/test_install_idempotency.sh` once each with `CLI_PATH` set to the canonical command and again with it set to the then-available compatibility entry point; run `bash tests/test_manifests.sh` once, then audit previous-name references across `README.md`, `lib/`, `tests/`, `.specify/memory/constitution.md`, `specs/`, and existing `manifests/`, classifying retained references as compatibility, historical, or user data.

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No changes required; existing project structure is used.
- **Foundational (Phase 2)**: No changes required; no new shared infrastructure blocks the stories.
- **User Stories (Phase 3+)**: US1 can begin immediately. US2 depends on the canonical command from US1 because its compatibility launcher delegates to it. US3 is independent and can proceed in parallel with US1 or US2.
- **Polish (Phase 6)**: Depends on US1, US2, and US3 being complete.

### User Story Dependencies

- **User Story 1 (P1)**: No dependency on another story.
- **User Story 2 (P1)**: Depends on US1's `benchkit` entrypoint; it can start after T003 and T004 are complete.
- **User Story 3 (P2)**: No code dependency on US1 or US2; its documentation files are separate and can be updated in parallel.

### Within Each User Story

- Add or update regression tests before the implementation tasks they cover.
- US1 test tasks T001 and T002 can run in parallel. Afterward, T003, T004, and T005 can run in parallel because they touch separate files; T006 follows them.
- US2 test task T007 precedes T008 and T009. Once T007 is in place and US1's canonical command exists, T008 and T009 can run in parallel; T010 follows both.
- US3 documentation tasks T011, T012, and T013 can run in parallel; T014 follows them.

### Parallel Opportunities

- **US1**: T001 and T002 in parallel; then T003, T004, and T005 in parallel.
- **US2**: T008 and T009 in parallel after T007 and completion of US1's canonical command.
- **US3**: T011, T012, and T013 in parallel.
- **Across stories**: US3 can run in parallel with US1 and US2 because it updates separate documentation files.

## Parallel Examples

### User Story 1

```text
Task: T001 Add canonical CLI invocation coverage in tests/test_discover.sh
Task: T002 Add the generated manifest name assertion in tests/test_manifests.sh
```

After both tests are ready:

```text
Task: T003 Add the canonical CLI in benchkit
Task: T004 Update generated names in lib/discover.sh, lib/discover_apt.sh, lib/install.sh, and lib/manifests.sh
Task: T005 Update current usage and examples in README.md
```

### User Story 2

```text
Task: T008 Record the temporary compatibility launcher
Task: T009 Update APT naming and old-prefix recognition in lib/apt_repos.sh
```

### User Story 3

```text
Task: T011 Update project identity in .specify/memory/constitution.md
Task: T012 Update prior specification, plan, and research documents under specs/001-ubuntu-software-replay/
Task: T013 Update prior CLI contract, quickstart, and task documents under specs/001-ubuntu-software-replay/
```

## Implementation Strategy

### MVP First (User Story 1)

1. Add failing canonical-command and generated-comment checks.
2. Add `benchkit`, update newly generated naming, and update the README.
3. Run the discovery and manifest tests independently.
4. Stop at the US1 checkpoint; the CLI is usable under its new name without changing user data, and the README names the legacy command and data-compatibility guarantees.

### Incremental Delivery

1. Complete US1 to provide the new canonical command.
2. Complete US2 to preserve legacy invocations and old APT configuration.
3. Complete US3 to align governance and historical design documentation.
4. Run all shell tests and the old-name reference audit.

### Parallel Team Strategy

1. In US1, one contributor can add test assertions while another prepares the canonical entrypoint and module branding changes after the tests are specified.
2. Once US1's canonical command exists, separate contributors can implement the legacy launcher and APT prefix compatibility in their distinct files.
3. Documentation updates in US3 can proceed independently from the code changes, with a final reference audit after all work is integrated.

## Notes

- Every task uses the required checkbox, sequential ID, optional parallel/story labels, and explicit file path.
- Story labels map to the stories in `specs/002-project-rename/spec.md`.
- The existing shell test scripts are used; no build configuration or runtime dependency is added.

## Phase 7: Convergence

- [X] T016 Add byte-for-byte preservation coverage for all six manifest files, including former-brand comments and a user-selected path containing the previous project name, through the then-available entry points in `tests/test_install_idempotency.sh`; per FR-005, SC-002, and FR-009 (partial).
- [X] T017 Snapshot and compare the contents of existing project-prefixed APT source and key files after duplicate detection in `tests/test_install_idempotency.sh`; per FR-007 and US2/AC3 (partial).
