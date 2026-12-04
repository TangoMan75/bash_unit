#!/bin/sh
#
# Demonstration suite used by the README examples. It is executed by the
# documentation spec through bash_unit; it is not part of the ShellSpec
# suite itself. Keep the test names stable: README.adoc shows their output.
#
# setup() fakes the basic commands, so the tests use bash_unit's resolved
# helpers (__bu_print, $CAT, $SORT) instead of looking commands up on PATH.

# shellcheck disable=2317  # Unreachable code
# shellcheck disable=2329  # Called indirectly by fake() and notifications.

test_fail_fails() {
  # shellcheck disable=2015  # C reports when fail does not fail.
  with_bash_unit_muted fail && \
  (
    __bu_print '%s\n' "FAILURE: fail must fail !!!"
    exit 1
  ) || \
  __bu_print '%s\n' "OK" > /dev/null
}

#fail can now be used in the following tests

test_assert_fails_succeeds() {
  (assert_fails false) || fail 'assert_fails should succeed'
}

test_assert_fails_fails() {
  # shellcheck disable=2015  # Note about A && B || C - C may run if A is true
  with_bash_unit_muted assert_fails true && fail 'assert_fails should fail' || true
}

#assert_fails can now be used in the following tests

test_assert_succeeds() {
  assert true || fail 'assert should succeed'
}

test_assert_fails() {
  assert_fails "with_bash_unit_muted assert false" "assert should fail"
}

#assert can now be used in the following tests

test_assert_equals_fails_when_not_equal() {
  assert_fails \
    "with_bash_unit_muted assert_equals toto tutu" \
    "assert_equals should fail"
}

test_assert_equals_succeed_when_equal() {
  assert \
    "assert_equals 'toto tata' 'toto tata'"\
    'assert_equals should succeed'
}

#assert_equals can now be used in the following tests

test_assert_matches_fails_when_not_matching() {
  assert_fails \
    "with_bash_unit_muted assert_matches to.*to tutu" \
    "assert_matches should fail"
}

test_assert_matches_succeed_when_matching() {
  assert \
    "assert_matches 't.to? t[Aa].*ta$' 'toto tata'"\
    'assert_matches should succeed'
}

test_assert_not_matches_fails_when_matching() {
  assert_fails \
    "with_bash_unit_muted assert_not_matches 't.to? t[Aa].*ta$' 'toto tata'" \
    "assert_not_matches should fail"
}

test_assert_not_matches_succeed_when_not_matching() {
  assert \
    "assert_not_matches 'toto' 'tata'"\
    'assert_not_matches should succeed'
}

test_assert_not_equals_fails_when_equal() {
  assert_fails \
    "with_bash_unit_muted assert_not_equals toto toto" \
    "assert_not_equals should fail"
}

test_assert_not_equals_succeeds_when_not_equal() {
  assert \
    "assert_not_equals 'toto tata' 'toto tutu'"\
    'assert_not_equals should succeed'
}

test_assert_within_delta_succeeds() {
  assert \
    "assert_within_delta 12 10 3"\
    'assert_within_delta should succeed'
  assert \
    "assert_within_delta 10 12 3"\
    'assert_within_delta should succeed'
  assert \
    "assert_within_delta 10 12 2"\
    'assert_within_delta should succeed'
  assert \
    "assert_within_delta 10 10 0"\
    'assert_within_delta should succeed'
}

test_assert_within_delta_fails() {
  assert_fails \
    "assert_within_delta 13 10 2"\
    'assert_within_delta should fail'
  assert_fails \
    "assert_within_delta 10 13 2"\
    'assert_within_delta should fail'
  assert_fails \
    "assert_within_delta 11 10 0"\
    'assert_within_delta should fail'
  assert_fails \
    "assert_within_delta eleven 10 0"\
    'assert_within_delta should fail'
}

test_assert_no_diff_succeeds_when_no_diff() {
  _expected=$(__bu_mktemp) || fail 'could not create temporary file'
  _actual=$(__bu_mktemp) || fail 'could not create temporary file'
  __bu_print 'foo\n' > "$_expected"
  __bu_print 'foo\n' > "$_actual"
  assert \
    "assert_no_diff '$_expected' '$_actual'" \
    "assert_no_diff should succeed"
  "$RM" -f "$_expected" "$_actual"
}

test_assert_no_diff_fails_when_diff() {
  _expected=$(__bu_mktemp) || fail 'could not create temporary file'
  _actual=$(__bu_mktemp) || fail 'could not create temporary file'
  __bu_print 'foo\n' > "$_expected"
  __bu_print 'bar\n' > "$_actual"
  assert_fails \
    "assert_no_diff '$_expected' '$_actual'" \
    "assert_no_diff should fail"
  "$RM" -f "$_expected" "$_actual"
}

test_fail_prints_failure_message() {
  message=$(with_bash_unit_log fail 'failure message' | line 2)

  assert_equals 'failure message' "$message" \
    "unexpected error message"
}

