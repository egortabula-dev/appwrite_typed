import 'dart:io';
import 'dart:isolate';

import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:appwrite_typed_gen/src/generator.dart';
import 'package:appwrite_typed_gen/src/spec_reader.dart';
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';

/// Whether the packages generated code runs on are on pub.dev. Until they
/// are, a new package takes them from where awgen itself comes from.
const isOnPubDev = false;

/// The repository awgen and the packages generated code runs on are in.
const repositoryUrl = 'https://github.com/egortabula-dev/appwrite_typed.git';

/// The tag of the release of this generator.
const releaseTag = 'v$generatorVersion';

/// The packages of the repository a generated package depends on.
const _ours = {
  'appwrite_typed',
  'appwrite_typed_server',
  'appwrite_functions_router',
};

/// The `packages` directory of the checkout of the repository awgen runs
/// from, or null when it was installed by pub.
String? checkoutOfAwgen() {
  final library = Isolate.resolvePackageUriSync(
    Uri.parse('package:appwrite_typed_gen/appwrite_typed_gen.dart'),
  );
  if (library == null || !library.isScheme('file')) return null;
  return checkoutOf(p.fromUri(library));
}

/// The `packages` directory of the checkout [library], a file in the `lib`
/// of this package, is in. Null when it is in the cache of pub: that is no
/// place to depend on by path.
String? checkoutOf(String library) {
  final packages = p.dirname(p.dirname(p.dirname(library)));
  // Pub calls the copy of a repository after it and the commit.
  if (RegExp(
    r'-[0-9a-f]{40}$',
  ).hasMatch(p.basename(p.dirname(packages)))) {
    return null;
  }
  return File(p.join(packages, 'appwrite_typed', 'pubspec.yaml')).existsSync()
      ? packages
      : null;
}

/// [pubspec], written for versions on pub.dev, for the package at [output]:
/// with the packages of this repository taken by path from [checkout], or
/// by git at the tag of this release without one.
String deliver(
  String pubspec, {
  required String output,
  required String? checkout,
}) => pubspec.replaceAllMapped(
  RegExp(r'^  (\w+): "?\^[^\n]*$', multiLine: true),
  (match) {
    final name = match[1]!;
    if (!_ours.contains(name)) return match[0]!;
    if (checkout == null) return '  $name:\n${gitSource(name, indent: '    ')}';
    final path = p.posix.joinAll(
      p.split(p.relative(p.join(checkout, name), from: p.absolute(output))),
    );
    return '  $name:\n    path: $path';
  },
);

/// The `git:` of a pubspec that takes the package [name] of this release.
String gitSource(String name, {required String indent}) => [
  'git:',
  '  url: $repositoryUrl',
  '  ref: $releaseTag',
  '  path: packages/$name',
].map((line) => '$indent$line').join('\n');

/// The pubspec of a package that only brings awgen of this version: an app
/// cannot depend on it, for Flutter pins another `meta`.
String toolPubspec() =>
    '''
# Brings awgen, the generator of the Appwrite clients, at one version for
# everybody. It is no part of the app: an app cannot depend on awgen, whose
# dependencies are not the ones Flutter pins.
name: awgen_tool
publish_to: none

environment:
  sdk: ^3.12.0

dependencies:
  appwrite_typed_gen:
${gitSource('appwrite_typed_gen', indent: '    ')}
''';

/// The versions of awgen the spec allows, as its key `awgen` gives them in
/// [written]. Fails when this is not one of them: another version may read
/// the spec otherwise, and would write other code.
VersionConstraint checkGenerator(SpecText written) {
  final VersionConstraint allowed;
  try {
    allowed = VersionConstraint.parse(written.value);
  } on FormatException {
    throw GenerationException(
      '`awgen`: `$written` is no version, such as `^$generatorVersion`.',
      span: written.span,
    );
  }
  if (allowed.allows(Version.parse(generatorVersion))) return allowed;
  final tag = switch (allowed) {
    VersionRange(:final min?, includeMin: true) => 'v$min',
    _ => '<tag>',
  };
  throw GenerationException(
    'The spec is for awgen $written, and this is awgen $generatorVersion.',
    span: written.span,
    hint:
        'Install the one it wants. In a package such as tool/awgen: '
        '`ref: $tag` of `appwrite_typed_gen`, then `dart pub get`. For the '
        'command `awgen`: `dart pub global activate --source git '
        '$repositoryUrl --git-path packages/appwrite_typed_gen --git-ref '
        '$tag`. To move the project to $generatorVersion, change `awgen` in '
        'the spec.',
  );
}

/// The pubspec that brings awgen to the project of the spec at [specPath].
File toolFile(String specPath) =>
    File(p.join(p.dirname(specPath), 'tool', 'awgen', 'pubspec.yaml'));
