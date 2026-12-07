import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/enums.dart';
import 'package:appwrite/models.dart' as models;
import 'package:appwrite_typed/src/account_events.dart';
import 'package:appwrite_typed/src/account_extras.dart';
import 'package:appwrite_typed/src/auth_exceptions.dart';
import 'package:appwrite_typed/src/auth_store.dart';
import 'package:appwrite_typed/src/auth_token_exceptions.dart';
import 'package:appwrite_typed/src/call_timeout.dart';
import 'package:appwrite_typed/src/country_code.dart';
import 'package:appwrite_typed/src/failures.dart';
import 'package:appwrite_typed/src/identities.dart';
import 'package:appwrite_typed/src/jwt.dart';
import 'package:appwrite_typed/src/mapping_failure.dart';
import 'package:appwrite_typed/src/mfa.dart';
import 'package:appwrite_typed/src/row_events.dart';
import 'package:appwrite_typed/src/team_exceptions.dart';
import 'package:appwrite_typed/src/teams.dart';
import 'package:appwrite_typed/src/unknown_values.dart';
import 'package:appwrite_typed/src/user_photo.dart';
import 'package:fpdart/fpdart.dart';
import 'package:rxdart/rxdart.dart';

/// The account of a user of the project.
///
/// [I] is the type of its id, [P] the type of its preferences and [L] the
/// type of its labels.
final class AuthAccount<I, P, L> implements ReportsUnknownValues {
  /// Creates an [AuthAccount].
  const AuthAccount({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.isEmailVerified,
    required this.isPhoneVerified,
    required this.hasMfa,
    required this.isActive,
    required this.labels,
    required this.unknownLabels,
    required this.prefs,
    required this.targets,
    required this.registeredAt,
  });

  /// The id of the account.
  final I id;

  /// The name, when the account has one.
  final Option<String> name;

  /// The email, when the account has one.
  final Option<String> email;

  /// The phone number, when the account has one.
  final Option<String> phone;

  /// Whether the email is verified.
  final bool isEmailVerified;

  /// Whether the phone number is verified.
  final bool isPhoneVerified;

  /// Whether a second factor is required to sign in.
  final bool hasMfa;

  /// Whether the account is active, as opposed to blocked.
  final bool isActive;

  /// The labels of the account that the spec knows.
  final Set<L> labels;

  /// The labels of the account that the spec does not list.
  final Set<String> unknownLabels;

  /// The preferences of the account.
  final P prefs;

  /// The targets of the account: its email, its phone number and the
  /// devices registered for push notifications. Any of them can be
  /// subscribed to a messaging topic.
  final List<AuthTarget<I>> targets;

  /// The [targets] that are the email of the account.
  List<AuthEmailTarget<I>> get emailTargets =>
      targets.whereType<AuthEmailTarget<I>>().toList();

  /// The [targets] that are the phone number of the account.
  List<AuthSmsTarget<I>> get smsTargets =>
      targets.whereType<AuthSmsTarget<I>>().toList();

  /// The [targets] that are devices registered for push notifications.
  List<AuthPushTarget<I>> get pushTargets =>
      targets.whereType<AuthPushTarget<I>>().toList();

  /// When the account was created.
  final DateTime registeredAt;

  /// The values of enum preferences that this build does not know.
  ///
  /// The labels in [unknownLabels] are not among them: the spec lists the
  /// labels the application needs, and the server may have others for its
  /// own use.
  @override
  Iterable<UnknownEnumValue> get unknownValues => switch (prefs) {
    final ReportsUnknownValues prefs => prefs.unknownValues,
    _ => const [],
  };

  @override
  String toString() => 'AuthAccount(id: $id, name: $name, email: $email)';
}

/// The id of a session.
extension type const SessionId(String value) implements Object {}

/// How a session was started.
enum SessionKind {
  /// With an email and a password.
  emailPassword('email'),

  /// Without credentials, as a guest account.
  anonymous('anonymous'),

  /// With a link sent by email.
  magicUrl('magic-url'),

  /// With a code sent to a phone.
  phone('phone'),

  /// With a one-time secret: a code sent by email, or a token made on the
  /// server. The server gives both the same name; after a code sent by email
  /// the factors of the session hold `email`.
  token('token'),

  /// Through another provider, such as an OAuth provider. Its name is in
  /// [AuthSession.provider].
  other('');

  const SessionKind(this.value);

  /// The name the server gives to this way of signing in.
  final String value;
}

/// A session of an account. [I] is the type of the account id.
final class AuthSession<I> {
  /// Creates an [AuthSession].
  const AuthSession({
    required this.id,
    required this.userId,
    required this.kind,
    required this.provider,
    required this.isCurrent,
    required this.createdAt,
    required this.expiresAt,
    required this.factors,
    required this.clientName,
    required this.osName,
    required this.deviceName,
    required this.countryCode,
    required this.browser,
    required this.ip,
  });

  /// The id of the session.
  final SessionId id;

  /// The account the session belongs to.
  final I userId;

  /// How the session was started.
  final SessionKind kind;

  /// The name of the provider as the server sends it, such as `email` or
  /// `google`.
  final String provider;

  /// Whether this is the session the requests are made with.
  final bool isCurrent;

  /// When the session was started.
  final DateTime createdAt;

  /// When the session ends.
  final DateTime expiresAt;

  /// The factors the user proved, such as `password`.
  final Set<String> factors;

  /// The name of the client application, when the server recognised it.
  final Option<String> clientName;

  /// The name of the operating system, when the server recognised it.
  final Option<String> osName;

  /// The name of the device, when the server recognised it.
  final Option<String> deviceName;

  /// The country the session was started from.
  final Option<CountryCode> countryCode;

  /// The browser the session was started in, when it was one the server
  /// knows. Its icon is a `BrowserImage`.
  final Option<Browser> browser;

  /// The address the session was started from.
  final String ip;

  @override
  String toString() =>
      'AuthSession(id: $id, kind: $kind, isCurrent: $isCurrent)';
}

/// Whether somebody is signed in. [U] is the type of the account.
sealed class AuthState<U> {
  const AuthState();
}

/// It is not known yet: nothing has asked the server.
final class AuthUnknown<U> extends AuthState<U> {
  /// Creates an [AuthUnknown].
  const AuthUnknown();

  @override
  String toString() => 'AuthUnknown()';
}

/// Nobody is signed in.
final class SignedOut<U> extends AuthState<U> {
  /// Creates a [SignedOut].
  const SignedOut();

  @override
  String toString() => 'SignedOut()';
}

/// [user] is signed in.
final class SignedIn<U> extends AuthState<U> {
  /// Creates a [SignedIn].
  const SignedIn(this.user, {this.isConfirmed = true});

  /// The account that is signed in.
  final U user;

  /// Whether the server said so. False while [user] is what the [AuthStore]
  /// kept from an earlier launch and the server has not answered yet, or
  /// cannot be reached: the account may have changed since, or may be
  /// signed out or blocked by now.
  final bool isConfirmed;

  @override
  String toString() => 'SignedIn($user${isConfirmed ? '' : ', not confirmed'})';
}

/// The first step of the sign-in is done, but the account asks for a second
/// factor. The session exists, yet the server refuses everything else until
/// a challenge for one of [factors] is confirmed.
final class MfaRequired<U> extends AuthState<U> {
  /// Creates an [MfaRequired].
  const MfaRequired(this.factors);

  /// The second factors the account can use.
  final Set<MfaFactor> factors;

  @override
  String toString() => 'MfaRequired($factors)';
}

/// A code the server sent by email, waiting to be confirmed.
///
/// Returned by the method that sends the code and accepted only by the
/// method that confirms it, so the two calls cannot be mismatched.
sealed class EmailCodeChallenge<I> {
  const EmailCodeChallenge._({
    required this.userId,
    required this.expiresAt,
    required this.phrase,
  });

  /// The account the code was sent for.
  ///
  /// When a recovery code was asked for an email nobody registered, this is
  /// an id the server made up: the challenge looks the same either way.
  final I userId;

  /// When the code stops working.
  final DateTime expiresAt;

  /// The phrase the email shows next to the code, when one was asked for.
  /// Showing the same phrase in the application lets the user tell a real
  /// email from a forged one.
  final Option<String> phrase;
}

/// A code that verifies the email of the account, waiting to be confirmed.
final class EmailVerificationChallenge<I> extends EmailCodeChallenge<I> {
  /// Creates an [EmailVerificationChallenge].
  const EmailVerificationChallenge({
    required super.userId,
    required super.expiresAt,
    required super.phrase,
  }) : super._();

  @override
  String toString() => 'EmailVerificationChallenge(expiresAt: $expiresAt)';
}

/// A code that resets the password of an account, waiting to be confirmed.
final class RecoveryChallenge<I> extends EmailCodeChallenge<I> {
  /// Creates a [RecoveryChallenge].
  const RecoveryChallenge({
    required super.userId,
    required super.expiresAt,
    required super.phrase,
  }) : super._();

  @override
  String toString() => 'RecoveryChallenge(expiresAt: $expiresAt)';
}

