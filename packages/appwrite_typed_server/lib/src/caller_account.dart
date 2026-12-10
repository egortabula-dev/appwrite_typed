import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_server/src/caller_account_exceptions.dart';
import 'package:appwrite_typed_server/src/connection.dart';
import 'package:appwrite_typed_server/src/session.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart' as enums;
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';

/// What an error thrown by reading the account of the caller means.
GetCallerException getCallerExceptionOf(Object error, StackTrace stackTrace) =>
    switch (error) {
      _ when isNoConnection(error) => const GetCallerNoConnection(),
      AppwriteException(type: final type?) when _signedOut.contains(type) =>
        const GetCallerNotSignedIn(),
      AppwriteException(type: 'user_blocked') => const GetCallerBlocked(),
      AppwriteException(type: 'user_more_factors_required') =>
        const GetCallerMfaRequired(),
      AppwriteException(type: final type?) when _missing.contains(type) =>
        const GetCallerNotFound(),
      AppwriteException(code: 401 || 403) => const GetCallerForbidden(),
      AppwriteException(code: 429) => const GetCallerRateLimited(),
      AppwriteException(serverErrorCode: final code?) => GetCallerServerError(
        code,
      ),
      _ => GetCallerUnexpected(error, stackTrace),
    };

/// What an error thrown by changing the account of the caller means.
UpdateCallerException updateCallerExceptionOf(
  Object error,
  StackTrace stackTrace,
) => switch (error) {
  _ when isNoConnection(error) => const UpdateCallerNoConnection(),
  AppwriteException(type: final type?) when _signedOut.contains(type) =>
    const UpdateCallerNotSignedIn(),
  AppwriteException(type: 'user_blocked') => const UpdateCallerBlocked(),
  AppwriteException(type: 'user_more_factors_required') =>
    const UpdateCallerMfaRequired(),
  AppwriteException(type: 'user_invalid_credentials') =>
    const UpdateCallerWrongPassword(),
  AppwriteException(type: final type?) when _missing.contains(type) =>
    const UpdateCallerNotFound(),
  AppwriteException(type: final type?) when _taken.contains(type) =>
    const UpdateCallerAlreadyExists(),
  AppwriteException(type: 'password_recently_used') =>
    const UpdateCallerPasswordRejected(PasswordRejection.recentlyUsed),
  AppwriteException(type: 'password_personal_data') =>
    const UpdateCallerPasswordRejected(PasswordRejection.personalData),
  AppwriteException(code: 401 || 403) => const UpdateCallerForbidden(),
  AppwriteException(code: 429) => const UpdateCallerRateLimited(),
  AppwriteException(code: 400, :final message) => UpdateCallerRejected(
    Option.fromNullable(message),
  ),
  AppwriteException(serverErrorCode: final code?) => UpdateCallerServerError(
    code,
  ),
  _ => UpdateCallerUnexpected(error, stackTrace),
};

/// The types of the answers that say the client speaks for nobody: no JWT
/// or session, or one that is not valid any more.
const _signedOut = {
  'general_unauthorized_scope',
  'user_unauthorized',
  'user_jwt_invalid',
  'user_session_not_found_current',
};

/// The types of the answers that say a session or an identity is not
/// there.
const _missing = {'user_session_not_found', 'user_identity_not_found'};

/// The types of the answers that say an email or a phone number belongs to
/// another account. The server checks the target of the address first.
const _taken = {
  'user_target_already_exists',
  'user_email_already_exists',
  'user_phone_already_exists',
};

