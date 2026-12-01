# Implementation Plan: Remove the Previous Project Identity

**Branch**: `003-remove-legacy-identity` | **Date**: 2026-12-01 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/003-remove-legacy-identity/spec.md`

## Summary

Make Benchkit the sole identity in the repository's current working tree. Remove the obsolete root launcher and all textual and path references, update repository-owned generated comments without changing manifest entries, and remove filename-specific APT compatibility while retaining URI-based duplicate protection. The audit includes hidden and ignored working-tree files but excludes Git metadata and history. No build system or runtime dependency is added.

## Technical Context

**Language/Version**: Bash 4.3 or later.

**Primary Dependencies**: Existing shell utilities and test stubs; no new runtime dependency.

**Storage**: Human-readable software manifests and system APT source/key files; existing formats remain unchanged.

**Testing**: Existing Bash suites (`tests/test_manifests.sh`, `tests/test_discover.sh`, and `tests/test_install_idempotency.sh`) plus a repository-wide identity audit test.

**Target Platform**: Existing supported Ubuntu environments.

**Project Type**: Shell CLI.

**Performance Goals**: No runtime performance behavior changes. The final audit must complete over the current working tree and fail on any match.

**Constraints**: Preserve all manifest entries and CLI behavior through `benchkit`; remove the former compatibility executable and filename-specific APT handling; scan hidden and ignored files and paths; fail the audit on unreadable files and do not follow symlinks; exclude `.git`; leave system APT files, remote configuration, checkout path, and Git history untouched.

**Scale/Scope**: One repository working tree, its documentation and tests, six existing repository manifest files when present, and existing CLI/APT naming behavior.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle / contract | Gate | Plan alignment |
|---|---|---|
| I. Idempotency First | PASS | Preserve software entries; continue URI-based APT duplicate detection and avoid automatic changes to system source/key files. |
| II. Strict Shell Safety | PASS | Keep strict mode and quoted expansions; the new audit test must follow the same requirements and report failures explicitly. |
| III. Separation of Discovery and Installation | PASS | Do not change discovery or install mutation semantics; APT repository/key changes remain explicitly gated by `--add-repos` and previewable with `--dry-run`; remove only compatibility naming behavior and update repository-owned comments. |
| IV. Canonical, Clean Manifests | PASS | Preserve manifest paths, formats, and entries; update only obsolete generated comments. |
| V. Fail Loudly and Report Clearly | PASS | Preserve existing CLI errors and results; the repository audit returns failure when a match remains. |
| VI. Zero Hidden Magic and Auditability | PASS | Add an explicit, repeatable audit; no new system mutation is introduced. |
| Manifest Contract | PASS | Parsers continue to accept comments; manifest entries remain unchanged. |
| Governance | PASS | No constitution change is required; Benchkit remains the governed project identity. |

No gate violations or exceptions are required.

**Post-design recheck**: Phase 1 design preserves every PASS condition. The audit adds no runtime dependency or system mutation, and manifest content changes remain limited to obsolete generated comments.

## Project Structure

### Documentation (this feature)

```text
specs/003-remove-legacy-identity/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── cli.md
└── tasks.md
```

### Source Code (repository root)

```text
benchkit
README.md
lib/
  apt_repos.sh
  discover*.sh
  install*.sh
  manifests.sh
tests/
  test_manifests.sh
  test_discover.sh
  test_install_idempotency.sh
  test_repository_audit.sh
manifests/                 # Ignored runtime data; update generated comments in place
.specify/memory/constitution.md
specs/001-ubuntu-software-replay/
specs/002-project-rename/
specs/003-remove-legacy-identity/
```

**Structure Decision**: Keep the existing single-project Bash CLI and test layout. Remove the obsolete root executable rather than replacing it with another alias. Modify the existing README, libraries, tests, governance, and prior design documents. Include ignored manifest files in the local audit and update only their generated comments; do not force-add runtime data to version control.

## Complexity Tracking

No constitution violations or additional architectural complexity require justification.
