#!/bin/sh
set -eu

self_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
runner="$self_dir/run_upstream_tests.sh"

if "$runner" /bin/true; then
  echo "suite unexpectedly passed with /bin/true" >&2
  exit 1
fi
