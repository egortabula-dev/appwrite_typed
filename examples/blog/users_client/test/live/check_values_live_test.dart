// Checks against a real Appwrite server that a client with `checkValues`
// refuses what the server refuses, and nothing the server takes.
//
// Skipped unless APPWRITE_API_KEY is set. The key needs the rows.read and
// rows.write scopes. The test writes to one row of its own and deletes it.

import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:users_client/users_client.dart';

const _endpoint = 'https://appwrite.egortabula.dev/v1';
const _project = 'testproject';

void _useRealServer() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );
}

T _right<L, T>(Either<L, T> result) =>
    result.getOrElse((l) => fail('expected a success, got $l'));

const _payload = UserCreatePayload(
  gender: UserGender.other,
  name: 'Live Test',
  age: 30,
  hasKids: true,
  height: 181.5,
  innNumber: 12,
);

/// Values on both sides of the limit of a column.
const _values = <(RuledColumn, List<Object>)>[
  (
    UserFields.phoneNumber,
    [
      '',
      '12345678901',
      '123456789012',
      '😀😀😀😀😀😀😀😀😀😀😀',
      '😀😀😀😀😀😀😀😀😀😀😀😀',
    ],
  ),
  (UserFields.age, [11, 12, 140, 141]),
  (UserFields.height, [0.99, 1.0, 300.0, 300.01]),
  (UserFields.innNumber, [11, 12, 13]),
  (
    UserFields.email,
    ['user@example.com', 'user.name+tag@mail.example.com', '', 'user', 'a@b'],
  ),
];

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }

  _useRealServer();
  final tablesDB = TablesDB(
    Client()
        .setEndpoint(_endpoint)
        .setProject(_project)
        .addHeader('X-Appwrite-Key', apiKey),
  );
  final client = UsersClient(tablesDB: tablesDB);
  final ownId = UserId('values-${DateTime.now().millisecondsSinceEpoch}');

  setUpAll(() async {
    _right(
      await client
          .createUser(payload: _payload, userId: Option.of(ownId))
          .run(),
    );
  });
  tearDownAll(() => client.deleteUser(userId: ownId).run());

  for (final (column, values) in _values) {
    test('the client and the server agree on `${column.key}`', () async {
      for (final value in values) {
        // Past the client, which would not send a wrong value.
        final isTaken = await tablesDB
            .updateRow(
              databaseId: 'production',
              tableId: 'users',
              rowId: ownId.value,
              data: {column.key: value},
            )
            .then(
              (_) => true,
              onError: (Object error) =>
                  (error as AppwriteException).type == 'row_invalid_structure'
                  ? false
                  : throw error,
            );

        expect(
          InvalidValue.of({column.key: value}, [column]).isEmpty,
          isTaken,
          reason: '$value',
        );
      }
    });
  }

  test('a wrong value in a transaction is refused by commit', () async {
    final result = await TransactionsClient(tablesDB: tablesDB).commit([
      client.operations.updateUser(
        userId: ownId,
        payload: const UserUpdatePayload(age: Option.of(141)),
      ),
    ]).run();

    expect(
      result.getLeft().toNullable(),
      isA<TransactionRejected>().having(
        (f) => f.message.toNullable(),
        'message',
        startsWith('Invalid value: age'),
      ),
    );
  });
}