/// A code that signs in, sent by email and waiting to be confirmed.
final class EmailSignInChallenge<I> extends EmailCodeChallenge<I> {
  /// Creates an [EmailSignInChallenge].
  const EmailSignInChallenge({
    required super.userId,
    required super.expiresAt,
    required super.phrase,
  }) : super._();

  @override
  String toString() => 'EmailSignInChallenge(expiresAt: $expiresAt)';
}

/// A code that signs in, sent by SMS and waiting to be confirmed.
///
/// Returned by the method that sends the code and accepted only by the
/// method that confirms it, so the two calls cannot be mismatched.
final class PhoneSignInChallenge<I> {
  /// Creates a [PhoneSignInChallenge].
  const PhoneSignInChallenge({required this.userId, required this.expiresAt});

  /// The account the code was sent for.
  final I userId;

  /// When the code stops working.
  final DateTime expiresAt;

  @override
  String toString() => 'PhoneSignInChallenge(expiresAt: $expiresAt)';
}

/// A code that verifies the phone of the account, sent by SMS and waiting
/// to be confirmed.
final class PhoneVerificationChallenge<I> {
  /// Creates a [PhoneVerificationChallenge].
  const PhoneVerificationChallenge({
    required this.userId,
    required this.expiresAt,
  });

  /// The account the code was sent for.
  final I userId;

  /// When the code stops working.
  final DateTime expiresAt;

  @override
  String toString() => 'PhoneVerificationChallenge(expiresAt: $expiresAt)';
}

/// What is known about a link that signs in, once it is sent.
final class MagicLinkSent {
  /// Creates a [MagicLinkSent].
  const MagicLinkSent({required this.expiresAt, required this.phrase});

  /// When the link stops working.
  final DateTime expiresAt;

  /// The phrase the email shows next to the link, when one was asked for.
  final Option<String> phrase;

  @override
  String toString() => 'MagicLinkSent(expiresAt: $expiresAt)';
}

/// What a link from an email of the server asks the application to do.
///
/// The server sends the user back to the address the application gave, with
/// the id of the account and a secret added. [AuthCallback.parse] reads such
/// an address; the result goes to the method that finishes the job.
sealed class AuthCallback {
  const AuthCallback._({
    required this.userId,
    required this.secret,
    required this.expiresAt,
  });

  /// The name of the query parameter that says what a link is for.
  static const actionParameter = 'authAction';

  /// Reads the address the user came back by. `None` when it is not a link
  /// of this kind.
  static Option<AuthCallback> parse(Uri uri) => switch ((
    uri.queryParameters[actionParameter],
    uri.queryParameters['userId'],
    uri.queryParameters['secret'],
  )) {
    (final String action, final String userId, final String secret)
        when userId.isNotEmpty && secret.isNotEmpty =>
      switch ((
        action,
        Option.fromNullable(
          uri.queryParameters['expire'],
        ).flatMap((expire) => Option.fromNullable(DateTime.tryParse(expire))),
      )) {
        (EmailVerificationCallback._action, final expiresAt) => Option.of(
          EmailVerificationCallback._(
            userId: userId,
            secret: secret,
            expiresAt: expiresAt,
          ),
        ),
        (MagicLinkCallback._action, final expiresAt) => Option.of(
          MagicLinkCallback._(
            userId: userId,
            secret: secret,
            expiresAt: expiresAt,
          ),
        ),
        (RecoveryCallback._action, final expiresAt) => Option.of(
          RecoveryCallback._(
            userId: userId,
            secret: secret,
            expiresAt: expiresAt,
          ),
        ),
        _ => const Option.none(),
      },
    _ => const Option.none(),
  };

  /// The id of the account the link is for, as the server wrote it.
  final String userId;

  /// The secret of the link. Not shown by [toString].
  final String secret;

  /// When the link stops working, when the server said.
  final Option<DateTime> expiresAt;
}

/// A link that verifies the email of the account.
final class EmailVerificationCallback extends AuthCallback {
  const EmailVerificationCallback._({
    required super.userId,
    required super.secret,
    required super.expiresAt,
  }) : super._();

  static const _action = 'verifyEmail';

  @override
  String toString() => 'EmailVerificationCallback(userId: $userId)';
}

/// A link that lets the user set a new password.
final class RecoveryCallback extends AuthCallback {
  const RecoveryCallback._({
    required super.userId,
    required super.secret,
    required super.expiresAt,
  }) : super._();

  static const _action = 'recoverPassword';

  @override
  String toString() => 'RecoveryCallback(userId: $userId)';
}

/// A link that signs the user in.
final class MagicLinkCallback extends AuthCallback {
  const MagicLinkCallback._({
    required super.userId,
    required super.secret,
    required super.expiresAt,
  }) : super._();

  static const _action = 'magicLink';

  @override
  String toString() => 'MagicLinkCallback(userId: $userId)';
}

/// Everything an auth client does with the account of the current user.
///
/// The generated client is a thin wrapper around this class: it fixes the
/// types of the id, the preferences and the labels.
///
/// The class keeps the state of signing in and announces every change of it
/// on [state]. One instance must serve the whole application; call [close]
/// when it is no longer needed.
final class AccountAuth<I extends Object, P, L> {
  /// Creates an [AccountAuth].
  AccountAuth({
    required this._account,
    required this._toId,
    required this._toPrefs,
    required this._fromPrefs,
    required this._toLabel,
    this._store = const Option.none(),
    this._realtime = const Option.none(),
    this._teams = const Option.none(),
  }) {
    _keeping = _store.map(
      (store) => _state.stream
          .asyncMap((state) => _keep(store, state))
          .listen(
            (_) {},
          ),
    );
  }

  final Account _account;
  final I Function(String id) _toId;
  final P Function(Map<String, dynamic> prefs) _toPrefs;
  final Map<String, dynamic> Function(P prefs) _fromPrefs;
  final Option<L> Function(String label) _toLabel;
  final Option<AuthStore> _store;
  final Option<Realtime> _realtime;
  final Option<Teams> _teams;

  /// The accounts as the server described them, to keep them as they came.
  final _described = Expando<models.User>();

  late final Option<StreamSubscription<void>> _keeping;

  /// The last change of the preferences: each waits for the one before.
  Future<void> _prefsChange = Future.value();

  final _state = BehaviorSubject<AuthState<AuthAccount<I, P, L>>>.seeded(
    const AuthUnknown(),
  );

  /// The shortest password the server accepts.
  static const minimumPasswordLength = 8;

  /// The longest password the server accepts.
  static const maximumPasswordLength = 256;

  /// The longest a JWT can live.
  static const maximumJwtLifetime = Duration(hours: 1);

  /// Whether somebody is signed in, now and after every change.
  ///
  /// A new listener gets the current state at once. It is [AuthUnknown]
  /// until [restore] or a sign-in has asked the server.
  ///
  /// A session can end without this client: on another device, by an
  /// administrator, by its time. The server says so to any request about the
  /// account, and the state becomes [SignedOut] then; the method that asked
  /// still returns its failure. The requests of tables and files do not
  /// tell: to them the server answers as to a guest.
  ValueStream<AuthState<AuthAccount<I, P, L>>> get state => _state.stream;

  /// Asks the server who is signed in and announces the answer on [state].
  ///
  /// Meant for the start of the application. `None` means nobody is signed
  /// in; that is not a failure. On a failure the state stays as it was, except
  /// for [GetAuthUserBlocked]: a blocked account is [SignedOut].
  ///
  /// With an [AuthStore], the account kept from the last launch is announced
  /// first, as [SignedIn] that is not confirmed, and then replaced by the
  /// answer of the server. When the server cannot be reached, the kept
  /// account stays: the failure is returned, the state is still [SignedIn],
  /// not confirmed.
  TaskEither<GetAuthUserException, Option<AuthAccount<I, P, L>>> restore() =>
      _showKept<GetAuthUserException>()
          .flatMap(
            (_) =>
                TaskEither<GetAuthUserException, Option<models.User>>.tryCatch(
                  () => _account.get().then(Option.of),
                  GetAuthUserException.fromError,
                ),
          )
          .orElse<GetAuthUserException>(
            (exception) => switch (exception) {
              // The server answers a guest with 401: nobody is signed in.
              GetAuthUserUnexpected(error: AppwriteException(code: 401)) =>
                TaskEither.right(const Option.none()),
              GetAuthUserMfaRequired() => _mfaRequired(
                GetAuthUserMfaRequired.new,
              ),
              // Nothing a blocked account asks for is answered.
              GetAuthUserBlocked() => TaskEither.left(
                _announce(exception, const SignedOut()),
              ),
              _ => TaskEither.left(exception),
            },
          )
          .chainEither(
            (user) => user.match(
              () => const Right<GetAuthUserException, Option<Never>>(
                Option.none(),
              ),
              (user) => _toAccount(user)
                  .mapLeft<GetAuthUserException>(GetAuthUserMalformedUser.new)
                  .map(Option.of),
            ),
          )
          .map(
            (user) => _announce(
              user,
              user.match(
                () => const SignedOut(),
                SignedIn.new,
              ),
            ),
          );

