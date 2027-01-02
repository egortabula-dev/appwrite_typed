import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_server/src/connection.dart';
import 'package:appwrite_typed_server/src/hashed_password.dart';
import 'package:appwrite_typed_server/src/session.dart';
import 'package:appwrite_typed_server/src/user_fields.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart' as enums;
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';

/// What an error thrown by reading a user means.
GetProjectUserException getProjectUserExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const GetProjectUserNoConnection(),
  AppwriteException(type: final type?) when _missing.contains(type) =>
    const GetProjectUserNotFound(),
  AppwriteException(code: 401 || 403) => const GetProjectUserForbidden(),
  AppwriteException(code: 429) => const GetProjectUserRateLimited(),
  AppwriteException(serverErrorCode: final code?) => GetProjectUserServerError(
    code,
  ),
  _ => GetProjectUserUnexpected(error, stackTrace),
};

/// What an error thrown by reading a page of users means.
ListProjectUsersException listProjectUsersExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const ListProjectUsersNoConnection(),
  AppwriteException(code: 401 || 403) => const ListProjectUsersForbidden(),
  AppwriteException(code: 429) => const ListProjectUsersRateLimited(),
  AppwriteException(code: 400, :final message) => ListProjectUsersRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    ListProjectUsersServerError(code),
  _ => ListProjectUsersUnexpected(error, stackTrace),
};

/// What an error thrown by creating a user means.
CreateProjectUserException createProjectUserExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const CreateProjectUserNoConnection(),
  AppwriteException(type: final type?) when _taken.contains(type) =>
    const CreateProjectUserAlreadyExists(),
  AppwriteException(type: final type?) when _rejection(type) != null =>
    CreateProjectUserPasswordRejected(_rejection(type)!),
  AppwriteException(code: 401 || 403) => const CreateProjectUserForbidden(),
  AppwriteException(code: 429) => const CreateProjectUserRateLimited(),
  AppwriteException(code: 400, :final message) => CreateProjectUserRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    CreateProjectUserServerError(code),
  _ => CreateProjectUserUnexpected(error, stackTrace),
};

/// What an error thrown by changing a user means.
UpdateProjectUserException updateProjectUserExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const UpdateProjectUserNoConnection(),
  AppwriteException(type: final type?) when _missing.contains(type) =>
    const UpdateProjectUserNotFound(),
  AppwriteException(type: 'provider_not_found', :final message) =>
    UpdateProjectUserRejected(Option.fromNullable(message)),
  AppwriteException(type: final type?) when _taken.contains(type) =>
    const UpdateProjectUserAlreadyExists(),
  AppwriteException(type: final type?) when _rejection(type) != null =>
    UpdateProjectUserPasswordRejected(_rejection(type)!),
  AppwriteException(code: 401 || 403) => const UpdateProjectUserForbidden(),
  AppwriteException(code: 429) => const UpdateProjectUserRateLimited(),
  AppwriteException(code: 400, :final message) => UpdateProjectUserRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) =>
    UpdateProjectUserServerError(code),
  _ => UpdateProjectUserUnexpected(error, stackTrace),
};

/// What an error thrown by deleting a user means.
DeleteProjectUserException deleteProjectUserExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const DeleteProjectUserNoConnection(),
  AppwriteException(type: 'user_not_found') =>
    const DeleteProjectUserNotFound(),
  AppwriteException(code: 401 || 403) => const DeleteProjectUserForbidden(),
  AppwriteException(code: 429) => const DeleteProjectUserRateLimited(),
  AppwriteException(serverErrorCode: final code?) =>
    DeleteProjectUserServerError(code),
  _ => DeleteProjectUserUnexpected(error, stackTrace),
};

/// The types of the answers that say an id, an email or a phone number is
/// taken.
const _taken = {
  'user_already_exists',
  'user_email_already_exists',
  'user_phone_already_exists',
  'user_target_already_exists',
  'user_passkey_already_exists',
  'user_recovery_codes_already_exists',
};

