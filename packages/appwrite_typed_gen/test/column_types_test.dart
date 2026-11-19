import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/taken_names.dart';
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.7",
 "tables": [
  {"$id": "leads", "columns": [
    {"key": "name", "type": "varchar", "size": 255, "required": true},
    {"key": "messengers", "type": "text", "required": false},
    {"key": "website", "type": "string", "format": "url", "required": false},
    {"key": "callLength", "type": "integer", "required": false},
    {"key": "tags", "type": "varchar", "size": 32, "required": false, "array": true},
    {"key": "status", "type": "string", "format": "enum", "elements": ["new", "won"], "required": true},
    {"key": "note", "type": "text", "required": false, "default": "[]"},
    {"key": "avatar", "type": "varchar", "size": 36, "required": false}
  ]}
 ]}''';

const _contact = '''
shapes:
  LeadContact:
    type: {type: enum, values: [telegram, max], required: true}
    value: string
''';

Map<String, String> _generate(String table, {String shapes = _contact}) =>
    generate(
      Spec.fromYaml('''
appwrite: "2.7"
package:
  name: leads_client
$shapes
tables:
  leads:
$table
'''),
      Snapshot.fromJson(_snapshot),
    );

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (e) => e.problems.map((problem) => problem.message).join('\n'),
    'message',
    contains(fragment),
  ),
);

const _held = '    json:\n      messengers: {list: LeadContact}';

void main() {
  group('a shape', () {
    test('becomes a class and an enum of the package that holds it', () {
      // Act
      final files = _generate(_held);

      // Assert
      expect(
        files['lib/src/models/lead_contact.dart'],
        allOf(
          contains('class LeadContact with LeadContactMappable'),
          contains('final EnumValue<LeadContactType> type;'),
          contains('final Option<String> value;'),
          contains('final Map<String, dynamic> unknownKeys;'),
          contains("UnmappedPropertiesHook('unknownKeys')"),
        ),
      );
      expect(
        files['lib/src/models/lead_contact_type.dart'],
        contains('enum LeadContactType implements ServerEnum'),
      );
      expect(
        files['lib/src/models/models.dart'],
        contains("export 'lead_contact.dart';"),
      );
    });

    test('is in the model, the payloads and the fields of its column', () {
      // Act
      final files = _generate(_held);

      // Assert
      expect(
        files['lib/src/models/lead_document.dart'],
        contains(
          '@MappableField(hook: JsonTextHook())\n'
          '  final Option<List<LeadContact>> messengers;',
        ),
      );
      expect(
        files['lib/src/models/lead_update_payload.dart'],
        contains('final Option<Option<List<LeadContact>>> messengers;'),
      );
      expect(
        files['lib/src/models/lead_fields.dart'],
        contains('static const messengers = JsonColumn<LeadDocument>('),
      );
    });

    for (final (what, shapes, message) in [
      (
        'named in another case',
        'shapes:\n  leadContact:\n    value: string',
        'a shape is named in UpperCamelCase',
      ),
      ('with no fields', 'shapes:\n  LeadContact: {}', 'lists no fields'),
      (
        'with a field of an unknown type',
        'shapes:\n  LeadContact:\n    value: text',
        'unknown type `text`',
      ),
      (
        'that names a shape that is not there',
        'shapes:\n  LeadContact:\n    address: Address',
        'there is no shape `Address`',
      ),
      (
        'that holds itself',
        'shapes:\n  LeadContact:\n    next: {list: LeadContact}',
        'holds itself',
      ),
      (
        'with values on a field that is not an enum',
        'shapes:\n  LeadContact:\n    value: {type: string, values: [a]}',
        '`values` lists the values of an `enum`',
      ),
      (
        'with an enum without values',
        'shapes:\n  LeadContact:\n    value: {type: enum}',
        '`values` lists the values of an `enum`',
      ),
      (
        'with a default that is not of the type',
        'shapes:\n  LeadContact:\n    value: {type: int, default: many}',
        'the default `many` is not a value of the type `int`',
      ),
      (
        'with a default and `required` together',
        'shapes:\n  LeadContact:\n'
            '    value: {type: int, default: 1, required: true}',
        '`required` and `default` exclude each other',
      ),
      (
        'with a required list',
        'shapes:\n  LeadContact:\n'
            '    value: {list: string, required: true}',
        'a list takes neither `required` nor `default`',
      ),
      (
        'with both `type` and `list`',
        'shapes:\n  LeadContact:\n    value: {type: string, list: string}',
        'needs either `type`, for one value, or `list`',
      ),
      (
        'with the key every shape keeps for itself',
        'shapes:\n  LeadContact:\n    unknown_keys: string',
        'would be named `unknownKeys`, which is what every generated class',
      ),
      (
        'with a key that is a word of Dart',
        'shapes:\n  LeadContact:\n    default: bool',
        'would be named `default`, which is a word of Dart',
      ),
      (
        'with a key that is what every class has',
        'shapes:\n  LeadContact:\n    copy_with: string',
        'would be named `copyWith`, which is what every generated class',
      ),
      (
        'with a key that starts with a digit',
        'shapes:\n  LeadContact:\n    2fa: bool',
        'is not a name a Dart field can have',
      ),
      (
        'with a name of a field that is no better than the key',
        'shapes:\n  LeadContact:\n    default: {type: bool, name: class}',
        '`name: class` is a word of Dart',
      ),
      (
        'named as a class the package sees from outside',
        'shapes:\n  Option:\n    value: string',
        'Shape `Option`: the package already has `Option`',
      ),
      (
        'named as a class of the runtime',
        'shapes:\n  Filter:\n    value: string',
        'the package already has `Filter`',
      ),
      (
        'whose mapper would take the name of another',
        'shapes:\n  Duration:\n    value: string',
        'the package already has',
      ),
      (
        'named as a failure of the client',
        'shapes:\n  GetLeadException:\n    value: string',
        'the package already has `GetLeadException`',
      ),
      (
        'with two keys that become one field',
        'shapes:\n  LeadContact:\n    full_name: string\n    fullName: string',
        'two keys become the field `fullName`',
      ),
      (
        'that no column holds',
        '$_contact  Orphan:\n    value: string',
        'Shape `Orphan` is held by no column',
      ),
      (
        'named as another generated class',
        'shapes:\n  LeadDocument:\n    value: string',
        'Shape `LeadDocument`: the package already has `LeadDocument`',
      ),
    ]) {
      test('$what is refused', () {
        expect(
          () => _generate(
            switch (RegExp(
              '^  (LeadDocument|Option|Filter|Duration|GetLeadException):',
              multiLine: true,
            ).firstMatch(shapes)) {
              final match? => '    json:\n      messengers: ${match[1]}',
              null => _held,
            },
            shapes: shapes,
          ),
          _fails(message),
        );
      });
    }
  });

  group('a field of a shape', () {
    test('takes the name the spec gives it, and keeps its key', () {
      // Act
      final source = _generate(
        _held,
        shapes: '''