  /// While somebody listens, follows the account on the server through
  /// Realtime and announces on [state] what happens to it elsewhere: the
  /// session is ended on another device, the account is blocked, its name is
  /// changed. The stream itself gives only what went wrong.
  ///
  /// Without a listener nothing is watched, and no connection is held. Listen
  /// for as long as it is needed, the whole life of the application or one
  /// screen; signing in and out meanwhile is taken care of. The server is asked
  /// about the account when the watching starts and when an event comes.
  ///
  /// When the connection is lost the stream gives [WatchNoConnection]. The
  /// server does not send again what happened meanwhile, so it is asked about
  /// the account once the connection is back. A question that fails gives
  /// [WatchReadFailed], and is asked again only after the next event or
  /// reconnect. The connection is shared by
  /// the streams of one [Realtime] and stays
  /// with the one it was opened for: when the application has streams before
  /// signing in, give this client a [Realtime] of its own.
  ///
  /// An answer is waited for no longer than [timeout]. An [AccountAuth]
  /// without a [Realtime] gives an empty stream.
  Stream<WatchException> watch({
    Option<Duration> timeout = const Some(defaultCallTimeout),
  }) => _realtime.match(
    Stream.empty,
    (realtime) => _state.stream
        .map(
          (state) => switch (state) {
            SignedIn(:final user) => Option.of(user.id),
            _ => Option<I>.none(),
          },
        )
        // With the client closed there is nothing to follow.
        .endWith(const Option.none())
        .distinct()
        .switchMap(
          (user) => user.match(
            Stream.empty,
            (_) => watchAccount(
              realtime: realtime,
              ask: () => _inquire(timeout),
              isKnown: _isKnown,
            ),
          ),
        ),
  );

  /// Asks the server about the signed-in account and announces the answer
  /// when it is news. Gives why there is none.
  Future<Option<WatchException>> _inquire(Option<Duration> timeout) async {
    final asked = _state.value;
    final answer = await _ask(_account.get, GetAuthUserException.fromError)
        .orElse<GetAuthUserException>(
          (exception) => switch (exception) {
            GetAuthUserMfaRequired() when identical(asked, _state.value) =>
              _mfaRequired(GetAuthUserMfaRequired.new),
            _ => TaskEither.left(exception),
          },
        )
        .chainEither(
          (user) => _toAccount(user).mapLeft(GetAuthUserMalformedUser.new),
        )
        .timedOut(timeout, GetAuthUserTimedOut.new)
        .run();
    return answer.match(
      // That nobody is signed in any more is an answer, not a problem.
      (exception) => _state.value is SignedIn
          ? Option.of(switch (exception) {
              GetAuthUserMalformedUser(:final failure) => WatchMalformed(
                failure,
              ),
              UnexpectedFailure(:final error, :final stackTrace) =>
                WatchUnexpected(error, stackTrace),
              _ => WatchReadFailed(exception),
            })
          : const Option.none(),
      (user) {
        if (identical(asked, _state.value) && !_isShown(user)) {
          _announce(user, SignedIn(user));
        }
        return const Option.none();
      },
    );
  }

  /// Whether [state] has the account as it is in [user] already.
  bool _isShown(AuthAccount<I, P, L> user) => switch (_state.value) {
    SignedIn(user: final shown, isConfirmed: true) => switch ((
      _described[shown],
      _described[user],
    )) {
      (final before?, final now?) => _toKept(before) == _toKept(now),
      _ => false,
    },
    _ => false,
  };

  /// Whether [state] has the account as it was at [updatedAt], or later.
  bool _isKnown(String updatedAt) => switch (_state.value) {
    SignedIn(:final user, isConfirmed: true) => switch ((
      DateTime.tryParse(_described[user]?.$updatedAt ?? ''),
      DateTime.tryParse(updatedAt),
    )) {
      (final shown?, final changed?) => !shown.isBefore(changed),
      _ => false,
    },
    _ => false,
  };

  /// Creates an account. Nobody is signed in by it: sign in afterwards.
  ///
  /// The length of [password] is checked before anything is sent.
  TaskEither<SignUpException, AuthAccount<I, P, L>> signUp({
    required String email,
    required String password,
    Option<String> name = const Option.none(),
    Option<I> userId = const Option.none(),
  }) =>
      TaskEither<SignUpException, String>.fromPredicate(
            password,
            _isAcceptable,
            (_) => const SignUpInvalidPassword(),
          )
          .flatMap(
            (password) => TaskEither.tryCatch(
              () => _account.create(
                userId: userId.map((id) => id as String).getOrElse(ID.unique),
                email: email,
                password: password,
                name: name.toNullable(),
              ),
              SignUpException.fromError,
            ),
          )
          .chainEither(
            (user) => _toAccount(user).mapLeft(SignUpMalformedUser.new),
          );

  /// Signs in with an email and a password and announces it on [state].
  ///
  /// The session lasts as long as the project allows, or [duration] when it
  /// is given and shorter.
  TaskEither<SignInException, AuthAccount<I, P, L>> signInWithEmailPassword({
    required String email,
    required String password,
    Option<Duration> duration = const Option.none(),
  }) => _signIn(
    () => _account.createEmailPasswordSession(
      email: email,
      password: password,
      duration: duration.map((d) => d.inSeconds).toNullable(),
    ),
  );

  /// Sends a code that signs in to [email].
  ///
  /// When [email] has no account, the server creates one, with [userId] when
  /// it is given: signing in by a code is signing up too. With [withPhrase]
  /// the email also shows a phrase, returned in the challenge.
  TaskEither<RequestSignInException, EmailSignInChallenge<I>> sendSignInCode({
    required String email,
    bool withPhrase = false,
    Option<I> userId = const Option.none(),
  }) =>
      TaskEither.tryCatch(
        () => _account.createEmailToken(
          userId: userId.map((id) => id as String).getOrElse(ID.unique),
          email: email,
          phrase: withPhrase,
        ),
        RequestSignInException.fromError,
      ).map(
        (token) => EmailSignInChallenge(
          userId: _toId(token.userId),
          expiresAt: _expiry(token),
          phrase: _present(token.phrase),
        ),
      );

  /// Signs in with the [code] the user got for [challenge] and announces it
  /// on [state].
  TaskEither<SignInException, AuthAccount<I, P, L>> signInWithEmailCode(
    EmailSignInChallenge<I> challenge, {
    required String code,
  }) => _signIn(
    () => _account.createSession(
      userId: challenge.userId as String,
      secret: code,
    ),
  );

  /// Sends a code that signs in to [phone] by SMS.
  ///
  /// [phone] is in the international format: a plus and up to fifteen
  /// digits. When [phone] has no account, the server creates one, with
  /// [userId] when it is given: signing in by a code is signing up too.
  ///
  /// A server that has no SMS provider gives [RequestSignInSmsUnavailable],
  /// even for a mock number of the project.
  TaskEither<RequestSignInException, PhoneSignInChallenge<I>>
  sendPhoneSignInCode({
    required String phone,
    Option<I> userId = const Option.none(),
  }) =>
      TaskEither.tryCatch(
        () => _account.createPhoneToken(
          userId: userId.map((id) => id as String).getOrElse(ID.unique),
          phone: phone,
        ),
        RequestSignInException.fromError,
      ).map(
        (token) => PhoneSignInChallenge(
          userId: _toId(token.userId),
          expiresAt: _expiry(token),
        ),
      );

  /// Signs in with the [code] the user got by SMS for [challenge] and
  /// announces it on [state]. The phone of the account becomes confirmed.
  TaskEither<SignInException, AuthAccount<I, P, L>> signInWithPhoneCode(
    PhoneSignInChallenge<I> challenge, {
    required String code,
  }) => _signIn(
    () => _account.createSession(
      userId: challenge.userId as String,
      secret: code,
    ),
  );

  /// Sends a link that signs in to [email].
  ///
  /// The link leads to [returnTo], whose host must be registered as a
  /// platform of the project. Give the address the user comes back by to
  /// [AuthCallback.parse]. When [email] has no account, the server creates
  /// one, with [userId] when it is given.
  TaskEither<RequestSignInException, MagicLinkSent> sendMagicLink({
    required String email,
    required Uri returnTo,
    bool withPhrase = false,
    Option<I> userId = const Option.none(),
  }) =>
      TaskEither.tryCatch(
        () => _account.createMagicURLToken(
          userId: userId.map((id) => id as String).getOrElse(ID.unique),
          email: email,
          url: _marked(returnTo, MagicLinkCallback._action),
          phrase: withPhrase,
        ),
        RequestSignInException.fromError,
      ).map(
        (token) => MagicLinkSent(
          expiresAt: _expiry(token),
          phrase: _present(token.phrase),
        ),
      );

  /// Signs in with the link the user came back by and announces it on
  /// [state].
  TaskEither<SignInException, AuthAccount<I, P, L>> signInWithMagicLink(
    MagicLinkCallback callback,
  ) => _signIn(
    () => _account.createSession(
      userId: callback.userId,
      secret: callback.secret,
    ),
  );

