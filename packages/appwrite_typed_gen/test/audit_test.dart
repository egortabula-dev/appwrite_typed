// The messages are long sentences split over lines.
// ignore_for_file: no_adjacent_strings_in_list, lines_longer_than_80_chars

// Runs `awgen audit` on applications written to a temporary directory, with
// a stand-in for the SDK: only the names of its classes, methods and
// parameters matter.

import 'dart:convert';
import 'dart:io';

import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _sdk = '''
class Service {}
class Client {
  Client setEndpoint(String endpoint) => this;
  Client setProject(String id) => this;
  Client setKey(String key) => this;
  void ping() {}
}
class TablesDB extends Service {
  TablesDB(Client client);
  void getRow({required String databaseId, required String tableId, required String rowId, List<String>? queries, String? transactionId}) {}
  void listRows({required String databaseId, required String tableId, List<String>? queries}) {}
  void createRow({required String databaseId, required String tableId, required String rowId, required Map data, List<String>? permissions}) {}
  void updateRows({required String databaseId, required String tableId}) {}
}
class Databases extends Service {
  Databases(Client client);
  void listDocuments({required String databaseId, required String collectionId}) {}
}
class Storage extends Service {
  Storage(Client client);
  void createFile({required String bucketId}) {}
}
class Account extends Service {
  Account(Client client);
  void get() {}
  void createEmailPasswordSession({String? email}) {}
  void createLDAPSession() {}
  void createEmailSession() {}
}
class Functions extends Service {
  Functions(Client client);
  void createExecution({required String functionId}) {}
}
class Realtime {
  Realtime(Client client);
  void subscribe(List<Object> channels) {}
}
class Query {
  static String equal(String column, Object value) => '';
  static String distinct() => '';
}
class Permission { static String read(String role) => ''; }
class Channel<T> {
  static Channel<int> tablesdb(String id) => Channel();
}
extension Tables on Channel<int> {
  Channel<double> table(String id) => Channel();
}
extension Rows on Channel<double> {
  Channel<String> row([String? id]) => Channel();
}
''';

