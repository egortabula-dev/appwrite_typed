import 'dart:convert';

import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart';
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

extension type const _UserId(String value) implements Object {}

enum _Label { admin, editor }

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

/// A JWT the server would make for [userId] in [sessionId].
String _jwt(String userId, String sessionId) {
  String part(Map<String, dynamic> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  return '${part({'alg': 'HS256'})}.'
      '${part({'userId': userId, 'sessionId': sessionId, 'exp': 1796774400})}'
      '.sig';
}

/// The Users service of dart_appwrite over [stored], with the calls
/// written down.
class _FakeUsers implements Users {
  _FakeUsers({required this.stored});

  Map<String, dynamic> stored;
  final calls = <String>[];

  Future<T> _answer<T>(String call, T Function() answer) async {
    calls.add(call);
    return answer();
  }

  @override
  Future<models.User> get({required String userId}) =>
      _answer('get $userId', () => models.User.fromMap(stored));

  @override
  Future<models.UserList> list({
    List<String>? queries,
    String? search,
    bool? total,
  }) {
    lastQueries = queries ?? const [];
    return _answer(
      'list ${lastQueries.length} $search $total',
      () => models.UserList.fromMap({
        'total': 2,
        'users': [stored, _user(id: 'u2')],
      }),
    );
  }

  /// The identities a search for them gives, and the queries it was asked.
  List<String> identityOwners = const [];
  List<String> lastQueries = const [];

  @override
  Future<models.IdentityList> listIdentities({
    List<String>? queries,
    String? search,
    bool? total,
  }) {
    lastQueries = queries ?? const [];
    return _answer(
      'listIdentities',
      () => models.IdentityList.fromMap({
        'total': identityOwners.length,
        'identities': [
          for (final owner in identityOwners)
            {
              r'$id': 'i1',
              r'$createdAt': '2026-12-09T00:00:00.000+00:00',
              r'$updatedAt': '2026-12-09T00:00:00.000+00:00',
              'userId': owner,
              'provider': 'google',
              'providerUid': '42',
              'providerEmail': '',
              'providerAccessToken': '',
              'providerAccessTokenExpiry': '',
              'providerRefreshToken': '',
            },
        ],
      }),
    );
  }

  @override
  Future<models.User> updateLabels({
    required String userId,
    required List<String> labels,
  }) => _answer('labels $userId ${labels.join(',')}', () {
    stored = {...stored, 'labels': labels};
    return models.User.fromMap(stored);
  });

  @override
  Future<models.Preferences> getPrefs({required String userId}) => _answer(
    'getPrefs $userId',
    () => models.Preferences.fromMap(
      Map<String, dynamic>.from(stored['prefs'] as Map),
    ),
  );

  @override
  Future<models.Preferences> updatePrefs({
    required String userId,
    required Map<dynamic, dynamic> prefs,
  }) => _answer('updatePrefs $userId $prefs', () {
    stored = {...stored, 'prefs': prefs};
    return models.Preferences.fromMap(Map<String, dynamic>.from(prefs));
  });

  @override
  Future<models.User> updateStatus({
    required String userId,
    required bool status,
  }) => _answer('status $userId $status', () {
    stored = {...stored, 'status': status};
    return models.User.fromMap(stored);
  });

  @override
  Future<models.SessionList> listSessions({
    required String userId,
    bool? total,
  }) => _answer(
    'listSessions $userId',
    () => models.SessionList.fromMap({
      'total': 1,
      'sessions': [_session(userId)],
    }),
  );

  @override
  Future<models.Session> createSession({required String userId}) => _answer(
    'createSession $userId',
    () => models.Session.fromMap({..._session(userId), 'secret': 's3cret'}),
  );

  @override
  Future<models.Token> createToken({
    required String userId,
    int? length,
    int? expire,
  }) => _answer(
    'createToken $userId $length $expire',
    () => models.Token.fromMap({
      r'$id': 'tok',
      r'$createdAt': '2026-12-09T00:00:00.000+00:00',
      'userId': userId,
      'secret': '123456',
      'expire': '2026-12-09T00:15:00.000+00:00',
      'phrase': '',
    }),
  );

  @override
  Future<models.Jwt> createJWT({
    required String userId,
    String? sessionId,
    int? duration,
  }) => _answer(
    'createJWT $userId $sessionId $duration',
    () => models.Jwt.fromMap({'jwt': _jwt(userId, sessionId ?? 'recent')}),
  );

  @override
  Future<models.User> updateImpersonator({
    required String userId,
    required bool impersonator,
  }) => _answer('impersonator $userId $impersonator', () {
    stored = {...stored, 'impersonator': impersonator};
    return models.User.fromMap(stored);
  });

  @override
  Future<models.MfaFactors> listMFAFactors({required String userId}) => _answer(
    'factors $userId',
    () => models.MfaFactors.fromMap({
      'totp': true,
      'phone': false,
      'email': true,
      'recoveryCode': false,
      'custom': false,
    }),
  );

  @override
  Future<models.MembershipList> listMemberships({
    required String userId,
    List<String>? queries,
    String? search,
    bool? total,
  }) => _answer(
    'memberships $userId',
    () => models.MembershipList.fromMap({
      'total': 1,
      'memberships': [
        {
          r'$id': 'm1',
          r'$createdAt': '2026-12-09T00:00:00.000+00:00',
          r'$updatedAt': '2026-12-09T00:00:00.000+00:00',
          'userId': userId,
          'userName': 'Ann',
          'userEmail': 'ann@example.com',
          'userPhone': '',
          'teamId': 't1',
          'teamName': 'Team',
          'invited': '2026-12-09T00:00:00.000+00:00',
          'joined': '',
          'confirm': false,
          'mfa': false,
          'userAccessedAt': '',
          'roles': ['owner', 'agent'],
        },
      ],
    }),
  );

  @override
  Future<models.Target> createTarget({
    required String userId,
    required String targetId,
    required MessagingProviderType providerType,
    required String identifier,
    String? providerId,
    String? name,
  }) => _answer(
    'createTarget $userId ${providerType.value} $identifier $providerId',
    () => models.Target.fromMap({
      r'$id': targetId,
      r'$createdAt': '2026-12-09T00:00:00.000+00:00',
      r'$updatedAt': '2026-12-09T00:00:00.000+00:00',
      'name': name ?? '',
      'userId': userId,
      'providerType': providerType.value,
      'identifier': identifier,
      'expired': false,
    }),
  );

  models.User _imported(String call, String userId) {
    calls.add(call);
    stored = {...stored, r'$id': userId};
    return models.User.fromMap(stored);
  }

  @override
  Future<models.User> createArgon2User({
    required String userId,
    required String email,
    required String password,
    String? name,
  }) async => _imported('argon2 $userId $email $password $name', userId);

  @override
  Future<models.User> createBcryptUser({
    required String userId,
    required String email,
    required String password,
    String? name,
  }) async => _imported('bcrypt $userId $email $password $name', userId);

  @override
  Future<models.User> createMD5User({
    required String userId,
    required String email,
    required String password,
    String? name,
  }) async => _imported('md5 $userId $email $password $name', userId);

  @override
  Future<models.User> createPHPassUser({
    required String userId,
    required String email,
    required String password,
    String? name,
  }) async => _imported('phpass $userId $email $password $name', userId);

  @override
  Future<models.User> createScryptUser({
    required String userId,
    required String email,
    required String password,
    required String passwordSalt,
    required int passwordCpu,
    required int passwordMemory,
    required int passwordParallel,
    required int passwordLength,
    String? name,
  }) async => _imported(
    'scrypt $userId $password $passwordSalt $passwordCpu $passwordMemory '
    '$passwordParallel $passwordLength',
    userId,
  );

  @override
  Future<models.User> createScryptModifiedUser({
    required String userId,
    required String email,
    required String password,
    required String passwordSalt,
    required String passwordSaltSeparator,
    required String passwordSignerKey,
    String? name,
  }) async => _imported(
    'scryptModified $userId $password $passwordSalt $passwordSaltSeparator '
    '$passwordSignerKey',
    userId,
  );

  @override
  Future<models.User> createSHAUser({
    required String userId,
    required String email,
    required String password,
    PasswordHash? passwordVersion,
    String? name,
  }) async =>
      _imported('sha $userId $password ${passwordVersion?.value}', userId);

  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

ProjectUsers<_UserId, Map<String, dynamic>, _Label> _client(_FakeUsers users) =>
    ProjectUsers(
      users: users,
      reader: AccountReader(
        toId: _UserId.new,
        toPrefs: (prefs) => prefs,
        toLabel: (label) => Option.fromNullable(
          _Label.values.where((known) => known.name == label).firstOrNull,
        ),
      ),
      fromPrefs: (prefs) => prefs,
      labelOf: (label) => label.name,
    );

void main() {
  test('get reads the user into the account of the spec', () async {
    // Arrange
    final users = _FakeUsers(stored: _user(labels: ['admin', 'vip']));

    // Act
    final result = await _client(users).get(const _UserId('u1')).run();

    // Assert
    final account = result.getOrElse((failure) => fail('$failure'));
    expect(account.id, const _UserId('u1'));
    expect(account.labels, {_Label.admin});
    expect(account.unknownLabels, {'vip'});
    expect(account.emailTargets.single.email, 'ann@example.com');
  });

  test(
    'list gives the page with its total, and the cursor of a full one',
    () async {
      // Arrange
      final users = _FakeUsers(stored: _user());

      // Act
      final result = await _client(
        users,
      ).list(limit: const Some(2), search: const Some('ann')).run();

      // Assert
      final page = result.getOrElse((failure) => fail('$failure'));
      expect(page.items.map((account) => account.id), [
        const _UserId('u1'),
        const _UserId('u2'),
      ]);
      expect(page.total, const Some(2));
      expect(page.nextRowId, const Some('u2'));
      expect(users.calls, ['list 1 ann true']);
    },
  );

  test('list sends the filters and the sort orders', () async {
    final users = _FakeUsers(stored: _user());

    await _client(users)
        .list(
          where: [
            ProjectUserFields.email.equal('ann@example.com'),
            ProjectUserFields.isActive.equal(true),
            ProjectUserFields.labels.contains('premium'),
          ],
          orderBy: [ProjectUserFields.registeredAt.desc],
        )
        .run();

    expect(users.lastQueries, [
      Query.equal('email', 'ann@example.com'),
      Query.equal('status', true),
      Query.containsAny('labels', ['premium']),
      Query.orderDesc('registration'),
    ]);
  });

  test('byIdentity reads the user the provider account is linked to', () async {
    final users = _FakeUsers(stored: _user())..identityOwners = ['u1'];

    final user = await _client(
      users,
    ).byIdentity(provider: 'google', providerUid: '42').run();

    expect(user.toNullable()?.id, const _UserId('u1'));
    expect(users.calls, ['listIdentities', 'get u1']);
    expect(users.lastQueries, [
      Query.equal('provider', 'google'),
      Query.equal('providerUid', '42'),
      Query.limit(1),
    ]);
  });

  test('byIdentity is NotFound when nobody is linked to it', () async {
    final users = _FakeUsers(stored: _user());

    final result = await _client(
      users,
    ).byIdentity(provider: 'google', providerUid: '42').run();

    expect(result.getLeft().toNullable(), isA<GetProjectUserNotFound>());
    expect(users.calls, ['listIdentities']);
  });

  test('updateLabels keeps the labels the spec does not list', () async {
    // Arrange
    final users = _FakeUsers(stored: _user(labels: ['admin', 'vip']));

    // Act
    final result = await _client(users)
        .updateLabels(
          const _UserId('u1'),
          (labels) => {...labels, _Label.editor},
        )
        .run();

    // Assert
    expect(result.isRight(), isTrue);
    expect(users.calls.last, 'labels u1 admin,editor,vip');
  });

  test('updatePrefs writes only what changed and keeps the rest', () async {
    // Arrange
    final users = _FakeUsers(
      stored: _user(prefs: {'theme': 'dark', 'other': 1}),
    );

    // Act
    final result = await _client(users)
        .updatePrefs(
          const _UserId('u1'),
          (prefs) => {...prefs, 'theme': 'light'},
        )
        .run();

    // Assert
    expect(result.getOrElse((failure) => fail('$failure'))['theme'], 'light');
    expect(users.calls.last, 'updatePrefs u1 {theme: light, other: 1}');
  });

  test('updatePrefs sends nothing when nothing changed', () async {
    // Arrange
    final users = _FakeUsers(stored: _user(prefs: {'theme': 'dark'}));

    // Act
    await _client(
      users,
    ).updatePrefs(const _UserId('u1'), (prefs) => prefs).run();

    // Assert
    expect(users.calls, ['getPrefs u1']);
  });

  test('block and unblock set the status', () async {
    // Arrange
    final users = _FakeUsers(stored: _user());
    final client = _client(users);

    // Act
    final blocked = await client.block(const _UserId('u1')).run();
    final unblocked = await client.unblock(const _UserId('u1')).run();

    // Assert
    expect(
      blocked.map((account) => account.isActive),
      const Right<Object, bool>(false),
    );
    expect(
      unblocked.map((account) => account.isActive),
      const Right<Object, bool>(true),
    );
  });

  test('the times of the password and of the last visit are read when '
      'set', () async {
    // Arrange: an invited user who never set a password, and one who did.
    final invited = _FakeUsers(stored: _user());
    final member = _FakeUsers(
      stored: {
        ..._user(),
        'passwordUpdate': '2026-12-10T08:00:00.000+00:00',
        'accessedAt': '2026-12-11T09:30:00.000+00:00',
      },
    );

    // Act
    final none = await _client(invited).get(const _UserId('u1')).run();
    final some = await _client(member).get(const _UserId('u1')).run();

    // Assert
    final noPassword = none.getOrElse((failure) => fail('$failure'));
    expect(noPassword.passwordUpdatedAt, const Option<DateTime>.none());
    expect(noPassword.accessedAt, const Option<DateTime>.none());
    final withPassword = some.getOrElse((failure) => fail('$failure'));
    expect(withPassword.passwordUpdatedAt, Some(DateTime.utc(2026, 12, 10, 8)));
    expect(withPassword.accessedAt, Some(DateTime.utc(2026, 12, 11, 9, 30)));
  });

  test('a user that does not decode is malformed, not a crash', () async {
    // Arrange
    final users = _FakeUsers(stored: {..._user(), 'registration': 'never'});

    // Act
    final result = await _client(users).get(const _UserId('u1')).run();

    // Assert
    expect(result.getLeft().toNullable(), isA<GetProjectUserMalformed>());
  });

  group('the errors of dart_appwrite', () {
    test('of reading', () {
      for (final (error, matcher) in [
        (
          AppwriteException('No', 404, 'user_not_found'),
          isA<GetProjectUserNotFound>(),
        ),
        (
          AppwriteException('No', 401, 'general_unauthorized_scope'),
          isA<GetProjectUserForbidden>(),
        ),
        (AppwriteException('Slow', 429), isA<GetProjectUserRateLimited>()),
        (
          AppwriteException('Down', 503, '', ''),
          isA<GetProjectUserServerError>(),
        ),
        (
          AppwriteException('SocketException: Connection refused'),
          isA<GetProjectUserNoConnection>(),
        ),
        (StateError('bug'), isA<GetProjectUserUnexpected>()),
      ]) {
        expect(
          getProjectUserExceptionOf(error, StackTrace.current),
          matcher,
          reason: '$error',
        );
      }
    });

    test('of creating and changing', () {
      for (final (error, create, update) in [
        (
          AppwriteException('Taken', 409, 'user_already_exists'),
          isA<CreateProjectUserAlreadyExists>(),
          isA<UpdateProjectUserAlreadyExists>(),
        ),
        (
          AppwriteException('Taken', 409, 'user_email_already_exists'),
          isA<CreateProjectUserAlreadyExists>(),
          isA<UpdateProjectUserAlreadyExists>(),
        ),
        (
          AppwriteException('Old', 400, 'password_recently_used'),
          isA<CreateProjectUserPasswordRejected>().having(
            (it) => it.reason,
            'reason',
            PasswordRejection.recentlyUsed,
          ),
          isA<UpdateProjectUserPasswordRejected>(),
        ),
        (
          AppwriteException('Mine', 400, 'password_personal_data'),
          isA<CreateProjectUserPasswordRejected>().having(
            (it) => it.reason,
            'reason',
            PasswordRejection.personalData,
          ),
          isA<UpdateProjectUserPasswordRejected>(),
        ),
        (
          AppwriteException('Bad', 400, 'general_argument_invalid'),
          isA<CreateProjectUserRejected>(),
          isA<UpdateProjectUserRejected>(),
        ),
      ]) {
        expect(
          createProjectUserExceptionOf(error, StackTrace.current),
          create,
          reason: '$error',
        );
        expect(
          updateProjectUserExceptionOf(error, StackTrace.current),
          update,
          reason: '$error',
        );
      }
      expect(
        updateProjectUserExceptionOf(
          AppwriteException('No', 404, 'user_not_found'),
          StackTrace.current,
        ),
        isA<UpdateProjectUserNotFound>(),
      );
      expect(
        deleteProjectUserExceptionOf(
          AppwriteException('No', 404, 'user_not_found'),
          StackTrace.current,
        ),
        isA<DeleteProjectUserNotFound>(),
      );
    });
  });

  group('sessions, tokens and JWTs', () {
    test('sessions are read with the browser of dart_appwrite', () async {
      // Arrange
      final users = _FakeUsers(stored: _user());

      // Act
      final result = await _client(users).sessions(const _UserId('u1')).run();

      // Assert
      final session = result.getOrElse((failure) => fail('$failure')).single;
      expect(session.id, const SessionId('sess1'));
      expect(session.userId, const _UserId('u1'));
      expect(session.browser, const Some(Browser.googleChrome));
      expect(session.countryCode, const Option<CountryCode>.none());
      expect(session.secret, const Option<String>.none());
    });

    test('a session created on the server carries its secret', () async {
      // Arrange
      final users = _FakeUsers(stored: _user());

      // Act
      final result = await _client(
        users,
      ).createSession(const _UserId('u1')).run();

      // Assert
      expect(
        result.map((session) => session.secret),
        const Right<Object, Option<String>>(Some('s3cret')),
      );
    });

    test('a token takes its length and lifetime in seconds', () async {
      // Arrange
      final users = _FakeUsers(stored: _user());

      // Act
      final result = await _client(users)
          .createToken(
            const _UserId('u1'),
            length: const Some(8),
            expire: const Some(Duration(minutes: 5)),
          )
          .run();

      // Assert
      final token = result.getOrElse((failure) => fail('$failure'));
      expect(token.secret, '123456');
      expect(token.phrase, const Option<String>.none());
      expect(users.calls.single, 'createToken u1 8 300');
    });

    test('a JWT is read for its user, session and expiry', () async {
      // Arrange
      final users = _FakeUsers(stored: _user());

      // Act
      final result = await _client(users)
          .createJwt(
            const _UserId('u1'),
            session: const Some(SessionId('sess1')),
            duration: const Some(Duration(minutes: 10)),
          )
          .run();

      // Assert
      final jwt = result.getOrElse((failure) => fail('$failure'));
      expect(jwt.userId, const _UserId('u1'));
      expect(jwt.sessionId, const SessionId('sess1'));
      expect(jwt.expiresAt, DateTime.utc(2026, 12, 9));
      expect(users.calls.single, 'createJWT u1 sess1 600');
    });

    test('impersonation is allowed and taken back', () async {
      // Arrange
      final users = _FakeUsers(stored: _user());
      final client = _client(users);

      // Act
      final allowed = await client.setImpersonator(const _UserId('u1')).run();
      final taken = await client
          .setImpersonator(const _UserId('u1'), allowed: false)
          .run();

      // Assert
      expect(
        allowed.map((account) => account.canImpersonate),
        const Right<Object, bool>(true),
      );
      expect(
        taken.map((account) => account.canImpersonate),
        const Right<Object, bool>(false),
      );
    });

    test('a session that is not there is not found', () {
      expect(
        updateProjectUserExceptionOf(
          AppwriteException('No', 404, 'user_session_not_found'),
          StackTrace.current,
        ),
        isA<UpdateProjectUserNotFound>(),
      );
    });
  });

  group('MFA, memberships and targets', () {
    test('the factors are read from the flags of the server', () async {
      // Act
      final result = await _client(
        _FakeUsers(stored: _user()),
      ).mfaFactors(const _UserId('u1')).run();

      // Assert
      expect(result.getOrElse((failure) => fail('$failure')), {
        MfaFactor.totp,
        MfaFactor.email,
      });
    });

    test('memberships keep every role, and know the owner', () async {
      // Act
      final result = await _client(
        _FakeUsers(stored: _user()),
      ).memberships(const _UserId('u1')).run();

      // Assert
      final membership = result.getOrElse((failure) => fail('$failure')).single;
      expect(membership.teamId, const TeamId('t1'));
      expect(membership.isOwner, isTrue);
      expect(membership.unknownRoles, {'owner', 'agent'});
      expect(membership.joinedAt, const Option<DateTime>.none());
    });

    test('a target is created with a new id and read by its kind', () async {
      // Arrange
      final users = _FakeUsers(stored: _user());

      // Act
      final result = await _client(users)
          .createTarget(
            const _UserId('u1'),
            type: MessagingProviderType.sms,
            address: '+79990000000',
          )
          .run();

      // Assert
      final target = result.getOrElse((failure) => fail('$failure'));
      expect(target, isA<AuthSmsTarget<_UserId>>());
      expect((target as AuthSmsTarget<_UserId>).phone, '+79990000000');
      expect(users.calls.single, 'createTarget u1 sms +79990000000 null');
    });

    test('a missing part of a user is not found', () {
      for (final type in [
        'user_target_not_found',
        'user_identity_not_found',
        'user_passkey_not_found',
        'user_authenticator_not_found',
        'user_recovery_codes_not_found',
      ]) {
        final error = AppwriteException('No', 404, type);
        expect(
          getProjectUserExceptionOf(error, StackTrace.current),
          isA<GetProjectUserNotFound>(),
          reason: type,
        );
        expect(
          updateProjectUserExceptionOf(error, StackTrace.current),
          isA<UpdateProjectUserNotFound>(),
          reason: type,
        );
      }
    });

    test('a taken target and an unknown provider are told apart', () {
      expect(
        updateProjectUserExceptionOf(
          AppwriteException('Taken', 409, 'user_target_already_exists'),
          StackTrace.current,
        ),
        isA<UpdateProjectUserAlreadyExists>(),
      );
      expect(
        updateProjectUserExceptionOf(
          AppwriteException('No provider', 404, 'provider_not_found'),
          StackTrace.current,
        ),
        isA<UpdateProjectUserRejected>(),
      );
    });
  });

  group('import with a hash', () {
    test('each hash goes to its own endpoint with its parameters', () async {
      final users = _FakeUsers(stored: _user());
      final client = _client(users);
      const hashes = <HashedPassword>[
        Argon2Hash('a2'),
        BcryptHash('bc'),
        Md5Hash('m5'),
        PhpassHash('pp'),
        ScryptHash(
          'sc',
          salt: 'salt',
          cpuCost: 16384,
          memoryCost: 13,
          parallelism: 2,
          length: 64,
        ),
        ScryptModifiedHash('sm', salt: 's', saltSeparator: 'b', signerKey: 'k'),
        ShaHash('sh', version: Some(PasswordHash.sha512)),
        ShaHash('sh'),
      ];
      for (final hash in hashes) {
        final user = await client
            .import(
              email: 'ann@example.com',
              password: hash,
              id: const Option.of(_UserId('ann')),
              name: const Option.of('Ann'),
            )
            .run();
        expect(
          user.map((account) => account.id),
          const Right<Object, _UserId>(_UserId('ann')),
        );
      }
      expect(users.calls, [
        'argon2 ann ann@example.com a2 Ann',
        'bcrypt ann ann@example.com bc Ann',
        'md5 ann ann@example.com m5 Ann',
        'phpass ann ann@example.com pp Ann',
        'scrypt ann sc salt 16384 13 2 64',
        'scryptModified ann sm s b k',
        'sha ann sh sha512',
        'sha ann sh null',
      ]);
    });

    test('a hash does not show in its text', () {
      expect(const BcryptHash('secret').toString(), 'BcryptHash(hidden)');
    });
  });
}
