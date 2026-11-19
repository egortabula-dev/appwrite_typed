import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/account_extras.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:fpdart/fpdart.dart';

/// The id of a subscriber: the link between one target and one topic.
///
/// Unsubscribing takes it, not the target, so whoever subscribes keeps it.
extension type const SubscriberId(String value) implements Object {}

/// The ways subscribing a target to a topic can fail.
sealed class SubscribeToTopicException implements Exception {
  const SubscribeToTopicException();

  /// Classifies an error thrown by the SDK call.
  static SubscribeToTopicException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const SubscribeToTopicNoConnection(),
    AppwriteException(type: 'subscriber_already_exists') =>
      const SubscribeToTopicAlreadySubscribed(),
    AppwriteException(type: 'topic_not_found') =>
      const SubscribeToTopicTopicNotFound(),
    AppwriteException(type: 'user_target_not_found') =>
      const SubscribeToTopicTargetNotFound(),
    AppwriteException(code: 401 || 403) => const SubscribeToTopicForbidden(),
    AppwriteException(code: 429) => const SubscribeToTopicRateLimited(),
    AppwriteException(code: 400, :final message) => SubscribeToTopicRejected(
      Option.fromNullable(message),
    ),
    _ => SubscribeToTopicUnexpected(error, stackTrace),
  };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class SubscribeToTopicNoConnection extends SubscribeToTopicException {
  /// Creates a [SubscribeToTopicNoConnection].
  const SubscribeToTopicNoConnection();

  @override
  String toString() => 'SubscribeToTopicNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: the target may
/// be subscribed.
final class SubscribeToTopicTimedOut extends SubscribeToTopicException {
  /// Creates a [SubscribeToTopicTimedOut].
  const SubscribeToTopicTimedOut();

  @override
  String toString() => 'SubscribeToTopicTimedOut()';
}

/// The target is on the topic already, or the id given for the subscriber
/// is taken. The state asked for may well be the state that holds: a caller
/// that only wants the target subscribed can take this for a success, but
/// it has no id of the subscriber to unsubscribe with.
final class SubscribeToTopicAlreadySubscribed
    extends SubscribeToTopicException {
  /// Creates a [SubscribeToTopicAlreadySubscribed].
  const SubscribeToTopicAlreadySubscribed();

  @override
  String toString() => 'SubscribeToTopicAlreadySubscribed()';
}

/// The server has no such topic: the spec names a topic that was removed or
/// never created.
final class SubscribeToTopicTopicNotFound extends SubscribeToTopicException {
  /// Creates a [SubscribeToTopicTopicNotFound].
  const SubscribeToTopicTopicNotFound();

  @override
  String toString() => 'SubscribeToTopicTopicNotFound()';
}

/// The account has no such target: it was removed, or it belongs to another
/// account.
final class SubscribeToTopicTargetNotFound extends SubscribeToTopicException {
  /// Creates a [SubscribeToTopicTargetNotFound].
  const SubscribeToTopicTargetNotFound();

  @override
  String toString() => 'SubscribeToTopicTargetNotFound()';
}

/// The current user may not subscribe to the topic: nobody is signed in, or
/// the roles the topic lets subscribe do not include this user.
final class SubscribeToTopicForbidden extends SubscribeToTopicException {
  /// Creates a [SubscribeToTopicForbidden].
  const SubscribeToTopicForbidden();

  @override
  String toString() => 'SubscribeToTopicForbidden()';
}

/// Too many requests: the rate limit of the endpoint is exceeded.
final class SubscribeToTopicRateLimited extends SubscribeToTopicException {
  /// Creates a [SubscribeToTopicRateLimited].
  const SubscribeToTopicRateLimited();

  @override
  String toString() => 'SubscribeToTopicRateLimited()';
}

/// The server refused the request as malformed.
final class SubscribeToTopicRejected extends SubscribeToTopicException {
  /// Creates a [SubscribeToTopicRejected].
  const SubscribeToTopicRejected(this.message);

  /// The reason reported by the server.
  final Option<String> message;

  @override
  String toString() => 'SubscribeToTopicRejected(message: $message)';
}

/// Anything else.
final class SubscribeToTopicUnexpected extends SubscribeToTopicException {
  /// Creates a [SubscribeToTopicUnexpected].
  const SubscribeToTopicUnexpected(this.error, this.stackTrace);

  /// The original error object.
  final Object error;

  /// The stack trace of the error.
  final StackTrace stackTrace;

  @override
  String toString() => 'SubscribeToTopicUnexpected(error: $error)';
}

/// The ways removing a subscription can fail.
sealed class UnsubscribeFromTopicException implements Exception {
  const UnsubscribeFromTopicException();

  /// Classifies an error thrown by the SDK call.
  static UnsubscribeFromTopicException fromError(
    Object error,
    StackTrace stackTrace,
  ) => switch (error) {
    _ when isNoConnection(error) => const UnsubscribeFromTopicNoConnection(),
    AppwriteException(type: 'subscriber_not_found') =>
      const UnsubscribeFromTopicNotSubscribed(),
    AppwriteException(type: 'topic_not_found') =>
      const UnsubscribeFromTopicTopicNotFound(),
    AppwriteException(code: 401 || 403) =>
      const UnsubscribeFromTopicForbidden(),
    AppwriteException(code: 429) => const UnsubscribeFromTopicRateLimited(),
    _ => UnsubscribeFromTopicUnexpected(error, stackTrace),
  };
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class UnsubscribeFromTopicNoConnection
    extends UnsubscribeFromTopicException {
  /// Creates an [UnsubscribeFromTopicNoConnection].
  const UnsubscribeFromTopicNoConnection();

  @override
  String toString() => 'UnsubscribeFromTopicNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: the
/// subscription may be gone.
final class UnsubscribeFromTopicTimedOut extends UnsubscribeFromTopicException {
  /// Creates an [UnsubscribeFromTopicTimedOut].
  const UnsubscribeFromTopicTimedOut();

  @override
  String toString() => 'UnsubscribeFromTopicTimedOut()';
}

/// The topic has no such subscriber: it is gone already. A caller that only
/// wants the subscription gone can take this for a success.
final class UnsubscribeFromTopicNotSubscribed
    extends UnsubscribeFromTopicException {
  /// Creates an [UnsubscribeFromTopicNotSubscribed].
  const UnsubscribeFromTopicNotSubscribed();

  @override
  String toString() => 'UnsubscribeFromTopicNotSubscribed()';
}

/// The server has no such topic, and so no subscription to it either.
final class UnsubscribeFromTopicTopicNotFound
    extends UnsubscribeFromTopicException {
  /// Creates an [UnsubscribeFromTopicTopicNotFound].
  const UnsubscribeFromTopicTopicNotFound();

  @override
  String toString() => 'UnsubscribeFromTopicTopicNotFound()';
}

/// The current user may not remove the subscription: nobody is signed in,
/// or it belongs to another account.
final class UnsubscribeFromTopicForbidden
    extends UnsubscribeFromTopicException {
  /// Creates an [UnsubscribeFromTopicForbidden].
  const UnsubscribeFromTopicForbidden();

  @override
  String toString() => 'UnsubscribeFromTopicForbidden()';
}

/// Too many requests: the rate limit of the endpoint is exceeded.
final class UnsubscribeFromTopicRateLimited
    extends UnsubscribeFromTopicException {
  /// Creates an [UnsubscribeFromTopicRateLimited].
  const UnsubscribeFromTopicRateLimited();

  @override
  String toString() => 'UnsubscribeFromTopicRateLimited()';
}

/// Anything else.
final class UnsubscribeFromTopicUnexpected
    extends UnsubscribeFromTopicException {
  /// Creates an [UnsubscribeFromTopicUnexpected].
  const UnsubscribeFromTopicUnexpected(this.error, this.stackTrace);

  /// The original error object.
  final Object error;

  /// The stack trace of the error.
  final StackTrace stackTrace;

  @override
  String toString() => 'UnsubscribeFromTopicUnexpected(error: $error)';
}

/// Subscribes the targets of the signed-in account to the topics of the
/// project, and removes the subscriptions.
///
/// A topic holds subscribers; a subscriber links one target, such as the
/// push target of a device, to the topic. A message sent to the topic goes
/// to every target subscribed to it. Topics themselves are made on the
/// server.
///
/// The generated `MessagingClient` gives this the topics of the spec as an
/// enum; here a topic is its id.
class TopicSubscriptions {
  /// Creates a [TopicSubscriptions].
  const TopicSubscriptions(this._messaging);

  final Messaging _messaging;

  /// Subscribes the target [targetId] to the topic [topicId] and returns
  /// the id of the subscriber, which [unsubscribe] takes.
  ///
  /// Pass [subscriberId] to choose the id, which makes a retry safe: a
  /// repeated call then fails with [SubscribeToTopicAlreadySubscribed]
  /// instead of leaving the outcome unknown.
  TaskEither<SubscribeToTopicException, SubscriberId> subscribe({
    required String topicId,
    required PushTargetId targetId,
    Option<SubscriberId> subscriberId = const Option.none(),
  }) => TaskEither.tryCatch(
    // The id is made when the task runs, not when it is built: a task can
    // be run again, and each run is a subscriber of its own.
    () => _messaging.createSubscriber(
      topicId: topicId,
      subscriberId: subscriberId.map((id) => id.value).getOrElse(ID.unique),
      targetId: targetId.value,
    ),
    SubscribeToTopicException.fromError,
  ).map((subscriber) => SubscriberId(subscriber.$id));

  /// Removes the subscriber [subscriberId] from the topic [topicId]: its
  /// target gets no more of the messages sent to the topic.
  TaskEither<UnsubscribeFromTopicException, Unit> unsubscribe({
    required String topicId,
    required SubscriberId subscriberId,
  }) => TaskEither.tryCatch(() async {
    await _messaging.deleteSubscriber(
      topicId: topicId,
      subscriberId: subscriberId.value,
    );
    return unit;
  }, UnsubscribeFromTopicException.fromError);
}
