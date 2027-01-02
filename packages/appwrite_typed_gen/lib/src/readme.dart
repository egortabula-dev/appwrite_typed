import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/src/errors.dart';
import 'package:path/path.dart' as p;

/// The line the part of a README the generator writes starts with.
const readmeBegin =
    '<!-- awgen:begin: `awgen generate` rewrites this part. Write above or '
    'below it. -->';

/// The line the part of a README the generator writes ends with.
const readmeEnd = '<!-- awgen:end -->';

final _begin = RegExp(r'^<!--\s*awgen:begin\b.*-->$');
final _end = RegExp(r'^<!--\s*awgen:end\s*-->$');

/// The README of the package [name] at [output] with [section] in it, by its
/// path in the package. Empty when the package has a README without the
/// marks of the generator: somebody wrote it, and it is left alone.
///
/// What is outside the marks is kept as it is.
Map<String, String> readmeFor(String output, String name, String section) {
  // `readme.md` is the same file as `README.md` on some systems.
  final directory = Directory(output);
  final file = directory.existsSync()
      ? directory
            .listSync()
            .whereType<File>()
            .where((file) => p.basename(file.path).toLowerCase() == 'readme.md')
            .firstOrNull
      : null;
  if (file == null) {
    return {'README.md': '# $name\n\n$readmeBegin\n\n$section\n\n$readmeEnd\n'};
  }
  final String before;
  try {
    before = utf8.decode(file.readAsBytesSync());
  } on FormatException {
    return const {};
  }
  final after = withSection(before, section, path: file.path);
  return after == null ? const {} : {p.basename(file.path): after};
}

/// [readme] with [section] between the marks of the generator, or null when
/// it has none. Fails when the marks are not one pair: what is the
/// generator's and what is not cannot be told. [path] names the file then.
String? withSection(String readme, String section, {required String path}) {
  final lines = const LineSplitter().convert(readme);
  List<int> marked(RegExp mark) => [
    for (final (index, line) in lines.indexed)
      if (mark.hasMatch(line.trim())) index,
  ];
  final begins = marked(_begin);
  final ends = marked(_end);
  if (begins.isEmpty && ends.isEmpty) return null;
  if (begins.length != 1 || ends.length != 1 || begins.single > ends.single) {
    throw GenerationException(
      '$path: the part the generator writes must be between one line '
      '`<!-- awgen:begin -->` and one line `<!-- awgen:end -->` after it. Put '
      'the marks right, or remove both to keep the file to yourself.',
    );
  }
  final after = [
    ...lines.take(begins.single),
    readmeBegin,
    '',
    section,
    '',
    readmeEnd,
    ...lines.skip(ends.single + 1),
  ].join('\n');
  return readme.endsWith('\n') ? '$after\n' : after;
}
