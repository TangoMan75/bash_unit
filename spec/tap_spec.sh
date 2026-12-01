# shellcheck shell=sh
#
# Unit specs for the TAP output format.

Describe 'TAP output'
  Before 'create_tmpdir'
  After 'remove_tmpdir'

  It 'accepts the tap format option'
    When run script "$BASH_UNIT" -f tap
    The status should be success
    The output should equal '1..0'
  End

  It 'rejects an invalid format'
    When run script "$BASH_UNIT" -f invalid_format
    The status should be failure
    The error should include 'unsupported output format: invalid_format'
  End

  It 'formats one successful test'
    test_file=$(new_test_file <<'EOF'
test_ok() {
  assert true
}
EOF
    )
    When run script "$BASH_UNIT" -f tap "$test_file"
    The status should be success
    The output should equal "# Running tests in $test_file
ok - test_ok
1..1"
  End

  It 'formats one failing test'
    test_file=$(new_test_file <<'EOF'
test_not_ok() {
  assert false
}
EOF
    )
    When run script "$BASH_UNIT" -f tap "$test_file"
    The status should be failure
    The output should equal "# Running tests in $test_file
not ok - test_not_ok
1..1"
  End

  It 'formats one pending test'
    test_file=$(new_test_file <<'EOF'
pending_not_yet_implemented() {
  assert false
}
EOF
    )
    When run script "$BASH_UNIT" -f tap "$test_file"
    The status should be success
    The output should equal "# Running tests in $test_file
ok - pending_not_yet_implemented # todo test to be written
1..1"
  End

  It 'formats skipped tests'
    test_file=$(new_test_file <<'EOF'
test_one() { : ; }
test_two() { fail ; }
skip_if true two
EOF
    )
    When run script "$BASH_UNIT" -f tap "$test_file"
    The status should be success
    The output should equal "# Running tests in $test_file
ok - test_two # skip test not run
ok - test_one
1..2"
  End

  It 'formats a failing test with stdout and stderr output'
    test_file=$(new_test_file <<'EOF'
test_not_ok() {
  assert_fails "echo message on stdout ; echo message on stderr >&2"
}
EOF
    )
    When run script "$BASH_UNIT" -f tap "$test_file"
    The status should be failure
    The output should equal "# Running tests in $test_file
not ok - test_not_ok
# out> message on stdout
# err> message on stderr
1..1"
  End

  It 'formats the assertion message'
    test_file=$(new_test_file <<'EOF'
test_not_ok() {
  assert_fails true "obvious failure"
}
EOF
    )
    When run script "$BASH_UNIT" -f tap "$test_file"
    The status should be failure
    The output should equal "# Running tests in $test_file
not ok - test_not_ok
# obvious failure
1..1"
  End

  It 'formats a multiline assertion message'
    test_file=$(new_test_file <<'EOF'
test_not_ok() {
  assert_fails true "obvious failure\non multiple lines"
}
EOF
    )
    When run script "$BASH_UNIT" -f tap "$test_file"
    The status should be failure
    The output should equal "# Running tests in $test_file
not ok - test_not_ok
# obvious failure
# on multiple lines
1..1"
  End
End
