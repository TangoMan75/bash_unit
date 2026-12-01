# shellcheck shell=sh
#
# Unit specs for the assertion functions and helpers bash_unit provides to
# test files. Each example writes a small bash_unit test file, runs it and
# asserts on the result. The generated files get the same setup as the
# historical test_core suite: the basic Unix commands bash_unit relies on
# are faked so that bash_unit keeps working when users fake them in their
# own tests.

Describe 'fail'
  Before 'create_tmpdir'
  After 'remove_tmpdir'

  It 'fails the test'
    test_file=$(new_core_test_file <<'EOF'
test_fails() { fail ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The output should include 'Overall result: FAILURE'
    The output should include 'Running test_fails ... FAILURE'
  End

  It 'prints the failure message'
    test_file=$(new_core_test_file <<'EOF'
test_fails() { fail 'failure message' ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The output should include 'Overall result: FAILURE'
    The output should include 'failure message'
  End
End

Describe 'assert'
  Before 'create_tmpdir'
  After 'remove_tmpdir'

  It 'succeeds when the assertion succeeds'
    test_file=$(new_core_test_file <<'EOF'
test_asserts() { assert true ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'fails when the assertion fails'
    test_file=$(new_core_test_file <<'EOF'
test_fails() { assert false ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The output should include 'Overall result: FAILURE'
  End

  It 'reports stderr of the assertion on failure'
    test_file=$(new_core_test_file <<'EOF'
test_fails() {
  assert 'echo some error message >&2; echo some ok message; exit 2'
}
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The output should include 'Overall result: FAILURE'
    The output should include 'err> some error message'
  End

  It 'reports stdout of the assertion on failure'
    test_file=$(new_core_test_file <<'EOF'
test_fails() {
  assert 'echo some error message >&2; echo some ok message; echo another ok message; exit 2'
}
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The output should include 'Overall result: FAILURE'
    The output should include 'out> some ok message'
    The output should include 'out> another ok message'
  End
End

Describe 'assert_fails'
  Before 'create_tmpdir'
  After 'remove_tmpdir'

  It 'succeeds when the assertion fails'
    test_file=$(new_core_test_file <<'EOF'
test_asserts() { assert_fails false ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'fails when the assertion succeeds'
    test_file=$(new_core_test_file <<'EOF'
test_fails() { assert_fails true ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The output should include 'Overall result: FAILURE'
  End
End

Describe 'assert_equals'
  Before 'create_tmpdir'
  After 'remove_tmpdir'

  It 'succeeds when the values are equal'
    test_file=$(new_core_test_file <<'EOF'
test_asserts() { assert_equals 'toto tata' 'toto tata' ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'fails when the values differ'
    test_file=$(new_core_test_file <<'EOF'
test_fails() { assert_equals toto tutu ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The output should include 'Overall result: FAILURE'
  End
End

Describe 'assert_not_equals'
  Before 'create_tmpdir'
  After 'remove_tmpdir'

  It 'succeeds when the values differ'
    test_file=$(new_core_test_file <<'EOF'
test_asserts() { assert_not_equals 'toto tata' 'toto tutu' ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'fails when the values are equal'
    test_file=$(new_core_test_file <<'EOF'
test_fails() { assert_not_equals toto toto ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The output should include 'Overall result: FAILURE'
  End
End

Describe 'assert_matches'
  Before 'create_tmpdir'
  After 'remove_tmpdir'

  It 'succeeds when the value matches the regular expression'
    test_file=$(new_core_test_file <<'EOF'
test_asserts() { assert_matches 't.to? t[Aa].*ta$' 'toto tata' ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'fails when the value does not match the regular expression'
    test_file=$(new_core_test_file <<'EOF'
test_fails() { assert_matches to.*to tutu ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The output should include 'Overall result: FAILURE'
  End
End

Describe 'assert_not_matches'
  Before 'create_tmpdir'
  After 'remove_tmpdir'

  It 'succeeds when the value does not match the regular expression'
    test_file=$(new_core_test_file <<'EOF'
test_asserts() { assert_not_matches toto tata ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'fails when the value matches the regular expression'
    test_file=$(new_core_test_file <<'EOF'
test_fails() { assert_not_matches 't.to? t[Aa].*ta$' 'toto tata' ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The output should include 'Overall result: FAILURE'
  End
End

Describe 'assert_within_delta'
  Before 'create_tmpdir'
  After 'remove_tmpdir'

  It 'succeeds when the delta is within the maximum'
    test_file=$(new_core_test_file <<'EOF'
test_asserts() {
  assert_within_delta 12 10 3
  assert_within_delta 10 12 3
  assert_within_delta 10 12 2
  assert_within_delta 10 10 0
}
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'fails when the delta is above the maximum'
    test_file=$(new_core_test_file <<'EOF'
test_asserts() {
  assert_fails "assert_within_delta 13 10 2"
  assert_fails "assert_within_delta 10 13 2"
  assert_fails "assert_within_delta 11 10 0"
  assert_fails "assert_within_delta eleven 10 0"
}
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End
End

Describe 'assert_no_diff'
  Before 'create_tmpdir'
  After 'remove_tmpdir'

  It 'succeeds when the files are identical'
    expected=$(new_test_file_path)
    actual=$(new_test_file_path)
    printf 'foo\n' > "$expected"
    printf 'foo\n' > "$actual"
    test_file=$(new_core_test_file <<EOF
test_asserts() { assert_no_diff '$expected' '$actual' ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'fails when the files differ'
    expected=$(new_test_file_path)
    actual=$(new_test_file_path)
    printf 'foo\n' > "$expected"
    printf 'bar\n' > "$actual"
    test_file=$(new_core_test_file <<EOF
test_fails() { assert_no_diff '$expected' '$actual' ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The output should include 'Overall result: FAILURE'
  End
End

Describe 'assert_status_code'
  Before 'create_tmpdir'
  After 'remove_tmpdir'

  It 'succeeds when the status code matches'
    test_file=$(new_core_test_file <<'EOF'
test_asserts() { assert_status_code 3 'exit 3' ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'fails when the status code differs'
    test_file=$(new_core_test_file <<'EOF'
test_fails() { assert_status_code 3 true ; }
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be failure
    The output should include 'Overall result: FAILURE'
  End
End

Describe 'fake'
  Before 'create_tmpdir'
  After 'remove_tmpdir'

  It 'fakes the command'
    test_file=$(new_core_test_file <<'EOF'
test_fakes() {
  fake ps echo expected
  assert_equals 'expected' "$(ps)"
}
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'can fake a command inline'
    test_file=$(new_core_test_file <<'EOF'
test_fakes() {
  assert_equals 'expected' "$(fake ps echo expected ; ps)"
}
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'is visible to child processes'
    test_file=$(new_core_test_file <<'EOF'
test_fakes() {
  fake my_fake_command echo expected
  assert_equals expected "$(sh -c my_fake_command)"
}
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'transmits the parameters to the fake code'
    test_file=$(new_core_test_file <<'EOF'
_ps() {
  assert_equals 'aux' "$FAKE_PARAMS"
}
test_fakes() {
  fake ps _ps
  ps aux
}
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'transmits the parameters as a string'
    test_file=$(new_core_test_file <<'EOF'
_ps() {
  assert_equals '1' "$FAKE_PARAMS_COUNT"
  assert_equals 'hello world' "$FAKE_PARAMS"
}
test_fakes() {
  fake ps _ps
  ps 'hello world'
}
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'echoes stdin when no parameters are given'
    test_file=$(new_core_test_file <<'EOF'
test_fakes() {
  fake ps <<'PS_OUTPUT'
  PID TTY          TIME CMD
 7801 pts/9    00:00:00 bash
 7818 pts/9    00:00:00 ps
PS_OUTPUT

  assert_equals 2 "$(ps | "$GREP" pts | wc -l | tr -d ' ')"
}
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End
End

Describe 'pretty_format'
  Before 'create_tmpdir'
  After 'remove_tmpdir'

  It 'works when LANG is unset'
    test_file=$(new_core_test_file <<'EOF'
test_pretty_formats() {
  unset LANG
  assert 'echo foo | pretty_format GREEN I'
}
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'pretty_success works without an alternate symbol'
    test_file=$(new_core_test_file <<'EOF'
test_pretty_succeeds() {
  (
    unset LANG
    assert 'echo foo | pretty_success'
  )
}
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End
End

Describe 'shuffle'
  Before 'create_tmpdir'
  After 'remove_tmpdir'

  It 'keeps every line'
    test_file=$(new_core_test_file <<'EOF'
test_shuffles() {
  assert_equals 'a b c d ' \
    "$({ echo a; echo b; echo c; echo d; } | shuffle | "$SORT" | tr '\n' ' ')"
}
EOF
    )
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End
End

Describe 'current working directory'
  Before 'create_tmpdir'
  After 'remove_tmpdir'

  It 'changes to the directory of the test file before sourcing it'
    test_dir=$(new_dir)
    expected=$(cd "$test_dir" && pwd) || return 1
    test_file="$test_dir/test_cwd.sh"
    # new_core_test_file writes to its own temporary file: copy the result
    # to the directory whose path the test has to observe.
    cp "$(new_core_test_file <<EOF
test_cwd() { assert_equals '$expected' "\$(pwd)" ; }
assert_equals '$expected' "\$(pwd)"
EOF
)" "$test_file"

    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End

  It 'keeps the current directory when STICK_TO_CWD is true'
    test_dir=$(new_dir)
    test_file="$test_dir/test_stick.sh"
    cp "$(new_core_test_file <<EOF
test_stick() { assert_equals '$PROJECT_ROOT' "\$(pwd)" ; }
assert_equals '$PROJECT_ROOT' "\$(pwd)"
EOF
)" "$test_file"

    BeforeRun 'export STICK_TO_CWD=true'
    When run script "$BASH_UNIT" "$test_file"
    The status should be success
    The output should include 'Overall result: SUCCESS'
  End
End