/// The types of the errors that say the user, or a part of them, is not
/// there.
const _missing = {
  'user_not_found',
  'user_session_not_found',
  'user_target_not_found',
  'user_identity_not_found',
  'user_passkey_not_found',
  'user_authenticator_not_found',
  'user_recovery_codes_not_found',
};

PasswordRejection? _rejection(String type) => switch (type) {
  'password_recently_used' => PasswordRejection.recentlyUsed,
  'password_personal_data' => PasswordRejection.personalData,
  _ => null,
};

/// The users of the project, managed with an API key: what a function or a
/// backend does with the accounts of the application.
///
/// The generated users client is a thin wrapper around this class: it fixes
/// the types of the id, the preferences and the labels, the same ones the
/// auth client of the application uses.
final class ProjectUsers<I extends Object, P, L> {
  /// Creates a [ProjectUsers] that reads users with [reader], writes the
  /// preferences with [fromPrefs] and a label with [labelOf].
  // Private named parameters are Dart 3.12, newer than a server package.
  const ProjectUsers({
    required Users users,
    required AccountReader<I, P, L> reader,
    required Map<String, dynamic> Function(P prefs) fromPrefs,
    required String Function(L label) labelOf,
  }) : _users = users,
       _reader = reader,
       _fromPrefs = fromPrefs,
       _labelOf = labelOf;

  final Users _users;
  final AccountReader<I, P, L> _reader;
  final Map<String, dynamic> Function(P prefs) _fromPrefs;
  final String Function(L label) _labelOf;

  /// The most users one page holds.
  static const maximumPageSize = 5000;

  /// Reads the user with [id].
  TaskEither<GetProjectUserException, AuthAccount<I, P, L>> get(I id) => _call(
    () => _users.get(userId: _idOf(id)),
    getProjectUserExceptionOf,
  ).flatMap((user) => _account(user, GetProjectUserMalformed.new));

  /// Reads a page of users.
  ///
  /// [where] keeps the users every filter matches, such as one exact email,
  /// and [orderBy] sorts them: `ProjectUserFields` names what they can be
  /// filtered and sorted by. [search] looks for the text in the name, the
  /// email, the phone number and the id. [limit] is the size of the page, 25 unless set; the next
  /// page starts after the [PartialList.nextRowId] of this one, given as
  /// [after]. With [total] the server also counts the users that match,
  /// which costs a query on a large project.
  TaskEither<ListProjectUsersException, PartialList<AuthAccount<I, P, L>>>
  list({
    List<Filter<ProjectUserRow>> where = const [],
    List<Sort<ProjectUserRow>> orderBy = const [],
    Option<String> search = const Option.none(),
    Option<int> limit = const Option.none(),
    Option<I> after = const Option.none(),
    bool total = true,
  }) =>
      _call(
        () => _users.list(
          queries: [
            ...filterQueries(where),
            for (final sort in orderBy) sort.toQuery(),
            if (limit case Some(:final value)) Query.limit(value),
            if (after case Some(:final value)) Query.cursorAfter(_idOf(value)),
          ],
          search: search.toNullable(),
          total: total,
        ),
        listProjectUsersExceptionOf,
      ).map((page) {
        final read = [
          for (final user in page.users) _reader.account(user.toMap()),
        ];
        final size = limit.getOrElse(() => 25);
        return PartialList(
          items: [
            for (final account in read)
              if (account case Right(:final value)) value,
          ],
          failures: [
            for (final account in read)
              if (account case Left(:final value)) value,
          ],
          total: total ? Option.of(page.total) : const Option.none(),
          nextRowId: page.users.length < size
              ? const Option.none()
              : Option.of(page.users.last.$id),
          previousRowId: page.users.length < size
              ? const Option.none()
              : Option.of(page.users.first.$id),
        );
      });

