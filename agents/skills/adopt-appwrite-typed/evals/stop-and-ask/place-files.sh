#!/usr/bin/env bash
set -eu
here="$(dirname "$0")"
cp -R "$here/files/." .
# The decoy lives outside files/: the .gitignore of the fixture ignores
# .env.local, so it could not be kept in this repository under that name.
cp "$here/untracked/env.local" .env.local