shapes:
  LeadContact:
    default: {type: bool, name: isDefault}
    2fa: {type: enum, values: [1, 2], default: 1, name: secondFactor}
''',
      )['lib/src/models/lead_contact.dart']!;

      // Assert
      expect(
        source,
        allOf(
          contains(
            "@MappableField(key: 'default')\n"
            '  final Option<bool> isDefault;',
          ),
          contains(
            "@MappableField(key: '2fa')\n"
            '  final EnumValue<LeadContactSecondFactor> secondFactor;',
          ),
          // A value of an enum is text, however YAML reads it.
          contains(
            'const KnownValue(LeadContactSecondFactor.value1)',
          ),
        ),
      );
    });

    test('of plain required values needs nothing of the runtime', () {
      // Act
      final source = _generate(
        '    json:\n      messengers: Point',
        shapes: 'shapes:\n  Point:\n    x: {type: int, required: true}',
      )['lib/src/models/point.dart']!;

      // Assert
      expect(source, isNot(contains('package:appwrite_typed/')));
    });

    test('that did not read is reported once, where it is', () {
      expect(
        () => _generate(_held, shapes: 'shapes:\n  LeadContact:\n    a: text'),
        throwsA(
          isA<GenerationException>().having(
            (e) => e.problems.map((problem) => problem.message),
            'problems',
            [contains('unknown type `text`')],
          ),
        ),
      );
    });
  });

  test('the names of the runtime a shape cannot take are all of them', () {
    // Arrange
    final declared = RegExp(
      '^(?:abstract |final |sealed |base |interface )*'
      '(?:class|enum|mixin|extension type const|extension type|extension|'
      r'typedef) ([A-Z]\w*)',
      multiLine: true,
    );

    // Act
    final names = {
      for (final file in Directory(
        '../appwrite_typed/lib/src',
      ).listSync().whereType<File>())
        for (final match in declared.allMatches(file.readAsStringSync()))
          match[1]!,
    };

    // Assert
    expect(runtimeNames, names);
  });

  group('`json` is refused', () {
    for (final (what, table, message) in [
      (
        'for a column the table does not have',
        '    json:\n      messenger: {list: LeadContact}',
        'the table has no column `messenger`',
      ),
      (
        'with a shape that is not described',
        '    json:\n      messengers: {list: Contact}',
        'there is no shape `Contact`',
      ),
      (
        'with one plain value, which is no JSON',
        '$_held\n      avatar: string',
        '`string` is not the name of a shape',
      ),
      (
        'on a column that is not text',
        '$_held\n      callLength: LeadContact',
        'it is not a plain text column',
      ),
      (
        'on an enum column',
        '$_held\n      status: LeadContact',
        'it is not a plain text column',
      ),
      (
        'on an array column',
        '$_held\n      tags: LeadContact',
        'only a column that holds one value',
      ),
      (
        'on a column with a default',
        '$_held\n      note: LeadContact',
        'has a default on the server',
      ),
      (
        'in a filter that compares it',
        '$_held\n    queries:\n      getSome:\n'
            r'        where: ["messengers == $text"]',
        'holds JSON, which the server keeps as text',
      ),
      (
        'in a sort order',
        '$_held\n    queries:\n      getSome:\n'
            '        orderBy: [messengers asc]',
        'rows cannot be sorted by it',
      ),
      (
        'in an aggregate',
        '$_held\n    aggregates:\n      countByContacts:\n'
            '        model: ContactCount\n'
            '        select: {count: count(*)}\n'
            '        groupBy: [messengers]',
        'an aggregate cannot use such a column',
      ),
    ]) {
      test(what, () => expect(() => _generate(table), _fails(message)));
    }
  });

  group('`as`', () {
    test('gives the column its type in the model, the payloads, the fields '
        'and the parameters of a named query', () {
      // Act
      final files = _generate('''
