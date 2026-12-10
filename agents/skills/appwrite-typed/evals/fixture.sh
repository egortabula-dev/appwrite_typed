#!/usr/bin/env bash
# Copies the generated examples of the appwrite_typed checkout this skill
# lives in into the current directory, as an application would hold them,
# and points their path dependencies at the checkout.
set -eu
awt="$(cd "$(dirname "$0")/../../../.." && pwd -P)"
example="$1"
cp -R "$awt/examples/$example/." .
rm -rf ./*/.dart_tool ./*/build
find . -name pubspec.yaml -exec sed -i.bak "s#path: \.\./\.\./\.\./packages/#path: $awt/packages/#" {} \;
find . -name '*.bak' -delete
find . -type d -name live -path '*/test/*' -exec rm -rf {} +