test_assert_status_code_succeeds() {
  assert "assert_status_code 3 'exit 3'" \
    "assert_status_code should succeed"
}

test_assert_status_code_fails() {
  assert_fails "with_bash_unit_muted assert_status_code 3 true" \
    "assert_status_code should fail"
}

test_assert_shows_stderr_on_failure() {
  message="$(with_bash_unit_err \
    assert 'echo some error message >&2; echo some ok message; echo another ok message; exit 2'
  )" || true

  assert_equals "\
some error message" \
    "$message"
}

test_assert_shows_stdout_on_failure() {
  message="$(with_bash_unit_out \
    assert 'echo some error message >&2; echo some ok message; echo another ok message; exit 2'
  )" || true

  assert_equals "\
some ok message
another ok message" \
    "$message"
}

test_fake_actually_fakes_the_command() {
  fake ps echo expected
  assert_equals "expected" "$(ps)"
}

test_fake_can_fake_inline() {
  assert_equals \
    "expected" \
    "$(fake ps echo expected ; ps)"
}

test_fake_is_visible_to_child_processes() {
  fake my_fake_command echo expected
  assert_equals \
    expected \
    "$(sh -c my_fake_command)"
}

test_fake_transmits_params_to_fake_code() {
  _ps() {
    assert_equals "aux" "$FAKE_PARAMS"
  }
  fake ps _ps

  ps aux
}

test_fake_transmits_params_to_fake_code_as_string() {
  _ps() {
    assert_equals "1" "$FAKE_PARAMS_COUNT"
    assert_equals "hello world" "$FAKE_PARAMS"
  }
  fake ps _ps

  ps "hello world"
}

test_fake_echo_stdin_when_no_params() {
  fake ps << EOF
  PID TTY          TIME CMD
 7801 pts/9    00:00:00 bash
 7818 pts/9    00:00:00 ps
EOF

  assert_equals 2 "$(ps | "$GREP" pts | wc -l| tr -d ' ')"
}

test_should_pretty_format_even_when_LANG_is_unset() {
  # See https://github.com/bash-unit/bash_unit/pull/81
  unset LANG
  assert "echo foo | pretty_format GREEN I"
}

test_should_pretty_format_even_without_alt_symbol() {
  # pretty_success must not fail when alt_symbol is empty.
  (
    unset LANG
    assert "echo foo | pretty_success"
  )
}

test_shuffle_keeps_every_line() {
  # -r relies on shuffle: it must be a permutation, not a filter. Use the
  # resolved sort and printf because setup() fakes them.
  assert_equals "a b c d " \
    "$(__bu_print '%s\n' a b c d | shuffle | "$SORT" | tr '\n' ' ')"
}

setup() {
  # enforce POSIX variable controls during core tests
  # this way we know that people using this enforcement
  # in their own code can still rely on bash_unit
  set -u
  # fake basic unix commands bash_unit relies on so that
  # we ensure bash_unit keeps working when people fake
  # this commands in their tests
  fake cat :
  fake sed :
  fake grep :
  fake printf :
  fake awk :
  fake sort :
}

line() {
  line_nb=$1
  tail -n +"$line_nb" | head -1
}

with_bash_unit_muted() {
  with_bash_unit_notifications_muted "$@"
}

with_bash_unit_err() {
  with_bash_unit_notifications_muted -e "$@"
}

with_bash_unit_out() {
  with_bash_unit_notifications_muted -o "$@"
}

with_bash_unit_log() {
  with_bash_unit_notifications_muted -l "$@"
}

with_bash_unit_notifications_muted() {
  (
    mute
    OPTIND=1
    while getopts "loe" option
    do
      case "$option" in
        l)
          unmute_logs
          ;;
        o)
          unmute_out
          ;;
        e)
          unmute_err
          ;;
        *)
          # Ignore invalid flags
          ;;
      esac
    done
    shift $((OPTIND-1))

    "$@"
  )
}

unmute_logs() {
  notify_suite_starting() { __bu_print 'Running tests in %s\n' "$1" ; }
  notify_test_starting () { __bu_print '\tRunning %s... ' "$1" ; }
  notify_test_succeeded() { __bu_print 'SUCCESS\n' ; }
  notify_test_failed   () { __bu_print 'FAILURE\n' ; }
  notify_message       () { __bu_print '%s\n' "$1" ; }
}

unmute_out() {
  notify_stdout() { "$CAT" ; }
}

unmute_err() {
  notify_stderr() { "$CAT" ; }
}

mute() {
  notify_suite_starting() { : ; }
  notify_test_starting () { : ; }
  notify_test_succeeded() { : ; }
  notify_test_failed   () { : ; }
  notify_message       () { : ; }
  notify_stdout        () { : ; }
  notify_stderr        () { : ; }
  notify_suites_succeeded () { : ; }
  notify_suites_failed   () { : ; }
}
