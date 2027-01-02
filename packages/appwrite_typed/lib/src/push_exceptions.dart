import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';

/// The ways receiving pushes over the connection of `PushClient` can fail.
///
/// The broker refuses in words alone: the SDK gives an `AppwriteException`
/// with no status code and no type, only the text. So these are told apart
/// by that text, as Appwrite 2.8 and the SDK 29 write it. A text that
/// changes turns a refusal into [ReceivePushUnexpected], never into another
/// variant.
sealed class ReceivePushException implements ClientFailure {
  const ReceivePushException();

  /// Classifies an error of the SDK's `Push`.
  static ReceivePushException fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        _ when isNoConnection(error) => const ReceivePushNoConnection(),
        AppwriteException(code: null, :final message?) =>
          _ofMessage(message) ?? ReceivePushUnexpected(error, stackTrace),
        AppwriteException(code: 429) => const ReceivePushRateLimited(),
        AppwriteException(serverErrorCode: final code?) =>
          ReceivePushServerError(code),
        _ => ReceivePushUnexpected(error, stackTrace),
      };

  static ReceivePushException? _ofMessage(String message) {
    const refused = 'Failed to subscribe to ';
    bool says(String text) => message.contains(text);
    return switch (message) {
      _ when message.startsWith(refused) => ReceivePushTopicRefused(
        message.substring(refused.length),
      ),
      _
          when says('not authorized to perform the requested action') ||
              says('needs a signed-in user') ||
              message.startsWith('No credential') =>
        const ReceivePushNotSignedIn(),
      _ when says('Rate limit') || says('Too many open connections') =>
        const ReceivePushRateLimited(),
      _ when says('Push was closed') => const ReceivePushClosed(),
      _ when says('Push reconnect attempt failed') =>
        const ReceivePushNoConnection(),
      _ => null,
    };
  }

  @override
  FailureKind get kind => switch (this) {
    ReceivePushNoConnection() => FailureKind.noConnection,
    ReceivePushTimedOut() => FailureKind.timedOut,
    ReceivePushNotSignedIn() => FailureKind.notSignedIn,
    ReceivePushTopicRefused() => FailureKind.forbidden,
    ReceivePushRateLimited() => FailureKind.rateLimited,
    ReceivePushClosed() => FailureKind.cancelled,
    ReceivePushServerError() => FailureKind.serverError,
    ReceivePushUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => false;
}

/// The broker could not be reached: no network, a wrong address given to
/// `Client.setPushEndpoint`, or its port, 8883, is closed on the way. A
/// connection that was there before is tried again by itself.
final class ReceivePushNoConnection extends ReceivePushException
    implements NoConnectionFailure {
  /// Creates a [ReceivePushNoConnection].
  const ReceivePushNoConnection();

  @override
  String toString() => 'ReceivePushNoConnection()';
}

/// The broker did not answer within the time limit of the client. The
/// subscription is dropped if it is made after all.
final class ReceivePushTimedOut extends ReceivePushException
    implements TimedOutFailure {
  /// Creates a [ReceivePushTimedOut].
  const ReceivePushTimedOut();

  @override
  String toString() => 'ReceivePushTimedOut()';
}

/// Nobody is signed in, or the session has ended. The broker also says this
/// when the project is not one it knows.
final class ReceivePushNotSignedIn extends ReceivePushException
    implements NotSignedInFailure {
  /// Creates a [ReceivePushNotSignedIn].
  const ReceivePushNotSignedIn();

  @override
  String toString() => 'ReceivePushNotSignedIn()';
}

/// The broker does not let this user listen to [topic]: the user has no push
/// target subscribed to it, there is no such topic, it is the own topic of
/// another user, or it has a wildcard. The broker does not say which.
final class ReceivePushTopicRefused extends ReceivePushException {
  /// Creates a [ReceivePushTopicRefused].
  const ReceivePushTopicRefused(this.topic);

  /// The topic refused.
  final String topic;

  @override
  String toString() => 'ReceivePushTopicRefused(topic: $topic)';
}

/// Too many connections open at once, or connected or subscribed too often:
/// Appwrite 2.8 takes 128 connections and 32 subscriptions a minute from one
/// user.
final class ReceivePushRateLimited extends ReceivePushException
    implements RateLimitedFailure {
  /// Creates a [ReceivePushRateLimited].
  const ReceivePushRateLimited();

  @override
  String toString() => 'ReceivePushRateLimited()';
}

/// The client was closed with `PushClient.close` before the subscription was
/// made.
final class ReceivePushClosed extends ReceivePushException {
  /// Creates a [ReceivePushClosed].
  const ReceivePushClosed();

  @override
  String toString() => 'ReceivePushClosed()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The broker itself has no such codes.
final class ReceivePushServerError extends ReceivePushException
    implements ServerErrorFailure {
  /// Creates a [ReceivePushServerError].
  const ReceivePushServerError(this.statusCode);

  /// The status code.
  @override
  final int statusCode;

  @override
  String toString() => 'ReceivePushServerError(statusCode: $statusCode)';
}

/// Anything else.
final class ReceivePushUnexpected extends ReceivePushException
    implements UnexpectedFailure {
  /// Creates a [ReceivePushUnexpected].
  const ReceivePushUnexpected(this.error, this.stackTrace);

  /// The original error.
  @override
  final Object error;

  /// The stack trace of the error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'ReceivePushUnexpected(error: $error)';
}
