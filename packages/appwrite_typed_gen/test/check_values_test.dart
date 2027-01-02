import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.8",
 "tables": [
  {"$id": "items", "columns": [
    {"key": "title", "type": "varchar", "size": 64, "required": true},
    {"key": "secret", "type": "varchar", "size": 150, "encrypt": true, "required": false},
    {"key": "body", "type": "text", "required": false},
    {"key": "email", "type": "string", "format": "email", "required": false},
    {"key": "link", "type": "string", "format": "url", "required": false},
    {"key": "address", "type": "string", "format": "ip", "required": false},
    {"key": "count", "type": "integer", "min": -9223372036854775808, "max": 9223372036854775807, "required": false},
    {"key": "rating", "type": "integer", "min": 1, "max": 5, "required": false},
    {"key": "depth", "type": "double", "min": -9, "required": false},
    {"key": "colors", "type": "varchar", "size": 9, "array": true, "required": false},
    {"key": "wait", "type": "integer", "min": 5, "required": false},
    {"key": "site", "type": "varchar", "size": 999, "required": false},
    {"key": "size", "type": "varchar", "size": 500, "required": false},
    {"key": "photo", "type": "varchar", "size": 36, "required": false},
    {"key": "parts", "type": "relationship", "required": false, "relatedTable": "parts", "relationType": "oneToMany", "twoWay": false, "side": "parent"},
    {"key": "box", "type": "relationship", "required": false, "relatedTable": "parts", "relationType": "manyToOne", "twoWay": false, "side": "parent"}
  ]},
  {"$id": "parts", "columns": [
    {"key": "name", "type": "varchar", "size": 20, "required": true}
  ]},
  {"$id": "flags", "columns": [
    {"key": "isOn", "type": "boolean", "required": true}
  ]},
  {"$id": "clashes", "columns": [
    {"key": "invalidValues", "type": "varchar", "size": 20, "required": true}
  ]}
 ],
 "buckets": [{"$id": "photos"}]}''';

const _items = '''
  items:
    files: {photo: photos}
    convert:
      site: uri
      wait: {type: duration, unit: minutes}
    json:
      size: {list: string}
''';

const _writes = '''
    operations: [get, create, update, upsert, delete]
''';

const _keepParts = '''
  parts: {client: false}
''';

Map<String, String> _generate(
  String tables, {
  bool checks = true,
  String target = 'flutter',
}) => generate(
  Spec.fromYaml('''
appwrite: "2.8"
package: {name: shop, target: $target${checks ? ', checkValues: true' : ''}}
tables:
$tables
buckets:
  photos: {}
'''),
  Snapshot.fromJson(_snapshot),
);

/// [source] without whitespace and trailing commas, so a check does not depend
/// on how the formatter breaks lines.
String _squashed(String source) => source
    .replaceAll(RegExp(r'\s+'), '')
    .replaceAllMapped(RegExp(r',([)\]}])'), (match) => match[1]!);

Matcher _has(String code) => contains(_squashed(code));

const _models = 'lib/src/models';
const _exceptions = 'lib/src/exceptions';

void main() {
  group('the references of columns', () {
    final files = _generate('$_items$_keepParts', checks: false);
    final fields = _squashed(files['$_models/item_fields.dart']!);

    test('carry the limits whether or not the spec has writes checked', () {
      for (final code in [
        "title = StringColumn<ItemDocument>('title', rule: LengthRule(64));",
        "'email', rule: FormatRule(ColumnFormat.email));",
        "'link', rule: FormatRule(ColumnFormat.url));",
        "'address', rule: FormatRule(ColumnFormat.ip));",
        "'rating', rule: RangeRule(min: Some(1), max: Some(5)));",
        "'depth', rule: RangeRule(min: Some(-9.0)));",
        "ListColumn<ItemDocument, String>.ruled('colors', LengthRule(9));",
        "'wait', DurationUnit.minutes, rule: RangeRule(min: Some(5)));",
        "site = UriColumn<ItemDocument>('site', rule: LengthRule(999));",
        "size = JsonColumn<ItemDocument>('size', rule: LengthRule(500));",
        "Column<ItemDocument, PhotoId>('photo', rule: LengthRule(36));",
      ]) {
        expect(fields, _has(code));
      }
    });

    test('say nothing where the server alone knows the limit', () {
      // The server measures the ciphertext of an encrypted column, and a
      // `text` in bytes.
      expect(fields, _has("secret = StringColumn<ItemDocument>('secret');"));
      expect(fields, _has("body = StringColumn<ItemDocument>('body');"));
      // The bounds are those of the type.
      expect(fields, _has("count = NumColumn<ItemDocument, int>('count');"));
    });

    test('leave the writes as they were without `checkValues`', () {
      expect(files.values.join(), isNot(contains('InvalidValue')));
      expect(files.values.join(), isNot(contains('invalidValues')));
    });
  });

  group('checkValues', () {
    test('gives the payloads the values the server would refuse', () {
      final files = _generate('$_items$_keepParts');

      for (final kind in ['create', 'update']) {
        final payload = _squashed(
          files['$_models/item_${kind}_payload.dart']!,
        );
        expect(
          payload,
          _has('''
