# Data Model: Benchkit Project Rename

This rename introduces no persisted application data, manifest schema, or database. The entities below describe names and compatibility invariants that the implementation and tests must preserve.

## Project Identity

| Attribute | Value / rule |
|---|---|
| Canonical display name | `Benchkit` |
| Canonical command | `benchkit` |
| Previous command name | Former command name, omitted from current source |
| Previous-name behavior | Compatibility launcher with the same supported command behavior and exit status |
| Current user-facing documentation | Uses Benchkit as the current project name; retains the old name only for compatibility or historical context |

## CLI Entrypoint

| Attribute | Value / rule |
|---|---|
| Canonical path | Repository-root `benchkit` |
| Compatibility path | Former repository-root launcher, removed by the subsequent cleanup |
| Supported operations | `discover`, `install`, `help`, and `version` |
| Arguments and options | Unchanged from the existing CLI contract |
| Output and exit behavior | Existing semantics preserved; project identity in current help/version text is Benchkit |

The legacy launcher delegates to the canonical command; it does not own separate parsing or operation logic.

## Manifest Set

| Attribute | Value / rule |
|---|---|
| Existing file paths | Preserved |
| Existing entry format and contents | Preserved and readable |
| Existing user-selected directory | Never renamed or moved automatically |
| New generated comment | Identifies Benchkit |
| Existing old-brand comment | Remains valid; comment text does not change manifest interpretation |

No migration or schema transition is required.

## Project-Managed APT Artifacts

| Attribute | Value / rule |
|---|---|
| New source/key prefix | Exact filename prefix `benchkit-` |
| Existing source/key prefix | Previous project-specific filename prefix |
| Repository identity | URI remains the duplicate-detection key |
| Existing old-prefix files | Preserved; duplicate detection is based on repository URI |
| Automatic rename or deletion | Not allowed |
| Temporary directory template | `benchkit-repo.XXXXXX` under `${TMPDIR:-/tmp}` |

## Name-Reference Classification

Every retained old-name reference belongs to one of these categories:

1. **Compatibility**: the command path and APT filename recognition that existed at this rename stage.
2. **Historical**: prior design records describing names and behavior from the original implementation.
3. **User data**: an existing manifest comment or user-selected directory name.

Current product descriptions, command instructions, and newly generated artifacts use Benchkit.