/// The account of the caller: the user whose JWT or session the client of
/// [Account] carries, as `AppwriteServer.asUser` gives it to a function.
///
/// Everything here acts as that user, with their rights, not with the API
/// key: a function reads and changes the account of who called it. What
/// needs a key, such as the accounts of other users, is the users client.
///
/// The generated client of the caller is this class with the types of the
/// spec: the id, the preferences and the labels of `users`.
base class CallerAccount<I extends Object, P, L> {
  /// Creates a [CallerAccount] that reads the account with [reader] and
  /// writes the preferences with [fromPrefs].
  ///
  /// [client] is the name of the client for [observer]. Every call waits
  /// [timeout] at most; a read is repeated as [retry] says.
  CallerAccount({
    required Account account,
    required AccountReader<I, P, L> reader,
    required Map<String, dynamic> Function(P prefs) fromPrefs,
    String client = 'CallerAccount',
    Option<ClientObserver> observer = const Option.none(),
    Option<Duration> timeout = const Some(defaultCallTimeout),
    Option<RetryPolicy> retry = const Option.none(),
  }) : _account = account,
       _reader = reader,
       _fromPrefs = fromPrefs,
       _client = client,
       _observer = observer,
       _timeout = timeout,
       _retry = retry;

  final Account _account;
  final AccountReader<I, P, L> _reader;
  final Map<String, dynamic> Function(P prefs) _fromPrefs;
  final String _client;
  final Option<ClientObserver> _observer;
  final Option<Duration> _timeout;
  final Option<RetryPolicy> _retry;

  /// Reads the account of the caller.
  TaskEither<GetCallerException, AuthAccount<I, P, L>> get() => _read(
    'get',
    () => _account.get(),
  ).flatMap((user) => _decode(_reader.account(user.toMap())));

  /// Reads the sessions of the caller: every device they are signed in on.
  /// A session that does not decode fails the whole list.
  TaskEither<GetCallerException, List<AuthSession<I>>> sessions() =>
      _read('sessions', () => _account.listSessions()).flatMap(
        (list) => _decode(
          list.sessions
              .map(_session)
              .toList()
              .sequenceEither()
              .map(List<AuthSession<I>>.unmodifiable),
        ),
      );

  /// Reads the session [id] of the caller, or the one the client speaks
  /// through when [id] is `None`.
  TaskEither<GetCallerException, AuthSession<I>> session({
    Option<SessionId> id = const Option.none(),
  }) => _read(
    'session',
    () => _account.getSession(sessionId: _sessionOf(id)),
    id.map((id) => id.value),
  ).flatMap((session) => _decode(_session(session)));

  /// Reads the identities of the caller: their accounts at OAuth
  /// providers.
  TaskEither<GetCallerException, List<AuthIdentity<I>>> identities() =>
      _read('identities', () => _account.listIdentities()).flatMap(
        (list) => _decode(
          list.identities
              .map((identity) => _reader.identity(identity.toMap()))
              .toList()
              .sequenceEither()
              .map(List<AuthIdentity<I>>.unmodifiable),
        ),
      );

  /// Reads the second factors the caller can pass.
  TaskEither<GetCallerException, Set<MfaFactor>> mfaFactors() => _read(
    'mfaFactors',
    () => _account.listMFAFactors(),
  ).map((factors) => MfaFactor.available(factors.toMap()));

  /// Changes the name of the caller.
  TaskEither<UpdateCallerException, AuthAccount<I, P, L>> updateName(
    String name,
  ) => _change('updateName', () => _account.updateName(name: name));

  /// Changes the email of the caller, confirmed with their current
  /// [password]. The new email is not verified.
  TaskEither<UpdateCallerException, AuthAccount<I, P, L>> updateEmail({
    required String email,
    required String password,
  }) => _change(
    'updateEmail',
    () => _account.updateEmail(email: email, password: password),
  );

  /// Changes the phone number of the caller, confirmed with their current
  /// [password]. The new number is not verified.
  TaskEither<UpdateCallerException, AuthAccount<I, P, L>> updatePhone({
    required String phone,
    required String password,
  }) => _change(
    'updatePhone',
    () => _account.updatePhone(phone: phone, password: password),
  );

  /// Changes the password of the caller to [password], confirmed with the
  /// current one, [oldPassword]. An account that has no password yet, such
  /// as one made through OAuth, gives `None`.
  TaskEither<UpdateCallerException, AuthAccount<I, P, L>> updatePassword({
    required String password,
    required Option<String> oldPassword,
  }) => _change(
    'updatePassword',
    () => _account.updatePassword(
      password: password,
      oldPassword: oldPassword.toNullable(),
    ),
  );

  /// Replaces the preferences of the caller with [prefs].
  TaskEither<UpdateCallerException, AuthAccount<I, P, L>> updatePrefs(
    P prefs,
  ) => _change(
    'updatePrefs',
    () => _account.updatePrefs(prefs: _fromPrefs(prefs)),
  );

  /// Asks for a second factor at every sign-in of the caller from now on.
  TaskEither<UpdateCallerException, AuthAccount<I, P, L>> enableMfa() =>
      _change('enableMfa', () => _account.updateMFA(mfa: true));

  /// Stops asking for a second factor at the sign-ins of the caller.
  TaskEither<UpdateCallerException, AuthAccount<I, P, L>> disableMfa() =>
      _change('disableMfa', () => _account.updateMFA(mfa: false));

  /// Blocks the account of the caller, as they asked: they can no longer
  /// sign in, and their sessions stop working. Only a key unblocks it.
  TaskEither<UpdateCallerException, Unit> deactivate() =>
      _write('deactivate', () => _account.updateStatus()).map((_) => unit);

  /// Ends the session [id] of the caller, or the one the client speaks
  /// through when [id] is `None`: that device is signed out.
  TaskEither<UpdateCallerException, Unit> endSession({
    Option<SessionId> id = const Option.none(),
  }) => _write(
    'endSession',
    () => _account.deleteSession(sessionId: _sessionOf(id)),
    id.map((id) => id.value),
  ).map((_) => unit);

  /// Ends every session of the caller, the current one too: they are
  /// signed out on every device.
  TaskEither<UpdateCallerException, Unit> endAllSessions() => _write(
    'endAllSessions',
    () => _account.deleteSessions(),
  ).map((_) => unit);

  /// Ends every session of the caller but the one the client speaks
  /// through: they stay signed in here and are signed out everywhere else.
  TaskEither<UpdateCallerException, Unit> endOtherSessions() => _write(
    'endOtherSessions',
    () => _account.deleteSessions(current: false),
  ).map((_) => unit);

  /// Removes the identity [id] of the caller: their account at that OAuth
  /// provider no longer signs them in.
  TaskEither<UpdateCallerException, Unit> removeIdentity(IdentityId id) =>
      _write(
        'removeIdentity',
        () => _account.deleteIdentity(identityId: id.value),
        Some(id.value),
      ).map((_) => unit);

  ClientCall _call(String method, Option<String> itemId) => ClientCall(
    client: _client,
    method: method,
    targetKind: CallTargetKind.account,
    target: 'account',
    itemId: itemId,
  );

  TaskEither<GetCallerException, T> _read<T>(
    String method,
    Future<T> Function() request, [
    Option<String> itemId = const Option.none(),
  ]) {
    final call = _call(method, itemId);
    return TaskEither.tryCatch(request, getCallerExceptionOf)
        .retried(_retry, _observer, call, within: _timeout)
        .timedOut(_timeout, GetCallerTimedOut.new)
        .observed(_observer, call);
  }

  TaskEither<UpdateCallerException, T> _write<T>(
    String method,
    Future<T> Function() request, [
    Option<String> itemId = const Option.none(),
  ]) => TaskEither.tryCatch(request, updateCallerExceptionOf)
      .timedOut(_timeout, UpdateCallerTimedOut.new)
      .observed(_observer, _call(method, itemId));

  TaskEither<UpdateCallerException, AuthAccount<I, P, L>> _change(
    String method,
    Future<models.User> Function() request,
  ) => _write(method, request).flatMap(
    (user) => TaskEither.fromEither(
      _reader.account(user.toMap()).mapLeft(UpdateCallerMalformed.new),
    ),
  );

  static TaskEither<GetCallerException, T> _decode<T>(
    Either<MappingFailure, T> read,
  ) => TaskEither.fromEither(read.mapLeft(GetCallerMalformed.new));

  Either<MappingFailure, AuthSession<I>> _session(models.Session session) =>
      _reader.session(
        session.toMap(),
        toBrowser: (code) => Option.fromNullable(
          enums.Browser.values
              .where((browser) => browser.value == code)
              .firstOrNull,
        ),
      );

  static String _sessionOf(Option<SessionId> id) =>
      id.map((id) => id.value).getOrElse(() => 'current');
}