  /// Accepts the [invitation] to a team the user came back with, signs in
  /// as the invited account and announces it on [state].
  ///
  /// When another account is signed in, it fails with
  /// [AcceptTeamInvitationOtherAccount] and sends nothing. An
  /// [AccountAuth] created without `teams` fails with
  /// [AcceptTeamInvitationUnexpected].
  TaskEither<AcceptTeamInvitationException, AuthAccount<I, P, L>>
  acceptTeamInvitation(TeamInvitation invitation) => _teams.match(
    () => TaskEither.left(
      AcceptTeamInvitationUnexpected(
        StateError('The AccountAuth was created without teams.'),
        StackTrace.current,
      ),
    ),
    (teams) => switch (_state.value) {
      SignedIn(:final user) when user.id != _toId(invitation.userId) =>
        TaskEither.left(const AcceptTeamInvitationOtherAccount()),
      _ =>
        TaskEither.tryCatch(
              () => teams
                  .updateMembershipStatus(
                    teamId: invitation.teamId.value,
                    membershipId: invitation.membershipId.value,
                    userId: invitation.userId,
                    secret: invitation.secret,
                  )
                  .then((_) => _account.get()),
              AcceptTeamInvitationException.fromError,
            )
            .orElse<AcceptTeamInvitationException>(
              (exception) => switch (exception) {
                AcceptTeamInvitationMfaRequired() => _mfaRequired(
                  AcceptTeamInvitationMfaRequired.new,
                ),
                _ => TaskEither.left(exception),
              },
            )
            .chainEither(
              (user) => _toAccount(
                user,
              ).mapLeft(AcceptTeamInvitationMalformedUser.new),
            )
            .map((user) => _announce(user, SignedIn(user))),
    },
  );

  /// Signs in without credentials, as a new account with no email, and
  /// announces it on [state].
  ///
  /// The account becomes an ordinary one, with the same id, once it is given
  /// an email and a password with [updateEmail].
  TaskEither<SignInException, AuthAccount<I, P, L>> signInAnonymously() =>
      _signIn(_account.createAnonymousSession);

  /// Signs in through [provider] and announces it on [state].
  ///
  /// Opens the page of the provider in the browser of the system and comes
  /// back once the user has finished there. The provider must be turned on
  /// in the project, and the application must be set up to be opened by the
  /// address `appwrite-callback-<project id>`. [scopes] asks the provider
  /// for more than its default access.
  ///
  /// When somebody is signed in already, the provider account is linked to
  /// that account instead of starting another one.
  ///
  /// This is the sign-in through the browser. For the native sign-in, with
  /// the system sheet of the provider and without a browser, use
  /// [signInWithGoogle] and [signInWithApple].
  TaskEither<SignInException, AuthAccount<I, P, L>> signInWithOAuth({
    required OAuthProvider provider,
    List<String> scopes = const [],
  }) => _signIn(
    () => _account.createOAuth2Session(
      provider: provider,
      scopes: scopes.isEmpty ? null : scopes,
    ),
  );

  /// Signs in with an ID token the application got from Google natively,
  /// for example through Credential Manager on Android, and announces it on
  /// [state]. No browser is involved.
  ///
  /// Pass the [nonce] the token was asked with, when it was asked with one.
  /// The token must be issued for a client id the project knows, and native
  /// sign-in must be turned on for the provider in the project.
  ///
  /// When the email of the Google account has an account in the project, the
  /// session is started for it; otherwise the server creates an account.
  /// When somebody is signed in already, the Google account is linked to that
  /// account.
  ///
  /// This is the native sign-in. For the sign-in through the browser use
  /// [signInWithOAuth].
  TaskEither<SignInException, AuthAccount<I, P, L>> signInWithGoogle({
    required String idToken,
    Option<String> nonce = const Option.none(),
  }) => _signIn(
    () => _account.createIdTokenSession(
      provider: IdTokenProvider.google,
      idToken: idToken,
      nonce: nonce.toNullable(),
    ),
  );

  /// Signs in with an ID token the application got from Sign in with Apple,
  /// and announces it on [state]. No browser is involved.
  ///
  /// [nonce] is the raw nonce the token was asked with: the server refuses
  /// an Apple token asked without one. Apple gives the name of the user only
  /// on the first authorisation and never inside the token: pass it as
  /// [name] then, or the account stays without a name.
  ///
  /// The bundle id of the application must be registered as a native client
  /// id of the provider in the project.
  ///
  /// This is the native sign-in. For the sign-in through the browser use
  /// [signInWithOAuth].
  TaskEither<SignInException, AuthAccount<I, P, L>> signInWithApple({
    required String idToken,
    required String nonce,
    Option<String> name = const Option.none(),
  }) => _signIn(
    () => _account.createIdTokenSession(
      provider: IdTokenProvider.apple,
      idToken: idToken,
      nonce: nonce,
      name: name.toNullable(),
    ),
  );

  /// Signs in with a secret a server of the application issued for the
  /// account with [userId], and announces it on [state].
  ///
  /// This is the way in for a provider the server of Appwrite does not take
  /// tokens of, such as Yandex: the application signs in with the native SDK
  /// of the provider, its own server checks the result and issues a token
  /// for the account with the server API, and the client trades it here for
  /// a session.
  TaskEither<SignInException, AuthAccount<I, P, L>> signInWithCustomToken({
    required I userId,
    required String secret,
  }) => _signIn(
    () => _account.createSession(userId: userId as String, secret: secret),
  );

  /// Signs in with [token], which the application got from the SDK of
  /// [provider], through the function [functionId] deployed to the project,
  /// and announces it on [state].
  ///
  /// This is the native sign-in for a provider the server of Appwrite does
  /// not take tokens of. The function asks the provider whose token it is,
  /// finds or creates the account and issues a one-time secret; the client
  /// trades the secret for a session at once.
  ///
  /// A token the provider does not know, or one issued for another
  /// application, gives [SignInInvalidToken]. An email that belongs to an
  /// account not created through [provider] gives [SignInAccountExists]. A
  /// function that is missing, or does not serve [provider], gives
  /// [SignInProviderDisabled].
  TaskEither<SignInException, AuthAccount<I, P, L>> signInWithFunction({
    required String functionId,
    required String provider,
    required String token,
  }) =>
      TaskEither<SignInException, models.Execution>.tryCatch(
            () => Functions(_account.client).createExecution(
              functionId: functionId,
              body: jsonEncode({'provider': provider, 'token': token}),
              xasync: false,
              method: ExecutionMethod.pOST,
              headers: {'content-type': 'application/json'},
            ),
            _functionError,
          )
          .chainEither(_toIssuedSecret)
          .flatMap(
            (issued) => _signIn(
              () => _account.createSession(
                userId: issued.userId,
                secret: issued.secret,
              ),
            ),
          );

  static SignInException _functionError(Object error, StackTrace stackTrace) =>
      switch (error) {
        AppwriteException(code: 404) => const SignInProviderDisabled(),
        _ => SignInException.fromError(error, stackTrace),
      };

  /// Reads the answer of the sign-in function: the secret it issued, or why
  /// it refused.
  static Either<SignInException, ({String userId, String secret})>
  _toIssuedSecret(models.Execution execution) =>
      switch ((execution.responseStatusCode, _answerOf(execution))) {
        (200, {'userId': final String userId, 'secret': final String secret}) =>
          Right((userId: userId, secret: secret)),
        (401, _) => const Left(SignInInvalidToken()),
        (403, _) => const Left(SignInBlocked()),
        (409, _) => const Left(SignInAccountExists()),
        (400, {'type': 'provider_unknown'}) => const Left(
          SignInProviderDisabled(),
        ),
        (400, final answer) => Left(SignInRejected(_messageOf(answer))),
        (_, final answer) => Left(
          SignInProviderFailed(
            _messageOf(answer).alt(
              () => Option.fromPredicate(
                execution.errors,
                (errors) => errors.isNotEmpty,
              ),
            ),
          ),
        ),
      };

  static Map<String, dynamic> _answerOf(models.Execution execution) =>
      Either.tryCatch(
            () => jsonDecode(execution.responseBody),
            (_, _) => unit,
          )
          .toOption()
          .flatMap(Option<Map<String, dynamic>>.safeCast)
          .getOrElse(
            () => const {},
          );

  static Option<String> _messageOf(Map<String, dynamic> answer) =>
      Option<String>.safeCast(answer['message']);

  /// The second factors the account can use. Works both for a signed-in
  /// account and while a sign-in waits for its second factor.
  TaskEither<GetMfaFactorsException, Set<MfaFactor>> getMfaFactors() => _ask(
    _account.listMFAFactors,
    GetMfaFactorsException.fromError,
  ).map(MfaFactor.available);

  /// Starts a challenge for [factor]. For [MfaFactor.email] and
  /// [MfaFactor.phone] the server sends a code; for an authenticator and a
  /// recovery code nothing is sent, the user already has the code.
  ///
  /// Needed to finish a sign-in in the [MfaRequired] state, and before what
  /// the server guards with a fresh second factor: reading the recovery
  /// codes and removing the authenticator.
  TaskEither<StartMfaChallengeException, MfaChallenge> startMfaChallenge({
    required MfaFactor factor,
  }) =>
      _ask(
        () => _account.createMFAChallenge(
          factor: AuthenticationFactor.values.firstWhere(
            (known) => known.value == factor.value,
          ),
        ),
        StartMfaChallengeException.fromError,
      ).map(
        (challenge) => MfaChallenge(
          id: challenge.$id,
          factor: factor,
          expiresAt: DateTime.tryParse(challenge.expire) ?? DateTime.now(),
        ),
      );

