import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

/// Whether the file at [path], a spec or one it names, is written as JSON
/// and not as YAML. The name says so, not what is in it.
bool isJsonFile(String path) => p.extension(path).toLowerCase() == '.json';

/// The JSON text [source] as the YAML parser reads it.
///
/// JSON is YAML but for one thing: a character written as two escapes, which
/// is how most tools write an emoji, is one escape in YAML.
String jsonForYaml(String source) => source.replaceAllMapped(
  // Every escape is matched, so that the `\\` before a `u` is not taken for
  // the start of one.
  RegExp(
    r'\\(?:u([dD][89abAB][0-9a-fA-F]{2})\\u([dD][c-fC-F][0-9a-fA-F]{2})|.)',
  ),
  (match) {
    if (match[1] == null) return match[0]!;
    final high = int.parse(match[1]!, radix: 16) - 0xD800;
    final low = int.parse(match[2]!, radix: 16) - 0xDC00;
    final rune = 0x10000 + (high << 10) + low;
    return '\\U${rune.toRadixString(16).padLeft(8, '0')}';
  },
);

/// The YAML mapping [source] as a JSON file, with [schema], the one an
/// editor checks it with, on the first line. Comments have no place in JSON.
String yamlToJson(String source, {String? schema}) => writeJson({
  r'$schema': ?schema,
  ...loadYaml(source) as YamlMap,
});

/// [value] as a JSON file: mappings line by line, and a list of single values
/// on one line where it fits.
String writeJson(Object? value) => '${_json(value, '', 0)}\n';

/// [value] as JSON whose lines after the first start with [indent]. [before]
/// is how long the line is already.
String _json(Object? value, String indent, int before) {
  final inner = '$indent  ';
  String lines(String open, Iterable<String> items, String close) =>
      '$open\n${items.map((item) => '$inner$item').join(',\n')}\n'
      '$indent$close';
  switch (value) {
    case final Map<Object?, Object?> map when map.isNotEmpty:
      return lines('{', [
        for (final MapEntry(key: name, :value) in map.entries)
          () {
            final key = '${jsonEncode('$name')}: ';
            return '$key${_json(value, inner, inner.length + key.length)}';
          }(),
      ], '}');
    case final List<Object?> items when items.isNotEmpty:
      if (!items.any((item) => item is Map || item is List)) {
        final line = '[${items.map(jsonEncode).join(', ')}]';
        // With the comma that may follow.
        if (before + line.length < 80) return line;
      }
      return lines('[', [
        for (final item in items) _json(item, inner, inner.length),
      ], ']');
    default:
      return jsonEncode(value);
  }
}
