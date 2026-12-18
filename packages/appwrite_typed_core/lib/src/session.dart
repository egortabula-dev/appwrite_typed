import 'package:fpdart/fpdart.dart';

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
  /// [AccountSession.provider].
  other('');

  const SessionKind(this.value);

  /// The name the server gives to this way of signing in.
  final String value;
}

/// A session of an account. [I] is the type of the account id, [B] the
/// browsers of the SDK: the Flutter client and the server each have their
/// own enum of them, with the same values.
final class AccountSession<I, B> {
  /// Creates an [AccountSession].
  const AccountSession({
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
    this.secret = const Option.none(),
    this.userName = const Option.none(),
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
  final Option<B> browser;

  /// The address the session was started from.
  final String ip;

  /// The secret of the session, when the server sends one. A session just
  /// created with a key on the server carries the secret that signs a
  /// client in. Sessions listed with a key carry another value, 64
  /// characters long, not that secret; sessions read on the client carry
  /// none.
  final Option<String> secret;

  /// The name of the user the session belongs to, as the server sends it
  /// with the sessions of a device of account switching (Appwrite 2.8 and
  /// later). None when the user has no name or the server sent none.
  final Option<String> userName;

  @override
  String toString() =>
      'AccountSession(id: $id, kind: $kind, isCurrent: $isCurrent)';
}

/// The id of a device of account switching.
extension type const DeviceId(String value) implements Object {}

/// A device of account switching (Appwrite 2.8 and later): one app install
/// or browser that holds a session for each account signed in on it, and
/// knows which of them the requests are made with.
final class AccountDevice<I, B> {
  /// Creates an [AccountDevice].
  const AccountDevice({
    required this.id,
    required this.createdAt,
    required this.expiresAt,
    required this.activeSessionId,
    required this.sessions,
  });

  /// The id of the device.
  final DeviceId id;

  /// When the device was made.
  final DateTime createdAt;

  /// When the device ends: it lives as long as its newest session.
  final DateTime expiresAt;

  /// The session the requests are made with. None when no account is
  /// active, for example after the active account signed out.
  final Option<SessionId> activeSessionId;

  /// A session for each account the device holds, at most one per account.
  /// [AccountSession.userName] names the account,
  /// [AccountSession.isCurrent] marks the active one.
  final List<AccountSession<I, B>> sessions;

  /// The session of the active account, when one is active.
  Option<AccountSession<I, B>> get active => activeSessionId.flatMap(
    (id) => Option.fromNullable(
      sessions.where((session) => session.id == id).firstOrNull,
    ),
  );

  @override
  String toString() =>
      'AccountDevice(id: $id, sessions: ${sessions.length}, '
      'active: $activeSessionId)';
}

/// The code of a country: two upper-case letters of ISO 3166-1, such as `RU`
/// or `DE`.
///
/// The server gives countries by this code in the lists of `LocaleClient`,
/// in the location it detects and in the sessions of an account. It is what
/// `FlagImage.of` takes.
///
/// The constructor takes the code as it is: write it in upper case, or two
/// codes of one country are not equal. [CountryCode.of] and [parse] make it
/// upper case.
extension type const CountryCode(String value) implements Object {
  /// The code [code] in upper case, as the server writes it: `ru` is `RU`.
  factory CountryCode.of(String code) => CountryCode(code.toUpperCase());

  /// The code in [text], when it is two letters, in any case. The server
  /// writes `--` or nothing for an address it does not know: that is none.
  static Option<CountryCode> parse(String text) =>
      RegExp(r'^[A-Za-z]{2}$').hasMatch(text)
      ? Some(CountryCode.of(text))
      : const Option.none();
}

/// A short-lived token that proves to another server who the user is.
///
/// Send it to the backend of the application or to a function; there the
/// server SDK takes it with `setJWT` and acts as the user, with the rights
/// of the user. [I] is the type of the account id.
final class AuthJwt<I> {
  /// Creates an [AuthJwt].
  const AuthJwt({
    required this.value,
    required this.userId,
    required this.sessionId,
    required this.expiresAt,
  });

  /// The token itself.
  final String value;

  /// The account the token speaks for.
  final I userId;

  /// The session the token was made in. The token stops working when the
  /// session ends, whatever [expiresAt] says.
  final SessionId sessionId;

  /// When the token stops working.
  final DateTime expiresAt;

  // The token is left out on purpose: this text ends up in logs.
  @override
  String toString() => 'AuthJwt(userId: $userId, expiresAt: $expiresAt)';
}

/// A token that signs a user in once: the client exchanges [tokenId] and
/// [secret] for a session with `signInWithCustomToken`. Made on the server for a
/// sign-in of its own. [I] is the type of the account id.
final class AuthToken<I> {
  /// Creates an [AuthToken].
  const AuthToken({
    required this.tokenId,
    required this.userId,
    required this.secret,
    required this.createdAt,
    required this.expiresAt,
    this.phrase = const Option.none(),
  });

  /// The id of the token, which the client gives with [secret].
  final String tokenId;

  /// The account the token signs in.
  final I userId;

  /// The secret the client gives with [tokenId].
  final String secret;

  /// When the token was made.
  final DateTime createdAt;

  /// When the token stops working.
  final DateTime expiresAt;

  /// The words the server shows to tell the token apart, when it made them.
  final Option<String> phrase;

  // The secret is left out on purpose: this text ends up in logs.
  @override
  String toString() =>
      'AuthToken(tokenId: $tokenId, userId: $userId, expiresAt: $expiresAt)';
}
