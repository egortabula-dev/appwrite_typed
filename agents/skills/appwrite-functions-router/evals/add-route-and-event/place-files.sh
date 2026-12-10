#!/usr/bin/env bash
# Places the notes function in the current directory and points its path
# dependencies at the appwrite_typed checkout this skill lives in.
set -eu
here="$(cd "$(dirname "$0")" && pwd -P)"
awt="$(cd "$here/../../../../.." && pwd -P)"
cp -R "$here/files/." .
sed -i.bak "s#path: \.\./\.\./\.\./\.\./\.\./\.\./packages/#path: $awt/packages/#" pubspec.yaml
rm -f pubspec.yaml.bak
