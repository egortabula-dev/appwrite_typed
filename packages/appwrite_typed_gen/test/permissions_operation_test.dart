import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.8",
 "tables": [
  {"$id": "users", "columns": [
    {"key": "name", "type": "varchar", "size": 255, "required": true}
  ]},
  {"$id": "posts", "columns": [
    {"key": "title", "type": "varchar", "size": 255, "required": true},
    {"key": "user", "type": "relationship", "required": false, "relatedTable": "users", "relationType": "manyToOne", "twoWay": false, "side": "parent"}
  ]}
 ]}''';

/// A spec of one package with [target], and the table `users` with [users]
/// added to its settings.
String _spec(String users, {String target = 'server'}) =>
    '''
appwrite: "2.8"
package: {name: users_server, target: $target}
tables:
  users:
$users''';

Map<String, String> _generate(String users) =>
    generate(Spec.fromYaml(_spec(users)), Snapshot.fromJson(_snapshot));

Matcher _fails(String fragment) => throwsA(
  isA<GenerationException>().having(
    (error) => error.toString(),
    'message',
    contains(fragment),
  ),
);

/// [source] without whitespace, so a check does not depend on how the
/// formatter breaks lines.
String _squashed(String source) => source.replaceAll(RegExp(r'\s+'), '');

void main() {
  group('the operation on the permissions of a row', () {
    test('is never offered by default', () {
      expect(TableSpec.defaultOperations, isNot(contains('permissions')));
      expect(
        _generate('    operations: [get]\n')['lib/src/users_client.dart'],
        isNot(contains('UserPermissions')),
      );
    });

    test('is refused in a package for Flutter', () {
      expect(
        () => Spec.fromYaml(
          _spec('    operations: [get, permissions]\n', target: 'flutter'),
        ),
        _fails(
          'table `users` lists `permissions`. Reading and replacing the '
          'permissions of a row needs an API key',
        ),
      );
    });

    test('alone, imports the core every method is observed with', () {
      // Act
      final client = _generate(
        '    operations: [permissions]\n',
      )['lib/src/users_client.dart']!;

      // Assert
      expect(
        client,
        contains(
          "import 'package:appwrite_typed_server/appwrite_typed_server.dart';",
        ),
      );
      expect(client, contains('ClientCall('));
    });

    test('reads and replaces the permissions by the id of the row', () {
      // Act
      final files = _generate('    operations: [permissions]\n');

      // Assert
      final client = _squashed(files['lib/src/users_client.dart']!);
      expect(
        client,
        contains(
          'TaskEither<GetUserPermissionsException,List<String>>'
          'getUserPermissions({requiredUserIduserId,})',
        ),
      );
      expect(
        client,
        contains(
          'TaskEither<SetUserPermissionsException,List<String>>'
          'setUserPermissions({requiredUserIduserId,'
          'requiredList<String>permissions,})',
        ),
      );
      expect(client, contains(r'.map((row)=>row.$permissions)'));
      expect(client, contains('rowId:userId.value,permissions:permissions,'));
      expect(client, contains(r"queries:[Query.select(const[r'$id']),],"));
      final set = client.substring(client.indexOf('setUserPermissions('));
      expect(set, isNot(contains('data:')));
      expect(set, isNot(contains('queries:')));
      expect(
        files,
        contains('lib/src/exceptions/get_user_permissions_exception.dart'),
      );
      expect(
        files,
        contains('lib/src/exceptions/set_user_permissions_exception.dart'),
      );
    });

    test('repeats the read, not the replacement', () {
      // Act
      final client = _squashed(
        _generate(
          '    operations: [permissions]\n',
        )['lib/src/users_client.dart']!,
      );

      // Assert
      expect(RegExp(r'\.retried\(').allMatches(client), hasLength(1));
      final set = client.substring(client.indexOf('setUserPermissions('));
      expect(set, isNot(contains('.retried(')));
    });

    test('fails with the variants the server answers with', () {
      // Act
      final files = _generate('    operations: [permissions]\n');
      String variants(String file) => files['lib/src/exceptions/$file.dart']!;

      // Assert
      final get = variants('get_user_permissions_exception');
      final set = variants('set_user_permissions_exception');
      for (final (source, prefix) in [
        (get, 'GetUserPermissions'),
        (set, 'SetUserPermissions'),
      ]) {
        for (final name in [
          'NoConnection',
          'TimedOut',
          'NotFound',
          'Forbidden',
          'RateLimited',
          'ServerError',
          'Unexpected',
        ]) {
          expect(source, contains('class $prefix$name '));
        }
        expect(source, isNot(contains('MalformedRow')));
        expect(source, isNot(contains('UniqueViolation')));
      }
      expect(get, isNot(contains('Rejected')));
      expect(set, contains('class SetUserPermissionsRejected '));
      expect(set, contains('class SetUserPermissionsConflict '));
      expect(_squashed(set), contains('`create`,whicharowcannothave'));
    });

    test('takes the whole list even with a policy of the table', () {
      // Act
      final client = _squashed(
        _generate(
          '    operations: [get, permissions]\n'
          '    permissions: private\n',
        )['lib/src/users_client.dart']!,
      );

      // Assert
      expect(client, contains('requiredList<String>permissions,})'));
      expect(client, contains('doesnotaddtoit'));
    });

    test('is offered on a table with a relationship column', () {
      // Act
      final files = generate(
        Spec.fromYaml('''
appwrite: "2.8"
package: {name: posts_server, target: server}
tables:
  users: {client: false}
  posts:
    operations: [get, permissions]
'''),
        Snapshot.fromJson(_snapshot),
      );

      // Assert
      expect(
        files['lib/src/posts_client.dart'],
        contains('setPostPermissions'),
      );
    });

    test('refuses a named query of the name of one of its methods', () {
      expect(
        () => _generate(
          '    operations: [permissions]\n'
          '    queries:\n'
          '      getUserPermissions: {where: []}\n',
        ),
        _fails('two methods of the client would be named `getUserPermissions`'),
      );
    });

    test('refuses a model named as its failure types', () {
      expect(
        () => generate(
          Spec.fromYaml('''
appwrite: "2.8"
package: {name: users_server, target: server}
tables:
  users:
    operations: [permissions]
  posts:
    model: UserPermission
    plural: UserPermissions
    columns: [title]
    operations: [list]
'''),
          Snapshot.fromJson(_snapshot),
        ),
        _fails(
          '`GetUserPermissionsException` would take the name of one of table '
          '`users`. Choose another `model` or `plural`, or leave `permissions`',
        ),
      );
    });

    test('reads only a row that matches the `where` of the table', () {
      // Act
      final files = _generate(
        '    where: ["name == \'Ann\'"]\n'
        '    operations: [permissions]\n',
      );

      // Assert
      final client = _squashed(files['lib/src/users_client.dart']!);
      final get = client.substring(
        client.indexOf('getUserPermissions('),
        client.indexOf('setUserPermissions('),
      );
      expect(get, contains(r"Query.select(const[r'$id','name'])"));
      expect(
        get,
        contains(
          '.filterOrElse((row)=>_matchesWhere(row.toModelMap()),'
          '(_)=>constGetUserPermissionsNotFound(),)',
        ),
      );
      expect(client, contains('staticbool_matchesWhere('));
    });
  });
}
