import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed/src/mapping_failure.dart';
import 'package:fpdart/fpdart.dart';

/// The id of an identity.
extension type const IdentityId(String value) implements Object {}

/// The link between an account and the account of the same person at an
/// OAuth provider. The server makes one when the user signs in through the
/// provider. [I] is the type of the account id.
final class AuthIdentity<I> {
  /// Creates an [AuthIdentity].
  const AuthIdentity({
    required this.id,
    required this.userId,
    required this.provider,
    required this.providerUid,
    required this.providerEmail,
    required this.accessToken,
    required this.accessTokenExpiresAt,
    required this.refreshToken,
    required this.linkedAt,
    required this.updatedAt,
  });

  /// The id of the identity.
  final IdentityId id;

  /// The account the identity belongs to.
  final I userId;

  /// The name of the provider as the server sends it, such as `github`.
  final String provider;

  /// The id of the person at the provider.
  final String providerUid;

  /// The email of the person at the provider, when it gave one.
  final Option<String> providerEmail;

  /// The token to ask the API of the provider with, on behalf of the user,
  /// when the server keeps one.
  final Option<String> accessToken;

  /// When [accessToken] stops working, when the provider said so.
  final Option<DateTime> accessTokenExpiresAt;

  /// The token to get a new [accessToken] with, when the server keeps one.
  final Option<String> refreshToken;

  /// When the account was linked to the provider.
  final DateTime linkedAt;

  /// When the identity last changed: the server refreshes it at every
  /// sign-in through the provider.
  final DateTime updatedAt;

  // The tokens are left out on purpose: this text ends up in logs.
  @override
  String toString() => 'AuthIdentity(id: $id, provider: $provider)';
}

/// The ways listing the identities of the account can fail.
sealed class GetIdentitiesException implements Exception {
  const GetIdentitiesException();

  /// Classifies an error thrown by the SDK call.
  static GetIdentitiesException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const GetIdentitiesNoConnection(),
    AppwriteException(type: 'user_blocked') => const GetIdentitiesBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const GetIdentitiesMfaRequired(),
    AppwriteException(code: 401) => const GetIdentitiesNotSignedIn(),
    AppwriteException(code: 429) => const GetIdentitiesRateLimited(),
    _ => GetIdentitiesUnexpected(error, stackTrace),
  };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or no answer in time. Nothing says whether the request got
/// through.
final class GetIdentitiesNoConnection extends GetIdentitiesException {
  /// Creates a [GetIdentitiesNoConnection].
  const GetIdentitiesNoConnection();

  @override
  String toString() => 'GetIdentitiesNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetIdentitiesTimedOut extends GetIdentitiesException {
  /// Creates a [GetIdentitiesTimedOut].
  const GetIdentitiesTimedOut();

  @override
  String toString() => 'GetIdentitiesTimedOut()';
}

/// The account is blocked.
final class GetIdentitiesBlocked extends GetIdentitiesException {
  /// Creates a [GetIdentitiesBlocked].
  const GetIdentitiesBlocked();

  @override
  String toString() => 'GetIdentitiesBlocked()';
}

/// The server answered, but an identity it described could not be read.
final class GetIdentitiesMalformedIdentity extends GetIdentitiesException {
  /// Creates a [GetIdentitiesMalformedIdentity].
  const GetIdentitiesMalformedIdentity(this.failure);

  /// The identity that failed and why.
  final MappingFailure failure;

  @override
  String toString() => 'GetIdentitiesMalformedIdentity($failure)';
}

/// The sign-in is not finished: the second factor is still to be confirmed.
final class GetIdentitiesMfaRequired extends GetIdentitiesException {
  /// Creates a [GetIdentitiesMfaRequired].
  const GetIdentitiesMfaRequired();

  @override
  String toString() => 'GetIdentitiesMfaRequired()';
}

/// Nobody is signed in.
final class GetIdentitiesNotSignedIn extends GetIdentitiesException {
  /// Creates a [GetIdentitiesNotSignedIn].
  const GetIdentitiesNotSignedIn();

