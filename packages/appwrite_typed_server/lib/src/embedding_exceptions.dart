import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';

/// The ways making the embeddings of text can fail.
sealed class EmbedTextException implements ClientFailure {
  const EmbedTextException();

  @override
  FailureKind get kind => switch (this) {
    EmbedTextNoConnection() => FailureKind.noConnection,
    EmbedTextTimedOut() => FailureKind.timedOut,
    EmbedTextForbidden() => FailureKind.forbidden,
    EmbedTextRateLimited() => FailureKind.rateLimited,
    EmbedTextRejected() => FailureKind.rejected,
    EmbedTextFailed() => FailureKind.unavailable,
    EmbedTextServerError() => FailureKind.serverError,
    EmbedTextUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class EmbedTextNoConnection extends EmbedTextException
    implements NoConnectionFailure {
  /// Creates an [EmbedTextNoConnection].
  const EmbedTextNoConnection();

  @override
  String toString() => 'EmbedTextNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: a write may
/// have gone through.
final class EmbedTextTimedOut extends EmbedTextException
    implements TimedOutFailure {
  /// Creates an [EmbedTextTimedOut].
  const EmbedTextTimedOut();

  @override
  String toString() => 'EmbedTextTimedOut()';
}

/// The current user is not allowed to do this.
final class EmbedTextForbidden extends EmbedTextException
    implements ForbiddenFailure {
  /// Creates an [EmbedTextForbidden].
  const EmbedTextForbidden();

  @override
  String toString() => 'EmbedTextForbidden()';
}

/// Too many requests: try again later.
final class EmbedTextRateLimited extends EmbedTextException
    implements RateLimitedFailure {
  /// Creates an [EmbedTextRateLimited].
  const EmbedTextRateLimited();

  @override
  String toString() => 'EmbedTextRateLimited()';
}

/// The server refused the request as invalid: no text, or too many.
final class EmbedTextRejected extends EmbedTextException {
  /// Creates an [EmbedTextRejected].
  const EmbedTextRejected(this.message);

  /// What the server said.
  final Option<String> message;

  @override
  String toString() => 'EmbedTextRejected($message)';
}

/// The server could not make the embedding of the text: its model is not
/// running (on Appwrite 2.8 a 503 `general_embedding_unavailable` for the
/// whole request), or it failed on this text.
final class EmbedTextFailed extends EmbedTextException {
  /// Creates an [EmbedTextFailed].
  const EmbedTextFailed(this.message);

  /// What the server said.
  final String message;

  @override
  String toString() => 'EmbedTextFailed($message)';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class EmbedTextServerError extends EmbedTextException
    implements ServerErrorFailure {
  /// Creates an [EmbedTextServerError].
  const EmbedTextServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'EmbedTextServerError(statusCode: $statusCode)';
}

/// Nothing this operation knows about.
final class EmbedTextUnexpected extends EmbedTextException
    implements UnexpectedFailure {
  /// Creates an [EmbedTextUnexpected].
  const EmbedTextUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the original error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'EmbedTextUnexpected($error)';
}
