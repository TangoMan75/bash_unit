#!/bin/sh

set -eu

CURL="curl --show-error --silent --location"

command printf '%s\n' "downloading bash_unit"
current_working_dir=$PWD
tarball_urls=$($CURL https://api.github.com/repos/bash-unit/bash_unit/releases | grep tarball_url)
tarball_url=$(command printf '%s\n' "$tarball_urls" | head -n 1 | cut -d '"' -f 4)
if [ -z "$tarball_url" ]; then
  command printf '%s\n' "could not find a release tarball" >&2
  exit 1
fi
tmp_dir=$(mktemp -d 2>/dev/null || mktemp -d -t 'tmpdir')
cd "$tmp_dir" || exit 1
archive="$tmp_dir/bash_unit.tar.gz"
$CURL --output "$archive" "$tarball_url" || {
  command printf '%s\n' "could not download $tarball_url" >&2
  exit 1
}
tar -xzf "$archive" || {
  command printf '%s\n' "could not extract $archive" >&2
  exit 1
}
find "${tmp_dir}" -maxdepth 2 -type f -name "bash_unit" -exec cp {} "${current_working_dir}" \;
rm -rf "$tmp_dir"
command printf '%s\n' "thank you for downloading bash_unit, you can now run ./bash_unit"
