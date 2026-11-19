import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

class _MockAccount extends Mock implements Account {}

class _BrokenStore implements AuthStore {
  @override
  Future<Option<String>> read() => throw StateError('disk');

  @override
  Future<void> write(String account) => throw StateError('disk');

  @override
  Future<void> clear() => throw StateError('disk');
}

enum _Label { admin }

typedef _Prefs = ({String theme});

typedef _User = AuthAccount<String, _Prefs, _Label>;

const _registered = '2026-01-02T03:04:05.000+00:00';

models.User _user({String name = 'Ann', bool active = true}) =>
    models.User.fromMap({
      r'$id': 'u1',
      r'$createdAt': _registered,
      r'$updatedAt': _registered,
      'name': name,
      'registration': _registered,
      'status': active,
      'labels': ['admin', 'beta'],
      'passwordUpdate': _registered,
      'email': 'ann@example.com',
      'phone': '+1666',
      'emailVerification': true,
      'phoneVerification': false,
      'mfa': false,
      'prefs': {'theme': 'dark'},
      'targets': [
        {
          r'$id': 't1',
          r'$createdAt': _registered,
          r'$updatedAt': _registered,
          'name': '',
          'userId': 'u1',
          'providerType': 'email',
          'identifier': 'ann@example.com',
          'expired': false,
        },
        {
          r'$id': 't2',
          r'$createdAt': _registered,
          r'$updatedAt': _registered,
          'name': '',
          'userId': 'u1',
          'providerType': 'push',
          'identifier': 'device-token',
          'expired': false,
        },
      ],
      'accessedAt': _registered,
      'password': 'hash',
      'hash': 'argon2',
    });

