import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _spec = '''
appwrite: "2.8"
package:
  name: shop_client
  testing: true
structs:
  Size:
    width: int!
    unit: {type: enum, values: [cm, in], required: true}
    kind: {type: string, default: box}
    inner: Lid
    lid: {type: Lid, required: true}
  Lid:
    weight: double!
tables:
  items:
    files:
      photo: photos
    json:
      size: Size
      tags: {list: string}
    convert:
      site: uri
      wait: {type: duration, unit: minutes}
buckets:
  photos: {}
''';

Map<String, dynamic> _column(
  String key,
  String type, [
  Map<String, dynamic> more = const {},
]) => {'key': key, 'type': type, 'required': true, ...more};

Snapshot _snapshot([List<Map<String, dynamic>>? columns]) => Snapshot(
  appwrite: '2.8',
  tables: [
    TableSchema(
      id: 'items',
      columns: [
        for (final column
            in columns ??
                [
                  _column('title', 'varchar', {'size': 64}),
                  _column('code', 'varchar', {'size': 2}),
                  _column('email', 'string', {'format': 'email'}),
                  _column('link', 'string', {'format': 'url'}),
                  _column('address', 'string', {'format': 'ip'}),
                  _column('count', 'integer'),
                  _column('rating', 'integer', {'min': 1, 'max': 5}),
                  _column('depth', 'double', {'min': -9.5, 'max': -0.5}),
                  _column('isNew', 'boolean'),
                  _column('soldAt', 'datetime'),
                  _column('state', 'string', {
                    'format': 'enum',
                    'elements': ['for-sale', 'sold'],
                  }),
                  _column('colors', 'varchar', {'size': 9, 'array': true}),
                  _column('note', 'varchar', {'size': 9, 'required': false}),
                  _column('stock', 'integer', {
                    'required': false,
                    'default': 7,
                  }),
                  _column('photo', 'varchar', {'size': 36}),
                  _column('size', 'varchar', {'size': 999}),
                  _column('tags', 'varchar', {'size': 999}),
                  _column('site', 'varchar', {'size': 999}),
                  _column('wait', 'integer', {'min': 5}),
                ])
          ColumnSchema(column),
      ],
    ),
  ],
  buckets: const [
    BucketSchema({r'$id': 'photos'}),
  ],
);

String? _testing(String spec, [Snapshot? snapshot]) => generate(
  Spec.fromYaml(spec),
  snapshot ?? _snapshot(),
)['lib/testing.dart'];

void main() {
  test('is not generated unless the spec asks for it', () {
    expect(_testing(_spec.replaceFirst('  testing: true\n', '')), isNull);
  });

  test('fills in every field with a value the server would take', () {
    final source = _testing(_spec)!;

    for (final parameter in [
      "ItemId id = const ItemId('item'),",
      'DateTime? createdAt,',
      "String title = 'title',",
      // The column holds two characters.
      "String code = 'co',",
      "String email = 'user@example.com',",
      "String link = 'https://example.com',",
      "String address = '127.0.0.1',",
      'int count = 0,',
      'int rating = 1,',
      'double depth = -0.5,',
      'bool isNew = false,',
      'DateTime? soldAt,',
      'EnumValue<ItemState> state = const KnownValue(ItemState.forSale),',
      'List<String> colors = const [],',
      'Option<String> note = const Option.none(),',
      'int stock = 7,',
      "PhotoId photo = const PhotoId('photo'),",
      'Size? size,',
      'List<String> tags = const [],',
      'Uri? site,',
      'Duration wait = const Duration(minutes: 5),',
    ]) {
      expect(source, contains('  $parameter\n'));
    }
    expect(source, contains('soldAt: soldAt ?? _moment,'));
    expect(source, contains('size: size ?? fakeSize(),'));
    expect(source, contains("site: site ?? Uri.parse('https://example.com'),"));
  });

  test('fills in the structs', () {
    final source = _testing(_spec)!;

    for (final parameter in [
      'int width = 0,',
      'EnumValue<SizeUnit> unit = const KnownValue(SizeUnit.cm),',
      "String kind = 'box',",
      'Option<Lid> inner = const Option.none(),',
      'Lid? lid,',
    ]) {
      expect(source, contains('  $parameter\n'));
    }
    expect(source, contains('Lid fakeLid({double weight = 0.0})'));
  });

  test('names a row with `Document` when a struct has its short name', () {
    final source = _testing(
      '''
appwrite: "2.8"
package: {name: shop_client, testing: true}
structs:
  Item:
    width: int!
tables:
  items:
    json:
      size: Item
''',
      _snapshot([
        _column('size', 'varchar', {'size': 999}),
      ]),
    )!;

    expect(source, contains('Item fakeItem({'));
    expect(source, contains('ItemDocument fakeItemDocument({'));
  });

  test('has only the values for `any` in a package without models', () {
    final source = _testing('''
appwrite: "2.8"
package: {name: topics_client, testing: true}
messaging:
  topics: [news]
''')!;

    expect(source, isNot(contains(' fake')));
    expect(source, contains('registerTopicsClientFallbackValues('));
  });

  test('registers a value of each type a method takes', () {
    final source = _testing(
      _spec.replaceFirst(
        '  items:\n',
        '  items:\n    operations: [get, create, update, increment]\n',
      ),
    )!.replaceAll(RegExp(r'\s+'), ' ');

    expect(source, contains('void registerShopClientFallbackValues('));
    for (final value in [
      'const Option<Never>.none()',
      'const ItemUpdatePayload()',
      'ItemFields.count',
      'ItemState.forSale',
      'fakeSize()',
      'fakeLid()',
    ]) {
      expect(source, contains('register($value);'));
    }
    expect(source, contains('register( ItemCreatePayload( '));
    expect(source, contains('soldAt: _moment, state: ItemState.forSale,'));
    expect(source, contains('size: fakeSize(), tags: const [],'));
  });

  test('is set for every package, and for one apart', () {
    final project = ProjectSpec.fromYaml('''
appwrite: "2.8"
testing: true
packages:
  a_client:
    tables: {items: {}}
  b_client:
    testing: false
    tables: {items: {}}
''');

    expect(project.packages.map((p) => p.hasTesting), [true, false]);
  });

  test('makes an account with and without labels and preferences', () {
    final plain = _testing('''
appwrite: "2.8"
package: {name: auth_client, testing: true}
auth:
  methods: [emailPassword]
''')!;
    final full = _testing('''
appwrite: "2.8"
package: {name: auth_client, testing: true}
auth:
  methods: [emailPassword]
  labels: [admin]
  prefs: {onboarded: bool}
''')!;

    expect(plain, contains('Set<Never> labels = const {},'));
    expect(plain, contains('Unit prefs = unit,'));
    expect(full, contains('Set<AuthLabel> labels = const {},'));
    expect(full, contains('AuthPrefs prefs = const AuthPrefs(),'));
  });
}
