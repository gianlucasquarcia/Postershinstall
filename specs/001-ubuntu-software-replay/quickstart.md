# Quickstart: Validate Ubuntu Software Discovery and Replay

This guide validates the CLI after implementation. Use a disposable Ubuntu LTS
machine or VM for real installation; applying manifests can change system
software.

## Prerequisites

- Ubuntu LTS and Bash 4.3 or later.
- A checkout containing the `benchkit` executable, the `postershinstall`
  compatibility launcher, and `tests/`.
- For live APT installation, network access and root or sudo privileges.
- Flatpak, Snap, or GNOME support is optional; unavailable backends should be
  reported and skipped.

- The canonical command is `./benchkit`; `./postershinstall` remains available
  for existing scripts and workflows.
- GNOME extension installation requires an interactive, compatible GNOME Shell
  session; Shell may ask the user to confirm each remote extension.

## 1. Run Local Tests

From the repository root:

```bash
bash tests/test_manifests.sh
bash tests/test_discover.sh
bash tests/test_install_idempotency.sh
```

Expected: all parsing, discovery, dry-run, idempotency, and critical-error
checks pass. Tests should use isolated temporary directories and stub external
package-manager commands so they do not change the host.

## 2. Preview and Capture Selections

Create a temporary destination and preview discovery before writing:

```bash
MANIFEST_DIR="$(mktemp -d)"
./benchkit discover --manifest-dir "$MANIFEST_DIR" --dry-run --verbose
```

Expected: the preview lists planned manifest contents and performs no writes.
Run discovery without `--dry-run` to create the manifests:

```bash
./benchkit discover --manifest-dir "$MANIFEST_DIR"
for file in apt.list flatpak.list snap.list gnome-extensions.list; do
  test -f "$MANIFEST_DIR/$file"
done
```

Expected: each core manifest exists, entries are sorted and unique, and
unavailable optional backends have a clear warning and an empty/header-only
manifest.

## 3. Preview and Apply a Manifest

Preview first:

```bash
./benchkit install --manifest-dir "$MANIFEST_DIR" --dry-run --verbose
```

Expected: planned changes and already-satisfied items are shown; no system or
manifest files are changed. Only in a disposable Ubuntu environment, apply the
manifest:

```bash
./benchkit install --manifest-dir "$MANIFEST_DIR"
./benchkit install --manifest-dir "$MANIFEST_DIR"
```

Expected: the first run applies available missing selections. The second run
reports them as already satisfied and makes no redundant installations.

Review the recap printed before the summary: each requested item appears as
installed, planned, failed, skipped, or already present with a reason. To
configure third-party repositories recorded in `apt-repos.list`, preview and
then apply with:

```bash
./benchkit install --manifest-dir "$MANIFEST_DIR" --add-repos --dry-run
./benchkit install --manifest-dir "$MANIFEST_DIR" --add-repos
```

Expected: repositories are added only with `--add-repos`, existing ones are
skipped, and APT packages with no candidate are reported and skipped.

## 4. Verify Failure and Degraded Behavior

Use the isolated command stubs in the test suite to simulate:

- APT update or required APT installation failure: actionable error and
  immediate non-zero exit.
- Missing Flatpak, Snap, or GNOME support: warning, safe continuation, and
  final summary; `--strict` returns non-zero when requested non-critical work
  was skipped or failed.
- GNOME extension remote installation: verify Shell confirmation is honored;
  cancellation is reported and does not prevent remaining safe work.
- CRLF, comments, blank lines, duplicates, and invalid identifiers: accepted
  normalization or clear safe rejection, as defined in
  [manifest-format.md](contracts/manifest-format.md).

For entity and state definitions, see [data-model.md](data-model.md). For
command and manifest behavior, see the [CLI contract](contracts/cli.md) and
[manifest format](contracts/manifest-format.md).