/// Lets the listener that writes to the store run.
Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  late _MockAccount account;

  AccountAuth<String, _Prefs, _Label> authWith(AuthStore store) => AccountAuth(
    account: account,
    toId: (id) => id,
    toPrefs: (prefs) => (theme: prefs['theme'] as String),
    fromPrefs: (prefs) => {'theme': prefs.theme},
    toLabel: (label) => Option.fromNullable(
      _Label.values.where((known) => known.name == label).firstOrNull,
    ),
    store: Some(store),
  );

  setUp(() => account = _MockAccount());

  test('a confirmed account is kept with its targets, without what a '
      'client has no use for', () async {
    // Arrange
    final store = InMemoryAuthStore();
    final auth = authWith(store);
    when(() => account.get()).thenAnswer((_) async => _user());

    // Act
    await auth.restore().run();
    await _settle();

    // Assert
    final kept = jsonDecode(store.kept.toNullable()!) as Map<String, dynamic>;
    expect(kept[r'$id'], 'u1');
    expect(kept['prefs'], {'theme': 'dark'});
    expect(kept['labels'], ['admin', 'beta']);
    expect(kept['password'], isNull);
    expect(kept['hash'], isNull);
    // The targets are kept whole, the token of a device among them: the
    // account read back lists what the one from the server does.
    expect(kept['targets'], [
      containsPair('identifier', 'ann@example.com'),
      containsPair('identifier', 'device-token'),
    ]);
    expect(
      auth.state.value,
      isA<SignedIn<_User>>().having(
        (it) => it.isConfirmed,
        'isConfirmed',
        isTrue,
      ),
    );
  });

  test('the next launch shows the kept account first, not confirmed, then '
      'the answer of the server', () async {
    // Arrange
    final store = InMemoryAuthStore();
    final first = authWith(store);
    when(() => account.get()).thenAnswer((_) async => _user());
    await first.restore().run();
    await _settle();
    final next = authWith(store);
    final seen = <String>[];
    next.state.listen(
      (state) => seen.add(switch (state) {
        AuthUnknown() => 'unknown',
        SignedOut() => 'out',
        MfaRequired() => 'mfa',
        SignedIn(:final user, :final isConfirmed) =>
          '${user.name.toNullable()} ${isConfirmed ? 'confirmed' : 'kept'}',
      }),
    );
    when(() => account.get()).thenAnswer((_) async => _user(name: 'Ann Lee'));

    // Act
    final restored = await next.restore().run();
    await _settle();

    // Assert
    expect(seen, ['unknown', 'Ann kept', 'Ann Lee confirmed']);
    expect(restored.toNullable()?.toNullable()?.name, const Some('Ann Lee'));
    final shown = (next.state.value as SignedIn<_User>).user;
    expect(shown.labels, {_Label.admin});
    expect(shown.unknownLabels, {'beta'});
    expect(shown.prefs, (theme: 'dark'));
    expect(shown.emailTargets.single.id, const TargetId('t1'));
    expect(shown.pushTargets.single.token, 'device-token');
    expect(
      jsonDecode(store.kept.toNullable()!),
      containsPair('name', 'Ann Lee'),
    );
  });

  test('without a connection the kept account stays, not confirmed, and '
      'the failure is returned', () async {
    // Arrange
    final store = InMemoryAuthStore();
    when(() => account.get()).thenAnswer((_) async => _user());
    await authWith(store).restore().run();
    await _settle();
    final offline = authWith(store);
    when(() => account.get()).thenThrow(Exception('offline'));

    // Act
    final result = await offline.restore().run();

    // Assert
    expect(result.getLeft().toNullable(), isA<GetAuthUserUnexpected>());
    expect(
      offline.state.value,
      isA<SignedIn<_User>>().having(
        (it) => it.isConfirmed,
        'isConfirmed',
        isFalse,
      ),
    );
    expect(store.kept.isSome(), isTrue);
  });

  test('a server that says nobody is signed in clears what is kept', () async {
    // Arrange
    final store = InMemoryAuthStore();
    when(() => account.get()).thenAnswer((_) async => _user());
    await authWith(store).restore().run();
    await _settle();
    final next = authWith(store);
    when(
      () => account.get(),
    ).thenThrow(AppwriteException('no', 401, 'general_unauthorized_scope'));

    // Act
    await next.restore().run();
    await _settle();

    // Assert
    expect(next.state.value, isA<SignedOut<_User>>());
    expect(store.kept, const Option<String>.none());
  });

  test('a kept account that turns out to be blocked is signed out', () async {
    // Arrange
    final store = InMemoryAuthStore();
    when(() => account.get()).thenAnswer((_) async => _user());
    await authWith(store).restore().run();
    await _settle();
    final next = authWith(store);
    when(
      () => account.get(),
    ).thenThrow(AppwriteException('no', 401, 'user_blocked'));

    // Act
    final result = await next.restore().run();
    await _settle();

    // Assert
    expect(result.getLeft().toNullable(), isA<GetAuthUserBlocked>());
    expect(next.state.value, isA<SignedOut<_User>>());
    expect(store.kept, const Option<String>.none());
  });

  test('signing out clears what is kept, a change of the account rewrites '
      'it', () async {
    // Arrange
    final store = InMemoryAuthStore();
    final auth = authWith(store);
    when(() => account.get()).thenAnswer((_) async => _user());
    await auth.restore().run();
    when(
      () => account.updateName(name: 'Renamed'),
    ).thenAnswer((_) async => _user(name: 'Renamed'));
    when(
      () => account.deleteSession(sessionId: 'current'),
    ).thenAnswer((_) async => '');

    // Act
    await auth.updateName(name: 'Renamed').run();
    await _settle();
    final afterRename = store.kept;
    await auth.signOut().run();
    await _settle();

    // Assert
    expect(
      jsonDecode(afterRename.toNullable()!),
      containsPair('name', 'Renamed'),
    );
    expect(store.kept, const Option<String>.none());
  });

  test('what cannot be read in the store is ignored', () async {
    for (final kept in ['not json', '{"name": 1}', '[]']) {
      // Arrange
      final auth = authWith(InMemoryAuthStore(Some(kept)));
      when(() => account.get()).thenThrow(Exception('offline'));

      // Act
      await auth.restore().run();

      // Assert
      expect(auth.state.value, isA<AuthUnknown<_User>>(), reason: kept);
    }
  });

  test('a broken store costs the kept account and nothing else', () async {
    // Arrange
    final auth = authWith(_BrokenStore());
    when(() => account.get()).thenAnswer((_) async => _user());

    // Act
    final result = await auth.restore().run();
    await _settle();

    // Assert
    expect(result.isRight(), isTrue);
    expect(auth.state.value, isA<SignedIn<_User>>());
  });

  test('the kept account is shown only when nothing is known yet', () async {
    // Arrange
    final store = InMemoryAuthStore();
    final auth = authWith(store);
    when(() => account.get()).thenAnswer((_) async => _user());
    await auth.restore().run();
    await _settle();
    final seen = <bool>[];
    auth.state.listen((state) {
      if (state case SignedIn(:final isConfirmed)) seen.add(isConfirmed);
    });

    // Act
    await auth.restore().run();
    await _settle();

    // Assert
    expect(seen, everyElement(isTrue));
  });

  test('closing stops keeping', () async {
    // Arrange
    final store = InMemoryAuthStore();
    final auth = authWith(store);

    // Act
    await auth.close();

    // Assert
    expect(store.kept, const Option<String>.none());
  });
}
