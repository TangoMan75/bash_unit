# Tests

The unit tests are written with [ShellSpec](https://shellspec.info/), a
BDD testing framework that runs on all POSIX shells.

Install ShellSpec first; it is not shipped with bash_unit. Follow the
instructions at https://shellspec.info/ or clone the revision pinned in
`.github/workflows/ci.yml`.

Run the suite with:

    shellspec --shell sh

The manual `tests` hook in `.pre-commit-config.yaml` also expects
`shellspec` to be available on `PATH`.

ShellSpec selects the shell that runs the specs with `--shell`. Use the
shell you want to validate, for example:

    shellspec --shell dash
    shellspec --shell bash
    shellspec --shell zsh

The `spec/fixtures/` directory holds bash_unit test files used by the
README examples; it is not a ShellSpec spec directory.

The continuous integration matrix runs the suite with every shell it can
install on Linux, Alpine, macOS, Windows and the BSDs. See
`.github/workflows/ci.yml`.

# Release

To perform a new release, run ./release in current directory.

See help for more information.
