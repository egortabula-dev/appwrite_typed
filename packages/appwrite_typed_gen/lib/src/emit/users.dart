import 'package:appwrite_typed_gen/src/emit/auth.dart';
import 'package:appwrite_typed_gen/src/emit/prefs.dart';
import 'package:appwrite_typed_gen/src/emit/read_only.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/observe.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

const _core = 'package:appwrite_typed/appwrite_typed.dart';
const _fpdart = 'package:fpdart/fpdart.dart';

/// The `users` section of a server package translated to Dart.
///
/// The id, the labels and the preferences are generated with the names and
/// the shapes the auth client of a Flutter package gives them, so a user
/// read here is the same `AuthUser` the application signs in as.
class UsersIR {
  /// Translates [spec].
  const UsersIR(this.spec);

  /// The `users` section of the spec.
  final UsersSpec spec;

  AuthIR get _auth => AuthIR(
    AuthSpec(methods: const {}, labels: spec.labels, prefs: spec.prefs),
  );

  bool get _hasLabels => spec.labels.isNotEmpty;

  bool get _hasPrefs => spec.prefs.isNotEmpty;

  PrefsIR get _prefs => _auth.prefs;

  /// The names of the methods of the client.
  static const methods = [
    'getUser',
    'getUsers',
    'createUser',
    'updateName',
    'updateEmail',
    'updatePhone',
    'updatePassword',
    'blockUser',
    'unblockUser',
    'setEmailVerified',
    'setPhoneVerified',
    'updateLabels',
    'updatePrefs',
    'deleteUser',
  ];

  /// The generated files, path to source.
  Map<String, String> emit(String package) => {
    'lib/src/models/auth_user_id.dart': '''
/// The id of a user of the project.
extension type const AuthUserId(String value) implements Object {}
''',
    if (_hasLabels) 'lib/src/models/auth_label.dart': _auth.emitLabels(),
    ..._prefs.emit(package),
    'lib/src/models/auth_user.dart': _emitUser(package),
    'lib/src/caller_account_client.dart': _emitCaller(package),
    'lib/src/project_users_client.dart': observe(
      spec.readOnly
          ? withoutWrites(
              _emitClient(package),
              client: 'ProjectUsersClient',
              reads: _reads,
            )
          : _emitClient(package),
      clients: const {
        'ProjectUsersClient': ObservedTarget(
          kind: 'users',
          id: 'users',
          reads: _reads,
        ),
      },
      publicNamed: true,
    ),
  };

  /// The failures of the methods that only read.
  static const _reads = {'GetProjectUser', 'ListProjectUsers'};

  String get _prefsType => _prefs.type;

  String get _labelType => _hasLabels ? 'AuthLabel' : 'Never';

  String _emitUser(String package) =>
      '''
${imports({_core, if (!_hasPrefs) _fpdart, 'package:$package/src/models/auth_user_id.dart', if (_hasLabels) 'package:$package/src/models/auth_label.dart', if (_hasPrefs) 'package:$package/src/models/auth_prefs.dart'})}

/// A user of the project.
typedef AuthUser = AuthAccount<AuthUserId, $_prefsType, $_labelType>;

/// A target of a user: their email, their phone number or a device.
typedef AuthUserTarget = AuthTarget<AuthUserId>;

/// The email of a user as a target.
typedef AuthUserEmailTarget = AuthEmailTarget<AuthUserId>;

/// The phone number of a user as a target.
typedef AuthUserSmsTarget = AuthSmsTarget<AuthUserId>;

/// A device the server can send push notifications of a user to.
typedef AuthUserPushTarget = AuthPushTarget<AuthUserId>;

/// A session of a user: a device they are signed in on.
typedef AuthUserSession = AuthSession<AuthUserId>;

/// A token that signs a user in once.
typedef AuthUserToken = AuthToken<AuthUserId>;

/// A JWT that acts as a user.
typedef AuthUserJwt = AuthJwt<AuthUserId>;

/// An account of a user at an OAuth provider, linked to theirs.
typedef AuthUserIdentity = AuthIdentity<AuthUserId>;

/// The place of a user in a team. The users of a spec name no roles: every
/// role is in `unknownRoles`.
typedef AuthUserMembership = AuthMembership<AuthUserId, Never>;

/// The code of a second-factor challenge of a user.
typedef AuthUserMfaCode = MfaChallengeCode<AuthUserId>;
''';

