import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed/src/failures.dart';
import 'package:appwrite_typed/src/mapping_failure.dart';
import 'package:fpdart/fpdart.dart';

/// The id of a target of an account: an address the server can send the
/// messages of the account to.
extension type const TargetId(String value) implements Object {}

/// The id of a push target. It is a [TargetId]: whatever takes a target of
/// any kind takes it.
extension type const PushTargetId(String value) implements TargetId {}

/// A target of an account: an address the server can send its messages to,
/// and what a messaging topic is subscribed with. [I] is the type of the
/// account id.
///
/// What it is an address of is its type: [AuthEmailTarget], [AuthSmsTarget],
/// [AuthPushTarget], or [AuthOtherTarget] for a kind a newer server adds.
sealed class AuthTarget<I> {
  const AuthTarget({
    required this.userId,
    required this.providerId,
    required this.isExpired,
    required this.registeredAt,
  });

  /// The id of the target.
  TargetId get id;

  /// The account the target belongs to.
  final I userId;

  /// The messaging provider of the project the target is bound to, when it
  /// is bound to one.
  final Option<String> providerId;

  /// Whether messages no longer reach the address, as a push service says
  /// of a token it has refused.
  final bool isExpired;

  /// When the target was made.
  final DateTime registeredAt;
}

/// The email of the account as a target. The server makes it itself when
/// the account gets an email.
final class AuthEmailTarget<I> extends AuthTarget<I> {
  /// Creates an [AuthEmailTarget].
  const AuthEmailTarget({
    required this.id,
    required this.email,
    required super.userId,
    required super.providerId,
    required super.isExpired,
    required super.registeredAt,
  });

  @override
  final TargetId id;

  /// The address messages go to.
  final String email;

  @override
  String toString() => 'AuthEmailTarget(id: $id)';
}

/// The phone number of the account as a target. The server makes it itself
/// when the account gets a phone number.
final class AuthSmsTarget<I> extends AuthTarget<I> {
  /// Creates an [AuthSmsTarget].
  const AuthSmsTarget({
    required this.id,
    required this.phone,
    required super.userId,
    required super.providerId,
    required super.isExpired,
    required super.registeredAt,
  });

  @override
  final TargetId id;

  /// The number messages go to.
  final String phone;

  @override
  String toString() => 'AuthSmsTarget(id: $id)';
}

/// A device the server can send push notifications of the account to: the
/// token the push service of the device gave the application, registered
/// with the account.
final class AuthPushTarget<I> extends AuthTarget<I> {
  /// Creates an [AuthPushTarget].
  const AuthPushTarget({
    required this.id,
    required this.token,
    required super.userId,
    required super.providerId,
    required super.isExpired,
    required super.registeredAt,
  });

  @override
  final PushTargetId id;

  /// The token of the device at its push service: FCM or APNs.
  final String token;

  @override
  String toString() => 'AuthPushTarget(id: $id, isExpired: $isExpired)';
}

/// A target of a kind this version of the package does not know: a server
/// newer than it has it.
final class AuthOtherTarget<I> extends AuthTarget<I> {
  /// Creates an [AuthOtherTarget].
  const AuthOtherTarget({
    required this.id,
    required this.kind,
    required this.address,
    required super.userId,
    required super.providerId,
    required super.isExpired,
    required super.registeredAt,
  });

  @override
  final TargetId id;

  /// What the server calls the kind.
  final String kind;

  /// The address as the server holds it.
  final String address;

  @override
  String toString() => 'AuthOtherTarget(id: $id, kind: $kind)';
}

/// The id of a team.
extension type const TeamId(String value) implements Object {}

/// The id of a membership.
extension type const MembershipId(String value) implements Object {}

/// The place of an account in a team.
final class AuthMembership<I> {
  /// Creates an [AuthMembership].
  const AuthMembership({
    required this.id,
    required this.userId,
    required this.teamId,
    required this.teamName,
    required this.roles,
    required this.isConfirmed,
    required this.invitedAt,
    required this.joinedAt,
  });

  /// The id of the membership.
  final MembershipId id;

  /// The account that is a member.
  final I userId;

  /// The team.
  final TeamId teamId;

  /// The name of the team.
  final String teamName;

  /// The roles of the account in the team, such as `owner`.
  final Set<String> roles;

  /// Whether the invitation was accepted. Until then the membership gives
  /// no rights.
  final bool isConfirmed;

  /// When the account was invited.
  final DateTime invitedAt;