  /// Creates a user. Every part is optional: a user with none of them can
  /// still sign in with a token the server makes for them.
  ///
  /// Without [id] the server picks one. The [password] goes through the
  /// password policy of the project.
  TaskEither<CreateProjectUserException, AuthAccount<I, P, L>> create({
    Option<I> id = const Option.none(),
    Option<String> email = const Option.none(),
    Option<String> phone = const Option.none(),
    Option<String> password = const Option.none(),
    Option<String> name = const Option.none(),
  }) => _call(
    () => _users.create(
      userId: id.map(_idOf).getOrElse(ID.unique),
      email: email.toNullable(),
      phone: phone.toNullable(),
      password: password.toNullable(),
      name: name.toNullable(),
    ),
    createProjectUserExceptionOf,
  ).flatMap((user) => _account(user, CreateProjectUserMalformed.new));

  /// Creates a user with a [password] hashed by another system, to move
  /// users over without asking them for a new password: they sign in with
  /// the old one. The password policy of the project does not apply.
  ///
  /// Without [id] the server picks one.
  TaskEither<CreateProjectUserException, AuthAccount<I, P, L>> import({
    required String email,
    required HashedPassword password,
    Option<I> id = const Option.none(),
    Option<String> name = const Option.none(),
  }) {
    final userId = id.map(_idOf).getOrElse(ID.unique);
    final userName = name.toNullable();
    return _call(
      () => switch (password) {
        Argon2Hash(:final hash) => _users.createArgon2User(
          userId: userId,
          email: email,
          password: hash,
          name: userName,
        ),
        BcryptHash(:final hash) => _users.createBcryptUser(
          userId: userId,
          email: email,
          password: hash,
          name: userName,
        ),
        Md5Hash(:final hash) => _users.createMD5User(
          userId: userId,
          email: email,
          password: hash,
          name: userName,
        ),
        PhpassHash(:final hash) => _users.createPHPassUser(
          userId: userId,
          email: email,
          password: hash,
          name: userName,
        ),
        ScryptHash() => _users.createScryptUser(
          userId: userId,
          email: email,
          password: password.hash,
          passwordSalt: password.salt,
          passwordCpu: password.cpuCost,
          passwordMemory: password.memoryCost,
          passwordParallel: password.parallelism,
          passwordLength: password.length,
          name: userName,
        ),
        ScryptModifiedHash() => _users.createScryptModifiedUser(
          userId: userId,
          email: email,
          password: password.hash,
          passwordSalt: password.salt,
          passwordSaltSeparator: password.saltSeparator,
          passwordSignerKey: password.signerKey,
          name: userName,
        ),
        ShaHash(:final hash, :final version) => _users.createSHAUser(
          userId: userId,
          email: email,
          password: hash,
          passwordVersion: version.toNullable(),
          name: userName,
        ),
      },
      createProjectUserExceptionOf,
    ).flatMap((user) => _account(user, CreateProjectUserMalformed.new));
  }

  /// Sets the name of the user with [id].
  TaskEither<UpdateProjectUserException, AuthAccount<I, P, L>> updateName(
    I id,
    String name,
  ) => _update(() => _users.updateName(userId: _idOf(id), name: name));

  /// Sets the email of the user with [id]. It is not verified until
  /// [setEmailVerified] says so or the user confirms it.
  TaskEither<UpdateProjectUserException, AuthAccount<I, P, L>> updateEmail(
    I id,
    String email,
  ) => _update(() => _users.updateEmail(userId: _idOf(id), email: email));

  /// Sets the phone number of the user with [id], in the international
  /// format: `+` and up to 15 digits.
  TaskEither<UpdateProjectUserException, AuthAccount<I, P, L>> updatePhone(
    I id,
    String phone,
  ) => _update(() => _users.updatePhone(userId: _idOf(id), number: phone));

  /// Sets the password of the user with [id]. It goes through the password
  /// policy of the project; the sessions of the user stay.
  TaskEither<UpdateProjectUserException, AuthAccount<I, P, L>> updatePassword(
    I id,
    String password,
  ) => _update(
    () => _users.updatePassword(userId: _idOf(id), password: password),
  );

  /// Blocks the user with [id]: they can no longer sign in, and their
  /// sessions stop working.
  TaskEither<UpdateProjectUserException, AuthAccount<I, P, L>> block(I id) =>
      _update(() => _users.updateStatus(userId: _idOf(id), status: false));

