# shellcheck shell=sh

. "${SHELLSPEC_PROJECT_ROOT}/spec/documentation_helper.sh"

Describe 'README examples'
  BeforeAll 'extract_doc_blocks'
  AfterAll 'remove_doc_workdir'

  It 'extracts the expected number of examples'
    When call check_doc_block_count 25
    The status should be success
    The output should equal ''
  End

  # Keep this list in sync with README.adoc; the guard above fails when a
  # block is added or removed without updating it.
  Parameters:value 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25

  It "matches the documented output of block $1"
    When call check_doc_block "$1"
    The status should be success
    The output should equal ''
  End
End
