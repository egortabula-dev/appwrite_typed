import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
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
  }) => _answer(
    'list ${queries?.length ?? 0} $search $total',
    () => models.UserList.fromMap({
      'total': 2,
      'users': [stored, _user(id: 'u2')],
    }),
  );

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
}
