# Quickstart: Validate the Benchkit Rename

This guide validates the new canonical command and the Postershinstall compatibility command. Run it from a clean project checkout after implementation.

## Prerequisites

- A supported Ubuntu environment with the project's existing Bash requirements.
- A checkout containing `benchkit`, `postershinstall`, `lib/`, and `tests/`.
- No build or package installation step is required.

## Validate Both Entrypoints

```bash
./benchkit help
./benchkit version
./postershinstall help
./postershinstall version
```

Expected results:

- Both commands expose the same operations and options.
- Help and version output present Benchkit as the current project name.
- Both commands exit successfully for valid help/version requests.

## Run the Existing Test Suite

```bash
for cli in "$PWD/benchkit" "$PWD/postershinstall"; do
  CLI_PATH="$cli" bash tests/test_discover.sh
  CLI_PATH="$cli" bash tests/test_install_idempotency.sh
done
bash tests/test_manifests.sh
```

Expected results:

- All test scripts pass.
- Every discovery and installation regression scenario passes with both command names selected.
- Manifest contents and locations remain unchanged.
- Repository tests prove old-prefix APT files are not duplicated or modified.

## Validate Safe Discovery Preview

```bash
./benchkit discover --dry-run --manifest-dir /tmp/benchkit-rename-check --no-color
```

Expected results:

- Planned manifest output is shown without writing manifests or changing installed software.
- New generated naming and branding use Benchkit.

## Validate User Data and APT Compatibility

Use the test fixtures to verify that:

1. An existing manifest with an old generated-by comment remains readable and byte-for-byte unchanged.
2. A user-selected manifest path containing `postershinstall` remains usable.
3. A repository already configured under a `postershinstall-` source filename is recognized by Benchkit and does not receive a duplicate source or key file.
4. Newly created project-managed APT files start with `benchkit-`, while old-prefix files are neither renamed nor deleted.

See [the CLI and naming contract](contracts/cli.md) and [the data model](data-model.md) for the compatibility invariants.

## Review the README Migration Note

Confirm that the `Migration and compatibility` section in `README.md` states all four facts:

1. `./benchkit` is the canonical command.
2. `./postershinstall` remains available as a compatibility command.
3. Existing manifest paths and contents are not moved or rewritten automatically.
4. Existing `postershinstall-` APT files remain recognized and are not renamed or duplicated.