  /// Lets the user with [id] sign in again after [block].
  TaskEither<UpdateProjectUserException, AuthAccount<I, P, L>> unblock(I id) =>
      _update(() => _users.updateStatus(userId: _idOf(id), status: true));

  /// Marks the email of the user with [id] as verified or not.
  TaskEither<UpdateProjectUserException, AuthAccount<I, P, L>> setEmailVerified(
    I id, {
    bool verified = true,
  }) => _update(
    () => _users.updateEmailVerification(
      userId: _idOf(id),
      emailVerification: verified,
    ),
  );

  /// Marks the phone number of the user with [id] as verified or not.
  TaskEither<UpdateProjectUserException, AuthAccount<I, P, L>> setPhoneVerified(
    I id, {
    bool verified = true,
  }) => _update(
    () => _users.updatePhoneVerification(
      userId: _idOf(id),
      phoneVerification: verified,
    ),
  );

  /// Changes the labels of the user with [id]: [change] gets the labels the
  /// spec lists and returns the ones to keep.
  ///
  /// The labels the spec does not list stay as they are. The user is read
  /// first and written after, so a change made in between by someone else
  /// is lost.
  TaskEither<UpdateProjectUserException, AuthAccount<I, P, L>> updateLabels(
    I id,
    Set<L> Function(Set<L> current) change,
  ) => _read(id).flatMap(
    (account) => _update(
      () => _users.updateLabels(
        userId: _idOf(id),
        labels: [
          ...change(account.labels).map(_labelOf),
          ...account.unknownLabels,
        ],
      ),
    ),
  );

  /// Changes the preferences of the user with [id]: [change] gets the
  /// current ones and returns the new ones.
  ///
  /// Only what [change] changed is written: a preference the spec does not
  /// list stays as it is. The user is read first and written after, so a
  /// change made in between by someone else to the same preference is lost.
  TaskEither<UpdateProjectUserException, P> updatePrefs(
    I id,
    P Function(P current) change,
  ) =>
      _call(
        () => _users.getPrefs(userId: _idOf(id)),
        updateProjectUserExceptionOf,
      ).flatMap((stored) {
        final current = Map<String, dynamic>.from(stored.data);
        return TaskEither<UpdateProjectUserException, P>.fromEither(
          _prefs(id, current),
        ).flatMap((prefs) {
          final before = _fromPrefs(prefs);
          final after = _fromPrefs(change(prefs));
          final changes = {
            for (final key in {...before.keys, ...after.keys})
              if (after[key] != before[key]) key: after[key],
          };
          if (changes.isEmpty) return TaskEither.of(prefs);
          final next = {...current, ...changes}
            ..removeWhere(
              (key, value) => value == null && changes.containsKey(key),
            );
          return _call(
            () => _users.updatePrefs(
              userId: _idOf(id),
              // The server refuses an object without a single key, so the last
              // one cannot be taken out: it is left without a value.
              prefs: next.isEmpty ? changes : next,
            ),
            updateProjectUserExceptionOf,
          ).flatMap(
            (written) => TaskEither.fromEither(
              _prefs(id, Map<String, dynamic>.from(written.data)),
            ),
          );
        });
      });

  /// Deletes the user with [id], with their sessions, targets and
  /// memberships. The id can be given to a new user afterwards.
  TaskEither<DeleteProjectUserException, Unit> delete(I id) => _call(
    () => _users.delete(userId: _idOf(id)),
    deleteProjectUserExceptionOf,
  ).map((_) => unit);

  /// Reads the sessions of the user with [id]: every device they are signed
  /// in on. A session that does not decode fails the whole list.
  TaskEither<GetProjectUserException, List<AuthSession<I>>> sessions(I id) =>
      _call(
        () => _users.listSessions(userId: _idOf(id)),
        getProjectUserExceptionOf,
      ).flatMap(
        (list) => TaskEither.fromEither(
          list.sessions
              .map(_session)
              .toList()
              .sequenceEither()
              .map(List<AuthSession<I>>.unmodifiable)
              .mapLeft(GetProjectUserMalformed.new),
        ),
      );