  @override
  String toString() => 'GetIdentitiesNotSignedIn()';
}

/// Too many requests: try again later.
final class GetIdentitiesRateLimited extends GetIdentitiesException {
  /// Creates a [GetIdentitiesRateLimited].
  const GetIdentitiesRateLimited();

  @override
  String toString() => 'GetIdentitiesRateLimited()';
}

/// Anything else, including a lost connection.
final class GetIdentitiesUnexpected extends GetIdentitiesException {
  /// Creates a [GetIdentitiesUnexpected].
  const GetIdentitiesUnexpected(this.error, this.stackTrace);

  /// The original error.
  final Object error;

  /// The stack trace of the original error.
  final StackTrace stackTrace;

  @override
  String toString() => 'GetIdentitiesUnexpected($error)';
}

/// The ways removing an identity of the account can fail.
sealed class RemoveIdentityException implements Exception {
  const RemoveIdentityException();

  /// Classifies an error thrown by the SDK call.
  static RemoveIdentityException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const RemoveIdentityNoConnection(),
    AppwriteException(type: 'user_blocked') => const RemoveIdentityBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const RemoveIdentityMfaRequired(),
    AppwriteException(code: 404) => const RemoveIdentityNotFound(),
    AppwriteException(code: 401) => const RemoveIdentityNotSignedIn(),
    AppwriteException(code: 429) => const RemoveIdentityRateLimited(),
    _ => RemoveIdentityUnexpected(error, stackTrace),
  };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or no answer in time. Nothing says whether the request got
/// through.
final class RemoveIdentityNoConnection extends RemoveIdentityException {
  /// Creates a [RemoveIdentityNoConnection].
  const RemoveIdentityNoConnection();

  @override
  String toString() => 'RemoveIdentityNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class RemoveIdentityTimedOut extends RemoveIdentityException {
  /// Creates a [RemoveIdentityTimedOut].
  const RemoveIdentityTimedOut();

  @override
  String toString() => 'RemoveIdentityTimedOut()';
}

/// The account is blocked.
final class RemoveIdentityBlocked extends RemoveIdentityException {
  /// Creates a [RemoveIdentityBlocked].
  const RemoveIdentityBlocked();

  @override
  String toString() => 'RemoveIdentityBlocked()';
}

/// The sign-in is not finished: the second factor is still to be confirmed.
final class RemoveIdentityMfaRequired extends RemoveIdentityException {
  /// Creates a [RemoveIdentityMfaRequired].
  const RemoveIdentityMfaRequired();

  @override
  String toString() => 'RemoveIdentityMfaRequired()';
}

/// The account has no identity with this id.
final class RemoveIdentityNotFound extends RemoveIdentityException {
  /// Creates a [RemoveIdentityNotFound].
  const RemoveIdentityNotFound();

  @override
  String toString() => 'RemoveIdentityNotFound()';
}

/// Nobody is signed in.
final class RemoveIdentityNotSignedIn extends RemoveIdentityException {
  /// Creates a [RemoveIdentityNotSignedIn].
  const RemoveIdentityNotSignedIn();

  @override
  String toString() => 'RemoveIdentityNotSignedIn()';
}

/// Too many requests: try again later.
final class RemoveIdentityRateLimited extends RemoveIdentityException {
  /// Creates a [RemoveIdentityRateLimited].
  const RemoveIdentityRateLimited();

  @override
  String toString() => 'RemoveIdentityRateLimited()';
}

/// Anything else, including a lost connection.
final class RemoveIdentityUnexpected extends RemoveIdentityException {
  /// Creates a [RemoveIdentityUnexpected].
  const RemoveIdentityUnexpected(this.error, this.stackTrace);

  /// The original error.
  final Object error;

  /// The stack trace of the original error.
  final StackTrace stackTrace;

  @override
  String toString() => 'RemoveIdentityUnexpected($error)';
}
