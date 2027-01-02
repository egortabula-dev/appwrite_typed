import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.8", "tables": [
  {"$id": "orders", "columns": [
    {"key": "status", "type": "string", "format": "enum", "required": true,
     "elements": ["draft", "in-progress", "in_progress"]},
    {"key": "next", "type": "string", "format": "enum",
     "elements": ["draft", "in-progress", "in_progress"]},
    {"key": "flags", "type": "string", "format": "enum", "array": true,
     "elements": ["gift", "fast"]},
    {"key": "total", "type": "integer"}
  ]}
], "indexes": {}}''';

const _pending = '{in_progress: started, in-progress: pending}';

Map<String, String> _generate(
  String table, {
  String package = 'target: flutter',
}) => generate(
  ProjectSpec.fromYaml(
    'appwrite: "2.8"\n'
    'package: {name: orders_api, $package}\n'
    'testing: true\n'
    'tables:\n  orders:\n$table',
  ).packages.single,
  Snapshot.fromJson(_snapshot),
);

String _own(
  String column,
  String type, {
  String library = 'orders_domain',
  String constants = '{}',
}) =>
    '      $column:\n'
    '        type: $type\n'
    '        import: package:$library/$library.dart\n'
    '        constants: $constants\n';

String _squashed(String? source) =>
    source!.replaceAll(RegExp(r'\s+'), '').replaceAll(',)', ')');

void main() {
  group('an enum of the application', () {
    final files = _generate(
      '    enums:\n'
      '${_own('status', 'OrderStatus', constants: _pending)}'
      '${_own('next', 'OrderStatus', constants: _pending)}'
      '${_own('flags', 'Flag')}'
      '    queries:\n'
      '      getPending: {where: [status == in-progress]}\n'
      '    aggregates:\n'
      '      getLast:\n'
      '        groupBy: [status]\n'
      '        model: LastOrder\n'
      '        select: {last: max(next)}\n',
    );
    String model(String name) => _squashed(files['lib/src/models/$name.dart']);

    test('stands in place of the generated one', () {
      expect(files.keys, isNot(contains('lib/src/models/order_status.dart')));
      expect(
        model('order_status_values'),
        allOf(
          contains(
            "export'package:orders_domain/orders_domain.dart'showOrderStatus;",
          ),
          contains(
            "OrderStatus.draft=>'draft',"
            "OrderStatus.pending=>'in-progress',"
            "OrderStatus.started=>'in_progress',",
          ),
        ),
      );
      expect(
        files['lib/src/models/models.dart'],
        contains("export 'order_status_values.dart' hide OrderStatusMapper;"),
      );
    });

    // With `@MappableEnum` on the enum, the builder writes this call into the
    // `.mapper.dart` of every model that has it. `examples/orders` builds both
    // an enum with the annotation and one without.
    test('has the mapper the builder may call, and keeps it inside', () {
      expect(
        model('order_status_values'),
        contains(
          'abstractfinalclassOrderStatusMapper{'
          '///Doesnothing.staticvoidensureInitialized(){}}',
        ),
      );
      for (final name in ['order_document', 'order_create_payload']) {
        expect(
          files['lib/src/models/$name.dart'],
          contains('/src/models/order_status_values.dart'),
        );
      }
      expect(
        files['lib/src/models/last_order.dart'],
        contains('/src/models/order_status_values.dart'),
      );
    });

    test('is read with its unknown values, and has no mapper', () {
      const hook =
          '@MappableField(hook:OwnEnumHook('
          'OrderStatus.values,OrderStatusValues.valueOf))';
      final document = model('order_document');
      expect(document, contains('${hook}finalEnumValue<OrderStatus>status;'));
      expect(
        document,
        contains('${hook}finalOption<EnumValue<OrderStatus>>next;'),
      );
      expect(document, contains('finalList<EnumValue<Flag>>flags;'));
      expect(document, contains('EnumValueMapper()'));
      expect(document, contains("source:'orders.status'"));
      expect(files.values.join(), isNot(contains('ServerEnumMapper<')));
      expect(
        model('order_create_payload'),
        contains('${hook}finalOrderStatusstatus;'),
      );
    });

    test('is what filters, operators and queries take', () {
      expect(
        model('order_fields'),
        allOf(
          contains("('status',OrderStatusValues.valueOf)"),
          contains("('flags',FlagValues.valueOf)"),
          isNot(contains('ToValue(')),
        ),
      );
      expect(
        _generate('    enums:\n${_own('flags', 'Flag')}').values.join(),
        contains('FlagValues.valueOf'),
      );
      expect(
        files['lib/src/orders_client.dart'],
        contains('OrderStatus.pending'),
      );
      expect(files['lib/testing.dart'], contains('OrderStatus.draft'));
    });

    test('is the group and the value of an aggregate', () {
      expect(
        model('last_order'),
        allOf(
          contains(
            'OrderStatusValues.valueOf))finalEnumValue<OrderStatus>status;',
          ),
          contains(
            'OrderStatusValues.valueOf))'
            'finalOption<EnumValue<OrderStatus>>last;',
          ),
        ),
      );
    });
  });

  group('the spec is refused', () {
    void refuses(String name, String table, String message) => test(name, () {
      expect(
        () => _generate('    enums:\n$table'),
        throwsA(
          isA<GenerationException>().having(
            (error) => error.toString(),
            'message',
            contains(message),
          ),
        ),
      );
    });

    refuses('no such column', _own('state', 'Status'), 'no column `state`');
    refuses('not an enum', _own('total', 'Total'), 'is not an enum column');
    refuses(
      'a value the column does not have',
      _own('flags', 'Flag', constants: '{slow: slow}'),
      'names the value `slow`',
    );
    refuses(
      'two values of one constant',
      _own('flags', 'Flag', constants: '{gift: fast}'),
      'would both be `Flag.fast`',
    );
    refuses(
      'one enum with two meanings',
      _own('status', 'Status') + _own('next', 'Status', constants: _pending),
      'cannot be the enum of both `next` and `orders.status`',
    );
    refuses(
      'two enums of one name',
      _own('status', 'Status') + _own('next', 'Status', library: 'other'),
      'imported from another library',
    );
    refuses(
      'a name of the package',
      _own('status', 'OrderDocument'),
      'would declare `OrderDocument`',
    );
    refuses(
      'a name of the runtime',
      _own('status', 'Column'),
      'already sees another `Column`',
    );
    refuses('a bad name', _own('status', 'status'), 'is not the name of');
    refuses(
      'a bad constant',
      _own('flags', 'Flag', constants: '{gift: new}'),
      'cannot be a constant',
    );
    refuses(
      'a relative import',
      '      status: {type: Status, import: ../status.dart}\n',
      '`import` is the library that declares `Status`',
    );
    refuses('no import', '      status: {type: Status}\n', 'needs `import`');
  });

  test('the first pubspec depends on the package of the enum', () {
    const pubspec =
        'name: x\n\ndependencies:\n  appwrite: 1.0.0\n'
        '  flutter:\n    sdk: flutter\n  fpdart: ^1.2.0\n\n'
        'dev_dependencies:\n  zebra: any\n';

    expect(
      withDependencies(pubspec, ['orders_domain', 'flow', 'fpdart']),
      'name: x\n\ndependencies:\n  appwrite: 1.0.0\n  flow: any\n'
      '  flutter:\n    sdk: flutter\n  fpdart: ^1.2.0\n  orders_domain: any\n\n'
      'dev_dependencies:\n  zebra: any\n',
    );
  });
}