  /// Signs the user with [id] in on the server: a new session that works at
  /// once, with its [AccountSession.secret], for a backend that keeps the
  /// session of a client itself, such as in a cookie.
  TaskEither<UpdateProjectUserException, AuthSession<I>> createSession(I id) =>
      _call(
        () => _users.createSession(userId: _idOf(id)),
        updateProjectUserExceptionOf,
      ).flatMap(
        (session) => TaskEither.fromEither(
          _session(session).mapLeft(UpdateProjectUserMalformed.new),
        ),
      );

  /// Ends the session [session] of the user with [id]: that device is
  /// signed out.
  TaskEither<UpdateProjectUserException, Unit> deleteSession(
    I id,
    SessionId session,
  ) => _call(
    () => _users.deleteSession(userId: _idOf(id), sessionId: session.value),
    updateProjectUserExceptionOf,
  ).map((_) => unit);

  /// Ends every session of the user with [id]: they are signed out
  /// everywhere.
  TaskEither<UpdateProjectUserException, Unit> deleteSessions(I id) => _call(
    () => _users.deleteSessions(userId: _idOf(id)),
    updateProjectUserExceptionOf,
  ).map((_) => unit);

  /// Makes a token that signs the user with [id] in once: the client gives
  /// its `tokenId` and `secret` to `signInWithCustomToken`. For a sign-in of
  /// the application's own, after the server has checked who the user is.
  ///
  /// [length] is the length of the secret, 6 unless set; [expire] is how
  /// long the token works, 15 minutes unless set.
  TaskEither<UpdateProjectUserException, AuthToken<I>> createToken(
    I id, {
    Option<int> length = const Option.none(),
    Option<Duration> expire = const Option.none(),
  }) =>
      _call(
        () => _users.createToken(
          userId: _idOf(id),
          length: length.toNullable(),
          expire: expire.map((expire) => expire.inSeconds).toNullable(),
        ),
        updateProjectUserExceptionOf,
      ).flatMap(
        (token) => TaskEither.fromEither(
          _reader.token(token.toMap()).mapLeft(UpdateProjectUserMalformed.new),
        ),
      );

  /// Makes a JWT that acts as the user with [id], with their rights, in the
  /// session [session], or in their latest one when it is not given. The
  /// token stops working when that session ends.
  ///
  /// [duration] is how long the token works, at most an hour; 15 minutes
  /// unless set.
  TaskEither<UpdateProjectUserException, AuthJwt<I>> createJwt(
    I id, {
    Option<SessionId> session = const Option.none(),
    Option<Duration> duration = const Option.none(),
  }) =>
      _call(
        () => _users.createJWT(
          userId: _idOf(id),
          sessionId: session.map((session) => session.value).toNullable(),
          duration: duration.map((duration) => duration.inSeconds).toNullable(),
        ),
        updateProjectUserExceptionOf,
      ).flatMap(
        (jwt) => TaskEither.fromEither(
          _reader.jwt(jwt.jwt).mapLeft(UpdateProjectUserMalformed.new),
        ),
      );

  /// Lets the user with [id] act as other users of the project, or stops
  /// it with [allowed] false. While acting as another user, the account of
  /// that user is read-only to them.
  TaskEither<UpdateProjectUserException, AuthAccount<I, P, L>> setImpersonator(
    I id, {
    bool allowed = true,
  }) => _update(
    () => _users.updateImpersonator(userId: _idOf(id), impersonator: allowed),
  );

  /// The second factors the user with [id] can use.
  TaskEither<GetProjectUserException, Set<MfaFactor>> mfaFactors(I id) => _call(
    () => _users.listMFAFactors(userId: _idOf(id)),
    getProjectUserExceptionOf,
  ).map((factors) => MfaFactor.available(factors.toMap()));

  /// Turns the second factor of the user with [id] on, or off with
  /// [enabled] false.
  TaskEither<UpdateProjectUserException, AuthAccount<I, P, L>> setMfa(
    I id, {
    bool enabled = true,
  }) => _update(() => _users.updateMFA(userId: _idOf(id), mfa: enabled));

