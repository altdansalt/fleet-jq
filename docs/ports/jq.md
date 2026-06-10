# jq fleet port

## Upstream

- Project: jq
- Version: 1.8.1
- Archive: `https://github.com/jqlang/jq/releases/download/jq-1.8.1/jq-1.8.1.tar.gz`
- SHA256: `2be64e7129cecb11d5906290eba10af694fb9e3e7f9fc208a311dc33ca837eb0`

## Run

Port run by Codex in the exe.dev VM on 2026-06-10. Rough wall-clock before final verification: about one hour, including release scouting, autotools build/test scouting, native source transcription, and Bazel iteration.

## Build profile

This used the paved autotools path through `@hello_build//tools:autotools.bzl%configure_make` for the legacy side. The selected profile is jq's release configure with `--with-oniguruma=builtin --disable-shared --enable-static`, which keeps regex support on while using only sources from the pinned jq release tarball and avoiding an extracted libtool wrapper that would need sibling uninstalled shared libraries. The Bazel side compiles jq, decNumber, and vendored oniguruma sources directly and generates the same small configured files needed by the source tree.

## What broke

The main implementation risk was jq's upstream test layout: the shell drivers assume they live below a writable build tree with `jq` at the repository root. The port resolves this by copying the pinned runfiles tree to `$TEST_TMPDIR`, symlinking the selected binary as `jq`, and then invoking the upstream drivers unchanged. This also allows `tests/shtest` to run `jq-f-test.sh` through `PATH`.

Documentation generation was deliberately not enabled; jq's release tarball already contains the prebuilt manpage and manual-derived `.test` files.

## Coverage

Wired jq upstream drivers: 9.

Wired jq upstream `.test` data files: 7.

Inventory exclusions: 0 for the configured patterns.

Additional checks: curated parity cases and a polarity canary against `/bin/true`.

## Review findings

No upstream source patches were added. The native build does not model install/package outputs or libtool shared-library metadata; it is scoped to functional parity of the `jq` executable and the upstream driver suite.

## Residue

The vendored oniguruma standalone sample tests are not modeled as Bazel binary-substitution tests because they validate oniguruma sample programs rather than the jq CLI. If a future port needs library/package parity, the next honest step would be a broader native model for libjq and oniguruma install artifacts.

## Review (Claude, 2026-06-10, adversarial pass)

- No defects found — third consecutive clean review. Verified hands-on:
  the wired 9 drivers are exactly upstream's configured TESTS list
  (including the `if WITH_ONIGURUMA` pair, matching the port's
  `--with-oniguruma=builtin`); the unchanged upstream drivers run via
  upstream's own `JQ=` mechanism with real inner counts ("19 of 19");
  both sides report identical 9/9; the vacuous-green guard is present.
- Known coarseness, already on the hello-build backlog as the count-floor
  ratchet: the driver counts drivers, not inner tests — an upstream
  driver that silently ran 0 inner tests would still show PASS.
- Cosmetic, harvested into the skill: the driver discovers the fetched
  tree by probing six runfiles layouts plus a find fallback; the clean
  pattern is passing one `$(rootpath)` anchor file as an argument and
  deriving the directory.
