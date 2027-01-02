/// What the failures of different operations have in common.
///
/// Every operation fails with a sealed type of its own, so `GetPostForbidden`
/// and `CreatePostForbidden` are unrelated classes. All of them are a
/// [ClientFailure], whose [ClientFailure.kind] is one of a closed list, so
/// code that does not care which operation failed is written once:
///
/// ```dart
/// String messageOf(ClientFailure failure) => switch (failure.kind) {
///   FailureKind.noConnection => 'No connection',
///   // ... the compiler asks for every other kind.
/// };
/// ```
///
/// The variants that mean the same everywhere also implement one of the
/// interfaces here, which carry what the variant knows:
///
/// ```dart
/// if (failure case UnexpectedFailure(:final error, :final stackTrace)) {
///   report(error, stackTrace);
/// }
/// ```
///
/// The interfaces are open on purpose. The clients of the tables are
/// generated outside this package, and their variants implement them too.
library;

import 'package:appwrite_typed_core/src/mapping_failure.dart';

/// What a failure is, whatever operation it came from: the list an
/// application switches over without a default branch.
///
/// The list is closed. A new value would break every exhaustive switch, so
/// one comes only with a major version; a new variant of a failure takes a
/// kind that is here already.
enum FailureKind {
  /// The server could not be reached. See [NoConnectionFailure].
  noConnection,

  /// No answer came in time. See [TimedOutFailure].
  timedOut,

  /// Too many requests. See [RateLimitedFailure].
  rateLimited,

  /// The server, or the function asked, failed: the fault is not in the
  /// request. See [ServerErrorFailure].
  serverError,

  /// A part the call needs is turned off, not set up or not working on the
  /// server: mail, SMS, a way of signing in, a provider, a function with no
  /// build, a limit of the project. Nothing the user can change.
  unavailable,

  /// Nobody is signed in. See [NotSignedInFailure].
  notSignedIn,

  /// The sign-in is not finished: a second factor is still to be confirmed.
  mfaRequired,

  /// The account is blocked. See [BlockedFailure].
  blocked,

  /// The caller is not allowed to do this. See [ForbiddenFailure].
  forbidden,

  /// What the call names is not there, or is not visible to the caller. See
  /// [NotFoundFailure].
  notFound,

  /// What the call creates, or a value that must be unique, is there
  /// already. See [AlreadyExistsFailure].
  alreadyExists,

  /// The request is sound, but the state on the server or of the account
  /// does not allow it now: a newer row, a step that must come first, a
  /// thing still in progress, the last owner. The same call fails again
  /// until that state changes.
  conflict,

  /// The request was refused for what it holds: a value, a file, a secret
  /// or a code is wrong, or there is nothing to send. Other input may pass.
  rejected,

  /// The user, or the application, called it off.
  cancelled,

  /// The answer arrived and did not read as this build expects. See
  /// [MalformedFailure].
  malformed,

  /// Nothing the operation knows about. See [UnexpectedFailure].
  unexpected;

  /// Whether a write that failed with this kind may have been applied all
  /// the same: the answer was lost ([noConnection], [timedOut]), the server
  /// failed part-way ([serverError]), the write went through and only its
  /// answer did not read ([malformed]), or nothing is known ([unexpected]).
  ///
  /// Any other kind is an answer of the server that it refused, or a check
  /// made before anything was sent.
  bool get canFollowAppliedWrite => switch (this) {
    noConnection || timedOut || serverError || malformed || unexpected => true,
    _ => false,
  };
}

/// A failure of a typed client: what every failure of this package, of
/// `appwrite_typed`, of `appwrite_typed_server` and of the generated packages
/// is.
///
/// Open, because generated failures implement it. A new member comes only
/// with a major version.
abstract interface class ClientFailure implements Exception {
  /// What the failure is, as one of a closed list.
  FailureKind get kind;

  /// Whether the call may have changed something on the server although it
  /// failed.
  ///
  /// False: what the call asks for was not done, for sure. The call only
  /// reads, was refused before anything was sent, or the server answered
  /// that it refused. True: nothing says it was not done. Repeat the call
  /// only when repeating is safe, or read the state back first.
  ///
  /// It speaks of the one call. An operation staged in a transaction applies
  /// nothing by itself: there the failure of `commit` or `run` decides.
  bool get mayHaveBeenApplied;
}

/// What the call names is not there, or is not visible to the caller: every
/// variant whose [ClientFailure.kind] is [FailureKind.notFound], and no other.
abstract interface class NotFoundFailure implements Exception {}

/// What the call creates, or a value that must be unique, is there already:
/// every variant whose
/// [ClientFailure.kind] is [FailureKind.alreadyExists], and no other.
abstract interface class AlreadyExistsFailure implements Exception {}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
abstract interface class NoConnectionFailure implements Exception {}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
abstract interface class TimedOutFailure implements Exception {}

/// Too many requests: the rate limit of the endpoint is exceeded.
abstract interface class RateLimitedFailure implements Exception {}

/// The server answered that it failed: a status code of 500 or above,
/// other than 501. The fault is not in the request.
///
/// Told apart from [UnexpectedFailure] so that a server that is down or
/// overloaded does not look like a bug of the app.
///
/// It is not always passing. The server also answers 503 for a part of it
/// that is turned off, so a retry needs a limit. An answer of 501 says the
/// server does not do what was asked at all, which no waiting changes: it
/// is not this, and stays with the catch-all of the operation.
abstract interface class ServerErrorFailure implements Exception {
  /// The status code of the answer: 500 and above, never 501. A gateway in
  /// front of the server answers 502, 503 or 504 while the server is away.
  int get statusCode;
}

/// The current user is not allowed to do what was asked.
abstract interface class ForbiddenFailure implements Exception {}

/// Nobody is signed in: there was no session, or the one there was has
/// ended or was revoked.
abstract interface class NotSignedInFailure implements Exception {}

/// The account of the current user is blocked.
abstract interface class BlockedFailure implements Exception {}

/// The answer arrived but did not decode: what the server holds is out of
/// sync with what this build expects.
abstract interface class MalformedFailure implements Exception {
  /// What failed to decode and why.
  MappingFailure get failure;
}

/// Nothing the operation knows about: the catch-all of its failures. This
/// is the one a crash reporter wants.
abstract interface class UnexpectedFailure implements Exception {
  /// The original error object.
  Object get error;

  /// The stack trace of the error.
  StackTrace get stackTrace;
}
