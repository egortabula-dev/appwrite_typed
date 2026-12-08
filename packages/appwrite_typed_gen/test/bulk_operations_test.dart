import 'package:appwrite_typed_gen/appwrite_typed_gen.dart';
import 'package:test/test.dart';

const _snapshot = r'''
{"appwrite": "2.7",
 "tables": [
  {"$id": "users", "columns": [
    {"key": "name", "type": "varchar", "size": 255, "required": true}
  ]},
  {"$id": "posts", "columns": [
    {"key": "title", "type": "varchar", "size": 255, "required": true},
    {"key": "likes", "type": "integer", "required": true},
    {"key": "user", "type": "relationship", "required": false, "relatedTable": "users", "relationType": "manyToOne", "twoWay": false, "side": "parent"}
  ]}
 ]}''';

const _all = '[createRows, upsertRows, updateRows, deleteRows]';

/// A spec of one package with [target], and the table `users` with [users]
/// added to its settings.
String _spec(String users, {String target = 'server'}) =>
    '''
appwrite: "2.7"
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
  group('the operations on many rows', () {
    test('are never offered by default', () {
      expect(TableSpec.defaultOperations, isNot(contains('createRows')));
      expect(
        _generate('    operations: [get]\n')['lib/src/users_client.dart'],
        isNot(contains('createUsers')),
      );
    });

    test('are refused in a package for Flutter', () {
      expect(
        () => Spec.fromYaml(
          _spec('    operations: $_all\n', target: 'flutter'),
        ),
        _fails(
          'table `users` lists `createRows`, `upsertRows`, `updateRows`, '
          '`deleteRows`. The operations on many rows need an API key',
        ),
      );
    });

    test('are refused on a table with a relationship column', () {
      expect(
        () => generate(
          Spec.fromYaml('''
appwrite: "2.7"
package: {name: posts_server, target: server}
tables:
  users: {client: false}
  posts:
    operations: [get, deleteRows]
'''),
          Snapshot.fromJson(_snapshot),
        ),
        _fails(
          '`deleteRows` cannot be offered, because the table has the '
          'relationship column `user`',
        ),
      );
    });

    test('are methods named by the plural, with a failure type each', () {
      // Act
      final files = _generate('    operations: $_all\n');

      // Assert
      final client = _squashed(files['lib/src/users_client.dart']!);
      expect(
        client,
        contains(
          'TaskEither<CreateUsersException,PartialList<UserDocument>>'
          'createUsers({requiredList<UserDraft>rows,})',
        ),
      );
      expect(
        client,
        contains(
          'TaskEither<UpsertUsersException,PartialList<UserDocument>>'
          'upsertUsers({requiredList<UserDraft>rows,})',
        ),
      );
      expect(
        client,
        contains(
          'TaskEither<UpdateUsersException,int>updateUsers({'
          'UserUpdatePayloadpayload=constUserUpdatePayload(),'
          'Option<List<String>>permissions=constOption.none(),'
          'List<Filter<UserDocument>>where=const[],})',
        ),
      );
      expect(
        client,
        contains(
          'TaskEither<DeleteUsersException,int>deleteUsers({'
          'List<Filter<UserDocument>>where=const[],})',
        ),
      );
      for (final file in [
        'create_users_exception',
        'upsert_users_exception',
        'update_users_exception',
        'delete_users_exception',
      ]) {
        expect(files, contains('lib/src/exceptions/$file.dart'));
      }
    });

    test('refuse too many rows before the request, and send each row with '
        'its id', () {
      // Act
      final client = _squashed(
        _generate(
          '    operations: [createRows]\n',
        )['lib/src/users_client.dart']!,
      );

      // Assert
      expect(
        client,
        contains(
          'rows.length>_bulkBatchSize?TaskEither<CreateUsersException,'
          'PartialList<UserDocument>>.left(CreateUsersTooManyRows('
          'rows.length,_bulkBatchSize))',
        ),
      );
      expect(
        client,
        contains('rows:[for(finalrowinrows)row.toRow()]'),
      );
    });

    test('fail with the variants the server answers with', () {
      // Act
      final files = _generate('    operations: $_all\n');
      String variants(String file) => files['lib/src/exceptions/$file.dart']!;

      // Assert
      final create = variants('create_users_exception');
      for (final name in [
        'CreateUsersTooManyRows',
        'CreateUsersUniqueViolation',
        'CreateUsersAlreadyExists',
        'CreateUsersForbidden',
        'CreateUsersRejected',
        'CreateUsersNoConnection',
        'CreateUsersTimedOut',
      ]) {
        expect(create, contains('class $name '));
      }
      expect(create, contains('final int count;'));
      expect(create, contains('final int limit;'));
      expect(create, isNot(contains('MalformedRow')));
      expect(
        variants('update_users_exception'),
        contains('class UpdateUsersNothingToUpdate '),
      );
      expect(
        variants('delete_users_exception'),
        contains('class DeleteUsersRestricted '),
      );
      expect(
        variants('delete_users_exception'),
        isNot(contains('NotFound')),
      );
    });

    test('take a draft with the payload, an id and the permissions', () {
      // Act
      final files = _generate('    operations: [createRows]\n');

      // Assert
      final draft = _squashed(files['lib/src/models/user_draft.dart']!);
      expect(files, contains('lib/src/models/user_create_payload.dart'));
      expect(files, isNot(contains('lib/src/models/user_update_payload.dart')));
      expect(
        draft,
        contains(
          'constUserDraft({requiredthis.payload,'
          'this.id=constOption.none(),this.permissions=constOption.none(),});',
        ),
      );
      expect(draft, contains(r"r'$id':id.map((id)=>id.value)"));
      expect(
        draft,
        contains(
          r"if(permissionscaseSome(:finalvalue))r'$permissions':value,",
        ),
      );
    });

    test('set the permissions of the policy of the spec in each draft', () {
      // Act
      final files = _generate(
        '    operations: [createRows, updateRows]\n'
        '    permissions: private\n',
      );

      // Assert
      final draft = _squashed(files['lib/src/models/user_draft.dart']!);
      expect(draft, contains('requiredthis.ownerId,'));
      expect(draft, isNot(contains('this.permissions')));
      expect(
        draft,
        contains(r"r'$permissions':RowPermissions.private(ownerId:ownerId)"),
      );
      expect(
        _squashed(files['lib/src/users_client.dart']!),
        isNot(contains('Option<List<String>>permissions')),
      );
    });

    test('of `updateRows` alone need only the update payload', () {
      // Act
      final files = _generate('    operations: [updateRows]\n');

      // Assert
      expect(files, contains('lib/src/models/user_update_payload.dart'));
      expect(files, isNot(contains('lib/src/models/user_create_payload.dart')));
      expect(files, isNot(contains('lib/src/models/user_draft.dart')));
      expect(
        files['lib/src/users_client.dart'],
        isNot(contains('bulkBatchSize')),
      );
    });

    test('take operators in `updateRows`, which is enough for `operators`', () {
      // Act
      final client = _squashed(
        generate(
          Spec.fromYaml('''
