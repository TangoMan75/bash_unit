#!/bin/sh

TEST_PATTERN='```test'
OUTPUT_PATTERN='```output'
LANG=C.UTF-8
unset LC_ALL LANGUAGE

export STICK_TO_CWD=true
BASH_UNIT="eval FORCE_COLOR=false ./bash_unit"

__doc_dir=$(mktemp -d) || {
  command printf '%s\n' "could not create temporary directory" >&2
  exit 1
}
trap '"$RM" -rf "$__doc_dir"' 0

__doc_mktemp() {
  mktemp "$__doc_dir/file.XXXXXX"
}

# shellcheck disable=2016  # '$d' is a sed script, not a shell expansion.
__doc_run_doc_test() {
  __doc_rdt_remaining=$1
  __doc_rdt_swap=$2
  __doc_rdt_code=$(__doc_mktemp) || return 1

  < "$__doc_rdt_remaining" __doc_next_code "$__doc_rdt_swap" > "$__doc_rdt_code"
  $BASH_UNIT "$__doc_rdt_code" 2>&1 |
    tail -n +2 |
    "$SED" -e 's:/dev/fd/[0-9]*:doc:g' -e "s|$__doc_rdt_code|doc|g" |
    "$SED" '$d'
  "$CAT" "$__doc_rdt_swap" > "$__doc_rdt_remaining"
  "$RM" -f "$__doc_rdt_code"
}

__doc_doc_to_output() {
  __doc_dto_remaining=$1
  __doc_dto_swap=$2
  < "$__doc_dto_remaining" __doc_next_output "$__doc_dto_swap"
  "$CAT" "$__doc_dto_swap" > "$__doc_dto_remaining"
}

__doc_next_code() {
  __doc_nc_remaining=$1
  __doc_next_quote_section "$TEST_PATTERN" "$__doc_nc_remaining"
}

__doc_next_output() {
  __doc_no_remaining=$1
  __doc_next_quote_section "$OUTPUT_PATTERN" "$__doc_no_remaining"
}

__doc_next_quote_section() {
  __doc_nqs_pattern=$1
  __doc_nqs_remaining=$2
  "$SED" '1,/^'"$__doc_nqs_pattern"'$/ d' | \
  "$SED" '
  /^```$/,$ w '"$__doc_nqs_remaining"'
  1,/^```$/ !d;//d
  '
}

__doc_define_test() {
  __doc_dt_block=$1
  __doc_dt_name="test_block_$(command printf '%02d' "$__doc_dt_block")"
  eval "$__doc_dt_name() {
    assert \"diff -u '$__doc_expected_output' '$__doc_test_output'\"
  }"
  register_test "$__doc_dt_name"
}

prepare_tests() {
  __doc_block=0
  __doc_skipped=0
  __doc_remaining="$__doc_dir/remaining"
  __doc_swap="$__doc_dir/swap"
  __doc_gnu_diff=false

  "$CAT" README.adoc > "$__doc_remaining"

  if diff --version 2>/dev/null | grep -q 'GNU diffutils'
  then
    __doc_gnu_diff=true
  fi

  while grep -q "^${TEST_PATTERN}$" "$__doc_remaining"
  do
    __doc_block=$((__doc_block + 1))
    __doc_test_output="$__doc_dir/test_output$__doc_block"
    __doc_expected_output="$__doc_dir/expected_output$__doc_block"
    __doc_run_doc_test "$__doc_remaining" "$__doc_swap" > "$__doc_test_output"
    __doc_doc_to_output "$__doc_remaining" "$__doc_swap" > "$__doc_expected_output"
    # BusyBox diff (Alpine Linux) always prints a unified diff, whereas GNU
    # diff prints the normal format by default. Skip the documentation blocks
    # that assert on that output when GNU diff is not available.
    if $__doc_gnu_diff || ! grep -q '^out> [0-9][0-9]*[acd][0-9][0-9]*$' "$__doc_expected_output"
    then
      __doc_define_test "$__doc_block"
    else
      __doc_skipped=$((__doc_skipped + 1))
      command printf '%s\n' \
        "skipping doc block $__doc_block: normal diff output is not portable" >&2
    fi
  done

  # Do not let the documentation tests silently disappear: if the block
  # markers or the diff detection break, the suite would still be green.
  __doc_registered=$((__doc_block - __doc_skipped))
  if [ "$__doc_block" -lt 20 ] || [ "$__doc_registered" -lt 18 ]
  then
    command printf '%s\n' \
      "only $__doc_registered of $__doc_block documentation blocks were registered" >&2
    exit 1
  fi
}

# change to bash_unit source directory since we should be in
# test subdirectory
cd ..
prepare_tests
