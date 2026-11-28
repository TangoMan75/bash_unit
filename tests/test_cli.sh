#!/bin/sh

test_run_all_tests_even_in_case_of_failure() {
  assert_equals \
"\
Running tests in code
	Running test_fails ... FAILURE
	Running test_succeed ... SUCCESS
Overall result: FAILURE\
" \
"$(bash_unit_out_for_code << EOF
  test_succeed() { assert true ; }
  test_fails()   { assert false ; }
EOF
)"
}

test_exit_code_not_0_in_case_of_failure() {
  test_file=$(new_test_file << EOF
test_succeed() { assert true ; }
test_fails()   { assert false ; }
EOF
)
  assert_fails "$BASH_UNIT '$test_file'"
}

test_exit_code_not_0_in_case_of_syntax_error() {
  test_file=$(new_test_file << EOF
test_fails()   { while true ; done ; }
EOF
)
  assert_fails "$BASH_UNIT '$test_file'"
}

test_exit_code_not_0_in_case_of_non_zero_exit_code() {
  test_file=$(new_test_file << EOF
test_fails()   { false ; }
EOF
)
  assert_fails "$BASH_UNIT '$test_file'"
}

test_exit_code_0_in_case_of_zero_exit_code() {
  test_file=$(new_test_file << EOF
test_succeeds()   { true ; }
EOF
)
  assert "$BASH_UNIT '$test_file'"
}

test_exit_code_not_0_in_case_of_non_zero_exit_code_followed_by_zero_exit_code() {
  test_file=$(new_test_file << EOF
test_fails()   { false ; true ; }
EOF
)
  assert_fails "$BASH_UNIT '$test_file'"
}

test_run_all_file_parameters() {
  file_one=$(new_test_file << EOF
test_one() { echo -n ; }
EOF
)
  file_two=$(new_test_file << EOF
test_two() { echo -n ; }
EOF
)
  bash_unit_output=$($BASH_UNIT "$file_one" "$file_two" \
    | "$SED" -e "s|$file_one|test_file|g" -e "s|$file_two|test_file|g"
  )

  assert_equals \
"\
Running tests in test_file
	Running test_one ... SUCCESS
Running tests in test_file
	Running test_two ... SUCCESS
Overall result: SUCCESS\
" \
"$bash_unit_output"
}

test_run_only_tests_that_match_pattern() {
  file_one=$(new_test_file << EOF
test_one() { echo -n ; }
EOF
)
  file_two=$(new_test_file << EOF
test_two() { echo -n ; }
EOF
)
  bash_unit_output=$($BASH_UNIT -p one "$file_one" "$file_two" \
    | "$SED" -e "s|$file_one|test_file|g" -e "s|$file_two|test_file|g"
  )

  assert_equals "\
Running tests in test_file
	Running test_one ... SUCCESS
Running tests in test_file
Overall result: SUCCESS" "$bash_unit_output"
}

test_run_tests_in_random_order() {
  test_file=$(new_test_file << EOF
test_one() { echo -n ; }
test_two() { echo -n ; }
test_three() { echo -n ; }
test_four() { echo -n ; }
EOF
)
  bash_unit_output=$($BASH_UNIT -r "$test_file")
  tap_output=$($BASH_UNIT -f tap -r "$test_file")

  # Every test runs exactly once and the plan counts them all.
  assert_equals 4 "$(command printf '%s\n' "$bash_unit_output" | "$GREP" -c '\.\.\. SUCCESS$')"
  assert_equals 1 "$(command printf '%s\n' "$bash_unit_output" | "$GREP" -c -F 'Running test_one ')"
  assert_equals 1 "$(command printf '%s\n' "$bash_unit_output" | "$GREP" -c -F 'Running test_two ')"
  assert_equals 1 "$(command printf '%s\n' "$bash_unit_output" | "$GREP" -c -F 'Running test_three ')"
  assert_equals 1 "$(command printf '%s\n' "$bash_unit_output" | "$GREP" -c -F 'Running test_four ')"
  assert_equals "1..4" "$(command printf '%s\n' "$tap_output" | tail -1)"
}

