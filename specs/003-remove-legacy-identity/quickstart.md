# Quickstart: Verify the Benchkit-Only Identity

Run these checks from the repository root on a supported environment with the existing Bash and shell utilities.

## 1. Verify the Canonical Command

```bash
./benchkit help
./benchkit version
```

Expected: help lists the supported operations and version output identifies Benchkit.

## 2. Run Regression Tests

```bash
bash tests/test_manifests.sh
bash tests/test_discover.sh
bash tests/test_install_idempotency.sh
```

Expected: all supported behavior continues to pass through the canonical command, and manifest entries remain unchanged.

## 3. Run the Repository Audit

```bash
bash tests/test_repository_audit.sh
```

Expected: the audit reports no retired-identity occurrences in working-tree paths or file contents. Hidden and ignored files are included; Git metadata and history are excluded. The audit test must not contain the searched identity literally.

## 4. Check Repository-Owned Manifests

If generated manifests exist under `manifests/`, compare their non-comment entries before and after the cleanup. Only an obsolete generated comment may be updated or removed. Do not add ignored runtime manifests to version control.

## Scope Check

The GitHub remote address, local checkout directory, commit history, and system APT files are not changed by this feature. Newly generated project APT filenames use the Benchkit prefix; duplicate checks remain based on repository URI.
