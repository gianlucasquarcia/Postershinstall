# CLI Contract: Benchkit-Only Identity

## Invocation

```text
benchkit <discover|install|help|version> [options]
```

The canonical command supports the existing operations and options. No secondary compatibility entry point is provided.

## Options

| Option | Commands | Contract |
|---|---|---|
| `--manifest-dir <path>` | `discover`, `install` | Select the manifest directory; defaults to `./manifests/` |
| `--dry-run` | `discover`, `install` | Preview planned file or system changes without applying them |
| `--verbose` | `discover`, `install` | Include additional operational detail |
| `--no-color` | `discover`, `install` | Disable colored output |
| `--include-base-packages` | `discover` | Include otherwise excluded Ubuntu base and hardware-specific APT packages |
| `--skip-update` | `install` | Skip refreshing APT metadata before APT package work |
| `--add-repos` | `install` | Configure valid third-party repositories from `apt-repos.list`; off by default |
| `--strict` | `install` | Return non-zero after safely completing work if requested non-critical work was skipped or failed |

## Compatibility and Data Contract

- Supported discovery and installation behavior, options, output, and exit statuses remain unchanged through `benchkit`.
- Existing manifest paths and formats remain readable; non-comment entries are preserved byte-for-byte.
- New project APT source and key files use the `benchkit-` prefix.
- APT duplicate checks compare normalized repository URIs across enabled source definitions and do not depend on filenames.
- The project does not automatically rename, delete, or modify existing system APT source or key files.
- A repository-wide audit checks current working-tree paths and file contents, including hidden and ignored files, while excluding Git metadata. The audit and its fixtures do not embed the retired identity literally.
- The GitHub remote, local checkout path, and Git history are unchanged.