  /// Confirms [challenge] with the [code] of its factor, reads the account
  /// and announces it on [state] as [SignedIn].
  ///
  /// A code of an authenticator works once: the one that confirmed the
  /// authenticator a moment ago is refused, wait for the next.
  TaskEither<ConfirmMfaChallengeException, AuthAccount<I, P, L>>
  confirmMfaChallenge(MfaChallenge challenge, {required String code}) =>
      _ask(
            () => _account
                .updateMFAChallenge(challengeId: challenge.id, otp: code)
                .then((_) => _account.get()),
            ConfirmMfaChallengeException.fromError,
          )
          .chainEither(
            (user) =>
                _toAccount(user).mapLeft(ConfirmMfaChallengeMalformedUser.new),
          )
          .map((user) => _announce(user, SignedIn(user)));

  /// Turns the second factor on for the account and announces it on
  /// [state]. From the next sign-in on, the account is asked for one.
  ///
  /// Add a factor first: an authenticator, a verified email or a verified
  /// phone. The server turns it on even without one.
  TaskEither<UpdateAuthUserException, AuthAccount<I, P, L>> enableMfa() =>
      _update(() => _account.updateMFA(mfa: true));

  /// Turns the second factor off for the account and announces it on
  /// [state].
  TaskEither<UpdateAuthUserException, AuthAccount<I, P, L>> disableMfa() =>
      _update(() => _account.updateMFA(mfa: false));

  /// Starts adding an authenticator application to the account: returns the
  /// secret to show the user. Calling it again replaces the secret. The
  /// authenticator counts only after [confirmMfaAuthenticator].
  TaskEither<MfaAuthenticatorException, MfaAuthenticatorSetup>
  addMfaAuthenticator() =>
      _ask(
        () => _account.createMFAAuthenticator(type: AuthenticatorType.totp),
        MfaAuthenticatorException.fromError,
      ).map(
        (setup) => MfaAuthenticatorSetup(
          secret: setup.secret,
          uri: Uri.parse(setup.uri),
        ),
      );

  /// Confirms the authenticator with a [code] it shows, and announces the
  /// account on [state].
  TaskEither<MfaAuthenticatorException, Unit> confirmMfaAuthenticator({
    required String code,
  }) => _ask(() async {
    await _account.updateMFAAuthenticator(
      type: AuthenticatorType.totp,
      otp: code,
    );
    return unit;
  }, MfaAuthenticatorException.fromError).flatMap((_) => _refreshed());

  /// Removes the authenticator from the account. The server asks for a
  /// second factor confirmed in this session first:
  /// [MfaAuthenticatorChallengeRequired] otherwise.
  TaskEither<MfaAuthenticatorException, Unit> removeMfaAuthenticator() =>
      _ask(() async {
        await _account.deleteMFAAuthenticator(type: AuthenticatorType.totp);
        return unit;
      }, MfaAuthenticatorException.fromError).flatMap((_) => _refreshed());

  /// Creates the recovery codes of the account: each signs in once in place
  /// of a second factor. Show them to the user to keep. An account that has
  /// them already gives [MfaRecoveryCodesAlreadyExist].
  TaskEither<MfaRecoveryCodesException, List<String>>
  createMfaRecoveryCodes() => _recoveryCodes(_account.createMFARecoveryCodes);

  /// Reads the recovery codes that are left. The server asks for a second
  /// factor confirmed in this session first:
  /// [MfaRecoveryCodesChallengeRequired] otherwise.
  TaskEither<MfaRecoveryCodesException, List<String>> getMfaRecoveryCodes() =>
      _recoveryCodes(_account.getMFARecoveryCodes);

  /// Replaces the recovery codes with new ones: the old stop working. The
  /// server asks for a second factor confirmed in this session first.
  TaskEither<MfaRecoveryCodesException, List<String>>
  regenerateMfaRecoveryCodes() =>
      _recoveryCodes(_account.updateMFARecoveryCodes);

  TaskEither<MfaRecoveryCodesException, List<String>> _recoveryCodes(
    Future<models.MfaRecoveryCodes> Function() request,
  ) => _ask(
    request,
    MfaRecoveryCodesException.fromError,
  ).map((codes) => codes.recoveryCodes);

  /// Starts a session with [start], reads the account and announces it.
  TaskEither<SignInException, AuthAccount<I, P, L>> _signIn(
    Future<Object?> Function() start,
  ) =>
      TaskEither.tryCatch(
            () => start().then((_) => _account.get()),
            SignInException.fromError,
          )
          .orElse<SignInException>(
            (exception) => switch (exception) {
              SignInMfaRequired() => _mfaRequired(SignInMfaRequired.new),
              _ => TaskEither.left(exception),
            },
          )
          .chainEither(
            (user) => _toAccount(user).mapLeft(SignInMalformedUser.new),
          )
          .map((user) => _announce(user, SignedIn(user)));

  /// Reads the second factors of the account, announces [MfaRequired] with
  /// them and fails with what [toFailure] makes of them. When the factors
  /// cannot be read, the set is empty: the state is announced either way.
  TaskEither<E, T> _mfaRequired<E, T>(
    E Function(Set<MfaFactor> factors) toFailure,
  ) => TaskEither(
    () => getMfaFactors()
        .getOrElse((_) => const {})
        .run()
        .then(
          (factors) =>
              Left(_announce(toFailure(factors), MfaRequired(factors))),
        ),
  );

  /// Ends the current session and announces it on [state]. A session that
  /// has ended already is a success too.
  TaskEither<SignOutException, Unit> signOut() =>
      _ask(() async {
            await _account.deleteSession(sessionId: 'current');
            return unit;
          }, SignOutException.fromError)
          .orElse<SignOutException>(
            (exception) => switch (exception) {
              SignOutNotSignedIn() when _state.value is SignedOut =>
                TaskEither.right(unit),
              _ => TaskEither.left(exception),
            },
          )
          .map((done) => _announce(done, const SignedOut()));

  /// Ends every session of the account, on every device, and announces it on
  /// [state].
  TaskEither<SignOutException, Unit> signOutEverywhere() => _ask(
    () async {
      await _account.deleteSessions();
      return unit;
    },
    SignOutException.fromError,
  ).map((done) => _announce(done, const SignedOut()));

  /// Ends the session with [sessionId], which is another session of the
  /// account. The state does not change; to end the current session use
  /// [signOut].
  TaskEither<SignOutException, Unit> endSession({
    required SessionId sessionId,
  }) => _ask(() async {
    await _account.deleteSession(sessionId: sessionId.value);
    return unit;
  }, SignOutException.fromError);

  /// Ends every session of the account except the one the requests are made
  /// with: signs the account out on all the other devices. Returns how many
  /// sessions were ended. The state does not change.
  ///
  /// The server has no single request for this: the sessions are listed and
  /// ended one after another. When one of them fails, the ones before it are
  /// already ended; calling again ends the rest.
  TaskEither<SignOutException, int> signOutOtherSessions() =>
      _ask(
        _account.listSessions,
        SignOutException.fromError,
      ).flatMap(
        (list) => list.sessions
            .where((session) => !session.current)
            .fold(
              TaskEither<SignOutException, int>.right(0),
              (ended, session) => ended.flatMap(
                (count) => endSession(
                  sessionId: SessionId(session.$id),
                ).map((_) => count + 1),
              ),
            ),
      );

  /// Reads the sessions of the account, on every device.
  TaskEither<GetSessionsException, List<AuthSession<I>>> getSessions() =>
      _ask(
        _account.listSessions,
        GetSessionsException.fromError,
      ).chainEither(
        (list) => list.sessions
            .traverseEither(_toSession)
            .mapLeft(GetSessionsMalformedSession.new),
      );

  /// Creates a JWT: a short-lived token that proves to another server who
  /// the user is. Send it to the backend of the application or to a
  /// function; the server SDK takes it with `setJWT` and acts as the user.
  ///
  /// It lives for [lifetime], fifteen minutes when left out, and at most
  /// [maximumJwtLifetime]; and no longer than the session it was made in.
  /// The lifetime is checked before anything is sent.
  TaskEither<CreateJwtException, AuthJwt<I>> createJwt({
    Option<Duration> lifetime = const Option.none(),
  }) =>
      TaskEither<CreateJwtException, Option<Duration>>.fromPredicate(
            lifetime,
            (asked) => asked.match(
              () => true,
              (duration) =>
                  duration > Duration.zero && duration <= maximumJwtLifetime,
            ),
            (_) => const CreateJwtInvalidLifetime(),
          )
          .flatMap(
            (asked) => _ask(
              () => _account.createJWT(
                duration: asked
                    .map((duration) => duration.inSeconds)
                    .toNullable(),
              ),
              CreateJwtException.fromError,
            ),
          )
          .chainEither((jwt) => _toJwt(jwt.jwt));

