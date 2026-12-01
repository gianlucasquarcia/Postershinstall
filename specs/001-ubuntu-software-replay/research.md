# Research: Ubuntu Software Discovery and Replay

## APT discovery and installation

**Decision**: Use `apt-mark showmanual` as the candidate package source.
Exclude packages identified as Essential or Priority `required`/`important` by
the local package database unless `--include-base-packages` is set. Check
installed state using the package's dpkg status, not merely whether
`dpkg-query` returned success. Refresh metadata once with `apt-get update`;
install missing packages using non-interactive `apt-get`. APT update, privilege,
and required package installation failures are critical.

**Rationale**: `apt-mark showmanual` provides the manually installed package
selection, but includes packages from the OS baseline. Dpkg status distinguishes
installed packages from packages left only in config-files state. The explicit
Essential/Priority filter provides a deterministic, locally queryable base
filter without comparing two machines or depending on a remote baseline.

**Alternatives considered**: Include every manually marked package (captures
more OS baseline noise); compare against a per-release Ubuntu baseline (adds
release-specific data and maintenance); treat any successful `dpkg-query`
lookup as installed (incorrect for residual-config packages).

**Evidence**: Ubuntu `apt-mark(8)` documents `showmanual`:
<https://manpages.ubuntu.com/manpages/noble/man8/apt-mark.8.html>. Ubuntu
`dpkg-query(1)` documents package status fields:
<https://manpages.ubuntu.com/manpages/noble/man1/dpkg-query.1.html>.

## Machine-specific packages, third-party repositories, and recap

**Decision**: Discovery excludes kernel, bootloader, and driver packages by
name pattern unless `--include-base-packages` is set. Discovery records the
third-party repository (found via `apt-cache policy`) of each discovered
package in `apt-repos.list`, embedding the public signing key found through the
source's `Signed-By`. Installation treats a package with no installation
candidate (checked with `apt-cache policy` after a failed install) as a
non-critical skip. It configures repositories only with `--add-repos`, writing
dedicated `benchkit-*.sources` and key files while preserving existing
`postershinstall-*` files, and never redefining a repository already configured
by another source file. Every item outcome is
recorded and printed as a recap.

**Rationale**: Copying kernel, driver, and bootloader packages between machines
is hardware-specific and risky. A missing third-party repository should not
abort an entire run. Embedding the key keeps manifests self-contained without
a hidden network fetch. Adding a second definition of an existing repository
with a different `Signed-By` makes APT fail with a conflict, so existing
definitions win. Explicit opt-in satisfies the constitution's no-hidden-magic
rule.

**Alternatives considered**: Auto-add repositories (trusts third-party code
without consent); record only repository URLs (insufficient to reproduce keys);
fetch keys from URLs at install time (extra network trust); treat all missing
packages as critical (blocks cross-machine replay).

## Flatpak

**Decision**: Enumerate application IDs only, excluding runtimes. If Flatpak
is missing, warn and skip its entries; do not install Flatpak automatically.
If the CLI exists, ensure the Flathub remote exists before applying entries.
Check installed state before each install; warn and continue on item-level
failures.

**Rationale**: The requested manifest describes applications, not runtimes.
Remote creation is idempotent when performed with an "if not exists" guard.
Automatically bootstrapping an optional package manager conflicts with the
feature specification and constitution, and could install services or change
system configuration outside the captured selection.

**Alternatives considered**: Automatically install Flatpak through APT (rejected
because optional tooling is explicitly non-critical); capture runtimes as well
as applications (would expand the requested inventory).

**Evidence**: Ubuntu's Flatpak manual documents app-only enumeration and
selectable columns:
<https://manpages.ubuntu.com/manpages/noble/man1/flatpak-list.1.html>.
`flatpak-remote-add(1)` documents the idempotent remote-add option:
<https://manpages.ubuntu.com/manpages/noble/man1/flatpak-remote-add.1.html>.
The upstream Ubuntu setup page is JavaScript-rendered and its full setup
instructions were not independently verified during research.

## Snap

