import 'dart:typed_data';

import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart';
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

const _at = '2026-12-10T10:00:00.000+00:00';

Map<String, dynamic> _presence({String status = 'online'}) => {
  r'$id': 'p1',
  r'$createdAt': _at,
  r'$updatedAt': _at,
  r'$permissions': ['read("user:u1")'],
  'userId': 'u1',
  'status': status,
  'source': 'rest',
  'expiresAt': '2026-12-10T10:15:00.000+00:00',
  'metadata': {'call': 'c1'},
};

/// Records each call by its name with its named arguments, and answers it
/// as the server would, or throws [error].
class _Fake {
  _Fake({this.error, this.listed = 1});

  final Object? error;
  final int listed;
  final calls = <String, Map<Symbol, Object?>>{};

  Object? answer(Invocation invocation) {
    final name = invocation.memberName.toString().split('"')[1];
    calls[name] = invocation.namedArguments;
    if (error case final error?) return Future<Never>.error(error);
    final status = invocation.namedArguments[#status] as String?;
    return switch (name) {
      'get' || 'upsert' || 'update' => Future.value(
        models.Presence.fromMap(_presence(status: status ?? 'online')),
      ),
      'list' => Future.value(
        models.PresenceList.fromMap({
          'total': listed,
          'presences': [for (var i = 0; i < listed; i++) _presence()],
        }),
      ),
      'delete' => Future<void>.value(),
      'getPhoto' || 'getFlag' => Future.value(Uint8List.fromList([1, 2])),
      'listCountries' => Future.value(
        models.CountryList.fromMap({
          'total': 1,
          'countries': [
            {'name': 'Германия', 'code': 'DE'},
          ],
        }),
      ),
      _ => throw UnimplementedError(name),
    };
  }
}

class _FakePresences implements Presences {
  _FakePresences(this.fake);

  final _Fake fake;

  @override
  Object? noSuchMethod(Invocation invocation) => fake.answer(invocation);
}

class _FakeAvatars implements Avatars {
  _FakeAvatars(this.fake);

  final _Fake fake;

  @override
  Client get client =>
      Client().setEndpoint('https://example.com/v1').setProject('demo');

  @override
  Object? noSuchMethod(Invocation invocation) => fake.answer(invocation);
}

class _FakeLocale implements Locale {
  _FakeLocale(this.fake);

  final _Fake fake;

  @override
  Client get client => Client().setLocale('ru');

