import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/src/spec.dart';
import 'package:appwrite_typed_gen/src/spec_reader.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

typedef _Json = Map<String, Object?>;

/// A schema with the place it is at.
typedef _Place = (String pointer, _Json schema);

/// Compares the keys the generator reads with those of `spec.schema.json`.
///
/// The reader tells which keys it knows at each mapping of a spec; the same
/// mapping is then found in the schema.
final class _Comparison {
  final _Json _root =
      jsonDecode(File('spec.schema.json').readAsStringSync()) as _Json;

  /// The keys the reader knows, by the place in the schema. A mapping of
  /// several forms has several places.
  final _known = <String, Set<String>>{};
  final _inSchema = <String, Set<String>>{};
  final _visited = <String>{};

  void read(String path) {
    final nodes = Map<YamlMap, Set<String>>.identity();
    YamlMap? root;
    SpecMap.onKeys = (node, known) {
      root ??= node;
      (nodes[node] ??= {}).addAll(known);
    };
    try {
      ProjectSpec.fromYaml(
        File(path).readAsStringSync(),
        sourceUrl: Uri.file(path),
        readFile: (file) {
          final other = File(path).parent.uri.resolve(file.value);
          return (source: File.fromUri(other).readAsStringSync(), url: other);
        },
      );
    } finally {
      SpecMap.onKeys = null;
    }
    _walk(root!, [('#', _root)], nodes);
  }

  void _walk(YamlNode node, List<_Place> at, Map<YamlMap, Set<String>> nodes) {
    final forms = at.expand(_formsOf).toList();
    if (node is YamlList) {
      for (final item in node.nodes) {
        _walk(item, [
          for (final (pointer, schema) in forms)
            if (schema['items'] case final _Json items)
              ('$pointer/items', items),
        ], nodes);
      }
    }
    if (node is! YamlMap) return;
    final objects = [
      for (final form in forms)
        if (form.$2.containsKey('properties')) form,
    ];
    if (nodes[node] case final known?) {
      final place = objects.map((form) => form.$1).join(' | ');
      (_known[place] ??= {}).addAll(known);
      _inSchema[place] = {
        for (final (_, schema) in objects)
          ...(schema['properties']! as _Json).keys,
      };
      _visited.addAll(objects.map((form) => form.$1));
    } else {
      // Read by its one key, such as `- yandex: {clientId: ...}`.
      _visited.addAll([
        for (final (pointer, schema) in objects)
          if ((schema['properties']! as _Json).keys.toSet().containsAll(
            node.keys,
          ))
            pointer,
      ]);
    }
    for (final MapEntry(:YamlScalar key, :value) in node.nodes.entries) {
      final name = '${key.value}';
      _walk(value, [
        for (final (pointer, schema) in forms) ...[
          if ((schema['properties'] as _Json?)?[name] case final _Json child)
            ('$pointer/properties/$name', child)
          else if (schema['additionalProperties'] case final _Json child)
            ('$pointer/additionalProperties', child)
          else if (schema['patternProperties'] case final _Json patterns)
            (
              '$pointer/patternProperties/${patterns.keys.single}',
              patterns.values.single! as _Json,
            ),
        ],
      ], nodes);
    }
  }

  /// [place], with what it refers to and each of its forms in its place.
  Iterable<_Place> _formsOf(_Place place) sync* {
    final (pointer, schema) = place;
    if (schema[r'$ref'] case final String ref) {
      yield* _formsOf((
        ref,
        ref
                .split('/')
                .skip(1)
                .fold<Object?>(_root, (at, key) => (at! as _Json)[key])!
            as _Json,
      ));
      return;
    }
    yield place;
    for (final key in const ['oneOf', 'anyOf', 'allOf']) {
      for (final (index, form)
          in (schema[key] as List<Object?>? ?? const []).indexed) {
        yield* _formsOf(('$pointer/$key/$index', form! as _Json));
      }
    }
  }

  /// What the reader and the schema do not agree on.
  List<String> get differences => [
    for (final MapEntry(key: place, value: known) in _known.entries) ...[
      for (final key in known.difference(_inSchema[place]!))
        '$place: the generator reads `$key`, the schema does not have it',
      for (final key in _inSchema[place]!.difference(known))
        '$place: the schema has `$key`, the generator does not read it',
    ],
  ];

  /// The mappings of the schema no spec has had.
  List<String> get unseen {
    final unseen = <String>[];
    void look(String pointer, Object? node) {
      switch (node) {
        case final List<Object?> nodes:
          for (final (index, node) in nodes.indexed) {
            look('$pointer/$index', node);
          }
        case final _Json node:
          if (node['properties'] is _Json &&
              node['additionalProperties'] == false &&
              !_visited.contains(pointer)) {
            unseen.add(pointer);
          }
          for (final MapEntry(:key, :value) in node.entries) {
            look('$pointer/$key', value);
          }
      }
    }

    look('#', _root);
    return unseen;
  }
}

void main() {
  test('the schema has the keys the generator reads, and no other', () {
    final comparison = _Comparison();
    [
      ...Directory('../../examples')
          .listSync()
          .map((example) => '${example.path}/appwrite_typed.yaml')
          .where((path) => File(path).existsSync()),
      ...Directory('test/fixtures')
          .listSync()
          .map((file) => file.path)
          .where((path) => path.endsWith('.yaml')),
    ].forEach(comparison.read);
    expect(comparison.differences, isEmpty);
    expect(
      comparison.unseen
      // Compared on their own, see settings_test.dart.
      .where((place) => !place.startsWith(r'#/$defs/settings')),
      isEmpty,
      reason: 'Add these to a spec in test/fixtures.',
    );
  });

  group('the schema has the same choices as the generator:', () {
    final root = jsonDecode(File('spec.schema.json').readAsStringSync());
    Object? at(String path) => path
        .split('/')
        .fold(
          root,
          (node, key) => node is List<Object?>
              ? node[int.parse(key)]
              : (node! as _Json)[key],
        );
    const table = r'$defs/table/properties/operations/items/enum';
    const bucket = r'$defs/buckets/additionalProperties/properties';
    const uses =
        r'$defs/functions/additionalProperties/properties/uses/properties';
    for (final (path, choices) in [
      (table, TableSpec.allOperations),
      ('$bucket/operations/items/enum', BucketSpec.allOperations),
      // A function is no application: it follows nothing.
      (
        '$uses/tables/additionalProperties/oneOf/0/items/enum',
        [...TableSpec.allOperations]
          ..remove('watch')
          ..remove('live'),
      ),
      (
        '$uses/buckets/additionalProperties/oneOf/0/items/enum',
        [...BucketSpec.allOperations]..remove('watch'),
      ),
      (r'$defs/auth/properties/features/items/enum', AuthSpec.allFeatures),
      (
        r'$defs/auth/properties/methods/items/oneOf/0/enum',
        [...AuthSpec.allMethods]
          ..remove('oauthBrowser')
          ..remove('oauthNative'),
      ),
      (
        r'$defs/auth/properties/methods/items/oneOf/1/properties/oauthBrowser'
            '/items/enum',
        AuthSpec.allOAuthProviders,
      ),
      (
        r'$defs/auth/properties/methods/items/oneOf/2/properties/oauthNative'
            '/items/oneOf/0/enum',
        AuthSpec.allNativeProviders,
      ),
    ]) {
      test(path, () => expect(at(path), unorderedEquals(choices)));
    }
  });
}
