// Runs the generated client against a real Appwrite server.
//
// Skipped unless APPWRITE_API_KEY is set. The key needs the rows.read and
// rows.write scopes.
//
// The test works with whatever rows the table holds. It never deletes a row
// it did not create, and the one row it changes is restored afterwards.
//
// The group that reads existing rows fails as a whole when some of them do
// not decode into the model. The other tests do not depend on those rows.
//
// The Flutter SDK expects to run inside an app: it asks a plugin for a folder
// to keep cookies in, and the test binding blocks real HTTP. [_useRealServer]
// answers the plugin call and lifts the block.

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

L _left<L, T>(Either<L, T> result) =>
    result.swap().getOrElse((r) => fail('expected a failure, got $r'));

UserCreatePayload _payload(UserGender gender) => UserCreatePayload(
  gender: gender,
  name: 'Live Test',
  age: 30,
  hasKids: true,
  height: 181.5,
  innNumber: 12,
  email: const Option.of('live@example.com'),
  bio: const Option.of('Created by the live test'),
  social: const ['https://example.com/live'],
);

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }

  _useRealServer();
  final client = UsersClient(
    tablesDB: TablesDB(
      Client()
          .setEndpoint(_endpoint)
          .setProject(_project)
          .addHeader('X-Appwrite-Key', apiKey),
    ),
  );
  final ownId = UserId('live-${DateTime.now().millisecondsSinceEpoch}');

  late List<UserDocument> existing;

  tearDownAll(() => client.deleteUser(userId: ownId).run());

  group('with the rows already on the server', () {
    setUpAll(() async {
      final page = _right(await client.getUsers(limit: 100).run());
      expect(
        page.failures.map((failure) => '${failure.itemId}: ${failure.error}'),
        isEmpty,
        reason:
            'Some rows on the server do not decode into the model. If a '
            'required column was added to a table that already had rows, '
            'fill it in or make it optional on the server, then run sync.',
      );
      existing = page.items;
      expect(existing, isNotEmpty, reason: 'the table must hold some rows');
    });

    test('getUsers decodes every row and counts them', () async {
      final page = _right(await client.getUsers(limit: 100).run());

      expect(page.isComplete, isTrue);
      expect(page.total, Option.of(existing.length));
      expect(page.items, existing);
    });

    test('getUser returns the same row as the list', () async {
      for (final user in existing) {
        expect(_right(await client.getUser(userId: user.id).run()), user);
      }
    });

    test('filters select what the same condition selects locally', () async {
      Future<Set<UserId>> ids(List<Filter<UserDocument>> where) async => _right(
        await client.getUsers(where: where, limit: 100).run(),
      ).items.map((user) => user.id).toSet();
      Set<UserId> local(bool Function(UserDocument) test) =>
          existing.where(test).map((user) => user.id).toSet();
      final sample = existing.first;
      // A filter takes the enum itself; a read gives a value of it that this
      // build may not know.
      final gender = sample.gender.known.getOrElse(
        () => fail('a gender this package does not know: ${sample.gender}'),
      );

      expect(
        await ids([UserFields.age.greaterThanEqual(sample.age)]),
        local((u) => u.age >= sample.age),
      );
      expect(
        await ids([UserFields.height.between(100, 200)]),
        local((u) => u.height >= 100 && u.height <= 200),
      );
      expect(
        await ids([UserFields.gender.equal(gender)]),
        local((u) => u.gender == sample.gender),
      );
      expect(
        await ids([UserFields.gender.notEqual(gender)]),
        local((u) => u.gender != sample.gender),
      );
      expect(
        await ids([
          UserFields.gender.isIn([UserGender.male, UserGender.female]),
        ]),
        local((u) => u.gender != const KnownValue(UserGender.other)),
      );
      expect(
        await ids([UserFields.hasKids.equal(false)]),
        local((u) => !u.hasKids),
      );
      expect(
        await ids([UserFields.name.equal(sample.name)]),
        local((u) => u.name == sample.name),
      );
      expect(
        await ids([UserFields.name.startsWith(sample.name.substring(0, 3))]),
        local((u) => u.name.startsWith(sample.name.substring(0, 3))),
      );
      expect(
        await ids([UserFields.email.isNotNull()]),
        local((u) => u.email.isSome()),
      );
      expect(
        await ids([
          UserFields.id.isIn([sample.id]),
        ]),
        {sample.id},
      );
      expect(
        await ids([UserFields.createdAt.lessThanEqual(sample.createdAt)]),
        local((u) => !u.createdAt.isAfter(sample.createdAt)),
      );
      expect(
        await ids([
          Filter.or([
            UserFields.id.equal(sample.id),
            UserFields.age.lessThan(0),
          ]),
        ]),
        {sample.id},
      );
      if (sample.social.isNotEmpty) {
        expect(
          await ids([UserFields.social.contains(sample.social.first)]),
          local((u) => u.social.contains(sample.social.first)),
        );
        expect(
          await ids([UserFields.social.containsAll(sample.social)]),
          local((u) => sample.social.every(u.social.contains)),
        );
        expect(
          await ids([UserFields.social.notContains(sample.social.first)]),
          local((u) => !u.social.contains(sample.social.first)),
        );
      }
    });

    test('negations and text operators select the expected rows', () async {
      Future<Set<UserId>> ids(List<Filter<UserDocument>> where) async => _right(
        await client.getUsers(where: where, limit: 100).run(),
      ).items.map((user) => user.id).toSet();
      Set<UserId> local(bool Function(UserDocument) test) =>
          existing.where(test).map((user) => user.id).toSet();
      final sample = existing.first;
      final prefix = sample.name.substring(0, 3);
      final suffix = sample.name.substring(sample.name.length - 3);
      final middle = sample.name.substring(1, 4);

      expect(
        await ids([UserFields.name.notStartsWith(prefix)]),
        local((u) => !u.name.startsWith(prefix)),
      );
      expect(
        await ids([UserFields.name.endsWith(suffix)]),
        local((u) => u.name.endsWith(suffix)),
      );
      expect(
        await ids([UserFields.name.notEndsWith(suffix)]),
        local((u) => !u.name.endsWith(suffix)),
      );
      expect(
        await ids([UserFields.name.contains(middle)]),
        local((u) => u.name.contains(middle)),
      );
      expect(
        await ids([UserFields.name.notContains(middle)]),
        local((u) => !u.name.contains(middle)),
      );
      expect(
        await ids([UserFields.name.regex('^$prefix')]),
        local((u) => u.name.startsWith(prefix)),
      );
      expect(
        await ids([UserFields.age.notBetween(20, 60)]),
        local((u) => u.age < 20 || u.age > 60),
      );
      expect(
        await ids([UserFields.age.greaterThan(sample.age)]),
        local((u) => u.age > sample.age),
      );
      expect(
        await ids([
          Filter.and([
            UserFields.age.greaterThanEqual(18),
            UserFields.hasKids.equal(true),
          ]),
        ]),
        local((u) => u.age >= 18 && u.hasKids),
      );
      expect(
        await ids([UserFields.job.isNull()]),
        local((u) => u.job.isNone()),
      );
    });

    test('full-text search finds a row by a word of its bio', () async {
      final withBio = existing
          .where(
            (u) => u.bio.match(
              () => false,
              (bio) => bio.split(' ').first.length > 3,
            ),
          )
          .firstOrNull;
      if (withBio == null) {
        markTestSkipped('no row has a bio to search for');
        return;
      }
      final word = withBio.bio.toNullable()!.split(' ').first;

      final found = _right(
        await client
            .getUsers(where: [UserFields.bio.search(word)], limit: 100)
            .run(),
      );
      final notFound = _right(
        await client
            .getUsers(where: [UserFields.bio.notSearch(word)], limit: 100)
            .run(),
      );

      expect(found.items.map((u) => u.id), contains(withBio.id));
      expect(notFound.items.map((u) => u.id), isNot(contains(withBio.id)));
      expect(
        found.total.getOrElse(() => 0) + notFound.total.getOrElse(() => 0),
        existing.length,
      );
    });

    test('orderBy sorts on the server', () async {
      final page = _right(
        await client.getUsers(orderBy: [UserFields.age.desc], limit: 100).run(),
      );

      final ages = page.items.map((user) => user.age).toList();
      expect(ages, [...ages]..sort((a, b) => b.compareTo(a)));
    });

    test('a cursor walks through every row exactly once', () async {
      final seen = <UserId>[];
      var cursor = const Option<UserId>.none();
      while (true) {
        final page = _right(
          await client.getUsers(limit: 10, cursorAfter: cursor).run(),
        );
        if (page.items.isEmpty) break;
        seen.addAll(page.items.map((user) => user.id));
        cursor = Option.of(page.items.last.id);
      }

      expect(seen, hasLength(existing.length));
      expect(seen.toSet(), existing.map((user) => user.id).toSet());
    });

    test('the named query from the spec selects the expected rows', () async {
      final prefix = existing.first.name.substring(0, 2);

      final page = _right(
        await client.getAdultsByName(minAge: 18, prefix: prefix).run(),
      );

      expect(
        page.items.map((user) => user.id).toSet(),
        existing
            .where((u) => u.age >= 18 && u.name.startsWith(prefix))
            .map((u) => u.id)
            .toSet(),
      );
    });

    group('named queries from the spec', () {
      Set<UserId> local(bool Function(UserDocument) test) =>
          existing.where(test).map((user) => user.id).toSet();
      Set<UserId> ids(PartialList<UserDocument> page) =>
          page.items.map((user) => user.id).toSet();

      test(
        'getAdults returns everyone of 18 and older, youngest first',
        () async {
          final page = _right(await client.getAdults(limit: 100).run());

          final ages = page.items.map((user) => user.age).toList();
          expect(ids(page), local((u) => u.age >= 18));
          expect(ages, [...ages]..sort());
        },
      );

      test('findUsersByName finds a user by a part of the name', () async {
        final sample = existing.first;
        final part = sample.name.substring(1, 5);

        final page = _right(
          await client.findUsersByName(name: part, limit: 100).run(),
        );

        expect(ids(page), contains(sample.id));
        expect(ids(page), local((u) => u.name.contains(part)));
      });

      test('getMen and getWomen split the table by gender', () async {
        final men = _right(await client.getMen(limit: 100).run());
        final women = _right(await client.getWomen(limit: 100).run());

        expect(
          ids(men),
          local((u) => u.gender == const KnownValue(UserGender.male)),
        );
        expect(
          ids(women),
          local((u) => u.gender == const KnownValue(UserGender.female)),
        );
        expect(ids(men).intersection(ids(women)), isEmpty);
      });

      test('getUsersByGender returns the users of each gender', () async {
        for (final gender in UserGender.values) {
          final page = _right(
            await client.getUsersByGender(gender: gender, limit: 100).run(),
          );

          expect(
            ids(page),
            local((u) => u.gender == KnownValue(gender)),
            reason: '$gender',
          );
        }
      });
    });

    test('getUser for an unknown id fails with NotFound', () async {
      final failure = _left(
        await client.getUser(userId: const UserId('no-such-row')).run(),
      );

      expect(failure, isA<GetUserNotFound>());
    });

    test('getUsers with a dead cursor fails with CursorNotFound', () async {
      final failure = _left(
        await client
            .getUsers(cursorAfter: const Option.of(UserId('no-such-row')))
            .run(),
      );

      expect(failure, isA<GetUsersCursorNotFound>());
    });

    test('updateUser with a value too long sends no request', () async {
      final failure = _left(
        await client
            .updateUser(
              userId: existing.first.id,
              payload: const UserUpdatePayload(
                phoneNumber: Option.of(Option.of('123456789012345')),
              ),
            )
            .run(),
      );

      expect(
        failure,
        isA<UpdateUserInvalidValue>()
            .having((f) => f.column, 'column', 'phone_number')
            .having(
              (f) => f.problem,
              'problem',
              const ValueTooLong(length: 15, maxLength: 11),
            ),
      );
    });

    test(
      'updateUser changes and clears columns, then they are restored',
      () async {
        final before = existing.first;

        final changed = _right(
          await client
              .updateUser(
                userId: before.id,
                payload: const UserUpdatePayload(
                  job: Option.of(Option.of('changed by the live test')),
                  bio: Option.of(Option.none()),
                  social: Option.of([]),
                ),
              )
              .run(),
        );
        final restored = _right(
          await client
              .updateUser(
                userId: before.id,
                payload: UserUpdatePayload(
                  job: Option.of(before.job),
                  bio: Option.of(before.bio),
                  social: Option.of(before.social),
                ),
              )
              .run(),
        );

        expect(changed.job, const Option.of('changed by the live test'));
        expect(changed.bio, const Option<String>.none());
        expect(changed.social, isEmpty);
        expect(changed.name, before.name);
        expect(restored.copyWith(updatedAt: before.updatedAt), before);
      },
    );
  });

  group('writes that must be refused', () {
    test('createUser with a value out of range sends no request', () async {
      final failure = _left(
        await client
            .createUser(
              payload: _payload(UserGender.other).copyWith(age: 5),
            )
            .run(),
      );

      expect(failure, isA<CreateUserInvalidValue>());
    });

    test('updateUser with nothing to change sends no request', () async {
      final failure = _left(
        await client.updateUser(userId: const UserId('no-such-row')).run(),
      );

      expect(failure, isA<UpdateUserNothingToUpdate>());
    });

    test('updateUser for an unknown id fails with NotFound', () async {
      final failure = _left(
        await client
            .updateUser(
              userId: const UserId('no-such-row'),
              payload: const UserUpdatePayload(age: Option.of(40)),
            )
            .run(),
      );

      expect(failure, isA<UpdateUserNotFound>());
    });

    test('deleteUser for an unknown id fails with NotFound', () async {
      final failure = _left(
        await client.deleteUser(userId: const UserId('no-such-row')).run(),
      );

      expect(failure, isA<DeleteUserNotFound>());
    });
  });

  test('a row of its own is created, read, updated and deleted', () async {
    const gender = UserGender.other;

    final created = _right(
      await client
          .createUser(payload: _payload(gender), userId: Option.of(ownId))
          .run(),
    );
    final duplicate = _left(
      await client
          .createUser(payload: _payload(gender), userId: Option.of(ownId))
          .run(),
    );
    final read = _right(await client.getUser(userId: ownId).run());
    final updated = _right(
      await client
          .updateUser(
            userId: ownId,
            payload: const UserUpdatePayload(age: Option.of(31)),
          )
          .run(),
    );
    final deleted = await client.deleteUser(userId: ownId).run();
    final again = _left(await client.deleteUser(userId: ownId).run());

    expect(created.id, ownId);
    expect(created.gender, const KnownValue(gender));
    expect(created.email, const Option.of('live@example.com'));
    expect(created.phoneNumber, const Option<String>.none());
    expect(created.social, ['https://example.com/live']);
    expect(duplicate, isA<CreateUserAlreadyExists>());
    expect(read, created);
    expect(updated.age, 31);
    expect(deleted, const Right<DeleteUserException, Unit>(unit));
    expect(again, isA<DeleteUserNotFound>());
  });
}