  @override
  Object? noSuchMethod(Invocation invocation) => fake.answer(invocation);
}

void main() {
  group('ProjectPresences', () {
    test('sets the presence of a user with what is given', () async {
      // Arrange
      final fake = _Fake();

      // Act
      final set = await ProjectPresences(presences: _FakePresences(fake))
          .set(
            userId: 'u1',
            status: 'online',
            metadata: {'call': 'c1'},
            lifetime: const Some(Duration(minutes: 5)),
            permissions: const Some(['read("users")']),
          )
          .run();

      // Assert
      final call = fake.calls['upsert']!;
      expect(call[#userId], 'u1');
      expect(call[#status], 'online');
      expect(call[#metadata], {'call': 'c1'});
      expect(call[#permissions], ['read("users")']);
      expect(call[#expiresAt], isA<String>());
      final presence = set.getOrElse((failure) => fail('$failure'));
      expect(presence.id, const PresenceId('p1'));
      expect(presence.source, PresenceSource.rest);
      expect(presence.metadata, {'call': 'c1'});
    });

    test('a status or a lifetime the server refuses is told before it is '
        'sent', () async {
      // Arrange
      final fake = _Fake();
      final presences = ProjectPresences(presences: _FakePresences(fake));

      // Act
      final blank = await presences.set(userId: 'u1', status: '').run();
      final long = await presences
          .update(
            const PresenceId('p1'),
            userId: 'u1',
            lifetime: const Some(Duration(days: 31)),
          )
          .run();

      // Assert
      expect(blank.getLeft().toNullable(), isA<SetProjectPresenceRejected>());
      expect(long.getLeft().toNullable(), isA<UpdateProjectPresenceRejected>());
      expect(fake.calls, isEmpty);
    });

    test('an update sends only what is given', () async {
      // Arrange
      final fake = _Fake();

      // Act
      await ProjectPresences(presences: _FakePresences(fake))
          .update(
            const PresenceId('p1'),
            userId: 'u1',
            status: const Some('busy'),
          )
          .run();

      // Assert
      final call = fake.calls['update']!;
      expect(call[#presenceId], 'p1');
      expect(call[#status], 'busy');
      expect(call[#metadata], isNull);
      expect(call[#expiresAt], isNull);
    });

    test('the presence of a user is found by a filter, or is none', () async {
      // Arrange
      final found = _Fake();
      final none = _Fake(listed: 0);

      // Act
      final some = await ProjectPresences(
        presences: _FakePresences(found),
      ).getOf('u1').run();
      final nothing = await ProjectPresences(
        presences: _FakePresences(none),
      ).getOf('u1').run();

      // Assert
      expect(
        some.getOrElse((failure) => fail('$failure')).map((p) => p.userId),
        const Some('u1'),
      );
      expect(nothing.getOrElse((failure) => fail('$failure')), const None());
      expect(
        (found.calls['list']![#queries]! as List).first,
        contains('"userId"'),
      );
    });

    test('the failures of presences are told apart', () async {
      // Arrange
      ProjectPresences presences(String type, int code) => ProjectPresences(
        presences: _FakePresences(
          _Fake(error: AppwriteException('', code, type)),
        ),
      );

      // Act
      final missing = await presences(
        'presence_not_found',
        404,
      ).get(const PresenceId('p')).run();
      final noUser = await presences(
        'user_not_found',
        404,
      ).set(userId: 'u9', status: 'x').run();
      final gone = await presences(
        'presence_not_found',
        404,
      ).delete(const PresenceId('p')).run();
      final scope = await presences(
        'general_unauthorized_scope',
        401,
      ).list().run();

      // Assert
      expect(missing.getLeft().toNullable(), isA<GetProjectPresenceNotFound>());
      expect(noUser.getLeft().toNullable(), isA<SetProjectPresenceNotFound>());
      expect(gone.getLeft().toNullable(), isA<DeleteProjectPresenceNotFound>());
      expect(
        scope.getLeft().toNullable(),
        isA<ListProjectPresencesForbidden>(),
      );
    });
  });

  group('AvatarsClient', () {
    test('reads the photo of a user and links to it', () async {
      // Arrange
      final fake = _Fake();
      final avatars = AvatarsClient(avatars: _FakeAvatars(fake));

      // Act
      final bytes = await avatars
          .getUserPhoto(userId: 'u1', photo: UserPhoto.square(64))
          .run();
      final url = avatars.userPhotoUrl(userId: 'u1');

      // Assert
      expect(bytes.getOrElse((failure) => fail('$failure')), [1, 2]);
      expect(fake.calls['getPhoto']![#userId], 'u1');
      expect(fake.calls['getPhoto']![#width], 64);
      expect(
        '$url',
        'https://example.com/v1/avatars/photo?project=demo&userId=u1',
      );
    });

    test('a flag is a flag of the SDK', () async {
      // Arrange
      final fake = _Fake();

      final flag = FlagImage.of(
        const CountryCode('DE'),
      ).getOrElse(() => fail('no flag for DE'));

      // Act
      await AvatarsClient(avatars: _FakeAvatars(fake)).get(flag).run();

      // Assert
      expect(fake.calls['getFlag']![#code], Flag.germany);
    });
  });

  group('LocaleClient', () {
    test('reads the countries once for each language', () async {
      // Arrange
      final fake = _Fake();
      final locale = LocaleClient(locale: _FakeLocale(fake));

      // Act
      final first = await locale.getCountries().run();
      fake.calls.clear();
      await locale.getCountries().run();

      // Assert
      expect(first.getOrElse((failure) => fail('$failure')), [
        const LocaleCountry(code: CountryCode('DE'), name: 'Германия'),
      ]);
      expect(fake.calls, isEmpty);
    });
  });
}
