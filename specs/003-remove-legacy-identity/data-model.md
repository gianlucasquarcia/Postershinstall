# Data Model: Remove the Previous Project Identity

This feature changes repository identity and comments, but introduces no persisted application data or manifest schema.

## Repository Working Tree

| Attribute | Value / rule |
|---|---|
| Scope | All current file and directory paths and file contents, including hidden and ignored items |
| Exclusion | Git internal metadata and historical commits |
| Audit result | Zero occurrences of every capitalization variant of the retired identity |
| Audit implementation | Search value is assembled at runtime from a non-literal representation |

## Project Identity

| Attribute | Value / rule |
|---|---|
| Canonical display name | `Benchkit` |
| Canonical command | `benchkit` |
| Supported entry points | The canonical root command only |
| Removed compatibility surface | The obsolete root launcher and all filename-specific naming behavior |

## Manifest Set

| Attribute | Value / rule |
|---|---|
| Files | `apt.list`, `apt-repos.list`, `flatpak.list`, `snap.list`, `snap-classic.list`, and `gnome-extensions.list` |
| Existing file locations | Unchanged |
| Non-comment entries | Preserved byte-for-byte |
| Obsolete generated comments | Updated to Benchkit or removed |
| Ignored runtime files | Audited and cleaned in place when present; not force-added to version control |

## APT Source and Key Files

| Attribute | Value / rule |
|---|---|
| New project filename prefix | Exact prefix `benchkit-` |
| Duplicate identity | Normalized repository URI |
| Sources inspected | All enabled APT source files, independent of filename |
| Existing system files | Not renamed, deleted, or modified automatically |

## Repository Audit

| Attribute | Value / rule |
|---|---|
| Paths checked | Working-tree files and directories, including hidden and ignored paths |
| Contents checked | File contents, including binary-safe matching |
| Git metadata | Excluded |
| Failure condition | Any occurrence of the retired identity in a checked path or file |
| Read errors | Fail the audit and report the unreadable path; never treat it as clean |
| Symlinks | Check symlink path names but do not follow targets; scan in-repository targets at their own paths |
| Self-reference rule | Audit code and new design artifacts do not contain the retired identity literally |
