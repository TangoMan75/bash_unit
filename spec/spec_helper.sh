# shellcheck shell=sh disable=SC2034
#
# Shared helpers for the bash_unit ShellSpec suite.
#
# Every spec runs bash_unit as a child process. When a spec uses
# "When run script", ShellSpec runs the script with the shell selected by
# --shell, so "$BASH_UNIT" is exercised by the target shell of the CI
# matrix instead of always by /bin/sh.

if [ -n "${ZSH_VERSION:-}" ]; then
  emulate -R sh
fi

PROJECT_ROOT="${SHELLSPEC_PROJECT_ROOT}"
BASH_UNIT="${PROJECT_ROOT}/bash_unit"
SMOKE_FIXTURE="${PROJECT_ROOT}/spec/fixtures/smoke_tests.sh"

# Exact-output examples must not depend on the caller's terminal settings.
FORCE_COLOR=false
export FORCE_COLOR

# Create the per-spec temporary directory.
create_tmpdir() {
  __tmpspec_dir=$(mktemp -d "${TMPDIR:-/tmp}/bash_unit_spec.XXXXXX") ||
    return 1
}

remove_tmpdir() {
  [ -n "${__tmpspec_dir:-}" ] || return 0
  rm -rf "$__tmpspec_dir"
  __tmpspec_dir=
}

# Create a new file in the per-spec temporary directory and print its path.
new_test_file_path() {
  mktemp "$__tmpspec_dir/test.XXXXXX"
}

# Write stdin to a new file in the per-spec temporary directory and print
# its path.
#
#     test_file=$(new_test_file <<'EOF'
#     test_success() { assert true; }
#     EOF
#     )
new_test_file() {
  __ntf_file=$(new_test_file_path) || return 1
  cat > "$__ntf_file" || return 1
  printf '%s\n' "$__ntf_file"
}

# Write stdin to a new file prepended with the setup function used by the
# core specs. That setup fakes the tools bash_unit relies on, exactly like
# the historical test_core suite did, so bash_unit is exercised when a user
# fakes the basic Unix commands in their own tests.
new_core_test_file() {
  __nctf_file=$(new_test_file_path) || return 1
  cat > "$__nctf_file" <<'CORE_SETUP'
setup() {
  set -u
  fake cat :
  fake sed :
  fake grep :
  fake printf :
  fake awk :
  fake sort :
}
CORE_SETUP
  cat >> "$__nctf_file" || return 1
  printf '%s\n' "$__nctf_file"
}

# Create a new directory in the per-spec temporary directory and print its
# path.
new_dir() {
  mktemp -d "$__tmpspec_dir/dir.XXXXXX"
}

# Resolve a command name to an absolute path. Some shells (mksh, ksh) return
# a bare name from "command -v" for commands found in PATH.
resolve_command() {
  __rc_resolved=$(command -v "$1" 2>/dev/null) || return 1

  case $__rc_resolved in
    */*)
      printf '%s\n' "$__rc_resolved"
      return 0
      ;;
  esac

  __rc_ifs=$IFS
  IFS=:
  for __rc_dir in ${PATH:-}; do
    [ -n "$__rc_dir" ] || __rc_dir=.
    if [ -f "$__rc_dir/$1" ] && [ -x "$__rc_dir/$1" ]; then
      IFS=$__rc_ifs
      printf '%s\n' "$__rc_dir/$1"
      return 0
    fi
  done
  IFS=$__rc_ifs

  return 1
}

# Expose command $1 as an executable entry named $1 in directory $2.
# Unix uses a symbolic link so a noexec temporary directory does not prevent
# the command from running. Git Bash copies the target of a symbolic link,
# so Windows gets a wrapper script instead.
expose_command() {
  __ec_path=$(resolve_command "$1") || return 1

  if [ "${OS:-}" = 'Windows_NT' ]; then
    printf '#!/bin/sh\nexec "%s" "$@"\n' "$__ec_path" > "$2/$1" || return 1
    chmod +x "$2/$1"
  else
    ln -s "$__ec_path" "$2/$1"
  fi
}
