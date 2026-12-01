# Research: Benchkit Project Rename

## Decision: Keep one canonical command and a legacy launcher

**Decision**: Use `benchkit` as the canonical command. At the time of the rename, a former entry point was kept as a compatibility launcher that delegated to the canonical command; a subsequent cleanup removed it.

**Rationale**: The rename specification required the new name for current operations while preserving existing scripts and user workflows. A thin launcher avoided maintaining two command implementations and kept behavior and exit status consistent during that transition.

**Alternatives considered**:

- Remove the old command immediately: rejected because existing scripts and documented invocations would fail.
- Maintain two independent command implementations: rejected because parsing, behavior, and error handling could drift.
- Keep the old command canonical and add only a new alias: rejected because the specification requires Benchkit to be the canonical public name.

## Decision: Preserve existing manifests and APT configuration

**Decision**: Do not migrate or rewrite existing manifest paths or contents. Create new project-managed APT source/key files with the exact `benchkit-` prefix and use `benchkit-repo.XXXXXX` for repository temporary directories, but continue to recognize and preserve old-prefix files when checking for already-configured repositories.

**Rationale**: Manifest files are user-owned data, and existing APT configuration is active system state. Preserving both avoids data loss and duplicate APT definitions while allowing new files to reflect the new project identity.

**Alternatives considered**:

- Rename existing manifests and system files automatically: rejected because the specification prohibits automatic data movement or system configuration changes.
- Stop recognizing old APT file names: rejected because an existing repository could then be configured a second time.
- Use a variable Benchkit-branded prefix: rejected because generated file names and regression assertions need one exact contract; `benchkit-` follows the canonical command and preserves the existing slug suffix.

## Decision: Treat this as a source/documentation rename, not a packaging migration

**Decision**: Update the direct shell entrypoint, project documentation, tests, runtime-generated names, and design records. Do not add a package manifest or build configuration.

**Rationale**: The repository has no separate package or build configuration; users run the executable from a checkout. The specification explicitly preserves that workflow and forbids new runtime dependencies.

**Alternatives considered**:

- Introduce packaging or an installer during the rename: rejected as unnecessary scope and a new setup burden.
- Change the local checkout directory or hosting repository slug: rejected because both are explicitly outside this feature's scope.

## Decision: Update project identity in governance without changing principles

**Decision**: Update the constitution title and the project-scope wording to Benchkit. Treat the identity-only wording amendment as a PATCH version change under the constitution's existing versioning rule.

**Rationale**: The constitution's former title and scope wording needed to identify Benchkit after the rename; none of its operational principles needed to change.

**Alternatives considered**:

- Leave the old name in the constitution: rejected because it defines which project's scripts and changes it governs.
- Revise operational principles as part of the rename: rejected because the specification makes no behavior or policy changes.

## Research Findings

- The project is a Bash shell CLI with a root-level executable, `lib/` modules, and Bash-driven test scripts.
- The current entrypoint contains command usage and version branding.
- The `lib/` modules use project-branded temporary names, manifest comments, and APT source/key filenames.
- The APT source scan excludes the current project prefix when detecting repository duplicates; compatibility must account for both prefixes.
- The README contains invocation examples, a sample manifest directory, generated-file text, and the APT filename pattern.
- The existing feature design under `specs/001-ubuntu-software-replay/` refers to the old command and prefix in its plan, quickstart, task list, specification, research, and CLI contract.
- No separate package manifest, build file, or packaging configuration is present in the tracked project inventory.
- No unresolved technical choices remain from the specification; no external research or technology comparison is required.