  /// When the invitation was accepted, when it was.
  final Option<DateTime> joinedAt;

  @override
  String toString() =>
      'AuthMembership(teamId: $teamId, roles: $roles, '
      'isConfirmed: $isConfirmed)';
}

/// The ways deactivating the account can fail.
sealed class DeactivateAccountException implements Exception {
  const DeactivateAccountException();

  /// Classifies an error thrown by the SDK call.
  static DeactivateAccountException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const DeactivateAccountNoConnection(),
    AppwriteException(type: 'user_blocked') => const DeactivateAccountBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const DeactivateAccountMfaRequired(),
    AppwriteException(code: 401) => const DeactivateAccountNotSignedIn(),
    AppwriteException(code: 429) => const DeactivateAccountRateLimited(),
    AppwriteException(serverErrorCode: final code?) =>
      DeactivateAccountServerError(code),
    _ => DeactivateAccountUnexpected(error, stackTrace),
  };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class DeactivateAccountNoConnection extends DeactivateAccountException
    implements NoConnectionFailure {
  /// Creates a [DeactivateAccountNoConnection].
  const DeactivateAccountNoConnection();

  @override
  String toString() => 'DeactivateAccountNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class DeactivateAccountTimedOut extends DeactivateAccountException
    implements TimedOutFailure {
  /// Creates a [DeactivateAccountTimedOut].
  const DeactivateAccountTimedOut();

  @override
  String toString() => 'DeactivateAccountTimedOut()';
}

/// The account is blocked.
final class DeactivateAccountBlocked extends DeactivateAccountException
    implements BlockedFailure {
  /// Creates a [DeactivateAccountBlocked].
  const DeactivateAccountBlocked();

  @override
  String toString() => 'DeactivateAccountBlocked()';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class DeactivateAccountMfaRequired extends DeactivateAccountException {
  /// Creates a [DeactivateAccountMfaRequired].
  const DeactivateAccountMfaRequired();

  @override
  String toString() => 'DeactivateAccountMfaRequired()';
}

/// Nobody is signed in.
final class DeactivateAccountNotSignedIn extends DeactivateAccountException
    implements NotSignedInFailure {
  /// Creates a [DeactivateAccountNotSignedIn].
  const DeactivateAccountNotSignedIn();

  @override
  String toString() => 'DeactivateAccountNotSignedIn()';
}

/// Too many requests: try again later.
final class DeactivateAccountRateLimited extends DeactivateAccountException
    implements RateLimitedFailure {
  /// Creates a [DeactivateAccountRateLimited].
  const DeactivateAccountRateLimited();

  @override
  String toString() => 'DeactivateAccountRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class DeactivateAccountServerError extends DeactivateAccountException
    implements ServerErrorFailure {
  /// Creates a [DeactivateAccountServerError].
  const DeactivateAccountServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'DeactivateAccountServerError(statusCode: $statusCode)';
}

/// Anything else.
final class DeactivateAccountUnexpected extends DeactivateAccountException
    implements UnexpectedFailure {
  /// Creates a [DeactivateAccountUnexpected].
  const DeactivateAccountUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'DeactivateAccountUnexpected($error)';
}

/// The ways reading one session of the account can fail.
sealed class GetSessionException implements Exception {
  const GetSessionException();

  /// Classifies an error thrown by the SDK call.
  static GetSessionException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const GetSessionNoConnection(),
        AppwriteException(type: 'user_blocked') => const GetSessionBlocked(),
        AppwriteException(type: 'user_more_factors_required') =>
          const GetSessionMfaRequired(),
        AppwriteException(code: 404) => const GetSessionNotFound(),
        AppwriteException(code: 401) => const GetSessionNotSignedIn(),
        AppwriteException(code: 429) => const GetSessionRateLimited(),
        AppwriteException(serverErrorCode: final code?) =>
          GetSessionServerError(code),
        _ => GetSessionUnexpected(error, stackTrace),
      };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetSessionNoConnection extends GetSessionException
    implements NoConnectionFailure {
  /// Creates a [GetSessionNoConnection].
  const GetSessionNoConnection();

  @override
  String toString() => 'GetSessionNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetSessionTimedOut extends GetSessionException
    implements TimedOutFailure {
  /// Creates a [GetSessionTimedOut].
  const GetSessionTimedOut();

  @override
  String toString() => 'GetSessionTimedOut()';
}

/// The account is blocked.
final class GetSessionBlocked extends GetSessionException
    implements BlockedFailure {
  /// Creates a [GetSessionBlocked].
  const GetSessionBlocked();

  @override
  String toString() => 'GetSessionBlocked()';
}

/// The server answered, but the session it described could not be read.
final class GetSessionMalformed extends GetSessionException
    implements MalformedFailure {
  /// Creates a [GetSessionMalformed].
  const GetSessionMalformed(this.failure);

  /// The session that failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetSessionMalformed($failure)';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class GetSessionMfaRequired extends GetSessionException {
  /// Creates a [GetSessionMfaRequired].
  const GetSessionMfaRequired();

  @override
  String toString() => 'GetSessionMfaRequired()';
}

/// The account has no session with this id.
final class GetSessionNotFound extends GetSessionException {
  /// Creates a [GetSessionNotFound].
  const GetSessionNotFound();

  @override
  String toString() => 'GetSessionNotFound()';
}

/// Nobody is signed in.
final class GetSessionNotSignedIn extends GetSessionException
    implements NotSignedInFailure {
  /// Creates a [GetSessionNotSignedIn].
  const GetSessionNotSignedIn();

  @override
  String toString() => 'GetSessionNotSignedIn()';
}

/// Too many requests: try again later.
final class GetSessionRateLimited extends GetSessionException
    implements RateLimitedFailure {
  /// Creates a [GetSessionRateLimited].
  const GetSessionRateLimited();

  @override
  String toString() => 'GetSessionRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetSessionServerError extends GetSessionException
    implements ServerErrorFailure {
  /// Creates a [GetSessionServerError].
  const GetSessionServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetSessionServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetSessionUnexpected extends GetSessionException
    implements UnexpectedFailure {
  /// Creates a [GetSessionUnexpected].
  const GetSessionUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetSessionUnexpected($error)';
}

/// The ways refreshing a session can fail.
sealed class RefreshSessionException implements Exception {
  const RefreshSessionException();

  /// Classifies an error thrown by the SDK call.
  static RefreshSessionException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const RefreshSessionNoConnection(),
    AppwriteException(type: 'user_blocked') => const RefreshSessionBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const RefreshSessionMfaRequired(),
    AppwriteException(
      type: 'user_oauth2_unauthorized' ||
          'user_oauth2_bad_request' ||
          'user_oauth2_provider_error' ||
          'project_provider_disabled',
      :final message,
    ) =>
      RefreshSessionProviderFailed(Option.fromNullable(message)),
    AppwriteException(code: 404) => const RefreshSessionNotFound(),
    AppwriteException(code: 401) => const RefreshSessionNotSignedIn(),
    AppwriteException(code: 429) => const RefreshSessionRateLimited(),
    AppwriteException(code: 400, :final message) => RefreshSessionRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(serverErrorCode: final code?) =>
      RefreshSessionServerError(code),
    _ => RefreshSessionUnexpected(error, stackTrace),
  };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class RefreshSessionNoConnection extends RefreshSessionException
    implements NoConnectionFailure {
  /// Creates a [RefreshSessionNoConnection].
  const RefreshSessionNoConnection();

  @override
  String toString() => 'RefreshSessionNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class RefreshSessionTimedOut extends RefreshSessionException
    implements TimedOutFailure {
  /// Creates a [RefreshSessionTimedOut].
  const RefreshSessionTimedOut();

  @override
  String toString() => 'RefreshSessionTimedOut()';
}

/// The account is blocked.
final class RefreshSessionBlocked extends RefreshSessionException
    implements BlockedFailure {
  /// Creates a [RefreshSessionBlocked].
  const RefreshSessionBlocked();

  @override
  String toString() => 'RefreshSessionBlocked()';
}

/// The server answered, but the session it described could not be read.
final class RefreshSessionMalformed extends RefreshSessionException
    implements MalformedFailure {
  /// Creates a [RefreshSessionMalformed].
  const RefreshSessionMalformed(this.failure);

  /// The session that failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'RefreshSessionMalformed($failure)';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class RefreshSessionMfaRequired extends RefreshSessionException {
  /// Creates a [RefreshSessionMfaRequired].
  const RefreshSessionMfaRequired();

  @override
  String toString() => 'RefreshSessionMfaRequired()';
}

/// The account has no session with this id.
final class RefreshSessionNotFound extends RefreshSessionException {
  /// Creates a [RefreshSessionNotFound].
  const RefreshSessionNotFound();

  @override
  String toString() => 'RefreshSessionNotFound()';
}

/// Nobody is signed in.
final class RefreshSessionNotSignedIn extends RefreshSessionException
    implements NotSignedInFailure {
  /// Creates a [RefreshSessionNotSignedIn].
  const RefreshSessionNotSignedIn();

  @override
  String toString() => 'RefreshSessionNotSignedIn()';
}

/// The provider refused to refresh its tokens, or the session was not
/// started through a provider.
final class RefreshSessionProviderFailed extends RefreshSessionException {
  /// Creates a [RefreshSessionProviderFailed].
  const RefreshSessionProviderFailed(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'RefreshSessionProviderFailed($message)';
}

/// Too many requests: try again later.
final class RefreshSessionRateLimited extends RefreshSessionException
    implements RateLimitedFailure {
  /// Creates a [RefreshSessionRateLimited].
  const RefreshSessionRateLimited();

  @override
  String toString() => 'RefreshSessionRateLimited()';
}

/// The server refused the request as invalid.
final class RefreshSessionRejected extends RefreshSessionException {
  /// Creates a [RefreshSessionRejected].
  const RefreshSessionRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'RefreshSessionRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class RefreshSessionServerError extends RefreshSessionException
    implements ServerErrorFailure {
  /// Creates a [RefreshSessionServerError].
  const RefreshSessionServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'RefreshSessionServerError(statusCode: $statusCode)';
}

/// Anything else.
final class RefreshSessionUnexpected extends RefreshSessionException
    implements UnexpectedFailure {
  /// Creates a [RefreshSessionUnexpected].
  const RefreshSessionUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'RefreshSessionUnexpected($error)';
}

/// The ways registering, updating or removing a push target can fail.
sealed class PushTargetException implements Exception {
  const PushTargetException();

  /// Classifies an error thrown by the SDK call.
  static PushTargetException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const PushTargetNoConnection(),
        AppwriteException(type: 'user_blocked') => const PushTargetBlocked(),
        AppwriteException(type: 'user_more_factors_required') =>
          const PushTargetMfaRequired(),
        AppwriteException(code: 409) => const PushTargetAlreadyExists(),
        AppwriteException(code: 404) => const PushTargetNotFound(),
        AppwriteException(code: 401) => const PushTargetNotSignedIn(),
        AppwriteException(code: 429) => const PushTargetRateLimited(),
        AppwriteException(code: 400, :final message) => PushTargetRejected(
          Option.fromNullable(message),
        ),
        AppwriteException(serverErrorCode: final code?) =>
          PushTargetServerError(code),
        _ => PushTargetUnexpected(error, stackTrace),
      };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class PushTargetNoConnection extends PushTargetException
    implements NoConnectionFailure {
  /// Creates a [PushTargetNoConnection].
  const PushTargetNoConnection();

  @override
  String toString() => 'PushTargetNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class PushTargetTimedOut extends PushTargetException
    implements TimedOutFailure {
  /// Creates a [PushTargetTimedOut].
  const PushTargetTimedOut();

  @override
  String toString() => 'PushTargetTimedOut()';
}

/// A push target with this id exists already.
final class PushTargetAlreadyExists extends PushTargetException {
  /// Creates a [PushTargetAlreadyExists].
  const PushTargetAlreadyExists();

  @override
  String toString() => 'PushTargetAlreadyExists()';
}

/// The account is blocked.
final class PushTargetBlocked extends PushTargetException
    implements BlockedFailure {
  /// Creates a [PushTargetBlocked].
  const PushTargetBlocked();

  @override
  String toString() => 'PushTargetBlocked()';
}

/// The server answered, but the target it described could not be read.
final class PushTargetMalformed extends PushTargetException
    implements MalformedFailure {
  /// Creates a [PushTargetMalformed].
  const PushTargetMalformed(this.failure);

  /// The target that failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'PushTargetMalformed($failure)';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class PushTargetMfaRequired extends PushTargetException {
  /// Creates a [PushTargetMfaRequired].
  const PushTargetMfaRequired();

  @override
  String toString() => 'PushTargetMfaRequired()';
}

/// The account has no push target with this id.
final class PushTargetNotFound extends PushTargetException {
  /// Creates a [PushTargetNotFound].
  const PushTargetNotFound();

  @override
  String toString() => 'PushTargetNotFound()';
}

/// Nobody is signed in.
final class PushTargetNotSignedIn extends PushTargetException
    implements NotSignedInFailure {
  /// Creates a [PushTargetNotSignedIn].
  const PushTargetNotSignedIn();

  @override
  String toString() => 'PushTargetNotSignedIn()';
}

/// Too many requests: try again later.
final class PushTargetRateLimited extends PushTargetException
    implements RateLimitedFailure {
  /// Creates a [PushTargetRateLimited].
  const PushTargetRateLimited();

  @override
  String toString() => 'PushTargetRateLimited()';
}

/// The server refused the request as invalid.
final class PushTargetRejected extends PushTargetException {
  /// Creates a [PushTargetRejected].
  const PushTargetRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'PushTargetRejected($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class PushTargetServerError extends PushTargetException
    implements ServerErrorFailure {
  /// Creates a [PushTargetServerError].
  const PushTargetServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'PushTargetServerError(statusCode: $statusCode)';
}

/// Anything else.
final class PushTargetUnexpected extends PushTargetException
    implements UnexpectedFailure {
  /// Creates a [PushTargetUnexpected].
  const PushTargetUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'PushTargetUnexpected($error)';
}

/// The ways listing the teams of the account can fail.
sealed class GetMembershipsException implements Exception {
  const GetMembershipsException();

  /// Classifies an error thrown by the SDK call.
  static GetMembershipsException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const GetMembershipsNoConnection(),
    AppwriteException(type: 'user_blocked') => const GetMembershipsBlocked(),
    AppwriteException(type: 'user_more_factors_required') =>
      const GetMembershipsMfaRequired(),
    AppwriteException(code: 401) => const GetMembershipsNotSignedIn(),
    AppwriteException(code: 429) => const GetMembershipsRateLimited(),
    AppwriteException(serverErrorCode: final code?) =>
      GetMembershipsServerError(code),
    _ => GetMembershipsUnexpected(error, stackTrace),
  };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class GetMembershipsNoConnection extends GetMembershipsException
    implements NoConnectionFailure {
  /// Creates a [GetMembershipsNoConnection].
  const GetMembershipsNoConnection();

  @override
  String toString() => 'GetMembershipsNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class GetMembershipsTimedOut extends GetMembershipsException
    implements TimedOutFailure {
  /// Creates a [GetMembershipsTimedOut].
  const GetMembershipsTimedOut();

  @override
  String toString() => 'GetMembershipsTimedOut()';
}

/// The account is blocked.
final class GetMembershipsBlocked extends GetMembershipsException
    implements BlockedFailure {
  /// Creates a [GetMembershipsBlocked].
  const GetMembershipsBlocked();

  @override
  String toString() => 'GetMembershipsBlocked()';
}

/// The server answered, but the membership it described could not be read.
final class GetMembershipsMalformed extends GetMembershipsException
    implements MalformedFailure {
  /// Creates a [GetMembershipsMalformed].
  const GetMembershipsMalformed(this.failure);

  /// The membership that failed and why.
  @override
  final MappingFailure failure;

  @override
  String toString() => 'GetMembershipsMalformed($failure)';
}

/// The sign-in is not finished: the second factor is still to be
/// confirmed.
final class GetMembershipsMfaRequired extends GetMembershipsException {
  /// Creates a [GetMembershipsMfaRequired].
  const GetMembershipsMfaRequired();

  @override
  String toString() => 'GetMembershipsMfaRequired()';
}

/// Nobody is signed in.
final class GetMembershipsNotSignedIn extends GetMembershipsException
    implements NotSignedInFailure {
  /// Creates a [GetMembershipsNotSignedIn].
  const GetMembershipsNotSignedIn();

  @override
  String toString() => 'GetMembershipsNotSignedIn()';
}

/// Too many requests: try again later.
final class GetMembershipsRateLimited extends GetMembershipsException
    implements RateLimitedFailure {
  /// Creates a [GetMembershipsRateLimited].
  const GetMembershipsRateLimited();

  @override
  String toString() => 'GetMembershipsRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class GetMembershipsServerError extends GetMembershipsException
    implements ServerErrorFailure {
  /// Creates a [GetMembershipsServerError].
  const GetMembershipsServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'GetMembershipsServerError(statusCode: $statusCode)';
}

/// Anything else.
final class GetMembershipsUnexpected extends GetMembershipsException
    implements UnexpectedFailure {
  /// Creates a [GetMembershipsUnexpected].
  const GetMembershipsUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'GetMembershipsUnexpected($error)';
}