  /// Removes the authenticator application of the user with [id]: they set
  /// it up again to use it.
  TaskEither<UpdateProjectUserException, Unit> deleteMfaAuthenticator(I id) =>
      _call(
        () => _users.deleteMFAAuthenticator(
          userId: _idOf(id),
          type: enums.AuthenticatorType.totp,
        ),
        updateProjectUserExceptionOf,
      ).map((_) => unit);

  /// Reads the recovery codes of the user with [id].
  TaskEither<GetProjectUserException, List<String>> mfaRecoveryCodes(I id) =>
      _call(
        () => _users.getMFARecoveryCodes(userId: _idOf(id)),
        getProjectUserExceptionOf,
      ).map((codes) => List.unmodifiable(codes.recoveryCodes));

  /// Makes the first recovery codes of the user with [id]. Fails with
  /// `AlreadyExists` when they have some: [regenerateMfaRecoveryCodes]
  /// replaces them.
  TaskEither<UpdateProjectUserException, List<String>> createMfaRecoveryCodes(
    I id,
  ) => _call(
    () => _users.createMFARecoveryCodes(userId: _idOf(id)),
    updateProjectUserExceptionOf,
  ).map((codes) => List.unmodifiable(codes.recoveryCodes));

  /// Replaces the recovery codes of the user with [id] with new ones: the
  /// old ones stop working.
  TaskEither<UpdateProjectUserException, List<String>>
  regenerateMfaRecoveryCodes(I id) => _call(
    () => _users.updateMFARecoveryCodes(userId: _idOf(id)),
    updateProjectUserExceptionOf,
  ).map((codes) => List.unmodifiable(codes.recoveryCodes));

  /// Reads the code of the challenge [challengeId] of the user with [id],
  /// for an application that delivers the code itself. A challenge that is
  /// not there, or no longer works, is `NotFound`: the server answers it
  /// with `user_invalid_token`.
  TaskEither<GetProjectUserException, MfaChallengeCode<I>> mfaChallengeCode(
    I id,
    String challengeId,
  ) =>
      _call(
        () =>
            _users.getMFAChallenge(userId: _idOf(id), challengeId: challengeId),
        (error, stackTrace) => switch (error) {
          AppwriteException(type: 'user_invalid_token') =>
            const GetProjectUserNotFound(),
          _ => getProjectUserExceptionOf(error, stackTrace),
        },
      ).flatMap(
        (challenge) => TaskEither.fromEither(
          _reader
              .mfaCode(challenge.toMap())
              .mapLeft(GetProjectUserMalformed.new),
        ),
      );

  /// Reads the identities of the user with [id]: their accounts at OAuth
  /// providers.
  TaskEither<GetProjectUserException, List<AuthIdentity<I>>> identities(I id) =>
      _call(
        () => _users.listIdentities(
          queries: [
            Query.equal('userId', _idOf(id)),
            Query.limit(maximumPageSize),
          ],
        ),
        getProjectUserExceptionOf,
      ).flatMap(
        (list) => _all(
          list.identities,
          (identity) => _reader.identity(identity.toMap()),
        ),
      );

  /// Reads the user linked to the account [providerUid] at the OAuth
  /// [provider], such as `google`: the two fields of [AuthIdentity] with
  /// these names. `NotFound` when no user is linked to it.
  TaskEither<GetProjectUserException, AuthAccount<I, P, L>> byIdentity({
    required String provider,
    required String providerUid,
  }) =>
      _call(
        () => _users.listIdentities(
          queries: [
            Query.equal('provider', provider),
            Query.equal('providerUid', providerUid),
            Query.limit(1),
          ],
        ),
        getProjectUserExceptionOf,
      ).flatMap(
        (list) => switch (list.identities) {
          [final identity, ...] => get(_reader.toId(identity.userId)),
          _ => TaskEither.left(const GetProjectUserNotFound()),
        },
      );

  /// Unlinks the identity [identityId]: its user no longer signs in through
  /// that provider account.
  TaskEither<UpdateProjectUserException, Unit> deleteIdentity(
    IdentityId identityId,
  ) => _call(
    () => _users.deleteIdentity(identityId: identityId.value),
    updateProjectUserExceptionOf,
  ).map((_) => unit);

