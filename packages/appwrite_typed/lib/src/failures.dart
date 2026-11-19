/// What the failures of different operations have in common.
///
/// Every operation fails with a sealed type of its own, so `GetPostForbidden`
/// and `CreatePostForbidden` are unrelated classes. The variants that mean
/// the same thing everywhere implement one of the interfaces here, and code
/// that does not care which operation failed is written once:
///
/// ```dart
/// if (failure case UnexpectedFailure(:final error, :final stackTrace)) {
///   report(error, stackTrace);
/// }
/// ```
///
/// A variant that belongs to one operation, such as `CreatePostAlreadyExists`,
/// implements none of them: only the code that called the operation knows
/// what to do about it.
///
/// The interfaces are open on purpose. The clients of the tables are
/// generated outside this package, and their variants implement them too.
library;

import 'package:appwrite_typed/src/mapping_failure.dart';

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
///
/// The catch-all of a stream of row events, `WatchUnexpected`, is not this:
/// it is also how a lost realtime connection arrives.
abstract interface class UnexpectedFailure implements Exception {
  /// The original error object.
  Object get error;

  /// The stack trace of the error.
  StackTrace get stackTrace;
}
