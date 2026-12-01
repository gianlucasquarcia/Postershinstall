# Tasks: Ubuntu Software Discovery and Replay

**Input**: Design documents from `specs/001-ubuntu-software-replay/`

**Prerequisites**: `plan.md`, `spec.md`, `research.md`, `data-model.md`,
`contracts/`, and `quickstart.md`

**Tests**: Test tasks are included because the feature plan explicitly calls
for mocked discovery, parser, idempotency, dry-run, and failure tests.

**Organization**: Tasks are grouped by user story so each feature increment
can be implemented and validated independently after the shared foundation.

**Historical paths**: This task list records the original implementation;
references to the `postershinstall` executable describe its historical
canonical path, now retained as a compatibility launcher.

## Phase 1: Setup

**Purpose**: Create the single-project Bash CLI layout from `plan.md`.

- [X] T001 Create the executable skeleton at `postershinstall` and the `lib/` and `tests/` directories

---

## Phase 2: Foundational

**Purpose**: Implement strict-mode utilities, manifest handling, and CLI
argument handling required by all user stories.

- [X] T002 [P] Add manifest parsing and canonicalization cases in `tests/test_manifests.sh`
- [X] T003 [P] Implement strict mode, timestamped logging, color controls, and dry-run command wrapper in `lib/common.sh`
- [X] T004 Implement manifest readers and atomic canonical writers in `lib/manifests.sh`; follow `data-model.md` constraints for `Manifest Set.Directory`, `Manifest Set.apt.list`, `Manifest Set.flatpak.list`, `Manifest Set.snap.list`, `Manifest Set.snap-classic.list`, `Manifest Set.gnome-extensions.list`, `Manifest Entry.Ecosystem`, `Manifest Entry.Identifier`, and `Manifest Entry.Classic confinement`
- [X] T005 [P] Implement subcommand/option parsing, help/version output, and dispatch in `postershinstall`; follow `data-model.md` fields `Run.Mode`, `Run.Manifest directory`, `Run.Dry-run`, `Run.Strict`, and `Run.Verbose / no-color`

**Checkpoint**: Shared parsing, logging, path validation, and manifest contracts
are ready for story-specific modules.

---

## Phase 3: User Story 1 - Capture Installed Software (Priority: P1) 🎯 MVP

**Goal**: Discover installed APT packages, Flatpak apps, Snaps, and GNOME
extensions into stable per-ecosystem manifests without changing installed
software.

**Independent Test**: Run `bash tests/test_discover.sh` with stubbed host tools.
Verify all four core files are created, sorted, unique, identical on a repeated
run, and that no stubbed installation/update command was invoked.

### Tests for User Story 1

- [X] T006 [US1] Add mocked discovery, deterministic-output, and non-mutation tests in `tests/test_discover.sh`

### Implementation for User Story 1

- [X] T007 [P] [US1] Implement manually selected APT package discovery and base-package filtering in `lib/discover_apt.sh`; follow `data-model.md` fields `Software Selection.Ecosystem identifier` and `Software Selection.Normalized name`
- [X] T008 [P] [US1] Implement Flatpak application discovery and unavailable-tool warnings in `lib/discover_flatpak.sh`
- [X] T009 [P] [US1] Implement Snap discovery, base-snap filtering, and classic-confinement capture in `lib/discover_snap.sh`; follow `data-model.md` field `Manifest Entry.Classic confinement`
- [X] T010 [P] [US1] Implement installed GNOME extension UUID discovery and unavailable-session warnings in `lib/discover_gnome.sh`
- [X] T011 [US1] Implement ordered discovery orchestration and four-manifest output in `lib/discover.sh`, then connect it to `postershinstall`

**Checkpoint**: User Story 1 is independently usable; a repeat discovery run
produces byte-identical manifests and causes no software mutation.

---

## Phase 4: User Story 2 - Recreate Software Selections (Priority: P2)

**Goal**: Apply manifest entries in deterministic ecosystem order, skip
already-satisfied selections, and distinguish critical errors from optional
degraded results.

**Independent Test**: Run `bash tests/test_install_idempotency.sh` against
temporary manifests and command stubs. Verify the second run issues no
installation calls for satisfied selections, critical APT failures exit
non-zero immediately, and optional failures are reported while safe work
continues.

### Tests for User Story 2

- [X] T012 [P] [US2] Add mocked installer idempotency, critical APT failure, optional-backend, and Snap-classic tests in `tests/test_install_idempotency.sh`

### Implementation for User Story 2

- [X] T013 [P] [US2] Implement APT privilege checks, one-time metadata refresh, installed-state checks, and critical package installation in `lib/install_apt.sh`; follow `data-model.md` field `Software Selection.State`
- [X] T014 [P] [US2] Implement Flatpak remote readiness, installed-state checks, and warned per-app installation failures in `lib/install_flatpak.sh`
- [X] T015 [P] [US2] Implement Snap daemon availability, installed-state checks, and classic-aware installation in `lib/install_snap.sh`
- [X] T016 [P] [US2] Implement GNOME session checks, UUID remote installation with Shell confirmation, and extension enabling in `lib/install_gnome.sh`
- [X] T017 [US2] Implement installation orchestration in APT/Flatpak/Snap/GNOME order, required `apt.list` handling, optional-manifest skips, and safe continuation in `lib/install.sh`, then connect it to `postershinstall`

**Checkpoint**: User Story 2 is independently testable using manifest fixtures;
it does not require User Story 1 to have run on the target machine.

---

## Phase 5: User Story 3 - Preview and Diagnose a Run (Priority: P3)