  String _emitCaller(String package) =>
      '''
${imports({_core, if (!_hasPrefs || !_hasLabels) _fpdart, 'package:$package/src/models/models.dart'})}

/// The account of the caller: the user whose JWT the client carries, as
/// `AppwriteServer.asUser` gives it to a function that a signed-in user
/// called.
///
/// It acts as that user, with their rights, not with the API key: what a
/// function does with the account of who called it. The same [AuthUser] as
/// [ProjectUsersClient] reads.
final class CallerAccountClient
    extends CallerAccount<AuthUserId, $_prefsType, $_labelType> {
  /// Creates a [CallerAccountClient] over [account], the `Account` of the
  /// client of the user.
  CallerAccountClient({
    required super.account,
    super.observer,
    super.timeout,
    super.retry,
  }) : super(
         reader: AccountReader(
           toId: AuthUserId.new,
           toPrefs: ${_hasPrefs ? 'AuthPrefs.fromMap' : '(_) => unit'},
           toLabel: ${_hasLabels ? 'AuthLabel.fromValue' : '(_) => const Option.none()'},
         ),
         fromPrefs: ${_hasPrefs ? '(prefs) => prefs.toMap()' : '(_) => const {}'},
         client: 'CallerAccountClient',
       );
}
''';

  String _emitClient(String package) {
    const user = 'TaskEither<UpdateProjectUserException, AuthUser>';
    return '''
import 'package:appwrite/appwrite.dart';
${spec.readOnly ? '' : "import 'package:appwrite/enums.dart';"}
import '$_core';
import '$_fpdart';
import 'package:$package/src/models/models.dart';

/// Client for the users of the project, managed with an API key: what a
/// function or a backend does with the accounts of the application.
///
/// The key needs the `users.read` scope to read users and `users.write` to
/// change them.
class ProjectUsersClient {
  /// Creates a [ProjectUsersClient].
  ProjectUsersClient({required Users users})
    : _users = ProjectUsers(
        users: users,
        reader: AccountReader(
          toId: AuthUserId.new,
          toPrefs: ${_hasPrefs ? 'AuthPrefs.fromMap' : '(_) => unit'},
          toLabel: ${_hasLabels ? 'AuthLabel.fromValue' : '(_) => const Option.none()'},
        ),
        fromPrefs: ${_hasPrefs ? '(prefs) => prefs.toMap()' : '(_) => const {}'},
        labelOf: ${_hasLabels ? '(label) => label.value' : '(Never label) => label'},
      );

  final ProjectUsers<AuthUserId, $_prefsType, $_labelType> _users;

  /// Reads the user with [userId].
  TaskEither<GetProjectUserException, AuthUser> getUser(AuthUserId userId) =>
      _users.get(userId);

  /// Reads a page of users.
  ///
  /// [where] keeps the users every filter matches, such as one exact email,
  /// and [orderBy] sorts them: [ProjectUserFields] names what they can be
  /// filtered and sorted by. [search] looks for the text in the name, the
  /// email, the phone number and the id. [limit] is the size of the page, 25 unless set; the next
  /// page starts after the last user of this one, given as [after]. With
  /// [total] the server also counts the users that match.
  TaskEither<ListProjectUsersException, PartialList<AuthUser>> getUsers({
    List<Filter<ProjectUserRow>> where = const [],
    List<Sort<ProjectUserRow>> orderBy = const [],
    Option<String> search = const Option.none(),
    Option<int> limit = const Option.none(),
    Option<AuthUserId> after = const Option.none(),
    bool total = true,
  }) => _users.list(
    where: where,
    orderBy: orderBy,
    search: search,
    limit: limit,
    after: after,
    total: total,
  );

  /// Creates a user. Every part is optional; without [userId] the server
  /// picks the id. The [password] goes through the password policy of the
  /// project.
  TaskEither<CreateProjectUserException, AuthUser> createUser({
    Option<AuthUserId> userId = const Option.none(),
    Option<String> email = const Option.none(),
    Option<String> phone = const Option.none(),
    Option<String> password = const Option.none(),
    Option<String> name = const Option.none(),
  }) => _users.create(
    id: userId,
    email: email,
    phone: phone,
    password: password,
    name: name,
  );

  /// Creates a user with a [password] hashed by another system, such as
  /// `BcryptHash` or `ScryptModifiedHash`, to move users over without
  /// asking them for a new password: they sign in with the old one. The
  /// password policy of the project does not apply; without [userId] the
  /// server picks the id.
  TaskEither<CreateProjectUserException, AuthUser> importUser({
    required String email,
    required HashedPassword password,
    Option<AuthUserId> userId = const Option.none(),
    Option<String> name = const Option.none(),
  }) => _users.import(
    email: email,
    password: password,
    id: userId,
    name: name,
  );

  /// Sets the name of the user with [userId].
  $user updateName(AuthUserId userId, String name) =>
      _users.updateName(userId, name);

  /// Sets the email of the user with [userId]. It is not verified until
  /// [setEmailVerified] says so or the user confirms it.
  $user updateEmail(AuthUserId userId, String email) =>
      _users.updateEmail(userId, email);

  /// Sets the phone number of the user with [userId], in the international
  /// format: `+` and up to 15 digits.
  $user updatePhone(AuthUserId userId, String phone) =>
      _users.updatePhone(userId, phone);

  /// Sets the password of the user with [userId]. It goes through the
  /// password policy of the project; the sessions of the user stay.
  $user updatePassword(AuthUserId userId, String password) =>
      _users.updatePassword(userId, password);

  /// Blocks the user with [userId]: they can no longer sign in, and their
  /// sessions stop working.
  $user blockUser(AuthUserId userId) => _users.block(userId);

  /// Lets the user with [userId] sign in again after [blockUser].
  $user unblockUser(AuthUserId userId) => _users.unblock(userId);

  /// Marks the email of the user with [userId] as verified or not.
  $user setEmailVerified(AuthUserId userId, {bool verified = true}) =>
      _users.setEmailVerified(userId, verified: verified);

  /// Marks the phone number of the user with [userId] as verified or not.
  $user setPhoneVerified(AuthUserId userId, {bool verified = true}) =>
      _users.setPhoneVerified(userId, verified: verified);

  /// Changes the labels of the user with [userId]: [change] gets the labels
  /// the spec lists and returns the ones to keep. The labels the spec does
  /// not list stay as they are.
  ///
  /// The user is read first and written after, so a change made in between
  /// by someone else is lost.
  $user updateLabels(
    AuthUserId userId,
    Set<$_labelType> Function(Set<$_labelType> current) change,
  ) => _users.updateLabels(userId, change);

  /// Changes the preferences of the user with [userId]: [change] gets the
  /// current ones and returns the new ones. Only what [change] changed is
  /// written.
  ///
  /// The user is read first and written after, so a change made in between
  /// by someone else to the same preference is lost.
  TaskEither<UpdateProjectUserException, $_prefsType> updatePrefs(
    AuthUserId userId,
    $_prefsType Function($_prefsType current) change,
  ) => _users.updatePrefs(userId, change);

  /// Reads the sessions of the user with [userId]: every device they are
  /// signed in on.
  TaskEither<GetProjectUserException, List<AuthUserSession>> getUserSessions(
    AuthUserId userId,
  ) => _users.sessions(userId);

  /// Signs the user with [userId] in on the server: a new session that
  /// works at once, with its `secret`, for a backend that keeps the session
  /// of a client itself, such as in a cookie.
  TaskEither<UpdateProjectUserException, AuthUserSession> createUserSession(
    AuthUserId userId,
  ) => _users.createSession(userId);

  /// Ends the session [sessionId] of the user with [userId]: that device is
  /// signed out.
  TaskEither<UpdateProjectUserException, Unit> deleteUserSession(
    AuthUserId userId,
    SessionId sessionId,
  ) => _users.deleteSession(userId, sessionId);

  /// Ends every session of the user with [userId]: they are signed out
  /// everywhere.
  TaskEither<UpdateProjectUserException, Unit> deleteUserSessions(
    AuthUserId userId,
  ) => _users.deleteSessions(userId);

  /// Makes a token that signs the user with [userId] in once: the client
  /// gives its `tokenId` and `secret` to `signInWithCustomToken`. For a
  /// sign-in of the application's own, after the server has checked who the
  /// user is.
  ///
  /// [length] is the length of the secret, 6 unless set; [expire] is how
  /// long the token works, 15 minutes unless set.
  TaskEither<UpdateProjectUserException, AuthUserToken> createUserToken(
    AuthUserId userId, {
    Option<int> length = const Option.none(),
    Option<Duration> expire = const Option.none(),
  }) => _users.createToken(userId, length: length, expire: expire);

  /// Makes a JWT that acts as the user with [userId], with their rights, in
  /// the session [sessionId], or in their latest one when it is not given.
  /// The token stops working when that session ends.
  ///
  /// [duration] is how long the token works, at most an hour; 15 minutes
  /// unless set.
  TaskEither<UpdateProjectUserException, AuthUserJwt> createUserJwt(
    AuthUserId userId, {
    Option<SessionId> sessionId = const Option.none(),
    Option<Duration> duration = const Option.none(),
  }) => _users.createJwt(userId, session: sessionId, duration: duration);

  /// Lets the user with [userId] act as other users of the project, or
  /// stops it with [allowed] false. While acting as another user, the
  /// account of that user is read-only to them.
  $user setImpersonator(AuthUserId userId, {bool allowed = true}) =>
      _users.setImpersonator(userId, allowed: allowed);

  /// The second factors the user with [userId] can use.
  TaskEither<GetProjectUserException, Set<MfaFactor>> getUserMfaFactors(
    AuthUserId userId,
  ) => _users.mfaFactors(userId);

  /// Turns the second factor of the user with [userId] on, or off with
  /// [enabled] false.
  $user setUserMfa(AuthUserId userId, {bool enabled = true}) =>
      _users.setMfa(userId, enabled: enabled);

  /// Removes the authenticator application of the user with [userId]: they
  /// set it up again to use it.
  TaskEither<UpdateProjectUserException, Unit> deleteUserMfaAuthenticator(
    AuthUserId userId,
  ) => _users.deleteMfaAuthenticator(userId);

  /// Reads the recovery codes of the user with [userId].
  TaskEither<GetProjectUserException, List<String>> getUserMfaRecoveryCodes(
    AuthUserId userId,
  ) => _users.mfaRecoveryCodes(userId);

  /// Makes the first recovery codes of the user with [userId]. Fails with
  /// `AlreadyExists` when they have some: [regenerateUserMfaRecoveryCodes]
  /// replaces them.
  TaskEither<UpdateProjectUserException, List<String>>
  createUserMfaRecoveryCodes(AuthUserId userId) =>
      _users.createMfaRecoveryCodes(userId);

  /// Replaces the recovery codes of the user with [userId] with new ones:
  /// the old ones stop working.
  TaskEither<UpdateProjectUserException, List<String>>
  regenerateUserMfaRecoveryCodes(AuthUserId userId) =>
      _users.regenerateMfaRecoveryCodes(userId);

  /// Reads the code of the challenge [challengeId] of the user with
  /// [userId], for an application that delivers the code itself. A
  /// challenge that is not there, or no longer works, is `NotFound`.
  TaskEither<GetProjectUserException, AuthUserMfaCode> getUserMfaChallengeCode(
    AuthUserId userId,
    String challengeId,
  ) => _users.mfaChallengeCode(userId, challengeId);

  /// Reads the identities of the user with [userId]: their accounts at
  /// OAuth providers.
  TaskEither<GetProjectUserException, List<AuthUserIdentity>>
  getUserIdentities(AuthUserId userId) => _users.identities(userId);

  /// Reads the user linked to the account [providerUid] at the OAuth
  /// [provider], such as `google`: for a sign-in of the application's own
  /// that has checked the account at the provider itself. `NotFound` when no
  /// user is linked to it.
  TaskEither<GetProjectUserException, AuthUser> getUserByIdentity({
    required String provider,
    required String providerUid,
  }) => _users.byIdentity(provider: provider, providerUid: providerUid);

  /// Unlinks the identity [identityId]: its user no longer signs in through
  /// that provider account.
  TaskEither<UpdateProjectUserException, Unit> deleteUserIdentity(
    IdentityId identityId,
  ) => _users.deleteIdentity(identityId);

  /// Reads the memberships of the user with [userId] in teams.
  TaskEither<GetProjectUserException, List<AuthUserMembership>>
  getUserMemberships(AuthUserId userId) => _users.memberships(userId);

  /// Reads the targets of the user with [userId]: the addresses messages
  /// reach them at.
  TaskEither<GetProjectUserException, List<AuthUserTarget>> getUserTargets(
    AuthUserId userId,
  ) => _users.targets(userId);

  /// Reads the target [targetId] of the user with [userId].
  TaskEither<GetProjectUserException, AuthUserTarget> getUserTarget(
    AuthUserId userId,
    TargetId targetId,
  ) => _users.target(userId, targetId);

  /// Adds a target to the user with [userId]: [address] is an email, a
  /// phone number or the token of a device, as [type] says. Without
  /// [targetId] the server picks the id; [providerId] picks the provider
  /// that sends to it, when the project has several. The server does not
  /// check that the provider exists.
  TaskEither<UpdateProjectUserException, AuthUserTarget> createUserTarget(
    AuthUserId userId, {
    required MessagingProviderType type,
    required String address,
    Option<TargetId> targetId = const Option.none(),
    Option<String> providerId = const Option.none(),
    Option<String> name = const Option.none(),
  }) => _users.createTarget(
    userId,
    type: type,
    address: address,
    targetId: targetId,
    providerId: providerId,
    name: name,
  );

  /// Changes the target [targetId] of the user with [userId]: what is
  /// given is written, the rest stays.
  TaskEither<UpdateProjectUserException, AuthUserTarget> updateUserTarget(
    AuthUserId userId,
    TargetId targetId, {
    Option<String> address = const Option.none(),
    Option<String> providerId = const Option.none(),
    Option<String> name = const Option.none(),
  }) => _users.updateTarget(
    userId,
    targetId,
    address: address,
    providerId: providerId,
    name: name,
  );

  /// Removes the target [targetId] of the user with [userId].
  TaskEither<UpdateProjectUserException, Unit> deleteUserTarget(
    AuthUserId userId,
    TargetId targetId,
  ) => _users.deleteTarget(userId, targetId);

  /// Reads the passkeys of the user with [userId].
  TaskEither<GetProjectUserException, List<AuthPasskey>> getUserPasskeys(
    AuthUserId userId,
  ) => _users.passkeys(userId);

  /// Reads the passkey [passkeyId] of the user with [userId].
  TaskEither<GetProjectUserException, AuthPasskey> getUserPasskey(
    AuthUserId userId,
    PasskeyId passkeyId,
  ) => _users.passkey(userId, passkeyId);

  /// Renames the passkey [passkeyId] of the user with [userId].
  TaskEither<UpdateProjectUserException, AuthPasskey> renameUserPasskey(
    AuthUserId userId,
    PasskeyId passkeyId,
    String name,
  ) => _users.renamePasskey(userId, passkeyId, name);

  /// Removes the passkey [passkeyId] of the user with [userId]: it no
  /// longer signs them in.
  TaskEither<UpdateProjectUserException, Unit> deleteUserPasskey(
    AuthUserId userId,
    PasskeyId passkeyId,
  ) => _users.deletePasskey(userId, passkeyId);

  /// Deletes the user with [userId], with their sessions, targets and
  /// memberships.
  TaskEither<DeleteProjectUserException, Unit> deleteUser(AuthUserId userId) =>
      _users.delete(userId);
}
''';
  }
}