  /// Reads who a JWT speaks for and until when out of its middle part.
  Either<CreateJwtException, AuthJwt<I>> _toJwt(String jwt) => Either.tryCatch(
    () => switch (jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(jwt.split('.')[1]))),
    )) {
      {
        'userId': final String userId,
        'sessionId': final String sessionId,
        'exp': final int expiry,
      } =>
        AuthJwt(
          value: jwt,
          userId: _toId(userId),
          sessionId: SessionId(sessionId),
          expiresAt: DateTime.fromMillisecondsSinceEpoch(
            expiry * 1000,
            isUtc: true,
          ),
        ),
      _ => throw const FormatException(
        'The JWT lacks userId, sessionId or exp',
      ),
    },
    CreateJwtMalformed.new,
  );

  /// Reads one session of the account: the one with [sessionId], or the one
  /// the requests are made with when it is left out.
  TaskEither<GetSessionException, AuthSession<I>> getSession({
    Option<SessionId> sessionId = const Option.none(),
  }) =>
      _ask(
        () => _account.getSession(sessionId: _orCurrent(sessionId)),
        GetSessionException.fromError,
      ).chainEither(
        (session) => _toSession(session).mapLeft(GetSessionMalformed.new),
      );

  /// Refreshes a session: the one with [sessionId], or the current one when
  /// it is left out. For a session started through an OAuth provider the
  /// server asks the provider for a fresh access token, which then shows in
  /// the identity of the account.
  TaskEither<RefreshSessionException, AuthSession<I>> refreshSession({
    Option<SessionId> sessionId = const Option.none(),
  }) =>
      _ask(
        () => _account.updateSession(sessionId: _orCurrent(sessionId)),
        RefreshSessionException.fromError,
      ).chainEither(
        (session) => _toSession(session).mapLeft(RefreshSessionMalformed.new),
      );

  String _orCurrent(Option<SessionId> sessionId) =>
      sessionId.map((id) => id.value).getOrElse(() => 'current');

  /// Deactivates the account of the signed-in user and announces
  /// [SignedOut]. The account is blocked: nobody can sign in to it, and its
  /// sessions stop working. The data stays.
  ///
  /// The user cannot undo this, and a client cannot delete an account: only
  /// a server key unblocks or deletes it.
  TaskEither<DeactivateAccountException, Unit> deactivateAccount() =>
      _ask(() async {
        await _account.updateStatus();
        return unit;
      }, DeactivateAccountException.fromError).map(
        (done) => _announce(done, const SignedOut()),
      );

  /// Registers the device for the push notifications of the account.
  ///
  /// [token] is what the push service of the device gave the application: a
  /// registration token of FCM or a device token of APNs. [providerId] binds
  /// the target to one messaging provider of the project. Registering a
  /// token the account has already returns the target it has.
  TaskEither<PushTargetException, AuthPushTarget<I>> registerPushTarget({
    required String token,
    Option<String> providerId = const Option.none(),
    Option<PushTargetId> targetId = const Option.none(),
  }) => _pushTarget(
    () => _account.createPushTarget(
      targetId: targetId.map((id) => id.value).getOrElse(ID.unique),
      identifier: token,
      providerId: providerId.toNullable(),
    ),
  );

  /// Replaces the token of the push target [targetId] with [token]: the
  /// push service gives a new one from time to time.
  TaskEither<PushTargetException, AuthPushTarget<I>> updatePushTarget({
    required PushTargetId targetId,
    required String token,
  }) => _pushTarget(
    () => _account.updatePushTarget(
      targetId: targetId.value,
      identifier: token,
    ),
  );

  /// Removes the push target [targetId]: the device gets no more push
  /// notifications of the account. Do it before signing out.
  TaskEither<PushTargetException, Unit> removePushTarget({
    required PushTargetId targetId,
  }) => _ask(() async {
    await _account.deletePushTarget(targetId: targetId.value);
    return unit;
  }, PushTargetException.fromError).flatMap((_) => _refreshed());

  /// Runs [request], which makes or changes a push target, and reads the
  /// account again: its targets are not what they were.
  TaskEither<PushTargetException, AuthPushTarget<I>> _pushTarget(
    Future<models.Target> Function() request,
  ) => _ask(request, PushTargetException.fromError)
      .chainEither(
        (target) => Either.tryCatch(
          () => _toPushTarget(target),
          (error, stackTrace) => PushTargetMalformed(
            MappingFailure(
              itemId: target.$id,
              error: error,
              stackTrace: stackTrace,
            ),
          ),
        ),
      )
      .flatMap(
        (target) => _refreshed<PushTargetException>().map((_) => target),
      );

  /// [target] as what it is an address of. Throws when the server sent a
  /// date that cannot be read.
  AuthTarget<I> _toTarget(models.Target target) =>
      switch (target.providerType) {
        'email' => AuthEmailTarget(
          id: TargetId(target.$id),
          email: target.identifier,
          userId: _toId(target.userId),
          providerId: _providerOf(target),
          isExpired: target.expired,
          registeredAt: DateTime.parse(target.$createdAt),
        ),
        'sms' => AuthSmsTarget(
          id: TargetId(target.$id),
          phone: target.identifier,
          userId: _toId(target.userId),
          providerId: _providerOf(target),
          isExpired: target.expired,
          registeredAt: DateTime.parse(target.$createdAt),
        ),
        'push' => _toPushTarget(target),
        final kind => AuthOtherTarget(
          id: TargetId(target.$id),
          kind: kind,
          address: target.identifier,
          userId: _toId(target.userId),
          providerId: _providerOf(target),
          isExpired: target.expired,
          registeredAt: DateTime.parse(target.$createdAt),
        ),
      };

  AuthPushTarget<I> _toPushTarget(models.Target target) => AuthPushTarget(
    id: PushTargetId(target.$id),
    token: target.identifier,
    userId: _toId(target.userId),
    providerId: _providerOf(target),
    isExpired: target.expired,
    registeredAt: DateTime.parse(target.$createdAt),
  );

  Option<String> _providerOf(models.Target target) =>
      Option.fromNullable(target.providerId).flatMap(_present);

  /// Reads the identities of the account: the accounts at OAuth providers
  /// it is linked to. The server links one when the user signs in through a
  /// provider.
  ///
  /// A provider that signs in through the deployed function, such as Yandex,
  /// is not here: the server keeps no identity for it.
  TaskEither<GetIdentitiesException, List<AuthIdentity<I>>> getIdentities() =>
      _ask(
        _account.listIdentities,
        GetIdentitiesException.fromError,
      ).chainEither(
        (list) => list.identities
            .traverseEither(_toIdentity)
            .mapLeft(GetIdentitiesMalformedIdentity.new),
      );

  /// Removes the identity with [identityId]: unlinks the account from the
  /// provider. The sessions stay; signing in through the provider again
  /// links it back when the emails match.
  ///
  /// The server removes even the last way in: an account without a password
  /// and without identities can be signed in to only by a code or a link to
  /// its email or phone.
  TaskEither<RemoveIdentityException, Unit> removeIdentity({
    required IdentityId identityId,
  }) => _ask(() async {
    await _account.deleteIdentity(identityId: identityId.value);
    return unit;
  }, RemoveIdentityException.fromError);

  /// Reads the photo of a user as the bytes of an image: of [userId], or of
  /// the signed-in user when [userId] is left out.
  ///
  /// The server picks the photo itself: the photo of an OAuth provider the
  /// user signed in through, then Gravatar, then Libravatar, then the
  /// initials of the name, then a placeholder. So there is always a picture.
  /// When nobody is signed in and [userId] is left out, it is the
  /// placeholder.
  TaskEither<GetUserPhotoException, Uint8List> getPhoto({
    Option<I> userId = const Option.none(),
    UserPhoto photo = const UserPhoto(),
  }) => TaskEither.tryCatch(
    () => Avatars(_account.client).getPhoto(
      userId: userId.map((id) => '$id').getOrElse(() => 'current()'),
      width: photo.width.toNullable(),
      height: photo.height.toNullable(),
      quality: photo.quality.toNullable(),
      output: photo.output.map((format) => format.name).toNullable(),
      rating: photo.rating.map((rating) => rating.name).toNullable(),
    ),
    GetUserPhotoException.fromError,
  );

  /// The direct link to the photo of [userId], see [userPhotoUrl].
  Uri photoUrl({required I userId, UserPhoto photo = const UserPhoto()}) =>
      userPhotoUrl(client: _account.client, userId: '$userId', photo: photo);

  /// Puts [file] as the photo of the signed-in account: a PNG, JPEG or WebP
  /// image of up to [maximumPhotoBytes].
  ///
  /// It comes before every other photo the server could pick, and replaces
  /// one put before. The server keeps it rendered anew, 256 by 256 pixels
  /// unless asked otherwise, and gives it to anyone by the id of the user.
  /// A file whose bytes are at hand and are too many fails without a
  /// request.
  ///
  /// [onProgress] hears how much is sent.
  TaskEither<UpdatePhotoException, Unit> updatePhoto({
    required InputFile file,
    Option<void Function(UploadProgress progress)> onProgress =
        const Option.none(),
  }) => switch (file.bytes) {
    final bytes? when bytes.length > maximumPhotoBytes => TaskEither.left(
      const UpdatePhotoTooLarge(),
    ),
    _ => TaskEither.tryCatch(() async {
      await Avatars(
        _account.client,
      ).updatePhoto(file: file, onProgress: onProgress.toNullable());
      return unit;
    }, UpdatePhotoException.fromError),
  };

  /// Removes the photo of the signed-in account.
  ///
  /// The photo does not go back to what the server picked before, such as
  /// the photo of a provider or the initials: from then on it is a grey
  /// placeholder, until another photo is put with [updatePhoto].
  TaskEither<DeletePhotoException, Unit> deletePhoto() =>
      TaskEither.tryCatch(() async {
        await Avatars(_account.client).deletePhoto();
        return unit;
      }, DeletePhotoException.fromError);

  /// Changes the name of the account and announces it on [state].
  TaskEither<UpdateAuthUserException, AuthAccount<I, P, L>> updateName({
    required String name,
  }) => _update(() => _account.updateName(name: name));

  /// Changes the email of the account and announces it on [state].
  ///
  /// [password] is the current password: the server asks for it to confirm.
  /// For an anonymous account, which has none, it is the password the
  /// account gets: this is how it becomes an ordinary account.
  TaskEither<UpdateAuthUserException, AuthAccount<I, P, L>> updateEmail({
    required String email,
    required String password,
  }) => _update(() => _account.updateEmail(email: email, password: password));

  /// Changes the phone of the account and announces it on [state]. The new
  /// phone is not confirmed: confirm it with [sendPhoneVerificationCode].
  ///
  /// [phone] is in the international format: a plus and up to fifteen
  /// digits. [password] is the current password: the server asks for it to
  /// confirm. A phone another account holds gives
  /// [UpdateAuthUserAlreadyExists].
  TaskEither<UpdateAuthUserException, AuthAccount<I, P, L>> updatePhone({
    required String phone,
    required String password,
  }) => _update(() => _account.updatePhone(phone: phone, password: password));

  /// Changes the password of the account.
  ///
  /// The length of [newPassword] is checked before anything is sent.
  TaskEither<UpdateAuthUserException, AuthAccount<I, P, L>> updatePassword({
    required String newPassword,
    required String currentPassword,
  }) =>
      TaskEither<UpdateAuthUserException, String>.fromPredicate(
        newPassword,
        _isAcceptable,
        (_) => const UpdateAuthUserInvalidPassword(),
      ).flatMap(
        (password) => _update(
          () => _account.updatePassword(
            password: password,
            oldPassword: currentPassword,
          ),
        ),
      );

  /// Changes the preferences of the account and announces it on [state].
  ///
  /// [change] gets the preferences as they are on the server now and returns
  /// them as they should be, for example with `copyWith`. Only what it
  /// changes is written: the server replaces the preferences whole, so they
  /// are read first, and the ones this build does not know and the ones
  /// another device has changed since stay as they are. Calls made at once
  /// are carried out one after another.
  TaskEither<UpdateAuthUserException, AuthAccount<I, P, L>> updatePrefs(
    P Function(P current) change,
  ) => TaskEither(() {
    final changed = _prefsChange.then((_) => _changePrefs(change).run());
    // One that throws, because [change] does, must not stop the next.
    _prefsChange = changed.then((_) {}, onError: (_) {});
    return changed;
  });

  TaskEither<UpdateAuthUserException, AuthAccount<I, P, L>> _changePrefs(
    P Function(P current) change,
  ) => _ask(_account.get, UpdateAuthUserException.fromError)
      .flatMap(
        (user) => TaskEither.fromEither(
          _toAccount(user)
              .mapLeft<UpdateAuthUserException>(UpdateAuthUserMalformedUser.new)
              .map((account) => (user, account)),
        ),
      )
      .flatMap((read) {
        final (user, account) = read;
        final before = _fromPrefs(account.prefs);
        final after = _fromPrefs(change(account.prefs));
        final changes = {
          for (final key in {...before.keys, ...after.keys})
            if (after[key] != before[key]) key: after[key],
        };
        if (changes.isEmpty) {
          return TaskEither.of(_announce(account, SignedIn(account)));
        }
        final prefs = {...user.prefs.data, ...changes}
          ..removeWhere(
            (key, value) => value == null && changes.containsKey(key),
          );
        return _update(
          () => _account.updatePrefs(
            // The server refuses an object without a single key, so the last
            // one cannot be taken out: it is left without a value.
            prefs: prefs.isEmpty ? changes : prefs,
          ),
        );
      });

  /// Sends a code to the email of the signed-in account, to verify it.
  ///
  /// With [withPhrase] the email also shows a phrase, returned in the
  /// challenge: showing it in the application lets the user tell a real
  /// email from a forged one.
  TaskEither<RequestEmailVerificationException, EmailVerificationChallenge<I>>
  sendEmailVerificationCode({bool withPhrase = false}) =>
      _ask(
        () => _account.createEmailVerificationOTP(phrase: withPhrase),
        RequestEmailVerificationException.fromError,
      ).map(
        (token) => EmailVerificationChallenge(
          userId: _toId(token.userId),
          expiresAt: _expiry(token),
          phrase: _present(token.phrase),
        ),
      );

  /// Verifies the email with the [code] the user got for [challenge], and
  /// announces the account on [state].
  TaskEither<ConfirmEmailVerificationException, Unit>
  confirmEmailVerificationCode(
    EmailVerificationChallenge<I> challenge, {
    required String code,
  }) => _ask(
    () => _account.updateEmailVerificationOTP(
      userId: challenge.userId as String,
      secret: code,
    ),
    ConfirmEmailVerificationException.fromError,
  ).flatMap((_) => _refreshed());

  /// Sends a code by SMS to the phone of the signed-in account, to verify
  /// it.
  ///
  /// An account without a phone gives [RequestPhoneVerificationNoPhone]: set
  /// one with [updatePhone] first.
  TaskEither<RequestPhoneVerificationException, PhoneVerificationChallenge<I>>
  sendPhoneVerificationCode() =>
      _ask(
        _account.createPhoneVerification,
        RequestPhoneVerificationException.fromError,
      ).map(
        (token) => PhoneVerificationChallenge(
          userId: _toId(token.userId),
          expiresAt: _expiry(token),
        ),
      );

  /// Verifies the phone with the [code] the user got by SMS for [challenge],
  /// and announces the account on [state].
  TaskEither<ConfirmPhoneVerificationException, Unit>
  confirmPhoneVerificationCode(
    PhoneVerificationChallenge<I> challenge, {
    required String code,
  }) => _ask(
    () => _account.updatePhoneVerification(
      userId: challenge.userId as String,
      secret: code,
    ),
    ConfirmPhoneVerificationException.fromError,
  ).flatMap((_) => _refreshed());

  /// Sends a link to the email of the signed-in account, to verify it.
  ///
  /// The link leads to [returnTo], whose host must be registered as a
  /// platform of the project. Give the address the user comes back by to
  /// [AuthCallback.parse]. Returns when the link stops working.
  TaskEither<RequestEmailVerificationException, DateTime>
  sendEmailVerificationLink({required Uri returnTo}) => _ask(
    () => _account.createEmailVerification(
      url: _marked(returnTo, EmailVerificationCallback._action),
    ),
    RequestEmailVerificationException.fromError,
  ).map(_expiry);

  /// Verifies the email with the link the user came back by, and announces
  /// the account on [state] when somebody is signed in.
  TaskEither<ConfirmEmailVerificationException, Unit> confirmEmailVerification(
    EmailVerificationCallback callback,
  ) => TaskEither.tryCatch(
    () => _account.updateEmailVerification(
      userId: callback.userId,
      secret: callback.secret,
    ),
    ConfirmEmailVerificationException.fromError,
  ).flatMap((_) => _refreshed());

  /// Sends a code to [email], to reset the password of its account. Nobody
  /// needs to be signed in.
  ///
  /// The server answers the same whether or not [email] has an account.
  TaskEither<RequestRecoveryException, RecoveryChallenge<I>> sendRecoveryCode({
    required String email,
    bool withPhrase = false,
  }) =>
      TaskEither.tryCatch(
        () => _account.createRecoveryOTP(email: email, phrase: withPhrase),
        RequestRecoveryException.fromError,
      ).map(
        (token) => RecoveryChallenge(
          userId: _toId(token.userId),
          expiresAt: _expiry(token),
          phrase: _present(token.phrase),
        ),
      );

  /// Sets [newPassword] with the [code] the user got for [challenge]. Nobody
  /// is signed in by it: sign in afterwards.
  ///
  /// The length of [newPassword] is checked before anything is sent.
  TaskEither<ConfirmRecoveryException, Unit> confirmRecoveryCode(
    RecoveryChallenge<I> challenge, {
    required String code,
    required String newPassword,
  }) => _recover(
    newPassword,
    (password) => _account.updateRecoveryOTP(
      userId: challenge.userId as String,
      secret: code,
      password: password,
    ),
  );

  /// Sends a link to [email], to reset the password of its account. Nobody
  /// needs to be signed in.
  ///
  /// The link leads to [returnTo], whose host must be registered as a
  /// platform of the project. Give the address the user comes back by to
  /// [AuthCallback.parse]. Returns when the link stops working. The server
  /// answers the same whether or not [email] has an account.
  TaskEither<RequestRecoveryException, DateTime> sendRecoveryLink({
    required String email,
    required Uri returnTo,
  }) => TaskEither.tryCatch(
    () => _account.createRecovery(
      email: email,
      url: _marked(returnTo, RecoveryCallback._action),
    ),
    RequestRecoveryException.fromError,
  ).map(_expiry);

  /// Sets [newPassword] with the link the user came back by. Nobody is
  /// signed in by it: sign in afterwards.
  ///
  /// The length of [newPassword] is checked before anything is sent.
  TaskEither<ConfirmRecoveryException, Unit> confirmRecovery(
    RecoveryCallback callback, {
    required String newPassword,
  }) => _recover(
    newPassword,
    (password) => _account.updateRecovery(
      userId: callback.userId,
      secret: callback.secret,
      password: password,
    ),
  );

  /// Stops announcing on [state].
  Future<void> close() => Future.wait<void>([
    if (_keeping case Some(:final value)) value.cancel(),
    _state.close(),
  ]);

  /// Announces the account the store kept, when nothing is known yet.
  /// Never fails: a store that is empty, broken or holds what cannot be read
  /// leaves the state as it was.
  TaskEither<E, Unit> _showKept<E>() => TaskEither(
    () async {
      if (_store case Some(
        value: final store,
      ) when _state.value is AuthUnknown) {
        (await TaskEither.tryCatch(store.read, (_, _) => unit).run())
            .toOption()
            .flatMap((kept) => kept)
            .flatMap(_fromKept)
            .map((user) => _announce(user, SignedIn(user, isConfirmed: false)));
      }
      return const Right(unit);
    },
  );

  /// Writes to [store] what [state] means for it: a confirmed account is
  /// kept, a sign-out forgets it, anything else changes nothing. Never
  /// throws.
  Future<void> _keep(
    AuthStore store,
    AuthState<AuthAccount<I, P, L>> state,
  ) => TaskEither.tryCatch(() async {
    switch (state) {
      case SignedIn(:final user, isConfirmed: true):
        if (_described[user] case final described?) {
          await store.write(_toKept(described));
        }
      case SignedOut():
        await store.clear();
      case SignedIn() || AuthUnknown() || MfaRequired():
        break;
    }
    return unit;
  }, (_, _) => unit).run();

  /// The account as the string the store keeps: what the server sent, less
  /// the fields a client has no use for. The targets stay: an account read
  /// back out of the store lists them as the one read from the server does.
  static String _toKept(models.User user) => jsonEncode({
    ...user.toMap(),
    'prefs': user.prefs.data,
    'password': null,
    'hash': null,
    'hashOptions': null,
  });

  /// Reads an account back out of the string the store kept.
  Option<AuthAccount<I, P, L>> _fromKept(String kept) => Either.tryCatch(
    () => models.User.fromMap(jsonDecode(kept) as Map<String, dynamic>),
    (_, _) => unit,
  ).toOption().flatMap((user) => _toAccount(user).toOption());

  TaskEither<ConfirmRecoveryException, Unit> _recover(
    String newPassword,
    Future<models.Token> Function(String password) request,
  ) =>
      TaskEither<ConfirmRecoveryException, String>.fromPredicate(
        newPassword,
        _isAcceptable,
        (_) => const ConfirmRecoveryInvalidPassword(),
      ).flatMap(
        (password) => TaskEither.tryCatch(() async {
          await request(password);
          return unit;
        }, ConfirmRecoveryException.fromError),
      );

  /// Reads the account again and announces it, when somebody is signed in.
  /// Never fails: what was done before it is done either way.
  TaskEither<E, Unit> _refreshed<E>() => TaskEither(
    () => restore().run().then((_) => const Right(unit)),
  );

  /// [returnTo] with the mark that tells [AuthCallback.parse] what the link
  /// is for.
  String _marked(Uri returnTo, String action) => returnTo
      .replace(
        queryParameters: {
          ...returnTo.queryParameters,
          AuthCallback.actionParameter: action,
        },
      )
      .toString();

  /// When [token] stops working. The moment of the request when the server
  /// sent a date that cannot be read.
  DateTime _expiry(models.Token token) =>
      DateTime.tryParse(token.expire) ?? DateTime.now();

  TaskEither<UpdateAuthUserException, AuthAccount<I, P, L>> _update(
    Future<models.User> Function() request,
  ) => _ask(request, UpdateAuthUserException.fromError)
      .chainEither(
        (user) => _toAccount(user).mapLeft(UpdateAuthUserMalformedUser.new),
      )
      .map((user) => _announce(user, SignedIn(user)));

  /// Sends [request] on behalf of the signed-in account. An answer that its
  /// session has ended, or that it is blocked, also announces [SignedOut].
  ///
  /// Only when the state is still what it was when the request was sent: a
  /// late answer about one session says nothing about the next.
  TaskEither<E, T> _ask<E, T>(
    Future<T> Function() request,
    E Function(Object error, StackTrace stackTrace) toFailure,
  ) => TaskEither(() {
    final asked = _state.value;
    return TaskEither.tryCatch(request, (error, stackTrace) {
      final failure = toFailure(error, stackTrace);
      return _endsSignIn(error) &&
              asked is! SignedOut &&
              identical(asked, _state.value)
          ? _announce(failure, const SignedOut())
          : failure;
    }).run();
  });

  /// Whether [error] is the server saying that the requests are not made by
  /// a signed-in account any more. A wrong password and a second factor that
  /// is still to pass are answered with 401 too, so the code is not enough.
  static bool _endsSignIn(Object error) => switch (error) {
    AppwriteException(type: 'general_unauthorized_scope' || 'user_blocked') =>
      true,
    _ => false,
  };

  /// Puts [next] on [state] and hands [value] on.
  T _announce<T>(T value, AuthState<AuthAccount<I, P, L>> next) {
    if (!_state.isClosed) _state.add(next);
    return value;
  }

  bool _isAcceptable(String password) =>
      password.length >= minimumPasswordLength &&
      password.length <= maximumPasswordLength;

  Either<MappingFailure, AuthAccount<I, P, L>> _toAccount(models.User user) =>
      Either.tryCatch(
        () => switch (user.labels.map(
          (label) => (label, _toLabel(label)),
        )) {
          final labels => _describedBy(
            user,
            AuthAccount(
              id: _toId(user.$id),
              name: _present(user.name),
              email: _present(user.email),
              phone: _present(user.phone),
              isEmailVerified: user.emailVerification,
              isPhoneVerified: user.phoneVerification,
              hasMfa: user.mfa,
              isActive: user.status,
              labels: {
                for (final (_, known) in labels)
                  if (known case Some(:final value)) value,
              },
              unknownLabels: {
                for (final (label, known) in labels)
                  if (known.isNone()) label,
              },
              prefs: _toPrefs(Map<String, dynamic>.from(user.prefs.data)),
              targets: List.unmodifiable(user.targets.map(_toTarget)),
              registeredAt: DateTime.parse(user.registration),
            ),
          ),
        },
        (error, stackTrace) => MappingFailure(
          itemId: user.$id,
          error: error,
          stackTrace: stackTrace,
        ),
      );

  /// Remembers that [account] was read from [user] and hands it on.
  AuthAccount<I, P, L> _describedBy(
    models.User user,
    AuthAccount<I, P, L> account,
  ) {
    _described[account] = user;
    return account;
  }

  Either<MappingFailure, AuthIdentity<I>> _toIdentity(
    models.Identity identity,
  ) => Either.tryCatch(
    () => AuthIdentity(
      id: IdentityId(identity.$id),
      userId: _toId(identity.userId),
      provider: identity.provider,
      providerUid: identity.providerUid,
      providerEmail: _present(identity.providerEmail),
      accessToken: _present(identity.providerAccessToken),
      accessTokenExpiresAt: Option.fromNullable(
        DateTime.tryParse(identity.providerAccessTokenExpiry),
      ),
      refreshToken: _present(identity.providerRefreshToken),
      linkedAt: DateTime.parse(identity.$createdAt),
      updatedAt: DateTime.parse(identity.$updatedAt),
    ),
    (error, stackTrace) => MappingFailure(
      itemId: identity.$id,
      error: error,
      stackTrace: stackTrace,
    ),
  );

  Either<MappingFailure, AuthSession<I>> _toSession(models.Session session) =>
      Either.tryCatch(
        () => AuthSession(
          id: SessionId(session.$id),
          userId: _toId(session.userId),
          kind: SessionKind.values.firstWhere(
            (kind) => kind.value == session.provider,
            orElse: () => SessionKind.other,
          ),
          provider: session.provider,
          isCurrent: session.current,
          createdAt: DateTime.parse(session.$createdAt),
          expiresAt: DateTime.parse(session.expire),
          factors: session.factors.toSet(),
          clientName: _present(session.clientName),
          osName: _present(session.osName),
          deviceName: _present(session.deviceName),
          countryCode: CountryCode.parse(session.countryCode),
          browser: Option.of(session.clientCode)
              .filter((_) => session.clientType == 'browser')
              .flatMap(
                (code) => Browser.values
                    .where((browser) => browser.value == code.toLowerCase())
                    .firstOption,
              ),
          ip: session.ip,
        ),
        (error, stackTrace) => MappingFailure(
          itemId: session.$id,
          error: error,
          stackTrace: stackTrace,
        ),
      );
}

/// The server sends an empty string for what is not set.
Option<String> _present(String value) =>
    value.isEmpty ? const Option.none() : Option.of(value);
