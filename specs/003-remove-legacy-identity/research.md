# Research: Remove the Previous Project Identity

## Decisions

### Working-tree audit scope

**Decision**: The repository audit covers every file and path in the current working tree, including hidden and ignored items, and excludes only Git's internal metadata and history.

**Rationale**: A tracked-file-only search would miss the ignored `manifests/` directory and other local working-tree content, contrary to the zero-occurrence requirement. Scanning Git history would require history rewriting, which is expressly out of scope.

**Alternatives considered**:
- Scan tracked files only: rejected because ignored runtime manifests may contain the obsolete generated comment.
- Scan Git object data and commit history: rejected because history must remain unchanged.

### APT repository duplicate detection

**Decision**: Remove filename-specific compatibility handling. Continue checking enabled APT source definitions by normalized repository URI across all source files, regardless of filename. New project-owned files continue to use the Benchkit prefix. Do not modify existing system source or key files automatically.

**Rationale**: URI identity is already the correct duplicate key and avoids introducing a second source for a repository that is configured under any filename. Removing special filename handling eliminates the obsolete naming behavior without weakening duplicate prevention.

**Alternatives considered**:
- Stop checking source files with the former prefix: rejected because it can create duplicate repository definitions.
- Rename or delete existing system files: rejected because this mutates host configuration outside the requested repository cleanup.

### Repository-owned manifest handling

**Decision**: Where generated manifests are present in the working tree, update or remove only comments containing the obsolete identity. Preserve every non-comment entry byte-for-byte, and keep the directory ignored as runtime data.

**Rationale**: The specification requires a clean working tree while preserving saved selections. The repository's ignore rules treat these files as runtime data, so they must not be force-added to version control.

**Alternatives considered**:
- Leave comments unchanged: rejected because the working-tree audit would fail.
- Rewrite or normalize manifest entries: rejected because it exceeds the required comment cleanup and risks altering user selections.

### Literal-free repository audit

**Decision**: Add a repeatable test that scans path names and file contents without embedding the retired identifier as a literal. Construct the search value at runtime from a non-literal representation, and use existing shell utilities only.

**Rationale**: A test containing the exact identifier would itself violate the zero-occurrence requirement. A local scan also gives contributors a repeatable completion check without adding a runtime dependency.

**Alternatives considered**:
- Put the exact search value in the test: rejected because the test would leave a repository occurrence.
- Require a new scanning package: rejected because the project must not gain a runtime dependency or build step.

## Technical Context Decisions

The project is a Bash CLI with existing mocked regression suites. No implementation unknowns remain: supported command behavior, manifest formats, APT URI identity, scan boundaries, and preservation rules are defined by the spec and current repository conventions.