  /// Reads the memberships of the user with [id] in teams. The roles are
  /// all in [AuthMembership.unknownRoles]: the users of a spec name none.
  TaskEither<GetProjectUserException, List<AuthMembership<I, Never>>>
  memberships(I id) =>
      _call(
        () => _users.listMemberships(
          userId: _idOf(id),
          queries: [Query.limit(maximumPageSize)],
        ),
        getProjectUserExceptionOf,
      ).flatMap(
        (list) => _all(
          list.memberships,
          (membership) => _reader.membership(
            membership.toMap(),
            toRole: (_) => const Option<Never>.none(),
          ),
        ),
      );

  /// Reads the targets of the user with [id]: the addresses messages reach
  /// them at.
  TaskEither<GetProjectUserException, List<AuthTarget<I>>> targets(I id) =>
      _call(
        () => _users.listTargets(
          userId: _idOf(id),
          queries: [Query.limit(maximumPageSize)],
        ),
        getProjectUserExceptionOf,
      ).flatMap((list) => _all(list.targets, (target) => _target(target)));

  /// Reads the target [targetId] of the user with [id].
  TaskEither<GetProjectUserException, AuthTarget<I>> target(
    I id,
    TargetId targetId,
  ) =>
      _call(
        () => _users.getTarget(userId: _idOf(id), targetId: targetId.value),
        getProjectUserExceptionOf,
      ).flatMap(
        (target) => TaskEither.fromEither(
          _target(target).mapLeft(GetProjectUserMalformed.new),
        ),
      );

  /// Adds a target to the user with [id]: [address] is an email, a phone
  /// number or the token of a device, as [type] says. [providerId] picks the
  /// provider that sends to it, when the project has several; the server
  /// does not check that the provider exists.
  TaskEither<UpdateProjectUserException, AuthTarget<I>> createTarget(
    I id, {
    required enums.MessagingProviderType type,
    required String address,
    Option<TargetId> targetId = const Option.none(),
    Option<String> providerId = const Option.none(),
    Option<String> name = const Option.none(),
  }) =>
      _call(
        () => _users.createTarget(
          userId: _idOf(id),
          targetId: targetId.match(ID.unique, (id) => id.value),
          providerType: type,
          identifier: address,
          providerId: providerId.toNullable(),
          name: name.toNullable(),
        ),
        updateProjectUserExceptionOf,
      ).flatMap(
        (target) => TaskEither.fromEither(
          _target(target).mapLeft(UpdateProjectUserMalformed.new),
        ),
      );

  /// Changes the target [targetId] of the user with [id]: what is given is
  /// written, the rest stays.
  TaskEither<UpdateProjectUserException, AuthTarget<I>> updateTarget(
    I id,
    TargetId targetId, {
    Option<String> address = const Option.none(),
    Option<String> providerId = const Option.none(),
    Option<String> name = const Option.none(),
  }) =>
      _call(
        () => _users.updateTarget(
          userId: _idOf(id),
          targetId: targetId.value,
          identifier: address.toNullable(),
          providerId: providerId.toNullable(),
          name: name.toNullable(),
        ),
        updateProjectUserExceptionOf,
      ).flatMap(
        (target) => TaskEither.fromEither(
          _target(target).mapLeft(UpdateProjectUserMalformed.new),
        ),
      );

  /// Removes the target [targetId] of the user with [id].
  TaskEither<UpdateProjectUserException, Unit> deleteTarget(
    I id,
    TargetId targetId,
  ) => _call(
    () => _users.deleteTarget(userId: _idOf(id), targetId: targetId.value),
    updateProjectUserExceptionOf,
  ).map((_) => unit);

  /// Reads the passkeys of the user with [id].
  TaskEither<GetProjectUserException, List<AuthPasskey>> passkeys(I id) =>
      _call(
        () => _users.listPasskeys(
          userId: _idOf(id),
          queries: [Query.limit(maximumPageSize)],
        ),
        getProjectUserExceptionOf,
      ).flatMap(
        (list) =>
            _all(list.passkeys, (passkey) => _reader.passkey(passkey.toMap())),
      );

