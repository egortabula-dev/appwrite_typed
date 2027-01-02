import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/src/connection.dart';
import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:fpdart/fpdart.dart';

/// The ways subscribing a target to a topic can fail.
sealed class SubscribeToTopicException implements ClientFailure {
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
    AppwriteException(type: 'general_unauthorized_scope') =>
      const SubscribeToTopicNotSignedIn(),
    AppwriteException(code: 401 || 403) => const SubscribeToTopicForbidden(),
    AppwriteException(code: 429) => const SubscribeToTopicRateLimited(),
    AppwriteException(code: 400, :final message) => SubscribeToTopicRejected(
      Option.fromNullable(message),
    ),
    AppwriteException(serverErrorCode: final code?) =>
      SubscribeToTopicServerError(code),
    _ => SubscribeToTopicUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    SubscribeToTopicNoConnection() => FailureKind.noConnection,
    SubscribeToTopicTimedOut() => FailureKind.timedOut,
    SubscribeToTopicAlreadySubscribed() => FailureKind.alreadyExists,
    SubscribeToTopicTopicNotFound() => FailureKind.notFound,
    SubscribeToTopicTargetNotFound() => FailureKind.notFound,
    SubscribeToTopicNotSignedIn() => FailureKind.notSignedIn,
    SubscribeToTopicForbidden() => FailureKind.forbidden,
    SubscribeToTopicRateLimited() => FailureKind.rateLimited,
    SubscribeToTopicRejected() => FailureKind.rejected,
    SubscribeToTopicServerError() => FailureKind.serverError,
    SubscribeToTopicUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class SubscribeToTopicNoConnection extends SubscribeToTopicException
    implements NoConnectionFailure {
  /// Creates a [SubscribeToTopicNoConnection].
  const SubscribeToTopicNoConnection();

  @override
  String toString() => 'SubscribeToTopicNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: the target may
/// be subscribed.
final class SubscribeToTopicTimedOut extends SubscribeToTopicException
    implements TimedOutFailure {
  /// Creates a [SubscribeToTopicTimedOut].
  const SubscribeToTopicTimedOut();

  @override
  String toString() => 'SubscribeToTopicTimedOut()';
}

/// The target is on the topic already. The state asked for is the state
/// that holds, so a caller that only wants the target subscribed can take
/// this for a success.
///
/// A subscriber made some other way, in the console or by a server, has an
/// id of its own: [TopicSubscriptions.unsubscribe] does not find it, and it
/// is removed by that id, with [TopicSubscriptions.removeSubscriber].
final class SubscribeToTopicAlreadySubscribed extends SubscribeToTopicException
    implements AlreadyExistsFailure {
  /// Creates a [SubscribeToTopicAlreadySubscribed].
  const SubscribeToTopicAlreadySubscribed();

  @override
  String toString() => 'SubscribeToTopicAlreadySubscribed()';
}

/// The server has no such topic: the spec names a topic that was removed or
/// never created.
final class SubscribeToTopicTopicNotFound extends SubscribeToTopicException
    implements NotFoundFailure {
  /// Creates a [SubscribeToTopicTopicNotFound].
  const SubscribeToTopicTopicNotFound();

  @override
  String toString() => 'SubscribeToTopicTopicNotFound()';
}

/// The account has no such target: it was removed, or it belongs to another
/// account.
final class SubscribeToTopicTargetNotFound extends SubscribeToTopicException
    implements NotFoundFailure {
  /// Creates a [SubscribeToTopicTargetNotFound].
  const SubscribeToTopicTargetNotFound();

  @override
  String toString() => 'SubscribeToTopicTargetNotFound()';
}

/// Nobody is signed in: a guest has no targets and subscribes to nothing.
final class SubscribeToTopicNotSignedIn extends SubscribeToTopicException
    implements NotSignedInFailure {
  /// Creates a [SubscribeToTopicNotSignedIn].
  const SubscribeToTopicNotSignedIn();

  @override
  String toString() => 'SubscribeToTopicNotSignedIn()';
}

/// The topic does not let this user subscribe: the roles set on the topic
/// on the server do not include the user.
final class SubscribeToTopicForbidden extends SubscribeToTopicException
    implements ForbiddenFailure {
  /// Creates a [SubscribeToTopicForbidden].
  const SubscribeToTopicForbidden();

  @override
  String toString() => 'SubscribeToTopicForbidden()';
}

/// Too many requests: the rate limit of the endpoint is exceeded.
final class SubscribeToTopicRateLimited extends SubscribeToTopicException
    implements RateLimitedFailure {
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

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class SubscribeToTopicServerError extends SubscribeToTopicException
    implements ServerErrorFailure {
  /// Creates a [SubscribeToTopicServerError].
  const SubscribeToTopicServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() => 'SubscribeToTopicServerError(statusCode: $statusCode)';
}

/// Anything else.
final class SubscribeToTopicUnexpected extends SubscribeToTopicException
    implements UnexpectedFailure {
  /// Creates a [SubscribeToTopicUnexpected].
  const SubscribeToTopicUnexpected(this.error, this.stackTrace);

  /// The original error object.
  @override
  final Object error;

  /// The stack trace of the error.
  @override
  final StackTrace stackTrace;

  @override
  String toString() => 'SubscribeToTopicUnexpected(error: $error)';
}

/// The ways removing a subscription can fail.
sealed class UnsubscribeFromTopicException implements ClientFailure {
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
    AppwriteException(type: 'general_unauthorized_scope') =>
      const UnsubscribeFromTopicNotSignedIn(),
    AppwriteException(code: 401 || 403) =>
      const UnsubscribeFromTopicForbidden(),
    AppwriteException(code: 429) => const UnsubscribeFromTopicRateLimited(),
    AppwriteException(serverErrorCode: final code?) =>
      UnsubscribeFromTopicServerError(code),
    _ => UnsubscribeFromTopicUnexpected(error, stackTrace),
  };

  @override
  FailureKind get kind => switch (this) {
    UnsubscribeFromTopicNoConnection() => FailureKind.noConnection,
    UnsubscribeFromTopicTimedOut() => FailureKind.timedOut,
    UnsubscribeFromTopicNotSubscribed() => FailureKind.notFound,
    UnsubscribeFromTopicTopicNotFound() => FailureKind.notFound,
    UnsubscribeFromTopicNotSignedIn() => FailureKind.notSignedIn,
    UnsubscribeFromTopicForbidden() => FailureKind.forbidden,
    UnsubscribeFromTopicRateLimited() => FailureKind.rateLimited,
    UnsubscribeFromTopicServerError() => FailureKind.serverError,
    UnsubscribeFromTopicUnexpected() => FailureKind.unexpected,
  };

  @override
  bool get mayHaveBeenApplied => kind.canFollowAppliedWrite;
}

/// The server could not be reached: no network, a refused or broken
/// connection, or one that was not made in time. Nothing says whether the
/// request got through.
final class UnsubscribeFromTopicNoConnection
    extends UnsubscribeFromTopicException
    implements NoConnectionFailure {
  /// Creates an [UnsubscribeFromTopicNoConnection].
  const UnsubscribeFromTopicNoConnection();

  @override
  String toString() => 'UnsubscribeFromTopicNoConnection()';
}

/// No answer came within the time limit of the client. The connection was
/// there, so the request has most likely reached the server: the
/// subscription may be gone.
final class UnsubscribeFromTopicTimedOut extends UnsubscribeFromTopicException
    implements TimedOutFailure {
  /// Creates an [UnsubscribeFromTopicTimedOut].
  const UnsubscribeFromTopicTimedOut();

  @override
  String toString() => 'UnsubscribeFromTopicTimedOut()';
}

/// The topic has no such subscriber: it is gone already, it is on another
/// topic, or it belongs to another account, which the server does not tell
/// apart. A caller that only wants the subscription gone can take this for
/// a success.
final class UnsubscribeFromTopicNotSubscribed
    extends UnsubscribeFromTopicException
    implements NotFoundFailure {
  /// Creates an [UnsubscribeFromTopicNotSubscribed].
  const UnsubscribeFromTopicNotSubscribed();

  @override
  String toString() => 'UnsubscribeFromTopicNotSubscribed()';
}

/// The server has no such topic, and so no subscription to it either.
final class UnsubscribeFromTopicTopicNotFound
    extends UnsubscribeFromTopicException
    implements NotFoundFailure {
  /// Creates an [UnsubscribeFromTopicTopicNotFound].
  const UnsubscribeFromTopicTopicNotFound();

  @override
  String toString() => 'UnsubscribeFromTopicTopicNotFound()';
}

/// Nobody is signed in.
final class UnsubscribeFromTopicNotSignedIn
    extends UnsubscribeFromTopicException
    implements NotSignedInFailure {
  /// Creates an [UnsubscribeFromTopicNotSignedIn].
  const UnsubscribeFromTopicNotSignedIn();

  @override
  String toString() => 'UnsubscribeFromTopicNotSignedIn()';
}

/// The server refused the request for the rights of the current user.
final class UnsubscribeFromTopicForbidden extends UnsubscribeFromTopicException
    implements ForbiddenFailure {
  /// Creates an [UnsubscribeFromTopicForbidden].
  const UnsubscribeFromTopicForbidden();

  @override
  String toString() => 'UnsubscribeFromTopicForbidden()';
}

/// Too many requests: the rate limit of the endpoint is exceeded.
final class UnsubscribeFromTopicRateLimited
    extends UnsubscribeFromTopicException
    implements RateLimitedFailure {
  /// Creates an [UnsubscribeFromTopicRateLimited].
  const UnsubscribeFromTopicRateLimited();

  @override
  String toString() => 'UnsubscribeFromTopicRateLimited()';
}

/// The server answered that it failed: a status code of 500 or above, other
/// than 501. The fault is not in the request.
final class UnsubscribeFromTopicServerError
    extends UnsubscribeFromTopicException
    implements ServerErrorFailure {
  /// Creates a [UnsubscribeFromTopicServerError].
  const UnsubscribeFromTopicServerError(this.statusCode);

  @override
  final int statusCode;

  @override
  String toString() =>
      'UnsubscribeFromTopicServerError(statusCode: $statusCode)';
}

/// Anything else.
final class UnsubscribeFromTopicUnexpected extends UnsubscribeFromTopicException
    implements UnexpectedFailure {
  /// Creates an [UnsubscribeFromTopicUnexpected].
  const UnsubscribeFromTopicUnexpected(this.error, this.stackTrace);

  /// The original error object.
  @override
  final Object error;

  /// The stack trace of the error.
  @override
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
/// The application keeps nothing: a subscriber is found again by its topic
/// and its target, see [SubscriberId.of].
///
/// The generated `MessagingClient` gives this the topics of the spec as an
/// enum; here a topic is its id.
class TopicSubscriptions {
  /// Creates a [TopicSubscriptions].
  const TopicSubscriptions(this._messaging);

  final Messaging _messaging;

  /// Subscribes the target [targetId] to the topic [topicId].
  ///
  /// A target is on a topic once: subscribing it again fails with
  /// [SubscribeToTopicAlreadySubscribed], whatever happened to the answer of
  /// the first call. The id returned is [SubscriberId.of] the two.
  TaskEither<SubscribeToTopicException, SubscriberId> subscribe({
    required String topicId,
    required TargetId targetId,
  }) => TaskEither.tryCatch(
    () => _messaging.createSubscriber(
      topicId: topicId,
      subscriberId: SubscriberId.of(topicId, targetId).value,
      targetId: targetId.value,
    ),
    SubscribeToTopicException.fromError,
  ).map((subscriber) => SubscriberId(subscriber.$id));

  /// Removes the subscription of the target [targetId] to the topic
  /// [topicId], made by [subscribe]: the target gets no more of the
  /// messages sent to the topic.
  TaskEither<UnsubscribeFromTopicException, Unit> unsubscribe({
    required String topicId,
    required TargetId targetId,
  }) => removeSubscriber(
    topicId: topicId,
    subscriberId: SubscriberId.of(topicId, targetId),
  );

  /// Removes the subscriber [subscriberId] from the topic [topicId].
  ///
  /// For a subscriber that was not made by [subscribe] and so has an id of
  /// its own: one made in the console or by a server, or by an earlier
  /// version of the application that kept the id it was given.
  TaskEither<UnsubscribeFromTopicException, Unit> removeSubscriber({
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