void main() {
  late StringBuffer out;
  late StringBuffer err;
  late Directory directory;

  File file(String path) => File(p.join(directory.path, path));

  void write(String path, String content) => file(path)
    ..createSync(recursive: true)
    ..writeAsStringSync(content);

  /// A package that depends on [dependencies], resolved when [isResolved].
  void package(
    String path, {
    List<String> dependencies = const ['appwrite'],
    bool isResolved = true,
    String version = appwriteSdkVersion,
  }) {
    write(
      '$path/pubspec.yaml',
      'name: ${p.basename(path)}\n'
          'dependencies: {${dependencies.map((it) => '$it: any').join(', ')}}\n',
    );
    if (!isResolved) return;
    for (final name in ['appwrite', 'dart_appwrite']) {
      final at = '.sdk/$name';
      write('$at/lib/$name.dart', _sdk);
      write(
        '$at/pubspec.yaml',
        'name: $name\n'
            'version: '
            '${name == 'appwrite' ? version : dartAppwriteSdkVersion}\n',
      );
    }
    write(
      '$path/.dart_tool/package_config.json',
      jsonEncode({
        'configVersion': 2,
        'packages': [
          for (final (name, root) in [
            for (final name in dependencies)
              (
                name,
                name.endsWith('appwrite') ? '.sdk/$name' : p.join('app', name),
              ),
            (p.basename(path), path),
            if (!dependencies.contains('appwrite'))
              ('appwrite', '.sdk/appwrite'),
          ])
            {
              'name': name,
              'rootUri': '${Uri.directory(p.join(directory.path, root))}',
              'packageUri': 'lib/',
              'languageVersion': '3.12',
            },
        ],
      }),
    );
  }

  Future<int> audit([List<String> arguments = const []]) => runAwgen(
    ['audit', directory.path, ...arguments],
    out: out,
    err: err,
  );

  /// The lines of the report under [heading], without their marks' indent.
  List<String> under(String heading) => '$out'
      .split('\n')
      .skipWhile((line) => line.split(':').first != heading)
      .skip(1)
      .takeWhile((line) => line.startsWith('  '))
      .map((line) => line.trim())
      .toList();

  setUp(() {
    out = StringBuffer();
    err = StringBuffer();
    directory = Directory(
      Directory.systemTemp
          .createTempSync('awgen_audit')
          .resolveSymbolicLinksSync(),
    );
    addTearDown(() => directory.deleteSync(recursive: true));
  });

  test('finds the table wherever its id is written', () async {
    package('app/shop');
    write('app/shop/lib/shop.dart', r'''
import 'package:appwrite/appwrite.dart';

const db = 'main';
abstract final class Ids { static const orders = 'orders'; }
enum Tables { chats('chat_rows'); const Tables(this.id); final String id; }

abstract class Repository {
  Repository(this.tables);
  final TablesDB tables;
  String get tableId;
  void one() => tables.getRow(databaseId: db, tableId: tableId, rowId: '1');
}
class Customers extends Repository {
  Customers(super.tables);
  @override
  String get tableId => 'customers';
}
class Orders {
  Orders(this._tables, {String tableId = Ids.orders}) : _tableId = tableId;
  final TablesDB _tables;
  final String _tableId;
  void all(String unknown) {
    _tables.listRows(databaseId: db, tableId: _tableId);
    _tables.listRows(databaseId: db, tableId: Tables.chats.id);
    _by('${'pay'}ments');
    _by('invoices');
    _tables.listRows(databaseId: db, tableId: unknown);
  }
  void _by(String table) => _tables.listRows(databaseId: db, tableId: table);
}
''');

    expect(await audit(), 0, reason: '$out$err');
    expect(under('Table customers'), [
      '✓ app/shop/lib/shop.dart:11  getRow -> get',
    ]);
    expect(under('Table orders'), [
      '✓ app/shop/lib/shop.dart:23  listRows -> list',
    ]);
    expect(under('Table chat_rows'), [
      '✓ app/shop/lib/shop.dart:24  listRows -> list',
    ]);
    expect(under('Table payments'), [
      '✓ app/shop/lib/shop.dart:29  listRows -> list',
    ]);
    expect(under('Table invoices'), [
      '✓ app/shop/lib/shop.dart:29  listRows -> list',
    ]);
    expect(under('Table that cannot be told from the code'), [
      '✓ app/shop/lib/shop.dart:27  listRows -> list',
    ]);
    expect('$out', contains('5 uses of the SDK to move: 5 covered'));
  });

  test('tells the tables of a loop, and no table of an empty id', () async {
    package('app/shop');
    write('app/shop/lib/shop.dart', '''
import 'package:appwrite/appwrite.dart';

const orders = 'orders';
void run(TablesDB tables, Storage storage, Realtime realtime, String? typed, String? other) {
  for (final table in [orders, 'customers']) {
    tables.listRows(databaseId: 'main', tableId: table);
  }
  storage.createFile(bucketId: typed?.trim() ?? '');
  final channel = other ?? 'databases.main.tables.chats.rows';
  realtime.subscribe([channel]);
}
''');

    expect(await audit(), 0, reason: '$out$err');
    expect(under('Table orders'), hasLength(1));
    expect(under('Table customers'), hasLength(1));
    expect(under('Table chats'), hasLength(1));
    expect(under('Realtime'), isEmpty);
    expect(under('Bucket that cannot be told from the code'), hasLength(1));
    expect('$out', isNot(contains('Bucket :')));
    expect('$out', contains('3 uses of the SDK to move'));
  });

  test('tells what is not covered, and exits with 1', () async {
    package('app/shop');
    write('app/shop/lib/shop.dart', '''
import 'package:appwrite/appwrite.dart';

void run(Client client, String transaction) {
  final tables = TablesDB(client);
  tables.getRow(databaseId: 'main', tableId: 'orders', rowId: '1', transactionId: transaction);
  tables.listRows(databaseId: 'main', tableId: 'orders', queries: [Query.equal('a', 1), Query.distinct()]);
  Account(client)
    ..createLDAPSession()
    ..createEmailSession();
  Databases(client).listDocuments(databaseId: 'main', collectionId: 'old');
  client.ping();
}
''');

    expect(await audit(), 1);
    expect(under('Table orders'), [
      startsWith('✗ app/shop/lib/shop.dart:5  getRow: '),
      '✓ app/shop/lib/shop.dart:6  listRows -> list',
    ]);
    expect(under('Query'), [
      '✗ app/shop/lib/shop.dart:6  distinct: «Не поддержано»',
    ]);
    expect(under('Account'), [
      contains('✗ app/shop/lib/shop.dart:8  createLDAPSession'),
      contains('! app/shop/lib/shop.dart:9  createEmailSession'),
    ]);
    expect(under('Table old'), [contains('listDocuments -> list: the old')]);
    expect(under('Client'), [startsWith('✗')]);
  });

  test('reads the channels of Realtime', () async {
    package('app/shop');
    write('app/shop/lib/shop.dart', r'''
import 'package:appwrite/appwrite.dart';

const db = 'main';
void run(Realtime realtime, String id) => realtime.subscribe([
  'databases.$db.tables.orders.rows.$id',
  Channel.tablesdb(db).table('chats').row(),
  'buckets.photos.files',
  'account',
  'rows',
  'videos.1',
]);
''');

    expect(await audit(), 1);
    expect(under('Table orders'), [
      '✓ app/shop/lib/shop.dart:4  subscribe -> watch',
    ]);
    expect(under('Table chats'), [
      '✓ app/shop/lib/shop.dart:4  subscribe -> watch',
    ]);
    expect(under('Bucket photos'), [
      '✓ app/shop/lib/shop.dart:4  subscribe -> watch',
    ]);
    expect(
      under('Realtime').map((line) => line[0]),
      unorderedEquals(['✓', '!', '✗']),
    );
  });

  test(
    'leaves out tests, generated code and packages without the SDK',
    () async {
      package('app/shop');
      package('app/plain', dependencies: [], isResolved: false);
      const call = '''
import 'package:appwrite/appwrite.dart';
void run(Account account) => account.get();
''';
      write('app/shop/test/shop_test.dart', call);
      write('app/shop/lib/shop.g.dart', call);
      write(
        'app/shop/lib/generated.dart',
        '// Generated by appwrite_typed_gen for Appwrite 2.8.\n$call',
      );
      write('app/plain/lib/plain.dart', 'int get() => 1;');

      expect(await audit(), 0);
      expect('$out', contains('No calls of the Appwrite SDK were found.'));
    },
  );

  test('looks at files the analysis options exclude', () async {
    package('app/shop');
    write('app/shop/analysis_options.yaml', 'analyzer: {exclude: [lib/**]}\n');
    write('app/shop/lib/shop.dart', '''
import 'package:appwrite/appwrite.dart';
void run(Account account) => account.get();
''');

    expect(await audit(), 0);
    expect(under('Account'), ['✓ app/shop/lib/shop.dart:2  get']);
  });

  test('follows an id from one package into another', () async {
    package('app/api');
    write('app/api/lib/api.dart', '''
import 'package:appwrite/appwrite.dart';
class Api {
  Api(this.tables, this.table);
  final TablesDB tables;
  final String table;
  void all() => tables.listRows(databaseId: 'main', tableId: table);
}
''');
    package('app/shop', dependencies: ['api']);
    write('app/shop/lib/shop.dart', '''
import 'package:api/api.dart';
void run(Api Function(String) make, dynamic tables) => Api(tables, 'orders');
''');

    expect(await audit(), 0, reason: '$err');
    expect(under('Table orders'), [
      '✓ app/api/lib/api.dart:6  listRows -> list',
    ]);
  });

  test('another version of the SDK stands in the way', () async {
    package('app/shop', version: '17.0.0');
    write(
      'app/shop/lib/shop.dart',
      "import 'package:appwrite/appwrite.dart';\n"
          'void run(Account account) => account.get();\n',
    );

    expect(await audit(), 1);
    expect(under('SDK'), [
      '✗ appwrite 17.0.0, the generated packages need $appwriteSdkVersion: '
          'app/shop',
    ]);
    expect('$out', contains('of another version than the generated'));
  });

  test('refuses packages that are not resolved', () async {
    package('app/shop', isResolved: false);
    package('app/web', dependencies: ['shop'], isResolved: false);

    expect(await audit(), 2);
    expect('$err', contains('app/shop, app/web'));
  });

  test('drafts no JSON, which has no comments', () async {
    final draft = file('appwrite_typed.json');

    expect(await audit(['--draft', draft.path]), 64);
    expect('$err', contains('Name a `.yaml` file'));
    expect(draft.existsSync(), isFalse);
  });

  test('drafts a spec the generator reads', () async {
    package('app/shop', dependencies: ['appwrite', 'dart_appwrite']);
    write('app/shop/lib/shop.dart', '''
import 'package:appwrite/appwrite.dart';
Client make() => Client()
    .setEndpoint('https://example.com/v1')
    .setProject(const String.fromEnvironment('PROJECT'));
void run(Client client, String unknown) {
  TablesDB(client)
    ..listRows(databaseId: 'main', tableId: 'orders', queries: [Query.equal('isPaid', false)])
    ..createRow(databaseId: 'main', tableId: 'orders', rowId: '1', data: {}, permissions: [Permission.read('any')])
    ..listRows(databaseId: 'main', tableId: unknown);
  Storage(client).createFile(bucketId: 'photos');
  Account(client)..createEmailPasswordSession()..get();
  Functions(client).createExecution(functionId: 'pay');
}
''');
    write('app/shop/lib/server.dart', '''
import 'package:dart_appwrite/dart_appwrite.dart';
void run(Client client) {
  client.setKey('a-secret-key');
  TablesDB(client).updateRows(databaseId: 'main', tableId: 'orders');
}
''');
    final draft = file('appwrite_typed.yaml');

    expect(await audit(['--draft', draft.path]), 0, reason: '$err');

    final text = draft.readAsStringSync();
    final spec = readProjectSpec(draft.path);
    expect(spec.tableIds, {'orders'});
    expect(spec.bucketIds, {'photos'});
    expect(text, contains('endpoint: https://example.com/v1'));
    expect(text, contains('# project: my-project'));
    expect(text, contains('database: main'));
    expect(text, contains('operations: [list, create]'));
    expect(text, contains('operations: [updateRows]'));
    expect(text, contains('operations: [upload]'));
    expect(text, contains('methods: [emailPassword]'));
    expect(text, contains("Query.equal('isPaid', false)"));
    expect(text, contains('The function pay is called at'));
    expect(text, contains('cannot be told from the code'));
    expect('$text$out', isNot(contains('a-secret-key')));

    // What is there is not written over.
    expect(await audit(['--draft', draft.path]), 2);
    expect(draft.readAsStringSync(), text);
  });

  test('leaves the server to decide when the code may take another', () async {
    package('app/shop', dependencies: ['dart_appwrite']);
    write('app/shop/lib/script.dart', '''
import 'dart:io';
import 'package:dart_appwrite/dart_appwrite.dart';
void main() {
  final typed = stdin.readLineSync();
  final client = Client().setEndpoint(typed ?? 'https://example.com/v1');
  TablesDB(client).getRow(databaseId: 'main', tableId: 'orders', rowId: '1');
}
''');
    final draft = file('appwrite_typed.yaml');

    expect(await audit(['--draft', draft.path]), 0, reason: '$err');

    expect(
      draft.readAsLinesSync(),
      allOf(
        contains('# endpoint: https://example.com/v1'),
        isNot(contains('endpoint: https://example.com/v1')),
      ),
    );
  });
}