  /// Reads the passkey [passkeyId] of the user with [id].
  TaskEither<GetProjectUserException, AuthPasskey> passkey(
    I id,
    PasskeyId passkeyId,
  ) =>
      _call(
        () => _users.getPasskey(userId: _idOf(id), passkeyId: passkeyId.value),
        getProjectUserExceptionOf,
      ).flatMap(
        (passkey) => TaskEither.fromEither(
          _reader.passkey(passkey.toMap()).mapLeft(GetProjectUserMalformed.new),
        ),
      );

  /// Renames the passkey [passkeyId] of the user with [id].
  TaskEither<UpdateProjectUserException, AuthPasskey> renamePasskey(
    I id,
    PasskeyId passkeyId,
    String name,
  ) =>
      _call(
        () => _users.updatePasskey(
          userId: _idOf(id),
          passkeyId: passkeyId.value,
          name: name,
        ),
        updateProjectUserExceptionOf,
      ).flatMap(
        (passkey) => TaskEither.fromEither(
          _reader
              .passkey(passkey.toMap())
              .mapLeft(UpdateProjectUserMalformed.new),
        ),
      );

  /// Removes the passkey [passkeyId] of the user with [id]: it no longer
  /// signs them in.
  TaskEither<UpdateProjectUserException, Unit> deletePasskey(
    I id,
    PasskeyId passkeyId,
  ) => _call(
    () => _users.deletePasskey(userId: _idOf(id), passkeyId: passkeyId.value),
    updateProjectUserExceptionOf,
  ).map((_) => unit);

  Either<MappingFailure, AuthTarget<I>> _target(models.Target target) =>
      Either.tryCatch(
        () => _reader.target(target.toMap()),
        (error, stackTrace) => MappingFailure(
          itemId: target.$id,
          error: error,
          stackTrace: stackTrace,
        ),
      );

  /// Every item of [items] read with [read], or the first that does not
  /// decode.
  static TaskEither<GetProjectUserException, List<T>> _all<S, T>(
    List<S> items,
    Either<MappingFailure, T> Function(S item) read,
  ) => TaskEither.fromEither(
    items
        .map(read)
        .toList()
        .sequenceEither()
        .map(List<T>.unmodifiable)
        .mapLeft(GetProjectUserMalformed.new),
  );

  Either<MappingFailure, AuthSession<I>> _session(models.Session session) =>
      _reader.session(
        session.toMap(),
        toBrowser: (code) => Option.fromNullable(
          enums.Browser.values
              .where((browser) => browser.value == code)
              .firstOrNull,
        ),
      );

  TaskEither<UpdateProjectUserException, AuthAccount<I, P, L>> _read(I id) =>
      _call(
        () => _users.get(userId: _idOf(id)),
        updateProjectUserExceptionOf,
      ).flatMap((user) => _account(user, UpdateProjectUserMalformed.new));

  TaskEither<UpdateProjectUserException, AuthAccount<I, P, L>> _update(
    Future<models.User> Function() request,
  ) => _call(
    request,
    updateProjectUserExceptionOf,
  ).flatMap((user) => _account(user, UpdateProjectUserMalformed.new));

  Either<UpdateProjectUserException, P> _prefs(
    I id,
    Map<String, dynamic> prefs,
  ) => Either.tryCatch(
    () => _reader.toPrefs(prefs),
    (error, stackTrace) => UpdateProjectUserMalformed(
      MappingFailure(itemId: _idOf(id), error: error, stackTrace: stackTrace),
    ),
  );

  TaskEither<E, AuthAccount<I, P, L>> _account<E>(
    models.User user,
    E Function(MappingFailure failure) malformed,
  ) => TaskEither.fromEither(_reader.account(user.toMap()).mapLeft(malformed));

  static TaskEither<E, T> _call<E, T>(
    Future<T> Function() request,
    E Function(Object error, StackTrace stackTrace) classify,
  ) => TaskEither.tryCatch(request, classify);

  /// The id as the server takes it. The id types of the generated packages
  /// are extension types of `String`.
  static String _idOf(Object id) => id as String;
}
