// Locale, avatars and presences on the test server over dart_appwrite, as a
// function would use them.
//
// Skipped unless APPWRITE_API_KEY is set. The test creates a user
// `frl660_<random>` with a presence, and deletes both at the end.
@Timeout(Duration(minutes: 2))
library;

import 'dart:io';
import 'dart:math';

import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

final String _endpoint =
    Platform.environment['APPWRITE_ENDPOINT'] ??
    'https://appwrite.egortabula.dev/v1';
final String _project =
    Platform.environment['APPWRITE_PROJECT'] ?? 'testproject';
final String? _key = Platform.environment['APPWRITE_API_KEY'];

final String _suffix = Random().nextInt(1 << 32).toRadixString(36);
final String _user = 'frl660_$_suffix';

/// The value of [task], or a failed test with its failure.
Future<T> _value<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).getOrElse((failure) => fail('$failure'));

/// The failure of [task], or a failed test with its value.
Future<E> _failure<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).fold((failure) => failure, (value) => fail('$value'));

/// Whether [bytes] begin as a PNG does.
bool _isPng(List<int> bytes) =>
    bytes.length > 8 &&
    bytes[0] == 0x89 &&
    bytes[1] == 0x50 &&
    bytes[2] == 0x4E &&
    bytes[3] == 0x47;

void main() {
  late Client client;
  late Users users;
  late ProjectPresences presences;
  var userMade = false;
  late PresenceId presence;

  setUpAll(() async {
    if (_key == null) return;
    client = AppwriteServer.connect(
      endpoint: _endpoint,
      project: _project,
      apiKey: _key!,
    ).client;
    users = Users(client);
    presences = ProjectPresences(presences: Presences(client));
    await users.create(
      userId: _user,
      email: 'frl660-$_suffix@example.com',
      name: 'Anna Petrova',
    );
    userMade = true;
  });

  tearDownAll(() async {
    if (userMade) await users.delete(userId: _user);
  });

  group('live', skip: _key == null ? 'APPWRITE_API_KEY is not set' : null, () {
    test('reads the locale in the language of the client', () async {
      // Arrange
      final locale = LocaleClient(
        locale: Locale(
          Client()
              .setEndpoint(_endpoint)
              .setProject(_project)
              .setKey(_key!)
              .setLocale('ru'),
        ),
      );

      // Act
      final countries = await _value(locale.getCountries());
      final codes = await _value(locale.getPhoneCodes());
      final currencies = await _value(locale.getCurrencies());
      final here = await _value(locale.detect());

      // Assert
      expect(
        countries.where((country) => country.code == const CountryCode('DE')),
        [const LocaleCountry(code: CountryCode('DE'), name: 'Германия')],
      );
      expect(codes.map((code) => code.code), contains('+7'));
      expect(currencies.map((currency) => currency.code), contains('EUR'));
      expect(here.ip, isNotEmpty);
    });

    test('reads images and the photo of a user', () async {
      // Arrange
      final avatars = AvatarsClient(avatars: Avatars(client));
      final flag = FlagImage.of(
        const CountryCode('DE'),
        width: const Some(40),
        height: const Some(0),
      ).getOrElse(() => fail('no flag for DE'));

      // Act
      final flagBytes = await _value(avatars.get(flag));
      final browser = await _value(
        avatars.get(const BrowserImage(Browser.googleChrome)),
      );
      final photo = await _value(
        avatars.getUserPhoto(userId: _user, photo: UserPhoto.square(64)),
      );
      final nobody = await _failure(
        avatars.getUserPhoto(userId: 'frl660_missing'),
      );
      final blank = await _failure(avatars.get(const InitialsImage('')));

      // Assert
      expect(_isPng(flagBytes), isTrue);
      expect(_isPng(browser), isTrue);
      expect(_isPng(photo), isTrue);
      expect(nobody, isA<GetUserPhotoNotFound>());
      expect(blank, isA<GetAvatarRejected>());
    });

    test('sets the presence of a user; a second write keeps its id; a user '
        'that is not there is not found', () async {
      // Act
      final first = await _value(
        presences.set(
          userId: _user,
          status: 'online',
          metadata: {'call': 'c1'},
          permissions: const Some(['read("users")']),
        ),
      );
      presence = first.id;
      final second = await _value(
        presences.set(
          userId: _user,
          status: 'away',
          lifetime: const Some(Duration(minutes: 2)),
        ),
      );
      final missing = await _failure(
        presences.set(userId: 'frl660_missing', status: 'x'),
      );

      // Assert
      expect(first.userId, _user);
      expect(first.source, PresenceSource.rest);
      expect(first.metadata, {'call': 'c1'});
      expect(first.permissions, ['read("users")']);
      expect(second.id, first.id);
      expect(second.status, 'away');
      expect(second.metadata, isEmpty);
      expect(
        second.expiresAt.difference(second.updatedAt).inSeconds,
        closeTo(120, 30),
      );
      expect(missing, isA<SetProjectPresenceNotFound>());
    });

    test('reads it by id, by user and in a page', () async {
      // Act
      final read = await _value(presences.get(presence));
      final ofUser = await _value(presences.getOf(_user));
      final page = await _value(
        presences.list(where: [PresenceFields.userId.equal(_user)]),
      );
      final nobody = await _value(presences.getOf('frl660_missing'));

      // Assert
      expect(read.status, 'away');
      expect(ofUser.map((presence) => presence.id), Some(presence));
      expect(page.items.map((presence) => presence.userId), [_user]);
      expect(page.total, const Some(1));
      expect(nobody, const None());
    });

    test('changes only what is given', () async {
      // Act
      final changed = await _value(
        presences.update(
          presence,
          userId: _user,
          status: const Some('busy'),
          metadata: const Some({'call': 'c2'}),
        ),
      );
      final otherUser = await _failure(
        presences.update(
          presence,
          userId: 'frl660_missing',
          status: const Some('x'),
        ),
      );

      // Assert
      expect(changed.status, 'busy');
      expect(changed.metadata, {'call': 'c2'});
      // The write before gave none: the server gave the user's own.
      expect(changed.permissions, contains('read("user:$_user")'));
      expect(otherUser, isA<UpdateProjectPresenceNotFound>());
    });

    test('removes it; then it is not found', () async {
      // Act
      await _value(presences.delete(presence));
      final read = await _failure(presences.get(presence));
      final again = await _failure(presences.delete(presence));
      final ofUser = await _value(presences.getOf(_user));

      // Assert
      expect(read, isA<GetProjectPresenceNotFound>());
      expect(again, isA<DeleteProjectPresenceNotFound>());
      expect(ofUser, const None());
    });
  });
}
