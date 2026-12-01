# shellcheck shell=sh
#
# Minimal smoke spec for platforms that cannot run the full suite, such as
# BusyBox-w32. It only relies on POSIX shell features and on the files that
# are committed in the repository.

Describe 'bash_unit smoke'
  It 'prints its version'
    When run script "$BASH_UNIT" -v
    The status should be success
    The output should start with 'bash_unit v'
  End

  It 'runs a passing test file'
    When run script "$BASH_UNIT" "$SMOKE_FIXTURE"
    The status should be success
    The output should include 'Running test_success ... SUCCESS'
    The output should include 'Overall result: SUCCESS'
  End
End