**Decision**: Discover user-installed non-base Snap names, excluding base and
platform snaps. Preserve classic confinement in `snap-classic.list`, a sorted
subset of `snap.list`. Check whether each requested snap is installed before
installing; pass classic confinement only for entries in the companion list.
Missing Snap tooling or an unavailable snapd service is a non-critical skip;
do not install snapd automatically.

**Rationale**: Snap's notes identify classic confinement, which must be
preserved for a successful replay. A running `snap` executable does not
guarantee that snapd is reachable in containers or other restricted
environments.

**Alternatives considered**: Put flags on `snap.list` lines (less clean and
harder to parse as a canonical one-name-per-line list); automatically install
snapd through APT (rejected as a non-critical optional-tool bootstrap).

**Evidence**: Snap's Ubuntu installation guidance:
<https://snapcraft.io/docs/installing-snap-on-ubuntu>. The live Snap Notes
format and the referenced upstream setup pages were not independently verified
during research; validate parsing against supported Ubuntu LTS versions.

## GNOME extensions

**Decision**: Discovery records installed user extension UUIDs. In an active
compatible GNOME session, use `gnome-extensions` to inspect and enable local
extensions. For a UUID not installed locally, request installation through
GNOME Shell's `InstallRemoteExtension` D-Bus method; Shell presents its own
confirmation dialog. A successful install is then enabled. Missing session,
D-Bus/tooling, incompatible extension, cancellation, or per-extension failure
is reported as a non-critical skip/failure and included in the run summary.
Dry-run must not invoke the D-Bus method.

**Rationale**: The `gnome-extensions install` CLI accepts a local bundle, not
an UUID. GNOME Shell exposes a UUID-based remote-install method as part of its
extension interface, while preserving the platform's user confirmation flow.
This avoids implementing against the Extensions website's undocumented API.
Extension operations must run in the actual desktop user's session, not as
root.

**Alternatives considered**: Treat UUID as a local bundle path (unsupported);
use a direct extensions.gnome.org API download (undocumented and adds network,
archive extraction, and shell-version compatibility handling); enable only
locally installed extensions (would not replay a fresh machine).

**Evidence**: Ubuntu `gnome-extensions(1)` documents listing, enabling, and
installing a package:
<https://manpages.ubuntu.com/manpages/noble/man1/gnome-extensions.1.html>.
GNOME Shell's D-Bus introspection declares `InstallRemoteExtension(uuid)`:
<https://raw.githubusercontent.com/GNOME/gnome-shell/main/data/dbus-interfaces/org.gnome.Shell.Extensions.xml>.
The Shell extension downloader source shows the repository download flow:
<https://gitlab.gnome.org/GNOME/gnome-shell/-/raw/main/js/ui/extensionDownloader.js>.

## Shell safety and test isolation

**Decision**: Keep scripts compatible with Bash 4.3; use strict mode and
explicit guards around expected command failures. Unit tests place stub
executables for package-manager commands earlier on `PATH`, log arguments and
mutations, and use temporary manifests. Tests must never invoke real package
installation.

**Rationale**: Command stubs exercise the same process boundaries as the
production CLI and make it possible to assert no mutation, exact arguments,
failure handling, and idempotent reruns without root access.

**Alternatives considered**: Shell functions alone (do not cross child-shell
boundaries); live system package-manager tests as the default suite (not
isolated or safe for routine validation).

**Compatibility caveats**: Bash 4.3's `set -u` behavior makes direct expansion
of some empty arrays unsafe; guard empty collections explicitly. Avoid features
introduced after Bash 4.3. Temporary files must be created safely in their
destination directory before atomic rename.

**Evidence**: GNU Bash Reference Manual:
<https://www.gnu.org/software/bash/manual/bash.html>.

## Implementation boundaries

- The follow-on architecture proposal suggests automatically installing
  Flatpak or snapd when missing. This plan rejects that behavior because the
  accepted spec and constitution classify missing optional backends as
  non-critical skips. A bootstrap option would require a separately approved
  spec and constitution change.
- Remote GNOME extension installation requires an interactive Shell
  confirmation and a compatible active session. Headless/SSH automation must
  report a skip rather than attempting a website download or bypassing consent.
