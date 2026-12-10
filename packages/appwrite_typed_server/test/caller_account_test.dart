import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

extension type const _UserId(String value) implements Object {}

enum _Label { admin }

final class _Prefs {
  const _Prefs(this.theme);

  factory _Prefs.fromMap(Map<String, dynamic> map) =>
      _Prefs(map['theme'] as String? ?? 'light');

  final String theme;

  Map<String, dynamic> toMap() => {'theme': theme};
}

/// A user as the server describes it.
Map<String, dynamic> _user({
  String id = 'u1',
  List<String> labels = const [],
  Map<String, dynamic> prefs = const {},
  bool status = true,
}) => {
  r'$id': id,
  r'$createdAt': '2026-12-09T00:00:00.000+00:00',
  r'$updatedAt': '2026-12-09T00:00:00.000+00:00',
  'name': 'Ann',
  'registration': '2026-12-09T00:00:00.000+00:00',
  'status': status,
  'labels': labels,
  'passwordUpdate': '',
  'email': 'ann@example.com',
  'phone': '',
  'emailVerification': false,
  'phoneVerification': false,
  'mfa': false,
  'prefs': prefs,
  'targets': [
    {
      r'$id': 't1',
      r'$createdAt': '2026-12-09T00:00:00.000+00:00',
      r'$updatedAt': '2026-12-09T00:00:00.000+00:00',
      'name': '',
      'userId': id,
      'providerType': 'email',
      'identifier': 'ann@example.com',
      'expired': false,
    },
  ],
  'accessedAt': '',
};

/// A session of [userId] in Chrome, as the server describes it.
Map<String, dynamic> _session(String userId) => {
  r'$id': 'sess1',
  r'$createdAt': '2026-12-09T00:00:00.000+00:00',
  r'$updatedAt': '2026-12-09T00:00:00.000+00:00',
  'userId': userId,
  'userName': 'Ann',
  'expire': '2027-12-09T00:00:00.000+00:00',
  'provider': 'server',
  'providerUid': '',
  'providerAccessToken': '',
  'providerAccessTokenExpiry': '',
  'providerRefreshToken': '',
  'ip': '127.0.0.1',
  'osCode': '',
  'osName': '',
  'osVersion': '',
  'clientType': 'browser',
  'clientCode': 'CH',
  'clientName': 'Chrome',
  'clientVersion': '',
  'clientEngine': '',
  'clientEngineVersion': '',
  'deviceName': '',
  'deviceBrand': '',
  'deviceModel': '',
  'countryCode': '--',
  'countryName': '',
  'current': false,
  'factors': ['server'],
  'secret': '',
  'mfaUpdatedAt': '',
};

/// The Account service of dart_appwrite as the caller with [stored] sees
/// it, with the calls written down. [error], when set, is what every call
/// throws.
class _FakeAccount implements Account {
  _FakeAccount({required this.stored});

  Map<String, dynamic> stored;
  final calls = <String>[];
  AppwriteException? error;

  Future<T> _answer<T>(String call, T Function() answer) async {
    calls.add(call);
    if (error case final error?) throw error;
    return answer();
  }

  models.User _change(Map<String, dynamic> change) =>
      models.User.fromMap(stored = {...stored, ...change});

  @override
  Future<models.User> get() =>
      _answer('get', () => models.User.fromMap(stored));

  @override
  Future<models.User> updateName({required String name}) =>
      _answer('name $name', () => _change({'name': name}));

  @override
  Future<models.User> updateEmail({
    required String email,
    required String password,
  }) => _answer('email $email $password', () => _change({'email': email}));

  @override
  Future<models.User> updatePassword({
    required String password,
    String? oldPassword,
  }) => _answer('password $password $oldPassword', () => _change({}));

  @override
  Future<models.User> updatePrefs({required Map<dynamic, dynamic> prefs}) =>
      _answer('prefs $prefs', () => _change({'prefs': prefs}));

  @override
  Future<models.User> updateMFA({required bool mfa}) =>
      _answer('mfa $mfa', () => _change({'mfa': mfa}));

  @override
  Future<models.User> updateStatus() =>
      _answer('status', () => _change({'status': false}));

  @override
  Future<models.SessionList> listSessions({bool? total}) => _answer(
    'sessions',
    () => models.SessionList.fromMap({
      'total': 1,
      'sessions': [_session(stored[r'$id'] as String)],
    }),
  );

  @override
  Future<models.Session> getSession({required String sessionId}) => _answer(
    'session $sessionId',
    () => models.Session.fromMap(_session(stored[r'$id'] as String)),
  );

  @override
  Future<void> deleteSession({required String sessionId}) =>
      _answer('end $sessionId', () {});

  @override
  Future<void> deleteSessions({bool? current}) =>
      _answer(current == false ? 'end others' : 'end all', () {});

  @override
  Future<void> deleteIdentity({required String identityId}) =>
      _answer('identity $identityId', () {});

  @override
  Future<models.MfaFactors> listMFAFactors() => _answer(
    'factors',
    () => models.MfaFactors.fromMap({
      'totp': true,
      'phone': false,
      'email': true,
      'recoveryCode': false,
    }),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

CallerAccount<_UserId, _Prefs, _Label> _caller(_FakeAccount account) =>
    CallerAccount(
      account: account,
      reader: AccountReader(
        toId: _UserId.new,
        toPrefs: _Prefs.fromMap,
        toLabel: (label) => Option.fromNullable(
          _Label.values.where((known) => known.name == label).firstOrNull,
        ),
      ),
      fromPrefs: (prefs) => prefs.toMap(),
    );

Future<T> _value<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).getOrElse((failure) => fail('$failure'));

Future<E> _failure<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).match((failure) => failure, (value) => fail('$value'));

