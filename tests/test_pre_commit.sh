#!/bin/sh
#
# Fixture used to exercise the repository's own pre-commit hook.
# .pre-commit-hooks.yaml matches tests/test_*.sh, so this file must stay in
# this directory with a matching name.

# shellcheck disable=2317,2329
test_pre_commit_hook() {
  assert true
}
