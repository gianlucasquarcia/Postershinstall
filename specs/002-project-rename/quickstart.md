# Quickstart: Validate the Benchkit Rename

This guide records the rename validation. The former compatibility entry point was exercised at that stage; current workflows use only the canonical command.

## Prerequisites

- A supported Ubuntu environment with the project's existing Bash requirements.
- A checkout containing `benchkit`, `lib/`, and `tests/`.
- No build or package installation step is required.

## Validate the Canonical Entrypoint

```bash
./benchkit help
./benchkit version
```

Expected results:

- The command exposes the supported operations and options.
- Help and version output present Benchkit as the current project name.
- Both requests exit successfully.

## Run the Existing Test Suite

```bash
bash tests/test_discover.sh
bash tests/test_install_idempotency.sh
bash tests/test_manifests.sh
```

Expected results:

- All test scripts pass.
- Every discovery and installation regression scenario passes through the canonical command.
- Manifest contents and locations remain unchanged.
- Repository tests prove existing APT files are not duplicated or modified.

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
2. A user-selected manifest path remains usable.
3. A repository already configured under a previous project-specific source filename is recognized by URI and does not receive a duplicate source or key file.
4. Newly created project-managed APT files start with `benchkit-`, while existing files are neither renamed nor deleted.

See [the CLI and naming contract](contracts/cli.md) and [the data model](data-model.md) for the compatibility invariants.

## Review the README Migration Note

Confirm that the `Migration and compatibility` section in `README.md` states all four facts:

1. `./benchkit` is the canonical command.
2. A compatibility entry point existed at the time of the rename.
3. Existing manifest paths and contents are not moved or rewritten automatically.
4. Existing project-managed APT files remain recognized and are not renamed or duplicated.
