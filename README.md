# Benchkit

![Bash 4.3+](https://img.shields.io/badge/Bash-4.3%2B-4EAA25?logo=gnubash&logoColor=white)
![Ubuntu LTS](https://img.shields.io/badge/Ubuntu-LTS-E95420?logo=ubuntu&logoColor=white)
![APT](https://img.shields.io/badge/Packages-APT-A81D33)
![Flatpak](https://img.shields.io/badge/Apps-Flatpak-4A90D9?logo=flatpak&logoColor=white)
![Snap](https://img.shields.io/badge/Apps-Snap-82BEA0?logo=snapcraft&logoColor=white)
![GNOME Shell](https://img.shields.io/badge/Desktop-GNOME-4A86CF?logo=gnome&logoColor=white)

Benchkit is a modular Bash utility for capturing software selections from
an Ubuntu host and replaying them on another host. It discovers manually
selected APT packages, Flatpak applications, Snap packages, and GNOME Shell
extension UUIDs into plain-text manifests, then installs or enables missing
selections from those manifests.

Discovery only inspects the host and writes manifests. Installation applies
manifest entries in a deterministic order and leaves the source manifests
unchanged. Review the dry-run output before applying a manifest: installation
can change software and user configuration.

## Features

- Separate, sorted, deduplicated manifests for each supported ecosystem.
- Idempotent installation: already-satisfied selections are skipped.
- Timestamped status output and a final outcome summary.
- Dry-run previews for manifest writes and system changes.
- Critical APT failures stop the run; optional ecosystem failures are reported
  and, by default, do not stop safe work in other ecosystems.
- No Python, `jq`, or non-Ubuntu runtime packages are required.

## Prerequisites

### Required

- Ubuntu LTS or a compatible Ubuntu-based system.
- Bash 4.3 or later.
- For discovery: `apt-mark` and `dpkg-query`.
- For APT installation: `apt-get`, `dpkg-query`, and root privileges or working
  non-interactive `sudo` privileges.

The scripts also use standard Ubuntu utilities such as `awk`, `grep`, `sort`,
`mktemp`, `stat`, and `coreutils`.

### Optional backends

- **Flatpak**: the `flatpak` CLI. Benchkit does not install Flatpak when
  it is missing. If applications need to be installed and the user Flathub
  remote is absent, Benchkit adds that remote.
- **Snap**: the `snap` CLI and a reachable `snapd` service. Benchkit
  does not install `snapd` when it is missing.
- **GNOME Extensions**: `gnome-extensions`, `gdbus`, an active GNOME Shell
  session, and the session D-Bus environment. Extension changes are performed
  only when the owner of `XDG_RUNTIME_DIR` matches the invoking user. Remote
  extension installation is confirmed by GNOME Shell.

Unavailable optional tools or sessions are reported as warnings and skipped;
they are not automatically bootstrapped.

## Set up from a checkout

Run Benchkit from the project checkout. No package installation step is
required. If the executable bit was not preserved by your checkout or file
transfer, make the entrypoint executable:

```bash
chmod +x ./benchkit
./benchkit help
```

For APT installation while running as your regular user, make sure
non-interactive `sudo` is available. You can refresh your sudo credentials
beforehand with:

```bash
sudo -v
```

Run the utility as the logged-in user when you want GNOME extension operations.
Running the entire program as root can prevent extension changes when the
active desktop session belongs to another user; those operations will be
skipped with a warning.

## Migration and compatibility

Use `./benchkit` for new commands. The previous `./postershinstall` command
remains available as a compatibility launcher with the same operations,
options, results, and exit statuses.

Existing manifest paths and contents are not moved or rewritten automatically.
You can continue to use a directory such as
`$HOME/postershinstall-manifests`; new examples use
`$HOME/benchkit-manifests`.

Existing APT source and key files beginning with `postershinstall-` remain
intact and are recognized to prevent duplicate repository configuration. New
files use the `benchkit-` prefix. Neither the local checkout directory nor the
hosting repository name needs to change.

## Quick start

Capture selections into the default `./manifests/` directory:

```bash
./benchkit discover
```

Preview what installation would do, then apply it:

```bash
./benchkit install --dry-run --verbose
./benchkit install
```

The install command requires an existing manifest directory with a readable
`apt.list`. Optional ecosystem manifests can be absent.

To keep manifests elsewhere, pass the same directory to both commands:

```bash
MANIFEST_DIR="$HOME/benchkit-manifests"
./benchkit discover --manifest-dir "$MANIFEST_DIR"
./benchkit install --manifest-dir "$MANIFEST_DIR" --dry-run
./benchkit install --manifest-dir "$MANIFEST_DIR"
```

For a disposable machine or VM, run installation a second time to confirm
idempotency. Already-installed selections should be reported as skipped rather
than installed again.

## Command reference

```text
benchkit <discover|install|help|version> [options]
```

| Command or option | Applies to | Description |
|---|---|---|
| `discover` | - | Inspect installed software and write ecosystem manifests. Does not install, remove, or update software. |
| `install` | - | Read manifests and apply selections in APT, Flatpak, Snap, then GNOME extension order. |
| `help`, `--help` | All | Show command usage. |
| `version` | - | Print the current version. |
| `--manifest-dir DIR` | `discover`, `install` | Select the manifest directory. Defaults to `./manifests/` relative to the current working directory. |
| `--dry-run` | `discover`, `install` | Report planned writes or system changes without applying them. |
| `--verbose` | `discover`, `install` | Include additional operational detail. |
| `--no-color` | `discover`, `install` | Disable colored output. Output is currently plain text by default. |
| `--include-base-packages` | `discover` | Include manually selected APT packages marked Essential or Priority `required`/`important`. |
| `--skip-update` | `install` | Skip the APT metadata refresh before APT package work. |
| `--add-repos` | `install` | Configure the repositories in `apt-repos.list` before `apt-get update`: writes `/etc/apt/sources.list.d/benchkit-*.sources` and matching keys under `/etc/apt/keyrings/`, logs each repo with its key fingerprint, and skips already-configured ones. Use `--dry-run` to review first. Off by default. |
| `--strict` | `install` | Return non-zero after processing if requested non-critical work was skipped or warned about. |

Options are parsed as arguments, not evaluated as shell code. Quote paths that
contain spaces:

```bash
./benchkit discover --manifest-dir "$HOME/my software manifests"
```

Unknown commands, invalid options, or missing option values are errors.

## Discovery behavior

Discovery writes these files:

| File | Contents |
|---|---|
| `apt.list` | Installed manually selected APT packages, excluding packages identified as Essential or Priority `required`/`important` unless `--include-base-packages` is used. Machine-specific kernel, bootloader and driver packages (`linux-image-*`, `linux-headers-*`, `linux-modules-*`, `linux-generic*`, `linux-tools-*`, `grub-*`, `shim-signed`, `nvidia-*`, `libnvidia-*`) are also excluded unless that flag is used. |
| `apt-repos.list` | Third-party APT repositories (non-Ubuntu/Debian) that provide the discovered packages, one per line as `uri\|suites\|components\|gpg-or-asc\|base64-signing-key` (comma-separated lists). Repositories without a readable signing key are not recorded. It is applied only with `install --add-repos`. |
| `flatpak.list` | Installed Flatpak application IDs (not runtimes). |
| `snap.list` | Installed non-base Snap package names. |
| `snap-classic.list` | Names in `snap.list` that require classic confinement. This is companion metadata. |
| `gnome-extensions.list` | Installed user GNOME Shell extension UUIDs. |

Each file is written with a stable header and sorted, deduplicated entries.
When an optional backend is unavailable, its manifest is still created empty
(apart from the header), and a warning is printed. Repeating discovery without
changing the host produces the same manifest contents.

Use `--dry-run` to preview the files and their entries without writing them:

```bash
./benchkit discover --manifest-dir "$HOME/benchkit-manifests" --dry-run
```

## Installation behavior

Installation processes entries in this order:

1. **APT**: Checks installed state, refreshes package metadata once unless
   `--skip-update` is supplied, then installs missing packages using
   non-interactive `apt-get`. An update or required APT package failure is
   critical and stops the run.
2. **Flatpak**: Checks installed applications, ensures the user Flathub remote
   exists when missing applications need installation, and installs only
   missing applications.
3. **Snap**: Checks that `snapd` is reachable, skips installed Snaps, and uses
   `--classic` for names listed in `snap-classic.list`.
4. **GNOME Extensions**: Requires an active GNOME session and matching session
   user. Existing extensions are enabled if needed; missing UUIDs are requested
   from GNOME Shell, which presents its confirmation flow.

Missing optional tools, unsupported sessions, and individual Flatpak, Snap, or
extension failures are warnings. By default, the utility continues with other
safe work and summarizes the outcome. Use `--strict` to receive a non-zero
result if any requested non-critical work was skipped or warned about.

After every `install` run, a recap lists each requested item grouped as
Installed/enabled, Planned (dry-run), Failed, Skipped, or Already present, with
its ecosystem and the reason (for example, `[APT] docker-desktop - no
installation candidate in the configured repositories` or `[GNOME] x@y - No
active GNOME desktop session is available`). The recap is printed before the
final summary line, including when the run aborts on a critical APT failure.

APT update and package installation failures are critical, except that a package
with no installation candidate on the target system (for example, one from a
third-party repository that is not configured) is reported with a `[WARN]`,
naming the repositories from `apt-repos.list` (use `--add-repos` to configure them), and skipped; `--strict` turns
this into a non-zero exit. Other APT failures: they produce an
actionable error and a non-zero exit status. Missing or unreadable required
manifest input is also an error. Installation reads and normalizes manifests
but does not rewrite them.

## Manifest format

Manifests are plain-text lists with one identifier per line.
The reader:

- Ignores blank lines and lines whose first non-whitespace character is `#`.
- Accepts CRLF line endings and trims surrounding whitespace.
- Sorts and deduplicates entries for processing.
- Reports and skips entries containing internal whitespace or beginning with
  `-`; identifiers are never evaluated as shell code.

The `snap-classic.list` entries must also occur in `snap.list`; unmatched
classic metadata is ignored with a warning. `apt.list` is required for
installation. Missing Flatpak, Snap, GNOME extension, or Snap classic files
are treated as empty selections.

Example:

```text
# Generated by Benchkit; edit as needed.
curl
git
vlc
```

## Output and safety

Messages include timestamps and status levels. Informational and success output
goes to standard output; warnings and errors go to standard error. Runs end
with counts for completed work, already-satisfied selections, dry-run plans,
skips, warnings, and failures.

System-changing commands routed through the installer command wrapper are
logged before execution and after they return. GNOME Shell remote-install
requests and outcomes are logged as well. Dry-run mode reports intended
mutations without executing them. It can still
inspect installed state and uses temporary files internally, but does not write
manifests or change installed software or package sources.

Do not use a real installation run on a machine where the manifest contents
have not been reviewed. Use a disposable Ubuntu machine or VM for first-time
testing.

## Tests

Run the isolated shell suites from the repository root:

```bash
for cli in "$PWD/benchkit" "$PWD/postershinstall"; do
  CLI_PATH="$cli" bash tests/test_discover.sh
  CLI_PATH="$cli" bash tests/test_install_idempotency.sh
done
bash tests/test_manifests.sh
```

The tests use temporary directories and command stubs; they do not install
software on the host. They cover manifest normalization, deterministic and
non-mutating discovery, repeat installation, dry-run behavior, audit logging,
GNOME session-user checks, optional failures, and critical APT failures.

## Project layout

```text
benchkit                    canonical CLI entrypoint
postershinstall             compatibility launcher
lib/
  common.sh                 logging, counters, command and dry-run helpers
  manifests.sh              manifest normalization and atomic writing
  discover*.sh              ecosystem discovery and orchestration
  install*.sh               ecosystem installation and orchestration
tests/
  test_manifests.sh
  test_discover.sh
  test_install_idempotency.sh
specs/001-ubuntu-software-replay/
                            feature specification and design artifacts
```

## Spec Kit workflow

The Spec Kit workflow records the feature's intent and then checks that the
implementation follows it:

1. **Constitution** (`/speckit-constitution`): Establishes project-wide
   non-negotiable principles for safety, idempotency, manifests, and reporting.
2. **Specify** (`/speckit-specify`): Defines the feature scope, user stories,
   acceptance scenarios, functional requirements, and measurable outcomes.
3. **Clarify** (`/speckit-clarify`, when needed): Identifies underspecified
   requirements and records decisions before design or implementation proceeds.
4. **Plan** (`/speckit-plan`): Researches technical choices and records the
   architecture, interfaces, file layout, and implementation approach.
5. **Tasks** (`/speckit-tasks`): Breaks the approved design into ordered,
   traceable implementation and test tasks.
6. **Analyze** (`/speckit-analyze`): Checks the spec, plan, tasks, and data
   model for coverage gaps, contradictions, and ambiguities before coding.
7. **Implement** (`/speckit-implement`): Executes the task list, including
   code changes and validation.
8. **Converge** (`/speckit-converge`): Compares the current implementation
   against the artifacts and appends any remaining work as tasks.

Typical order:

```text
constitution -> specify -> clarify (if needed) -> plan -> tasks -> analyze
-> implement -> converge
```

## Implementation phases

The current task plan divides implementation into these feature phases:

1. **Setup**: Create the executable entrypoint and project directories.
2. **Foundational**: Add strict-mode utilities, timestamped logging, manifest
   parsing/writing, and CLI argument handling.
3. **Capture installed software (User Story 1)**: Discover APT, Flatpak, Snap,
   and GNOME extension selections into deterministic manifests without software
   mutations.
4. **Recreate software selections (User Story 2)**: Install missing entries,
   skip already-satisfied selections, preserve Snap classic metadata, and
   handle critical versus optional failures.
5. **Preview and diagnose (User Story 3)**: Add dry-run previews, outcome
   summaries, and `--strict` behavior.
6. **Polish and cross-cutting validation**: Run all mocked suites and verify
   shell compatibility and safety constraints.
7. **Convergence**: Reassess the code against the feature artifacts and add
   follow-up tasks if any gaps remain.

See [`specs/001-ubuntu-software-replay/`](specs/001-ubuntu-software-replay/)
for the detailed specification, plan, research, contracts, and task list.

## Author

Created and maintained by [@gianlucasquarcia](https://github.com/gianlucasquarcia).
