import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:appwrite_typed_gen/src/taken_names.dart';
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.8",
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
structs:
  LeadContact:
    type: {type: enum, values: [telegram, max], required: true}
    value: string
''';

Map<String, String> _generate(String table, {String structs = _contact}) =>
    generate(
      Spec.fromYaml('''
appwrite: "2.8"
package:
  name: leads_client
$structs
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
  group('a struct', () {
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

    for (final (what, structs, message) in [
      (
        'named in another case',
        'structs:\n  leadContact:\n    value: string',
        'a struct is named in UpperCamelCase',
      ),
      ('with no fields', 'structs:\n  LeadContact: {}', 'lists no fields'),
      (
        'with a field of an unknown type',
        'structs:\n  LeadContact:\n    value: text',
        'unknown type `text`',
      ),
      (
        'that names a struct that is not there',
        'structs:\n  LeadContact:\n    address: Address',
        'there is no struct `Address`',
      ),
      (
        'that holds itself',
        'structs:\n  LeadContact:\n    next: {list: LeadContact}',
        'holds itself',
      ),
      (
        'with values on a field that is not an enum',
        'structs:\n  LeadContact:\n    value: {type: string, values: [a]}',
        '`values` lists the values of an `enum`',
      ),
      (
        'with an enum without values',
        'structs:\n  LeadContact:\n    value: {type: enum}',
        '`values` lists the values of an `enum`',
      ),
      (
        'with a default that is not of the type',
        'structs:\n  LeadContact:\n    value: {type: int, default: many}',
        'the default `many` is not a value of the type `int`',
      ),
      (
        'with a default and `required` together',
        'structs:\n  LeadContact:\n'
            '    value: {type: int, default: 1, required: true}',
        '`required` and `default` exclude each other',
      ),
      (
        'with a default of a list',
        'structs:\n  LeadContact:\n    value: {list: string, default: a}',
        'a list takes no `default`',
      ),
      (
        'with `!` in a mapping',
        'structs:\n  LeadContact:\n    value: {type: string!}',
        'In a mapping the key is marked by `required: true`',
      ),
      (
        'with `!` in a list',
        'structs:\n  LeadContact:\n    value: {list: string!}',
        'The key is marked by `required: true` next to `list`',
      ),
      (
        'with `!` after a type there is not',
        'structs:\n  LeadContact:\n    value: text!',
        'unknown type `text`',
      ),
      (
        'with both `type` and `list`',
        'structs:\n  LeadContact:\n    value: {type: string, list: string}',
        'needs either `type`, for one value, or `list`',
      ),
      (
        'with the key every struct keeps for itself',
        'structs:\n  LeadContact:\n    unknown_keys: string',
        'would be named `unknownKeys`, which is what every generated class',
      ),
      (
        'with a key that is a word of Dart',
        'structs:\n  LeadContact:\n    default: bool',
        'would be named `default`, which is a word of Dart',
      ),
      (
        'with a key that is what every class has',
        'structs:\n  LeadContact:\n    copy_with: string',
        'would be named `copyWith`, which is what every generated class',
      ),
      (
        'with a key that starts with a digit',
        'structs:\n  LeadContact:\n    2fa: bool',
        'is not a name a Dart field can have',
      ),
      (
        'with a name of a field that is no better than the key',
        'structs:\n  LeadContact:\n    default: {type: bool, name: class}',
        '`name: class` is a word of Dart',
      ),
      (
        'named as a class the package sees from outside',
        'structs:\n  Option:\n    value: string',
        'Struct `Option`: the package already has `Option`',
      ),
      (
        'named as a class of the runtime',
        'structs:\n  Filter:\n    value: string',
        'the package already has `Filter`',
      ),
      (
        'whose mapper would take the name of another',
        'structs:\n  Duration:\n    value: string',
        'the package already has',
      ),
      (
        'named as a failure of the client',
        'structs:\n  GetLeadException:\n    value: string',
        'the package already has `GetLeadException`',
      ),
      (
        'with two keys that become one field',
        'structs:\n  LeadContact:\n    full_name: string\n    fullName: string',
        'two keys become the field `fullName`',
      ),
      (
        'that no column holds',
        '$_contact  Orphan:\n    value: string',
        'Struct `Orphan` is used by nothing',
      ),
      (
        'named as another generated class',
        'structs:\n  LeadDocument:\n    value: string',
        'Struct `LeadDocument`: the package already has `LeadDocument`',
      ),
    ]) {
      test('$what is refused', () {
        expect(
          () => _generate(
            switch (RegExp(
              '^  (LeadDocument|Option|Filter|Duration|GetLeadException):',
              multiLine: true,
            ).firstMatch(structs)) {
              final match? => '    json:\n      messengers: ${match[1]}',
              null => _held,
            },
            structs: structs,
          ),
          _fails(message),
        );
      });
    }
  });

  group('a field of a struct', () {
    test('takes the name the spec gives it, and keeps its key', () {
      // Act
      final source = _generate(
        _held,
        structs: '''
structs:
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

    test('with `!` is the same as with `required: true`', () {
      Map<String, String> of(String text, String point) => _generate(
        '    json:\n      messengers: LeadContact',
        structs:
            'structs:\n  LeadContact:\n    value: $text\n    at: $point\n'
            '  Point:\n    x: int',
      );

      final short = of('string!', 'Point!');

      expect(
        short,
        of('{type: string, required: true}', '{type: Point, required: true}'),
      );
      expect(
        short['lib/src/models/lead_contact.dart'],
        allOf(contains('final String value;'), contains('final Point at;')),
      );
    });

    test('that is a required list has no default to fall back on', () {
      // Act
      final source = _generate(
        _held,
        structs: '''
structs:
  LeadContact:
    tags: {list: string}
    word_ids: {list: string, required: true}
''',
      )['lib/src/models/lead_contact.dart']!;

      // Assert
      expect(
        source,
        allOf(
          contains(
            'const LeadContact({\n'
            '    required this.wordIds,\n'
            '    this.tags = const [],\n',
          ),
          contains(
            '/// `word_ids`. An object without it does not decode.\n'
            "  @MappableField(key: 'word_ids')\n"
            '  final List<String> wordIds;',
          ),
        ),
      );
    });

    test('of plain required values needs nothing of the runtime', () {
      // Act
      final source = _generate(
        '    json:\n      messengers: Point',
        structs: 'structs:\n  Point:\n    x: {type: int, required: true}',
      )['lib/src/models/point.dart']!;

      // Assert
      expect(source, isNot(contains('package:appwrite_typed/')));
    });

    test('that did not read is reported once, where it is', () {
      expect(
        () =>
            _generate(_held, structs: 'structs:\n  LeadContact:\n    a: text'),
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

  for (final (runtime, dir, expected) in [
    ('appwrite_typed', '../appwrite_typed/lib/src', clientRuntimeNames),
    (
      'appwrite_typed_server',
      '../appwrite_typed_server/lib/src',
      serverRuntimeNames,
    ),
  ]) {
    test('the names of $runtime a struct cannot take are all of them', () {
      // Arrange
      final declared = RegExp(
        '^(?:abstract |final |sealed |base |interface )*'
        '(?:class|enum|mixin|extension type const|extension type|extension|'
        r'typedef) ([A-Z]\w*)',
        multiLine: true,
      );

      // Act
      final names = {
        for (final directory in [dir, '../appwrite_typed_core/lib/src'])
          for (final file in Directory(directory).listSync().whereType<File>())
            // The strings of the server and the steps of a transaction are
            // in a library the generated packages do not import.
            if (!file.path.endsWith('/wire.dart') &&
                !file.path.endsWith('/transaction_engine.dart'))
              for (final match in declared.allMatches(file.readAsStringSync()))
                match[1]!,
      };

      // Assert
      expect(expected, names);
    });
  }

  group('`json` is refused', () {
    for (final (what, table, message) in [
      (
        'for a column the table does not have',
        '    json:\n      messenger: {list: LeadContact}',
        'the table has no column `messenger`',
      ),
      (
        'with a struct that is not described',
        '    json:\n      messengers: {list: Contact}',
        'There is no struct `Contact`',
      ),
      (
        'with one plain value, which is no JSON',
        '$_held\n      avatar: string',
        '`string` is not the name of a struct',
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
            '        orderBy: [messengers]',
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

  group('`convert`', () {
    test('gives the column its type in the model, the payloads, the fields '
        'and the parameters of a named query', () {
      // Act
      final files = _generate('''
$_held
    convert:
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
        '    convert:\n      website: url',
        'unknown type `url`',
      ),
      (
        'refuses a duration without a unit',
        '    convert:\n      callLength: duration',
        'a duration needs `unit`',
      ),
      (
        'refuses a unit it does not know',
        '    convert:\n      callLength: {type: duration, unit: weeks}',
        'a duration needs `unit`',
      ),
      (
        'refuses a unit for a type that has none',
        '    convert:\n      website: {type: uri, unit: seconds}',
        '`unit` goes with `duration`',
      ),
      (
        'refuses a duration on a column that is not a whole number',
        '    convert:\n      website: {type: duration, unit: seconds}',
        'it is not a whole-number column',
      ),
      (
        'refuses a uri on a column that is not text',
        '    convert:\n      callLength: uri',
        'it is not a plain text column',
      ),
      (
        'refuses a column that `json` reads too',
        '$_held\n    convert:\n      messengers: uri',
        'is listed under `json` too',
      ),
      (
        'refuses a value written in the spec',
        '    convert:\n      website: uri\n    queries:\n      getSome:\n'
            "        where: [\"website == 'https://a.b'\"]",
        'cannot be written in the spec, use a parameter',
      ),
      (
        'refuses an aggregate over the column',
        '    convert:\n      callLength: {type: duration, unit: seconds}\n'
            '    aggregates:\n      totalCalls:\n'
            '        model: CallTotal\n'
            '        select: {total: sum(callLength)}',
        'an aggregate cannot use such a column',
      ),
    ]) {
      test(what, () {
        expect(
          // Every struct has to be held by a column.
          () => _generate(table.contains('json:') ? table : '$_held\n$table'),
          _fails(message),
        );
      });
    }
  });
}
