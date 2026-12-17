# Herdr on iSH

Herdr has an experimental iSH/i386 compatibility build. The verified v0.8.2
binary is installed on one original iPad at `~/.local/bin/herdr`; its exact
version, size and SHA-256 were checked over SSH. This establishes installation
and startup on that device. Resize, longer sessions and a real coding-agent
workflow still need acceptance before the bootstrap installer opens to everyone.

The iSH build is maintained here because upstream Herdr releases currently ship
64-bit Linux artifacts, while iSH runs 32-bit x86 userspace. The compatibility
build also needs scoped Rust standard-library, local-socket and Ghostty ABI/
allocator patches. Upstream [Herdr v0.9.0](https://github.com/herdrdev/herdr/releases/tag/v0.9.0)
remains the default builder lock. The earlier 24,286,088-byte candidate built and
passed CLI named-session, pane I/O, detach and reattach checks with SHA-256
`fe35d6587f524626512f6897d3113825717d2cdf3bdc791161988f8b084672af`.
CLI host resize remains unresolved, and original-iPad transfer is pending.

## Experimental v0.9.5 build — 2026-12-17

The [v0.9.5 tag](https://github.com/herdrdev/herdr/releases/tag/v0.9.5)
produced a static i386 ELF32 on x86_64 Linux. The clean-target build returned
`herdr 0.9.5` (29,529,420 bytes, SHA-256
`086ce1cb40b378eb3abf842153228199de73cae1d3e26af8397a8aafce7e11d3`).
This is a **host probe**, not an iSH CLI or original-iPad acceptance test.
`experiments/herdr/v0.9.5-results.json` also identifies the separate exploratory
build and Linux v0.9.0 control. Their hashes differ; test the exact file you plan
to use. Neither the default lock nor the iPad installation has changed.

The same digest was then tested in the offline Linux iSH CLI (3.14.10 guest).
The named server and pane API worked: `ish_herdr` launched Bash 5.1.16, the
shell echoed a marker, and creating a tab and a right split yielded three Bash
processes. The foreground client stayed at the Local machine screen; interactive
input, detach and same-PID reattach are not confirmed. Changing the host PTY
from 44x132 to 55x172 left the pane at 40x119. Do not replace the iPad binary.

Use a new directory on an x86_64 Linux build host with Rustup, `readelf`,
`jq`, Git and curl. The host must be able to execute static i386 binaries.

```sh
sh scripts/build-herdr-ish.sh --candidate --version v0.9.5 --print-plan
out=$(mktemp -d)
sh scripts/build-herdr-ish.sh --candidate --version v0.9.5 --output "$out"
(cd "$out" && sha256sum -c herdr-v0.9.5-ish-i386.sha256)
```

`--candidate` selects `config/herdr-build-candidate.lock` and version-specific
Ghostty patches. It requires an empty output and a fresh Cargo target. It writes
the binary, checksum, `manifest.json` and `patches.sha256`, **not** an
`assets-lock-row.txt`. Without the flag, `--version v0.9.5` is rejected.

Both builds use Rust 1.96.1's i586 musl CRT and rebuild std with the process
and sleep patches. The candidate uses Zig 0.16.0, scalar Pentium code, libc
page allocation and four i386 C bridges. `ghostty_terminal_new` now takes
scalar dimensions, not a struct. To regenerate the checked-in bindings, run
`sh experiments/generate-herdr-bindings.sh /path/to/bindgen /path/to/herdr /path/to/zig-dir`
with bindgen 0.72.1 and the exact unmodified v0.9.5 headers.

If a Rust mirror lacks the pin, set `RUSTUP_DIST_SERVER=https://static.rust-lang.org`
for this command only. Here Zig's HTTP client returned `400 Bad Request` or
`HttpConnectionClosing`. For v0.9.5, fetch the referenced archives with curl
into separate empty directories. From the matching `vendor/libghostty-vt`
checkout, run `zig fetch /absolute/path/to/archive.tar.gz` for each dependency,
including transitive ones. Verify each printed hash against its `build.zig.zon`
before passing the absolute `zig-pkg` directory as `LIBGHOSTTY_VT_ZIG_SYSTEM_DIR`
to the builder. Never substitute an unchecked archive or the old Ghostty library.

For new Unix panes both versions prefer a nonempty `[terminal].default_shell`,
then the **server's** `SHELL`, then `/bin/sh`. `shell_mode = "auto"` is non-login
on Linux. A client environment change does not reconfigure a running server.

## v0.9.1 compatibility check — 2026-09-23

The stable release at the time was v0.9.1 (`065ef9d6a531c49fb8bee7e818ef837065b21ee9`).
Its build requires Zig 0.16.0, while the reviewed i386 pipeline pins 0.15.2.
Patch-only checks against the exact tag fail in `build.rs`, Ghostty
`src/lib_vt.zig`, `src/build/Config.zig`, `src/terminal/PageList.zig`, and
`src/terminal/build_options.zig`. The existing C-ABI shim, allocator workaround
and generated i586 bindings need review against the new vendored Ghostty.
The builder lock therefore stays at v0.9.0; no 0.9.1 build or original-device
acceptance is claimed. The shared ARM64/x86_64 asset lock is updated for the
OpenWrt companion and does not enable unsupported i386 installation.

## Current device installation

The tested v0.8.2 artifact has these properties:

| Field | Value |
|---|---|
| Path | `~/.local/bin/herdr` |
| Version | `herdr 0.8.2` |
| Bytes | `21556492` |
| SHA-256 | `3ede5a4aed39470a67a66453b305f086bf51275c03d7bd0c16c513beb3dd9809` |

The managed profile adds `~/.local/bin` to `PATH`. Start a new login shell or
reload it after a manual installation:

```sh
. ~/.profile
command -v herdr
herdr --version
```

The existing file is install-only: bootstrap and update hooks preserve a working
binary until the user explicitly selects a newer locked release.

## Distribution to users

Accepted iSH builds will be published as assets on this repository's GitHub
Releases. A release tag such as `herdr-ish-v0.9.0-r1` distinguishes the upstream
version from this compatibility packaging revision. Each release contains the
ELF32 binary, its SHA-256 file, a build manifest and patch checksums.

After an exact release artifact passes original-device acceptance, maintainers
copy the generated row into `config/assets.lock`, enable the iSH `herdr` option,
and add installer fixtures. Users can then install it through:

```sh
sh bootstrap.sh --manager sh --with herdr
```

Until that release row exists, iSH deliberately rejects `--with herdr`. This
prevents bootstrap from depending on an unpublished artifact or treating a host
build/version probe as device acceptance.

## Reproducible v0.9.0 build

On an x86_64 Linux maintainer host, inspect the fully pinned plan without network
or output changes:

```sh
sh scripts/build-herdr-ish.sh --print-plan
```

Build the reviewed version into a new output directory:

```sh
sh scripts/build-herdr-ish.sh \
  --version v0.9.0 \
  --release-revision r1 \
  --output /tmp/herdr-ish
```

`config/herdr-build.lock` pins the upstream tag commit, Rust/rust-src, Zig, byte
sizes and SHA-256 values. The script clones that exact commit, applies the
reviewed version patch and shared compatibility patches, builds the i586 musl
binary, checks its version, and writes:

- `herdr-v0.9.0-ish-i386`
- `herdr-v0.9.0-ish-i386.sha256`
- `manifest.json`
- `patches.sha256`
- `assets-lock-row.txt`

## GitHub Actions: Herdr iSH artifact

If GitHub paused the workflow for inactivity, select **Enable workflow** in
Actions before running it. The weekly check and manual `latest` compare both
locks. An unrecognized stable tag produces a warning, never an automatic build.
API failures and invalid tags still fail. PRs that touch the candidate lock,
patches or build workflow/scripts automatically build the candidate.

1. Run `candidate` for the experimental lock or `reviewed` for the reviewed
   lock. The artifact (including the manifest and checksums) lasts 30 days.
   Restore the binary's executable bit after unzipping. A candidate cannot be
   published. To promote a port, first review and update the default lock and
   patch stack, then build `reviewed` from `main`.
2. Test the reviewed artifact on original iSH. Record its run ID, packaging
   revision and the SHA-256 of the **binary**, not the ZIP.
3. Run `publish` on the same `main` commit, passing `source_run`,
   `release_revision`, `accepted_sha256` and `device_accepted=true`.
   This downloads and checks that exact reviewed artifact without rebuilding
   or overwriting an existing release. If `main` advances or the artifact
   expires, make a new reviewed build and repeat device acceptance.

For each new upstream version, update the lock and create a reviewed
`experiments/patches/herdr-VERSION-ish.patch`. Patch application, lock validation,
the build and device acceptance must all pass. This boundary keeps upstream API,
IPC and vendored Ghostty changes visible instead of silently carrying old iSH
assumptions forward.

## Acceptance before publishing

Test the exact final SHA-256 on the original iSH App through trusted SSH:

1. Verify transfer size, SHA-256 and `herdr --version`.
2. Start a named session and a shell pane; check input and output.
3. Detach and reattach to the same pane and process.
4. Resize the SSH PTY and verify the pane receives the new dimensions.
5. Run a bounded real-agent workflow, then stop only the test-owned session.
6. Reopen iSH and repeat the startup/session check without replacing user config.

Record the verification level in the manifest and [experiment results](experiments.md).
