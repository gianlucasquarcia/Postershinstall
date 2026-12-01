# CLI and Naming Contract

## Entrypoints

The canonical invocation is:

```text
benchkit <discover|install|help|version> [options]
```

At the time of the rename, a compatibility invocation delegated to the canonical implementation with the same operations, options, behavior, and exit statuses. That secondary entry point was removed by the subsequent identity cleanup. Current help and version text identify Benchkit as the project name.

The regression suite MUST run each existing command/option scenario through both entrypoints and assert matching functional results and exit statuses.

## Operations and Options

| Operation | Supported options |
|---|---|
| `discover` | `--manifest-dir DIR`, `--dry-run`, `--verbose`, `--no-color`, `--include-base-packages` |
| `install` | `--manifest-dir DIR`, `--dry-run`, `--verbose`, `--no-color`, `--skip-update`, `--strict`, `--add-repos` |
| `help` | `--help` remains available as currently supported |
| `version` | Reports the current Benchkit identity |

Existing validation, error reporting, operation semantics, and exit status behavior are unchanged by the rename.

## Manifest Compatibility

- Existing manifest file names, formats, default directory, and contents are unchanged.
- Existing user-selected manifest paths, including paths that contained the former command name, continue to work.
- New generated manifest comments identify Benchkit.
- Existing generated-by comments are accepted as comments and are not rewritten.

## APT Filename Compatibility

- New source filenames use `benchkit-<existing-slug>.sources`; matching key filenames use either `benchkit-<existing-slug>.gpg` or `benchkit-<existing-slug>.asc`.
- Existing source and key files using the previous project-specific prefix remain intact.
- Existing files are checked by repository URI when avoiding duplicate definitions, independent of their filename.
- The repository URI remains the identity used to avoid adding an already-configured repository.
- No old file is automatically renamed, copied, or deleted.