**Goal**: Make dry-run previews and end-of-run summaries sufficient for an
operator to distinguish planned changes, completed work, skips, and failures.

**Independent Test**: Run the discovery and install test suites in dry-run
mode. Confirm no writes or package-manager mutations occur, each planned
operation is identified, and the final counts reflect the observed run.

### Tests for User Story 3

- [X] T018 [P] [US3] Add discovery dry-run assertions for no manifest writes and planned-output reporting in `tests/test_discover.sh`
- [X] T019 [P] [US3] Add installer dry-run and final-summary assertions in `tests/test_install_idempotency.sh`

### Implementation for User Story 3

- [X] T020 [US3] Implement run outcome counters and summary formatting in `lib/common.sh`; follow `data-model.md` fields `Run.Outcomes` and `Run.Result`
- [X] T021 [US3] Wire dry-run previews, outcome recording, final summaries, and `--strict` exit behavior through `lib/discover.sh`, `lib/install.sh`, and `postershinstall`; follow `data-model.md` fields `Run.Mode`, `Run.Manifest directory`, `Run.Dry-run`, `Run.Strict`, and `Run.Verbose / no-color`

**Checkpoint**: Discovery and installation provide consistent preview and
summary behavior, including when a run is degraded but not critically failed.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Verify implementation against the constitution, design contracts,
and documented end-to-end scenarios.

- [X] T022 Run all mocked suites in `tests/test_manifests.sh`, `tests/test_discover.sh`, and `tests/test_install_idempotency.sh`; validate `specs/001-ubuntu-software-replay/quickstart.md` and confirm every script uses Bash 4.3-compatible strict mode without unguarded `eval` or `rm -rf`

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies.
- **Foundational (Phase 2)**: Depends on T001; blocks all user-story work.
- **User Stories (Phases 3-5)**: Depend on foundational tasks T003-T005.
- **Polish (Phase 6)**: Depends on all three user stories.

### User Story Dependencies

- **User Story 1 (P1)**: Depends on the foundation; independent of other
  stories.
- **User Story 2 (P2)**: Depends on the foundation; uses manifest fixtures and
  is independent of User Story 1.
- **User Story 3 (P3)**: Depends on both discovery and installer flows because
  it validates their shared dry-run and reporting behavior.

### Within Each User Story

- Add the story's mocked tests before its implementation tasks.
- User Story 1 backend modules T007-T010 can be implemented in parallel; T011
  integrates them after they are complete.
- User Story 2 backend modules T013-T016 can be implemented in parallel; T017
  integrates them after they are complete.
- User Story 3 test tasks T018 and T019 can run in parallel; implement summary
  behavior after the tests are in place.

## Parallel Execution Examples

### User Story 1

After T006 and the foundation, these independent modules can be assigned in
parallel:

```text
T007 lib/discover_apt.sh
T008 lib/discover_flatpak.sh
T009 lib/discover_snap.sh
T010 lib/discover_gnome.sh
```

Complete T011 after all four modules are ready.

### User Story 2

After T012 and the foundation, these independent installer modules can be
assigned in parallel:

```text
T013 lib/install_apt.sh
T014 lib/install_flatpak.sh
T015 lib/install_snap.sh
T016 lib/install_gnome.sh
```

Complete T017 after all four modules are ready.

### User Story 3

After User Stories 1 and 2, the two test files can be updated in parallel:

```text
T018 tests/test_discover.sh
T019 tests/test_install_idempotency.sh
```

Complete T020 and T021 in order after the tests are in place.

## Implementation Strategy

### MVP First

1. Complete Setup and Foundational phases.
2. Complete User Story 1 to deliver deterministic, non-mutating inventory
   capture as the first usable increment.
3. Validate User Story 1 independently using its stubbed discovery tests.
4. Add installation (User Story 2), then shared preview/reporting behavior
   (User Story 3).

### Incremental Delivery

1. Foundation enables parsing, logging, and the CLI.
2. User Story 1 delivers manifests without installing software.
3. User Story 2 applies those manifests idempotently with critical error
   handling.
4. User Story 3 completes safe preview and cross-ecosystem run summaries.

## Phase 7: Convergence

- [X] T023 Add timestamped execution and outcome logs for every system/configuration mutation, including APT update, Flathub remote-add, and GNOME D-Bus extension installation, per Constitution VI (contradicts; CRITICAL)
- [X] T024 Ensure GNOME extension mutations run as the active desktop user; otherwise warn and skip, per plan: GNOME session decision (partial)

## Phase 8: Post-delivery improvements (spec FR-019 to FR-023)

- [X] T025 [US1] Exclude hardware-specific kernel, bootloader, and driver packages from `apt.list` unless `--include-base-packages` in `lib/discover_apt.sh` (FR-019)
- [X] T026 [US1] Discover third-party repositories with embedded signing keys into `apt-repos.list` in `lib/apt_repos.sh`, `lib/discover_apt.sh`, and `lib/discover.sh` (FR-020)
- [X] T027 [US2] Skip APT packages with no installation candidate with a warning naming recorded repositories in `lib/install_apt.sh` (FR-021)
- [X] T028 [US2] Add opt-in `--add-repos` to `postershinstall`, `lib/install.sh`, and `lib/apt_repos.sh`: validate entries, skip existing repositories (including other source files), log key fingerprints, support dry-run (FR-022)
- [X] T029 [US3] Add the per-item recap (`recap_add`, `skip_entries`, `log_recap`) in `lib/common.sh` and the installer modules, printed before the summary and on critical abort (FR-023)
- [X] T030 Add tests for T025-T029 in `tests/test_discover.sh` and `tests/test_install_idempotency.sh`, and document them in `README.md`