appwrite: "2.7"
package: {name: posts_server, target: server}
tables:
  posts:
    operations: [updateRows, operators]
'''),
          Snapshot.fromJson(
            _snapshot.replaceFirst(RegExp(r',\s*\{"key": "user"[^}]*\}'), ''),
          ),
        )['lib/src/posts_client.dart']!,
      );

      // Assert
      expect(
        client,
        contains('List<ColumnOperator<PostDocument>>operators=const[],'),
      );
      expect(client, contains('UpdatePostsInvalidOperator.new'));
    });

    test(
      'take the size of a batch in the constructor, beside the observer',
      () {
        // Act
        final client = _squashed(
          _generate(
            '    operations: [upsertRows]\n',
          )['lib/src/users_client.dart']!,
        );

        // Assert
        expect(
          client,
          contains(
            'intbulkBatchSize=defaultBulkBatchSize,'
            'Option<ClientObserver>observer=constOption.none(),',
          ),
        );
        expect(client, contains('_bulkBatchSize=bulkBatchSize,'));
      },
    );

    test('are not repeated: they are not reads', () {
      // Act
      final client = _squashed(
        _generate(
          '    operations: [createRows, deleteRows]\n',
        )['lib/src/users_client.dart']!,
      );

      // Assert
      expect(client, isNot(contains('.retried(')));
      expect(client, isNot(contains('RetryPolicy')));
    });

    test('refuse a value of the permissions named as a member of the '
        'draft', () {
      expect(
        () => _generate(
          '    operations: [createRows]\n'
          '    permissions: {read: ["user:\$id"]}\n',
        ),
        _fails(r'the permissions name `$id`, and the draft of a row'),
      );
    });

    test('need every required column to create rows', () {
      expect(
        () => generate(
          Spec.fromYaml(
            'appwrite: "2.7"\n'
            'package: {name: posts_server, target: server}\n'
            'tables:\n'
            '  posts:\n'
            '    columns: [title]\n'
            '    operations: [get, upsertRows]\n',
          ),
          Snapshot.fromJson(
            _snapshot.replaceFirst(RegExp(r',\s*\{"key": "user"[^}]*\}'), ''),
          ),
        ),
        _fails('columns likes. Add them to `columns`, or leave `upsertRows`'),
      );
    });

    test('say that the `where` of the table does not pick their rows', () {
      // Act
      final client = _generate(
        '    where: ["name == \'Ann\'"]\n'
        '    operations: [get, updateRows, deleteRows]\n',
      )['lib/src/users_client.dart']!;

      // Assert
      expect(RegExp('does not apply').allMatches(client), hasLength(2));
      expect(_squashed(client), contains('queries:filterQueries(where),'));
    });

    test('keep the permissions of the policy when they change rows', () {
      // Act
      final client = _squashed(
        _generate(
          '    operations: [updateRows]\n'
          '    permissions: private\n',
        )['lib/src/users_client.dart']!,
      );

      // Assert
      expect(client, contains('data:data,'));
      expect(client, isNot(contains(r"r'$permissions'")));
    });

    test('ask for `plural` when they would be named as the operations on '
        'one row', () {
      expect(
        () => _generate(
          '    model: News\n    plural: News\n'
          '    operations: [create, createRows]\n',
        ),
        _fails('set `plural` of the table'),
      );
    });
  });
}