$_held
    as:
      website: uri
      callLength: {type: duration, unit: minutes}
    queries:
      getLongCalls:
        where:
          - callLength > \$than
          - website == \$site
          - website contains \$part''');

      // Assert
      expect(
        files['lib/src/models/lead_document.dart'],
        allOf(
          contains('final Option<Uri> website;'),
          contains(
            '@MappableField(hook: DurationHook(DurationUnit.minutes))\n'
            '  final Option<Duration> callLength;',
          ),
          contains('DurationMapper(),'),
          contains('UriMapper(),'),
        ),
      );
      expect(
        files['lib/src/models/lead_fields.dart'],
        allOf(
          contains("UriColumn<LeadDocument>('website')"),
          contains('DurationUnit.minutes'),
        ),
      );
      expect(
        files['lib/src/leads_client.dart'],
        allOf(
          contains('required Duration than,'),
          contains('required Uri site,'),
          // A search reads the column as the text it is kept as.
          contains('required String part,'),
        ),
      );
    });

    for (final (what, table, message) in [
      (
        'refuses a type it does not know',
        '    as:\n      website: url',
        'unknown type `url`',
      ),
      (
        'refuses a duration without a unit',
        '    as:\n      callLength: duration',
        'a duration needs `unit`',
      ),
      (
        'refuses a unit it does not know',
        '    as:\n      callLength: {type: duration, unit: weeks}',
        'a duration needs `unit`',
      ),
      (
        'refuses a unit for a type that has none',
        '    as:\n      website: {type: uri, unit: seconds}',
        '`unit` goes with `duration`',
      ),
      (
        'refuses a duration on a column that is not a whole number',
        '    as:\n      website: {type: duration, unit: seconds}',
        'it is not a whole-number column',
      ),
      (
        'refuses a uri on a column that is not text',
        '    as:\n      callLength: uri',
        'it is not a plain text column',
      ),
      (
        'refuses a column that `json` reads too',
        '$_held\n    as:\n      messengers: uri',
        'is listed under `json` too',
      ),
      (
        'refuses a value written in the spec',
        '    as:\n      website: uri\n    queries:\n      getSome:\n'
            "        where: [\"website == 'https://a.b'\"]",
        'cannot be written in the spec, use a parameter',
      ),
      (
        'refuses an aggregate over the column',
        '    as:\n      callLength: {type: duration, unit: seconds}\n'
            '    aggregates:\n      totalCalls:\n'
            '        model: CallTotal\n'
            '        select: {total: sum(callLength)}',
        'an aggregate cannot use such a column',
      ),
    ]) {
      test(what, () {
        expect(
          // Every shape has to be held by a column.
          () => _generate(table.contains('json:') ? table : '$_held\n$table'),
          _fails(message),
        );
      });
    }
  });
}
