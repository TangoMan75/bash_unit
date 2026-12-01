# shellcheck shell=sh
#
# Helpers for the README documentation specs.
#
# Every ```test block in README.adoc is a bash_unit test file and every
# following ```output block is its expected output. The block is run
# through bash_unit, the outer suite header/footer added by the runner are
# stripped and the result is compared with the documented output, exactly
# like the historical documentation test did.

extract_doc_blocks() {
  doc_workdir=$(mktemp -d "${TMPDIR:-/tmp}/bash_unit_doc.XXXXXX") ||
    return 1
  doc_block_count=0

  awk -v dir="$doc_workdir" '
    /^```test$/ { n++; in_test = 1; in_output = 0; next }
    /^```output$/ { in_test = 0; in_output = 1; next }
    /^```$/ { in_test = 0; in_output = 0; next }
    in_test { print > (dir "/" n ".code"); next }
    in_output { print > (dir "/" n ".expected"); next }
  ' "$PROJECT_ROOT/README.adoc" || return 1

  while [ -f "$doc_workdir/$((doc_block_count + 1)).code" ]; do
    doc_block_count=$((doc_block_count + 1))
    [ -f "$doc_workdir/$doc_block_count.expected" ] || {
      printf 'documentation block %s has no output block\n' \
        "$doc_block_count"
      return 1
    }
  done

  if diff --version 2>/dev/null | grep -q 'GNU diffutils'; then
    doc_gnu_diff=true
  else
    doc_gnu_diff=false
  fi
}

remove_doc_workdir() {
  [ -n "${doc_workdir:-}" ] || return 0
  rm -rf "$doc_workdir"
  doc_workdir=
}

# Escape a literal string for a POSIX sed basic regular expression.
doc_escape_regex() {
  printf '%s' "$1" | sed 's/[][\\.^$*|]/\\&/g'
}

check_doc_block() {
  __cdb_n=$1
  __cdb_code="$doc_workdir/$__cdb_n.code"
  __cdb_expected="$doc_workdir/$__cdb_n.expected"
  __cdb_actual="$doc_workdir/$__cdb_n.actual"

  # BusyBox diff (Alpine Linux) always prints a unified diff, whereas GNU
  # diff prints the normal format by default. Skip the documentation blocks
  # that assert on that output when GNU diff is not available.
  if [ "$doc_gnu_diff" != true ] &&
     grep -q '^out> [0-9][0-9]*[acd][0-9][0-9]*$' "$__cdb_expected"; then
    return 0
  fi

  __cdb_path=$(doc_escape_regex "$__cdb_code")

  {
    export STICK_TO_CWD=true FORCE_COLOR=false
    # Split SHELLSPEC_SHELL intentionally: it may contain shell options.
    # shellcheck disable=SC2086
    set -- $SHELLSPEC_SHELL
    "$@" "$BASH_UNIT" "$__cdb_code"
  } 2>&1 |
    sed -e '1d' -e 's:/dev/fd/[0-9]*:doc:g' -e "s|$__cdb_path|doc|g" |
    sed '$d' > "$__cdb_actual"

  if ! diff -u "$__cdb_expected" "$__cdb_actual"; then
    printf 'documentation block %s failed\n' "$__cdb_n"
    return 1
  fi
}

check_doc_block_count() {
  [ "$doc_block_count" -eq "$1" ] && return 0

  printf 'expected %s documentation blocks, found %s\n' \
    "$1" "$doc_block_count"
  printf 'update Parameters:value in documentation_spec.sh\n'
  return 1
}
