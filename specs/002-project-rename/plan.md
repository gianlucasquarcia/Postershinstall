# Implementation Plan: Benchkit Project Rename

**Branch**: `002-project-rename` | **Date**: 2026-12-01 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/002-project-rename/spec.md`

## Summary

Make Benchkit the canonical project and command name. At the time of this rename plan, a former entry point was retained as a compatibility launcher; a later cleanup removed that surface. Update user-facing and design documentation, generated artifact names, test expectations, and the project-specific APT source/key prefix. Preserve command behavior, manifest formats and locations, existing user files, direct-from-checkout use, and current runtime requirements. No build or packaging system is present or needed.

## Technical Context

**Language/Version**: Bash 4.3 or later.

**Primary Dependencies**: No additional runtime dependencies. Existing system tools remain as-is; ecosystem tools are optional where currently supported.

**Storage**: No application database. User-owned plain-text manifests and system APT source/key files retain their formats and existing locations.

**Testing**: Existing Bash test scripts: `tests/test_manifests.sh`, `tests/test_discover.sh`, and `tests/test_install_idempotency.sh`; make CLI-driven scenarios select their executable through `CLI_PATH` and run the complete discovery/install regression suite once with each command name. Test old-prefix APT files and exact `benchkit-` output filenames.

**Target Platform**: Supported Ubuntu systems with the existing Bash/runtime environment.

**Project Type**: Shell CLI.

**Performance Goals**: No performance behavior changes or additional performance targets.

**Constraints**: Keep existing command semantics and options; preserve old command invocation and existing APT files; use the exact `benchkit-` prefix for newly created APT files; do not rewrite manifests; do not add a build step or runtime dependency.

**Scale/Scope**: One CLI project, its existing documentation and test suite, generated temporary names, and project-owned APT artifacts. No user-data migration or repository-hosting rename.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle / contract | Gate | Plan alignment |
|---|---|---|
| I. Idempotency First | PASS | Both command names must preserve repeat-run behavior; new APT artifacts must not duplicate existing old-prefix definitions. |
| II. Strict Shell Safety | PASS | Both entrypoints must use `set -euo pipefail`; the compatibility launcher must quote its path and forwarded arguments. |
| III. Separation of Discovery and Installation | PASS | The rename changes names only; discovery and install side effects and opt-in repository behavior stay unchanged. |
| IV. Canonical, Clean Manifests | PASS | Manifest paths, formats, normalization, and contents are unchanged; only new generated comments use the new brand. |
| V. Fail Loudly and Report Clearly | PASS | Existing output, failure conditions, and exit statuses are retained for both invocations. |
| VI. Zero Hidden Magic and Auditability | PASS | No new system mutation is introduced; existing dry-run and reporting behavior remains available. |
| Manifest Contract | PASS | Existing data remains readable and is neither rewritten nor migrated automatically. |
| Governance | PASS | Update the constitution's project identity and scope wording; record the text-only amendment as a PATCH version change, without changing principles. |

No gate violations or exceptions are required.

## Project Structure

### Documentation (this feature)

```text
specs/002-project-rename/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── cli.md
└── tasks.md              # Created later by /speckit-tasks
```

### Source Code (repository root)

```text
benchkit                   # Canonical CLI entrypoint
# Former compatibility launcher; removed by the subsequent identity cleanup
README.md
lib/
  common.sh
  manifests.sh
  discover*.sh
  install*.sh
  apt_repos.sh
tests/
  test_manifests.sh
  test_discover.sh
  test_install_idempotency.sh
.specify/memory/
  constitution.md
specs/001-ubuntu-software-replay/
                            # Existing design documents to align with current name
specs/002-project-rename/
                            # This feature's specification and design artifacts
```

**Structure Decision**: Keep the existing single-project shell CLI layout. Add the canonical root command while retaining a root compatibility launcher. Update names in the existing library, tests, README, constitution, and prior design artifacts without introducing a build system or changing the manifest layout.

## Complexity Tracking

No constitution violations or additional architectural complexity require justification.