test_faked_awk_and_sort_do_not_break_test_discovery() {
  # bash_unit resolves awk and sort before sourcing the test file, so a test
  # that fakes them cannot break discovery, pattern matching or the TAP plan.
  test_file=$(new_test_file << EOF
fake awk false
fake sort false
test_one() { assert true ; }
test_two() { assert true ; }
EOF
)
  bash_unit_output=$($BASH_UNIT -f tap -p two "$test_file" || true)

  assert_matches "ok - test_two" "$bash_unit_output"
  assert_matches "1\.\.1" "$bash_unit_output"
}

test_runs_without_mktemp() {
  # Cover the fallback used when mktemp is not available (for example on a
  # minimal system). cat, sed and grep are faked by setup(): use the real
  # paths bash_unit resolved before the fake. command -v is not enough: with
  # BusyBox ash it returns the applet name instead of an absolute path.
  tools_dir="$__cli_tmpdir/no_mktemp"
  command mkdir "$tools_dir" || fail "could not create $tools_dir"
  ln -s "$CAT" "$tools_dir/cat" || fail "could not link cat"
  ln -s "$SED" "$tools_dir/sed" || fail "could not link sed"
  ln -s "$GREP" "$tools_dir/grep" || fail "could not link grep"
  ln -s "$RM" "$tools_dir/rm" || fail "could not link rm"
  for tool in awk sort mkdir chmod dirname basename
  do
    tool_path=$(__bu_find_command "$tool") ||
      fail "could not find $tool"
    case $tool_path in
      /*) ;;
      *) fail "could not resolve an absolute path for $tool" ;;
    esac
    ln -s "$tool_path" "$tools_dir/$tool" || fail "could not link $tool"
  done

  test_file=$(new_test_file << EOF
test_without_mktemp() { assert true ; }
EOF
)

  bash_unit_output=$(PATH="$tools_dir" $BASH_UNIT "$test_file" || true)

  assert_matches "Running test_without_mktemp ... SUCCESS" "$bash_unit_output"
  assert_matches "Overall result: SUCCESS" "$bash_unit_output"
}

test_do_not_run_pending_tests() {
  test_file=$(new_test_file << EOF
pending_should_not_run() { fail ; }
todo_should_not_run() { fail ; }
EOF
)
  assert "$BASH_UNIT '$test_file'"
}

test_pending_tests_appear_in_output() {
  test_file=$(new_test_file << EOF
pending_should_not_run() { fail ; }
todo_should_not_run() { fail ; }
EOF
)
  bash_unit_output=$($BASH_UNIT "$test_file" \
    | "$SED" -e "s|$test_file|test_file|g"
  )

  assert_equals "\
Running tests in test_file
	Running pending_should_not_run ... PENDING
	Running todo_should_not_run ... PENDING
Overall result: SUCCESS" \
  "$bash_unit_output"
}

test_do_not_run_skipped_tests() {
  test_file=$(new_test_file << EOF
test_one() { echo -n ; }
test_two() { fail ; }
test_three() { fail ; }
skip_if true three
EOF
)
  assert "$BASH_UNIT -s two '$test_file'"
}

test_skipped_tests_appear_in_output() {
  test_file=$(new_test_file << EOF
test_one() { echo -n ; }
test_two() { fail ; }
test_three() { fail ; }
skip_if true three
EOF
)
  bash_unit_output=$($BASH_UNIT -s two "$test_file" \
    | "$SED" -e "s|$test_file|test_file|g"
  )

  assert_equals "\
Running tests in test_file
	Running test_three ... SKIPPED
	Running test_two ... SKIPPED
	Running test_one ... SUCCESS
Overall result: SUCCESS" \
  "$bash_unit_output"
}

test_can_have_a_quiet_output() {
  test_file=$(new_test_file << EOF
test_one() { echo -n ; }
test_two() { fail "this test fails" ; }
test_three() { fail ; }
EOF
)
  bash_unit_output=$($BASH_UNIT -q "$test_file" \
    | "$SED" -e "s|$test_file|test_file|g"
  )

  assert_equals "\
Running tests in test_file
	Running test_one ... SUCCESS
	Running test_three ... FAILURE
	Running test_two ... FAILURE
Overall result: FAILURE" \
  "$bash_unit_output"
}

test_register_test_runs_dynamically_defined_test() {
  test_file=$(new_test_file << EOF
eval "test_dynamic() { assert true; }"
register_test test_dynamic
EOF
)
  bash_unit_output=$($BASH_UNIT "$test_file")
  assert_matches "Running test_dynamic ... SUCCESS" "$bash_unit_output"
}

test_runs_tests_defined_in_a_sourced_helper() {
  helper_file="$__cli_tmpdir/helper.sh"
  "$CAT" > "$helper_file" << EOF
test_from_helper() { assert true ; }
setup() { export FROM_HELPER_SETUP=1 ; }
EOF
  test_file=$(new_test_file << EOF
. ./$(basename "$helper_file")
test_uses_helper_setup() { assert_equals 1 "\${FROM_HELPER_SETUP:-0}" "setup from the helper should run" ; }
EOF
)
  bash_unit_output=$($BASH_UNIT "$test_file" || true)

  assert_matches "Running test_from_helper ... SUCCESS" "$bash_unit_output"
  assert_matches "Running test_uses_helper_setup ... SUCCESS" "$bash_unit_output"
}

test_runs_test_defined_by_setup_suite() {
  test_file=$(new_test_file << EOF
setup_suite() { test_defined_later() { assert true ; } ; }
EOF
)
  bash_unit_output=$($BASH_UNIT "$test_file" || true)

  assert_matches "Running test_defined_later ... SUCCESS" "$bash_unit_output"
}

test_runs_definitions_chained_on_one_line() {
  test_file=$(new_test_file << EOF
test_one() { assert true ; }; test_two() { assert true ; }
EOF
)
  bash_unit_output=$($BASH_UNIT "$test_file" || true)

  assert_matches "Running test_one ... SUCCESS" "$bash_unit_output"
  assert_matches "Running test_two ... SUCCESS" "$bash_unit_output"
}

test_fails_when_test_file_does_not_exist() {
  assert_fails "$BASH_UNIT /not_exist/not_exist"
}

test_display_usage_when_test_file_does_not_exist() {
  bash_unit_output=$($BASH_UNIT /not_exist/not_exist 2>&1 >/dev/null | line 1)

  assert_equals "file does not exist: /not_exist/not_exist"\
                "$bash_unit_output"
}

test_bash_unit_succeed_when_no_failure_even_if_no_teardown() {
  #FIX https://github.com/bash-unit/bash_unit/issues/8
  test_file=$(new_test_file << EOF
test_success() { echo -n ; }
EOF
)
  assert "$BASH_UNIT '$test_file'"
}

test_bash_unit_runs_teardown_even_in_case_of_failure() {
  #FIX https://github.com/bash-unit/bash_unit/issues/10
  test_file=$(new_test_file << EOF
test_fail() { fail ; }
teardown() { echo "ran teardown" >&2 ; }
EOF
)
  assert_equals "ran teardown" \
    "$($BASH_UNIT "$test_file" 2>&1 >/dev/null)"
}

test_bash_unit_runs_teardown_suite_even_in_case_of_failure() {
  test_file=$(new_test_file << EOF
test_fail() { fail ; }
teardown_suite() { echo "ran teardown_suite" >&2 ; }
EOF
)
  assert_equals "ran teardown_suite" \
    "$($BASH_UNIT "$test_file" 2>&1 >/dev/null)"
}

test_bash_unit_runs_teardown_suite_even_in_case_of_failure_setup_suite() {
  #FIX https://github.com/bash-unit/bash_unit/issues/43
  test_file=$(new_test_file << EOF
setup_suite() { return 1 ; }
teardown_suite() { echo "ran teardown_suite" >&2 ; }
EOF
)
  assert_equals "ran teardown_suite" \
    "$($BASH_UNIT "$test_file" 2>&1 >/dev/null)"
}

test_bash_unit_fails_in_case_of_failure_setup_suite() {
  #FIX https://github.com/bash-unit/bash_unit/issues/135
  test_file=$(new_test_file << EOF
setup_suite() { return 2 ; }
EOF
)
  assert_fail \
    "$BASH_UNIT '$test_file' 2>&1 >/dev/null"
}

test_one_test_should_stop_after_first_assertion_failure() {
  #FIX https://github.com/bash-unit/bash_unit/issues/10
  test_file=$(new_test_file << EOF
test_fail() { echo "before failure" >&2 ; fail ; echo "after failure" >&2 ; }
EOF
)
  assert_equals "before failure" \
    "$($BASH_UNIT "$test_file" 2>&1 >/dev/null)"
}

test_one_test_should_stop_when_assert_fails() {
  #FIX https://github.com/bash-unit/bash_unit/issues/26
  test_file=$(new_test_file << EOF
test_fail() { echo "before failure" >&2 ; assert false ; echo "after failure" >&2 ; }
EOF
)
  assert_equals "before failure" \
    "$($BASH_UNIT "$test_file" 2>&1 >/dev/null)"
}

test_failure_status_printed_after_test_name() {
  test_file=$(new_test_file << EOF
test_fail_should_print_failure() { false; }
EOF
)
  bash_unit_output=$($BASH_UNIT "$test_file" || true)
  # The status must be on the same line as the test name, not merely
  # somewhere in the output.
  assert_equals "	Running test_fail_should_print_failure ... FAILURE" \
    "$(command printf '%s\n' "$bash_unit_output" | "$GREP" -F 'Running test_fail_should_print_failure')"
  assert_matches "Overall result: FAILURE" "$bash_unit_output"
}

test_notify_message_handles_percent_signs_as_literal_text() {
  # Test that printf in notify_message doesn't interpret % as placeholder
  test_file=$(new_test_file << EOF
test_percent() { fail "Expected 100% but got 50%" ; }
EOF
)
  bash_unit_output=$($BASH_UNIT "$test_file" 2>&1 | "$GREP" "Expected 100% but got 50%")
  assert_equals "Expected 100% but got 50%" "$bash_unit_output"
}

test_notify_message_handles_percent_signs_as_literal_text_tap_format() {
  # Test that printf in notify_message doesn't interpret % as placeholder
  test_file=$(new_test_file << EOF
test_percent() { fail "Expected 100% but got 50%" ; }
EOF
)
  bash_unit_output=$($BASH_UNIT -f tap "$test_file" 2>&1 | "$GREP" "Expected 100% but got 50%")
  assert_equals "# Expected 100% but got 50%" "$bash_unit_output"
}

test_notify_message_renders_unicode_characters_correctly() {
  # Test that notify_message properly interprets newlines
  test_file=$(new_test_file << EOF
test_escape() { fail "Symbol: ✓\nMultiline message" ; }
EOF
)
  bash_unit_output=$($BASH_UNIT "$test_file" 2>&1 || : )
  # The two lines must be adjacent: the \n must have been interpreted.
  assert_equals "Symbol: ✓
Multiline message" \
    "$(command printf '%s\n' "$bash_unit_output" | "$SED" -n '/^Symbol: ✓$/{p;n;p;}')"
}

test_notify_message_renders_unicode_characters_correctly_tap_format() {
  # Test that notify_message properly interprets newlines in TAP format
  test_file=$(new_test_file << EOF
test_escape() { fail "Symbol: ✓\nMultiline message" ; }
EOF
)
  bash_unit_output=$($BASH_UNIT -f tap "$test_file" 2>&1 || : )
  assert_equals "# Symbol: ✓
# Multiline message" \
    "$(command printf '%s\n' "$bash_unit_output" | "$SED" -n '/^# Symbol: ✓$/{p;n;p;}')"
}

setup() {
  __cli_tmpdir=$(mktemp -d) || fail "could not create temporary directory"
  fake cat :
  fake sed :
}

teardown() {
  "$RM" -rf "$__cli_tmpdir"
}

new_test_file() {
  __ntf_file=$(mktemp "$__cli_tmpdir/test.XXXXXX") ||
    fail "could not create temporary file"
  "$CAT" > "$__ntf_file"
  command printf '%s\n' "$__ntf_file"
}

line() {
  line_nb=$1
  tail -n +"$line_nb" | head -1
}

bash_unit_out_for_code() {
  __buofc_file=$(new_test_file)
  $BASH_UNIT "$__buofc_file" | "$SED" -e "s|$__buofc_file|code|g"
}

BASH_UNIT="eval FORCE_COLOR=false ../bash_unit"
