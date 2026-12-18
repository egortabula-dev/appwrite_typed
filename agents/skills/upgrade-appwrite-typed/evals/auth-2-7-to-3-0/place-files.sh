#!/usr/bin/env bash
# The application is on appwrite_typed 2.7.2: the packages of that version and
# a client its generator writes, with a hand-written repository on top.
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
repo="${APPWRITE_TYPED_REPO:-$(cd "$here/../../../../.." && pwd)}"
cp -R "$here/files/." .
git -C "$repo" archive v2.7.2 packages | tar x
mkdir appwrite_typed_2_7
mv packages/appwrite_* appwrite_typed_2_7/
gen=appwrite_typed_2_7/appwrite_typed_gen
(cd "$gen" && dart pub get >/dev/null)
dart run "$gen/bin/appwrite_typed_gen.dart" generate --no-build
sed -i.bak 's#^  appwrite_typed: .*#  appwrite_typed:\n    path: ../../appwrite_typed_2_7/appwrite_typed#' \
  packages/auth_client/pubspec.yaml
rm packages/auth_client/pubspec.yaml.bak
dart run "$gen/bin/appwrite_typed_gen.dart" generate
printf '.dart_tool/\npubspec.lock\nbuild/\n.flutter-plugins-dependencies\n' > .gitignore
git init -q .
git add -A
git -c user.name=app -c user.email=app@example.com commit -qm 'App on appwrite_typed 2.7'
