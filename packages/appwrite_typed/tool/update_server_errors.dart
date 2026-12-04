// A script of the repository: it talks to the person who runs it.
// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';

/// Writes `test/server_errors.json`: every type of error that a version of
/// the Appwrite server knows, with its status code.
///
/// Run in `packages/appwrite_typed` when moving to a new release line:
///
/// ```sh
/// dart run tool/update_server_errors.dart 2.7.5
/// ```
///
/// `test/server_errors_test.dart` then fails for each type nobody has looked
/// at yet.
Future<void> main(List<String> arguments) async {
  if (arguments.length != 1 ||
      !RegExp(r'^\d+\.\d+\.\d+$').hasMatch(arguments.single)) {
    stderr.writeln(
      'Usage: dart run tool/update_server_errors.dart <version of Appwrite, '
      'such as 2.7.5>',
    );
    exitCode = 64;
    return;
  }
  final version = arguments.single;
  // The status codes are listed by constant, the types are their values: the
  // two are not always spelled the same.
  final types = {
    for (final match in RegExp(
      r"const (?:string )?(\w+)\s*=\s*'(\w+)'",
    ).allMatches(await _source(version, 'src/Appwrite/Extend/Exception.php')))
      match[1]!: match[2]!,
  };
  final codes = {
    for (final match in RegExp(
      r"^    Exception::(\w+) => \[.*?'code' => (\d+)",
      multiLine: true,
      dotAll: true,
    ).allMatches(await _source(version, 'app/config/errors.php')))
      match[1]!: int.parse(match[2]!),
  };
  final odd = {
    ...types.keys.toSet().difference(codes.keys.toSet()),
    ...codes.keys.toSet().difference(types.keys.toSet()),
  };
  if (types.isEmpty || odd.isNotEmpty) {
    stderr.writeln(
      'Appwrite $version describes its errors in another way than this '
      'script reads them${odd.isEmpty ? '' : ': ${odd.join(', ')}'}. Nothing '
      'was written.',
    );
    exitCode = 2;
    return;
  }

  final file = File('test/server_errors.json');
  final before = file.existsSync()
      ? ((jsonDecode(file.readAsStringSync()) as Map)['errors'] as Map).keys
            .toSet()
      : const <Object?>{};
  final errors = {
    for (final name
        in types.keys.toList()..sort((a, b) => types[a]!.compareTo(types[b]!)))
      types[name]!: codes[name]!,
  };
  file.writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert({
      'appwrite': version,
      'errors': errors,
    })}\n',
  );
  print('Appwrite $version: ${errors.length} types of errors');
  for (final type in errors.keys.where((type) => !before.contains(type))) {
    print('  new   ${errors[type]} $type');
  }
  for (final type in before.where((type) => !errors.containsKey(type))) {
    print('  gone  $type');
  }
}

/// The file at [path] of the sources of Appwrite [version].
Future<String> _source(String version, String path) async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(
      Uri.https(
        'raw.githubusercontent.com',
        'appwrite/appwrite/$version/$path',
      ),
    );
    final response = await request.close();
    final body = await utf8.decodeStream(response);
    if (response.statusCode != 200) {
      stderr.writeln('${request.uri} answered ${response.statusCode}');
      exit(2);
    }
    return body;
  } finally {
    client.close();
  }
}