List<InvalidValue> get invalidValues => InvalidValue.of(toMap(), const [
  ItemFields.title,
  ItemFields.email,'''),
        );
        expect(payload, isNot(contains('ItemFields.secret')));
      }
    });

    test('gives every write a failure, and no other operation', () {
      final files = _generate('$_items$_writes$_keepParts');

      expect(
        {
          for (final MapEntry(:key, :value) in files.entries)
            if (key.startsWith(_exceptions) && value.contains('InvalidValue('))
              key,
        },
        {
          for (final write in ['create', 'update', 'upsert'])
            '$_exceptions/${write}_item_exception.dart',
        },
      );
      expect(
        _squashed(files['$_exceptions/create_item_exception.dart']!),
        allOf(
          _has('CreateItemInvalidValue() => FailureKind.rejected,'),
          _has('const CreateItemInvalidValue(this.column, this.problem);'),
        ),
      );
    });

    test('checks an update after what makes it no request at all', () {
      final client = _squashed(
        _generate('''
  items: {operations: [update, upsert, operators]}
$_keepParts''')['lib/src/items_client.dart']!,
      );

      expect(
        client,
        _has('''
(data) => payload.invalidValues
  .refuse<UpdateItemException>(UpdateItemInvalidValue.new)
  .flatMap((_) => TaskEither.tryCatch('''),
      );
      // The value of a column an operator writes is never sent.
      expect(
        client,
        _has('''
payload.invalidValues
  .notReplacedBy(operators)
  .refuse<UpsertItemException>(UpsertItemInvalidValue.new)'''),
      );
    });

    test('names the row of a bulk write', () {
      final files = _generate('''
  parts: {operations: [createRows, updateRows, upsertRows]}
''', target: 'server');
      final client = _squashed(files['lib/src/parts_client.dart']!);

      for (final write in ['Create', 'Upsert']) {
        expect(
          client,
          _has('''
InvalidValue.refuseRows<${write}PartsException>(
  [for (final row in rows) row.payload.invalidValues],
  ${write}PartsInvalidValue.new'''),
        );
        expect(
          files['$_exceptions/${write.toLowerCase()}_parts_exception.dart'],
          contains('InvalidValue(this.index, this.column, this.problem);'),
        );
      }
      expect(client, _has('.refuse<UpdatePartsException>('));
    });

    test('refuses an operation of a transaction too', () {
      final client = _squashed(
        _generate(
          '$_items$_writes$_keepParts',
        )['lib/src/items_client.dart']!,
      );

      expect(
        'invalidValues:payload.invalidValues'.allMatches(client).length,
        3,
      );
      expect(
        '.refuse<CreateItemException>('.allMatches(client).length,
        2,
        reason: 'the client and its staged twin',
      );
    });

    test('checks the rows created with another', () {
      final payload = _squashed(
        _generate('''
  items: {createWith: [parts, box]}
$_keepParts''')['$_models/item_create_payload.dart']!,
      );

      expect(
        payload,
        _has('''
for (final row in newParts)
  for (final value in row.payload.invalidValues) value.under('parts'),'''),
      );
      expect(
        payload,
        _has('''
if (newBox case Some(value: final row))
  for (final value in row.payload.invalidValues) value.under('box')'''),
      );
    });

    test('changes nothing in a table with nothing to check', () {
      Map<String, String> flags({required bool checks}) =>
          _generate('  flags:\n', checks: checks);

      expect(flags(checks: true), flags(checks: false));
    });

    test('is set for all packages and for one', () {
      Map<String, String> package(String name) => generate(
        ProjectSpec.fromYaml('''
appwrite: "2.8"
checkValues: true
packages:
  checked: {tables: {parts: }}
  free: {checkValues: false, tables: {parts: }}
''').packages.firstWhere((spec) => spec.packageName == name),
        Snapshot.fromJson(_snapshot),
      );

      expect(package('checked').values.join(), contains('InvalidValue'));
      expect(package('free').values.join(), isNot(contains('InvalidValue')));
    });

    test('says no to a column with the name of its getter', () {
      expect(
        () => _generate('  clashes:\n'),
        throwsA(
          isA<GenerationException>().having(
            (error) => '$error',
            'message',
            contains('`invalidValues`, which a column of the table already is'),
          ),
        ),
      );
      expect(() => _generate('  clashes:\n', checks: false), returnsNormally);
    });
  });
}
