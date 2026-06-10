# jq Bazel Port

## Targets

- `//:legacy_build` runs the unmodified jq 1.8.1 autotools build from the pinned release tarball with `--with-oniguruma=builtin`.
- `//:legacy_binary` exposes the legacy-built `jq`.
- `//:legacy_test` runs jq's upstream shell driver tests against `legacy_binary`.
- `//:bazel_build` and `//:bazel_binary` expose the native Bazel `cc_binary`.
- `//:bazel_test` runs the same upstream shell driver tests against `bazel_binary`.
- `//:parity_test` compares both binaries on curated CLI cases and the upstream suite.
- `//:upstream_inventory_test` and `//:port_contract_test` check that the port wiring and documentation stay honest.

## Build profile

The legacy profile is the release autotools build with host `cc`, `-g -O2`, pthreads, decNumber enabled, jq's vendored oniguruma selected via `--with-oniguruma=builtin`, and libtool shared libraries disabled with `--disable-shared --enable-static`. Builtin oniguruma keeps regex support enabled while keeping all C dependency sources inside the pinned jq release tarball. The static libtool profile makes the extracted legacy `jq` self-contained rather than dependent on sibling uninstalled `.so` files. The Bazel build mirrors the configured feature defines, generated `src/builtin.inc`, `src/config_opts.inc`, `src/version.h`, and oniguruma `config.h`.

Docs/man generation is not enabled as a maintenance path. The release tarball already ships `jq.1`, `tests/man.test`, and `tests/manonig.test`, so the upstream manual-derived tests still run without requiring Python documentation tooling.

## Upstream suite

`legacy_test` and `bazel_test` run the jq upstream driver scripts listed by `make check`: `tests/mantest`, `tests/jqtest`, `tests/shtest`, `tests/utf8test`, `tests/base64test`, `tests/uritest`, `tests/optionaltest`, `tests/onigtest`, and `tests/manonigtest`. The wrapper copies the pinned upstream tree to a writable test directory, symlinks the selected binary as `jq`, and invokes the upstream shell drivers unchanged.

The inventory also wires the `.test` data files consumed by those drivers. There are no inventory exclusions for the matched jq driver/data patterns. The vendored oniguruma package has its own recursive `make check` sample tests; those are exercised by the legacy autotools check during scouting, but they are not a jq binary-substitution surface and are outside this port's `upstream_inventory_test` patterns.

## Parity evidence

`//:parity_test` runs curated deterministic jq CLI cases against the legacy and Bazel binaries, including identity filtering, compact output, raw output, `-n`, module loading, and an oniguruma named-capture case. It also runs the same upstream suite wrapper against both binaries and requires identical pass/fail behavior plus a passing legacy suite.

`//:suite_polarity_test` proves the suite can go red by running it against `/bin/true`. The suite wrapper fails if zero tests pass, so an empty or all-skipped run is not accepted as evidence.

## Known gaps

The native Bazel target builds the jq executable and statically links the same vendored C sources; it does not model jq's libtool shared-library packaging, install rules, pkg-config file, generated documentation maintenance, or vendored oniguruma's standalone sample binaries. Those surfaces are not needed for binary parity of `jq` itself and remain documented scope rather than hidden tooling changes.
