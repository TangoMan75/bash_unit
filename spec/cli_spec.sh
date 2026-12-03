# shellcheck shell=sh disable=SC2154
#
# Unit specs for the bash_unit command line: options, output formats,
# exit codes and the way test files are discovered and executed.
#
# SC2154: __tmpspec_dir is assigned by the create_tmpdir Before hook.

Describe 'command line'
  Before 'create_tmpdir'
  After 'remove_tmpdir'

  It 'runs all tests even in case of failure'
    test_file=$(new_test_file <<'EOF'
test_succeed() { assert true ; }
test_fails()   { assert false ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The output should equal "Running tests in $test_file
	Running test_fails ... FAILURE
	Running test_succeed ... SUCCESS
Overall result: FAILURE"
  End

  It 'exits with a non-zero status in case of failure'
    test_file=$(new_test_file <<'EOF'
test_succeed() { assert true ; }
test_fails()   { assert false ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The output should include 'Overall result: FAILURE'
  End

  It 'exits with a non-zero status in case of syntax error'
    test_file=$(new_test_file <<'EOF'
test_fails()   { while true ; done ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The error should be present
    The output should include 'Overall result: FAILURE'
  End

  It 'exits with a non-zero status in case of non-zero exit code'
    test_file=$(new_test_file <<'EOF'
test_fails()   { false ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The output should include 'Overall result: FAILURE'
  End

  It 'exits with a zero status in case of zero exit code'
    test_file=$(new_test_file <<'EOF'
test_succeeds()   { true ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'fails when a non-zero exit code is followed by a zero exit code'
    test_file=$(new_test_file <<'EOF'
test_fails()   { false ; true ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The output should include 'Overall result: FAILURE'
  End

  It 'runs all file parameters'
    file_one=$(new_test_file <<'EOF'
test_one() { : ; }
EOF
    )
    file_two=$(new_test_file <<'EOF'
test_two() { : ; }
EOF
    )
    When run script "$BASH_UNIT" "$file_one" "$file_two"
    The status should be success
    The output should equal "Running tests in $file_one
	Running test_one ... SUCCESS
Running tests in $file_two
	Running test_two ... SUCCESS
Overall result: SUCCESS"
  End

  It 'runs only the tests that match a pattern'
    file_one=$(new_test_file <<'EOF'
test_one() { : ; }
EOF
    )
    file_two=$(new_test_file <<'EOF'
test_two() { : ; }
EOF
    )
    When run script "$BASH_UNIT" -p one "$file_one" "$file_two"
    The status should be success
    The output should equal "Running tests in $file_one
	Running test_one ... SUCCESS
Running tests in $file_two
Overall result: SUCCESS"
  End

  It 'runs the tests in random order'
    test_file=$(new_test_file <<'EOF'
test_one() { : ; }
test_two() { : ; }
test_three() { : ; }
test_four() { : ; }
EOF
    )
    When run script "$BASH_UNIT" -r "$test_file"
    The status should be success
    The lines of output should equal 6
    The line 6 of output should equal 'Overall result: SUCCESS'
    The output should include 'Running test_one ... SUCCESS'
    The output should include 'Running test_two ... SUCCESS'
    The output should include 'Running test_three ... SUCCESS'
    The output should include 'Running test_four ... SUCCESS'
  End

  It 'counts every test once in TAP format when randomizing'
    test_file=$(new_test_file <<'EOF'
test_one() { : ; }
test_two() { : ; }
test_three() { : ; }
test_four() { : ; }
EOF
    )
    When run script "$BASH_UNIT" -f tap -r "$test_file"
    The status should be success
    The lines of output should equal 6
    The line 6 of output should equal '1..4'
    The output should include 'ok - test_one'
    The output should include 'ok - test_two'
    The output should include 'ok - test_three'
    The output should include 'ok - test_four'
  End

  It 'discovers tests when awk and sort are faked'
    test_file=$(new_test_file <<'EOF'
fake awk false
fake sort false
test_one() { assert true ; }
test_two() { assert true ; }
EOF
    )
    When run script "$BASH_UNIT" -f tap -p two "$test_file"
    The status should be success
    The output should include 'ok - test_two'
    The output should include '1..1'
  End

  It 'runs without mktemp'
    Skip if 'PATH stubs are not reliable on Windows' \
      [ "${OS:-}" = 'Windows_NT' ]

    tools_dir=$(new_dir)
    for tool in cat sed grep rm awk sort mkdir chmod dirname basename \
      '[' test printf echo
    do
      expose_command "$tool" "$tools_dir" || return 1
    done

    test_file=$(new_test_file <<'EOF'
test_without_mktemp() { assert true ; }
EOF
    )

    BeforeRun "export PATH=\"$tools_dir\""
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Running test_without_mktemp ... SUCCESS'
    The output should include 'Overall result: SUCCESS'
  End

  It 'does not run pending tests'
    test_file=$(new_test_file <<'EOF'
pending_should_not_run() { fail ; }
todo_should_not_run() { fail ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'shows pending tests in the output'
    test_file=$(new_test_file <<'EOF'
pending_should_not_run() { fail ; }
todo_should_not_run() { fail ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should equal "Running tests in $test_file
	Running pending_should_not_run ... PENDING
	Running todo_should_not_run ... PENDING
Overall result: SUCCESS"
  End

  It 'does not run skipped tests'
    test_file=$(new_test_file <<'EOF'
test_one() { : ; }
test_two() { fail ; }
test_three() { fail ; }
skip_if true three
EOF
    )
    When run script "$BASH_UNIT" -s two "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'shows skipped tests in the output'
    test_file=$(new_test_file <<'EOF'
test_one() { : ; }
test_two() { fail ; }
test_three() { fail ; }
skip_if true three
EOF
    )
    When run script "$BASH_UNIT" -s two "$test_file"
    The status should be success
    The output should equal "Running tests in $test_file
	Running test_three ... SKIPPED
	Running test_two ... SKIPPED
	Running test_one ... SUCCESS
Overall result: SUCCESS"
  End

  It 'can have a quiet output'
    test_file=$(new_test_file <<'EOF'
test_one() { : ; }
test_two() { fail "this test fails" ; }
test_three() { fail ; }
EOF
    )
    When run script "$BASH_UNIT" -q "$test_file"
    The status should be failure
    The output should equal "Running tests in $test_file
	Running test_one ... SUCCESS
	Running test_three ... FAILURE
	Running test_two ... FAILURE
Overall result: FAILURE"
  End

  It 'runs a dynamically defined test registered with register_test'
    test_file=$(new_test_file <<'EOF'
eval "test_dynamic() { assert true; }"
register_test test_dynamic
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Running test_dynamic ... SUCCESS'
    The output should include 'Overall result: SUCCESS'
  End

  It 'runs tests defined in a sourced helper'
    helper_file="$__tmpspec_dir/helper.sh"
    cat > "$helper_file" <<'EOF'
test_from_helper() { assert true ; }
setup() { export FROM_HELPER_SETUP=1 ; }
EOF
    test_file=$(new_test_file <<EOF
. ./$(basename "$helper_file")
test_uses_helper_setup() {
  assert_equals 1 "\${FROM_HELPER_SETUP:-0}" "setup from the helper should run"
}
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Running test_from_helper ... SUCCESS'
    The output should include 'Running test_uses_helper_setup ... SUCCESS'
    The output should include 'Overall result: SUCCESS'
  End

  It 'runs a test defined by setup_suite'
    test_file=$(new_test_file <<'EOF'
setup_suite() { test_defined_later() { assert true ; } ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Running test_defined_later ... SUCCESS'
    The output should include 'Overall result: SUCCESS'
  End

  It 'runs definitions chained on one line'
    test_file=$(new_test_file <<'EOF'
test_one() { assert true ; }; test_two() { assert true ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Running test_one ... SUCCESS'
    The output should include 'Running test_two ... SUCCESS'
    The output should include 'Overall result: SUCCESS'
  End

  It 'fails when the test file does not exist'
    When run script "$BASH_UNIT" /not_exist/not_exist
    The status should be failure
    The error should include 'file does not exist: /not_exist/not_exist'
  End

  It 'displays usage when the test file does not exist'
    When run script "$BASH_UNIT" /not_exist/not_exist
    The status should be failure
    The line 1 of error should equal 'file does not exist: /not_exist/not_exist'
  End

  It 'succeeds when there is no failure even without teardown'
    # https://github.com/bash-unit/bash_unit/issues/8
    test_file=$(new_test_file <<'EOF'
test_success() { : ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'runs teardown even in case of failure'
    # https://github.com/bash-unit/bash_unit/issues/10
    test_file=$(new_test_file <<'EOF'
test_fail() { fail ; }
teardown() { echo "ran teardown" >&2 ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The error should equal 'ran teardown'
    The output should include 'Overall result: FAILURE'
  End

  It 'runs teardown_suite even in case of failure'
    test_file=$(new_test_file <<'EOF'
test_fail() { fail ; }
teardown_suite() { echo "ran teardown_suite" >&2 ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The error should equal 'ran teardown_suite'
    The output should include 'Overall result: FAILURE'
  End

  It 'runs teardown_suite when setup_suite fails'
    # https://github.com/bash-unit/bash_unit/issues/43
    test_file=$(new_test_file <<'EOF'
setup_suite() { return 1 ; }
teardown_suite() { echo "ran teardown_suite" >&2 ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The error should equal 'ran teardown_suite'
    The output should include 'Overall result: FAILURE'
  End

  It 'fails when setup_suite fails'
    # https://github.com/bash-unit/bash_unit/issues/135
    test_file=$(new_test_file <<'EOF'
setup_suite() { return 2 ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The output should include 'Overall result: FAILURE'
  End

  It 'stops a test after the first fail call'
    # https://github.com/bash-unit/bash_unit/issues/10
    test_file=$(new_test_file <<'EOF'
test_fail() { echo "before failure" >&2 ; fail ; echo "after failure" >&2 ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The error should equal 'before failure'
    The output should include 'Overall result: FAILURE'
  End

  It 'stops a test when assert fails'
    # https://github.com/bash-unit/bash_unit/issues/26
    test_file=$(new_test_file <<'EOF'
test_fail() { echo "before failure" >&2 ; assert false ; echo "after failure" >&2 ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The error should equal 'before failure'
    The output should include 'Overall result: FAILURE'
  End

  It 'prints the failure status after the test name'
    test_file=$(new_test_file <<'EOF'
test_fail_should_print_failure() { false; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The line 2 of output should equal '	Running test_fail_should_print_failure ... FAILURE'
    The output should include 'Overall result: FAILURE'
  End

  It 'handles percent signs as literal text'
    test_file=$(new_test_file <<'EOF'
test_percent() { fail "Expected 100% but got 50%" ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The output should include 'Expected 100% but got 50%'
    The output should include 'Overall result: FAILURE'
  End

  It 'handles percent signs as literal text in TAP format'
    test_file=$(new_test_file <<'EOF'
test_percent() { fail "Expected 100% but got 50%" ; }
EOF
    )
    When run script "$BASH_UNIT" -f tap "$test_file"
    The status should be failure
    The output should include '# Expected 100% but got 50%'
    The output should include '1..1'
  End

  # Alpine's dash corrupts literal multi-byte characters in here documents
  # when LC_ALL=C.UTF-8, so write the check mark as a printf escape. bash_unit
  # expands it with printf %b, which is what this example exercises.
  It 'renders unicode characters and newlines'
    test_file=$(new_test_file <<'EOF'
test_escape() { fail "Symbol: \0342\0234\0223\nMultiline message" ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The line 3 of output should equal 'Symbol: ✓'
    The line 4 of output should equal 'Multiline message'
    The output should include 'Overall result: FAILURE'
  End

  It 'renders unicode characters and newlines in TAP format'
    test_file=$(new_test_file <<'EOF'
test_escape() { fail "Symbol: \0342\0234\0223\nMultiline message" ; }
EOF
    )
    When run script "$BASH_UNIT" -f tap "$test_file"
    The status should be failure
    The line 3 of output should equal '# Symbol: ✓'
    The line 4 of output should equal '# Multiline message'
    The output should include '1..1'
  End
End