AppwriteException _error(int code, String type) =>
    AppwriteException('', code, type, '{}');

void main() {
  group('the account of the caller', () {
    test('is read with the types of the spec', () async {
      // Arrange
      final account = _FakeAccount(
        stored: _user(labels: ['admin', 'beta'], prefs: {'theme': 'dark'}),
      );

      // Act
      final read = await _value(_caller(account).get());

      // Assert
      expect(read.id, const _UserId('u1'));
      expect(read.labels, {_Label.admin});
      expect(read.unknownLabels, {'beta'});
      expect(read.prefs.theme, 'dark');
    });

    test('is changed as the caller, and the account comes back', () async {
      // Arrange
      final account = _FakeAccount(stored: _user());
      final caller = _caller(account);

      // Act
      final named = await _value(caller.updateName('Bo'));
      await _value(caller.updateEmail(email: 'bo@example.com', password: 'pw'));
      await _value(
        caller.updatePassword(password: 'new', oldPassword: const Some('old')),
      );
      final prefs = await _value(caller.updatePrefs(const _Prefs('dark')));
      final mfa = await _value(caller.enableMfa());
      await _value(caller.deactivate());

      // Assert
      expect(named.name, const Some('Bo'));
      expect(prefs.prefs.theme, 'dark');
      expect(mfa.hasMfa, isTrue);
      expect(account.calls, [
        'name Bo',
        'email bo@example.com pw',
        'password new old',
        'prefs {theme: dark}',
        'mfa true',
        'status',
      ]);
    });

    test('reads and ends its sessions, the current one unless an id is '
        'given', () async {
      // Arrange
      final account = _FakeAccount(stored: _user());
      final caller = _caller(account);

      // Act
      final sessions = await _value(caller.sessions());
      await _value(caller.session());
      await _value(caller.session(id: const Some(SessionId('s2'))));
      await _value(caller.endSession());
      await _value(caller.endSession(id: const Some(SessionId('s2'))));
      await _value(caller.endOtherSessions());
      await _value(caller.endAllSessions());
      await _value(caller.removeIdentity(const IdentityId('i1')));
      final factors = await _value(caller.mfaFactors());

      // Assert
      expect(sessions.single.userId, const _UserId('u1'));
      expect(factors, {MfaFactor.totp, MfaFactor.email});
      expect(account.calls, [
        'sessions',
        'session current',
        'session s2',
        'end current',
        'end s2',
        'end others',
        'end all',
        'identity i1',
        'factors',
      ]);
    });

    test('tells why a read fails', () async {
      // Arrange
      final account = _FakeAccount(stored: _user());
      final caller = _caller(account);
      Future<GetCallerException> failing(AppwriteException error) {
        account.error = error;
        return _failure(caller.get());
      }

      // Act and assert
      expect(
        await failing(_error(401, 'general_unauthorized_scope')),
        isA<GetCallerNotSignedIn>(),
      );
      expect(
        await failing(_error(401, 'user_jwt_invalid')),
        isA<GetCallerNotSignedIn>(),
      );
      expect(
        await failing(_error(403, 'user_blocked')),
        isA<GetCallerBlocked>(),
      );
      expect(
        await failing(_error(401, 'user_more_factors_required')),
        isA<GetCallerMfaRequired>(),
      );
      expect(
        await failing(_error(404, 'user_session_not_found')),
        isA<GetCallerNotFound>(),
      );
      expect(
        await failing(_error(429, 'general_rate_limit_exceeded')),
        isA<GetCallerRateLimited>(),
      );
      expect(
        await failing(_error(500, 'general_unknown')),
        isA<GetCallerServerError>(),
      );
    });

    test('tells why a change fails', () async {
      // Arrange
      final account = _FakeAccount(stored: _user());
      final caller = _caller(account);
      Future<UpdateCallerException> failing(AppwriteException error) {
        account.error = error;
        return _failure(
          caller.updateEmail(email: 'x@example.com', password: 'p'),
        );
      }

      // Act and assert
      expect(
        await failing(_error(401, 'user_invalid_credentials')),
        isA<UpdateCallerWrongPassword>(),
      );
      expect(
        await failing(_error(409, 'user_target_already_exists')),
        isA<UpdateCallerAlreadyExists>(),
      );
      expect(
        await failing(_error(400, 'password_recently_used')),
        isA<UpdateCallerPasswordRejected>().having(
          (failure) => failure.reason,
          'reason',
          PasswordRejection.recentlyUsed,
        ),
      );
      expect(
        await failing(_error(400, 'general_argument_invalid')),
        isA<UpdateCallerRejected>(),
      );
      expect(
        await failing(_error(401, 'user_jwt_invalid')),
        isA<UpdateCallerNotSignedIn>(),
      );
      expect(
        await failing(_error(403, 'user_blocked')),
        isA<UpdateCallerBlocked>(),
      );
    });

    test('preferences that do not decode are a malformed answer', () async {
      // Arrange
      final account = _FakeAccount(stored: _user(prefs: {'theme': 3}));

      // Act
      final failure = await _failure(_caller(account).get());

      // Assert
      expect(failure, isA<GetCallerMalformed>());
    });
  });
}
