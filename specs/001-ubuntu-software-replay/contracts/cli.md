# CLI Contract

## Invocation

```text
postershinstall <discover|install|help|version> [options]
```

`help` and `version` provide usage and release information. Invalid commands,
unknown options, or missing option values produce an actionable error and a
non-zero exit status.

## Options

| Option | Commands | Contract |
|---|---|---|
| `--manifest-dir <path>` | `discover`, `install` | Select the manifest directory; defaults to `./manifests/` |
| `--dry-run` | `discover`, `install` | Preview planned file or system changes without applying them |
| `--verbose` | `discover`, `install` | Include additional operational detail |
| `--no-color` | `discover`, `install` | Disable colored output |
| `--include-base-packages` | `discover` | Include otherwise excluded Ubuntu base/core APT packages |
| `--skip-update` | `install` | Do not refresh APT metadata before APT package work |
| `--strict` | `install` | Return non-zero after safely completing work if requested non-critical work was skipped or failed |

Options are parsed as arguments, not evaluated as shell code. Values containing
spaces are accepted as path values when quoted by the invoking shell.

## Operation Contract

- Discovery inspects installed selections and writes the four core ecosystem
  manifests. Missing optional backends produce warnings and empty/header-only
  output files; discovery never installs, removes, or updates software.
- Installation requires an existing manifest directory and readable `apt.list`.
  Absent optional ecosystem manifests represent empty selections.
- Installation processes APT, Flatpak, Snap, then GNOME extensions. It skips
  already-satisfied selections. It does not silently rewrite input manifests.
- APT update and required APT package failures, invalid arguments, missing
  required inputs, or required privilege failures are critical and return
  non-zero immediately.
- Missing optional tools, unsupported GNOME sessions, and individual
  non-critical item failures are reported and summarized. Default mode
  continues safe work; `--strict` returns non-zero for requested work that was
  skipped or failed.
- A missing GNOME extension may be requested from GNOME Shell by UUID only in
  the active desktop user's session. Shell presents a confirmation dialog;
  cancellation or incompatibility is reported as a non-critical outcome.
- Output includes timestamps and severity/status labels. Informational and
  success messages go to standard output; warnings and errors go to standard
  error. A final summary distinguishes completed work, already-satisfied
  selections, skips, warnings, and failures.

## Dry-Run Contract

Dry-run may inspect installed state and manifests but performs no manifest
write, package operation, repository change, or extension change. Output
identifies each planned mutation and the associated selection or file.
