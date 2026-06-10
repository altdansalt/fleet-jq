#!/bin/sh
set -eu

if [ "$#" -gt 1 ]; then
  echo "usage: $0 [JQ_BINARY]" >&2
  exit 2
fi

if [ "$#" -eq 1 ]; then
  jq_bin=$1
else
  jq_bin=${JQ:?JQ must name the jq binary under test}
fi

case "$jq_bin" in
  /*) ;;
  *) jq_bin=$PWD/$jq_bin ;;
esac

self_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
runfiles_root=$(CDPATH= cd -- "$self_dir/.." && pwd)
src_root=
for candidate in \
  "$runfiles_root/+http_archive+jq_src" \
  "$runfiles_root/jq_src" \
  "$runfiles_root/../+http_archive+jq_src" \
  "$runfiles_root/_main/../+http_archive+jq_src" \
  "$runfiles_root/_main/../jq_src" \
  "$runfiles_root/../jq_src"; do
  if [ -f "$candidate/tests/setup" ]; then
    src_root=$candidate
    break
  fi
done
if [ -z "$src_root" ]; then
  found=$(find "$runfiles_root" -path '*/jq_src/tests/setup' -print | head -n 1 || true)
  if [ -n "$found" ]; then
    src_root=${found%/tests/setup}
  fi
fi
if [ -z "$src_root" ]; then
  echo "could not locate jq_src in runfiles under $runfiles_root" >&2
  exit 2
fi

workdir=$(mktemp -d "$TEST_TMPDIR/jq-suite.XXXXXX")
mkdir -p "$TEST_TMPDIR/home"
cp -aL "$src_root/." "$workdir/src"
chmod -R u+w "$workdir/src"
ln -sf "$jq_bin" "$workdir/src/jq"

tests='
tests/mantest
tests/jqtest
tests/shtest
tests/utf8test
tests/base64test
tests/uritest
tests/optionaltest
tests/onigtest
tests/manonigtest
'

passed=0
skipped=0
failed=0

for test_script in $tests; do
  if (
    cd "$workdir/src"
    env -i \
      PATH="$workdir/src:/usr/bin:/bin" \
      HOME="$TEST_TMPDIR/home" \
      TEST_TMPDIR="$TEST_TMPDIR" \
      SHELL=/bin/sh \
      JQ="$workdir/src/jq" \
      /bin/sh "$test_script"
  ); then
    echo "PASS: $test_script"
    passed=$((passed + 1))
  else
    status=$?
    if [ "$status" -eq 77 ]; then
      echo "SKIP: $test_script"
      skipped=$((skipped + 1))
    else
      echo "FAIL: $test_script status=$status" >&2
      failed=$((failed + 1))
    fi
  fi
done

echo "TOTAL: $((passed + skipped + failed)) PASS: $passed SKIP: $skipped FAIL: $failed"
if [ "$passed" -eq 0 ]; then
  echo "every test skipped or failed; nothing verified is not a pass" >&2
  exit 1
fi
test "$failed" -eq 0
