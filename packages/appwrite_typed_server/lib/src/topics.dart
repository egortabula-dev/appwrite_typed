import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_server/src/messages.dart';
import 'package:appwrite_typed_server/src/messaging_exceptions.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';

/// How a topic delivers over Appwrite Push to the devices that are
/// connected.
enum TopicQos {
  /// Each message is sent once and not confirmed.
  atMostOnce(0),

  /// Each message waits for the device to confirm it: it may arrive twice,
  /// but is not lost on the way.
  atLeastOnce(1);

  const TopicQos(this.wire);

  /// The value the server keeps.
  final int wire;
}

/// A topic of the project: what messages are sent to, and what targets are
/// subscribed to.
final class ProjectTopic {
  /// Creates a [ProjectTopic].
  const ProjectTopic({
    required this.id,
    required this.name,
    required this.description,
    required this.subscribe,
    required this.emailTotal,
    required this.smsTotal,
    required this.pushTotal,
    required this.qos,
    required this.expiry,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Reads [topic], the `toMap()` of a `Topic`.
  static Either<MappingFailure, ProjectTopic> fromMap(
    Map<String, dynamic> topic,
  ) => Either.tryCatch(
    () => ProjectTopic(
      id: topic[r'$id'] as String,
      name: topic['name'] as String,
      description: topic['description'] as String? ?? '',
      subscribe: [for (final role in topic['subscribe'] as List) '$role'],
      emailTotal: (topic['emailTotal'] as num?)?.toInt() ?? 0,
      smsTotal: (topic['smsTotal'] as num?)?.toInt() ?? 0,
      pushTotal: (topic['pushTotal'] as num?)?.toInt() ?? 0,
      qos: Option.fromNullable(
        topic['qos'] as num?,
      ).map((qos) => TopicQos.values.firstWhere((value) => value.wire == qos)),
      expiry: Option.fromNullable(
        topic['expiry'] as num?,
      ).map((seconds) => Duration(seconds: seconds.toInt())),
      createdAt: DateTime.parse(topic[r'$createdAt'] as String),
      updatedAt: DateTime.parse(topic[r'$updatedAt'] as String),
    ),
    (error, stackTrace) => MappingFailure(
      itemId: '${topic[r'$id']}',
      error: error,
      stackTrace: stackTrace,
    ),
  );

  /// The id of the topic.
  final String id;

  /// The name of the topic.
  final String name;

  /// What the topic is for; empty when it was not given.
  final String description;

  /// The roles that may subscribe their own targets to the topic, such as
  /// `users` or `team:<id>`. The API key subscribes anyone.
  final List<String> subscribe;

  /// How many email targets are subscribed.
  final int emailTotal;

  /// How many phone targets are subscribed.
  final int smsTotal;

  /// How many push targets are subscribed.
  final int pushTotal;

  /// How the topic delivers over Appwrite Push. None lets each subscription
  /// choose.
  final Option<TopicQos> qos;

  /// How long messages are kept over Appwrite Push for devices that are
  /// offline. None takes the lowest of the providers, or 7 days.
  final Option<Duration> expiry;

  /// When the topic was made.
  final DateTime createdAt;

  /// When the topic was last changed.
  final DateTime updatedAt;

  @override
  String toString() => 'ProjectTopic($id)';
}

/// A subscriber: one target subscribed to one topic.
final class TopicSubscriber {
  /// Creates a [TopicSubscriber].
  const TopicSubscriber({
    required this.id,
    required this.topicId,
    required this.target,
    required this.userName,
    required this.createdAt,
  });

  /// Reads [subscriber], the `toMap()` of a `Subscriber`.
  static Either<MappingFailure, TopicSubscriber> fromMap(
    Map<String, dynamic> subscriber,
  ) =>
      MessageTarget.fromMap(
        Map<String, dynamic>.from(subscriber['target'] as Map),
      ).flatMap(
        (target) => Either.tryCatch(
          () => TopicSubscriber(
            id: SubscriberId(subscriber[r'$id'] as String),
            topicId: subscriber['topicId'] as String,
            target: target,
            userName: subscriber['userName'] as String? ?? '',
            createdAt: DateTime.parse(subscriber[r'$createdAt'] as String),
          ),
          (error, stackTrace) => MappingFailure(
            itemId: '${subscriber[r'$id']}',
            error: error,
            stackTrace: stackTrace,
          ),
        ),
      );

  /// The id of the subscriber.
  final SubscriberId id;

  /// The topic.
  final String topicId;

  /// The target subscribed.
  final MessageTarget target;

  /// The name of the user the target belongs to.
  final String userName;

  /// When the target was subscribed.
  final DateTime createdAt;

  @override
  String toString() => 'TopicSubscriber(${id.value}, $topicId)';
}

/// The topics of the project and their subscribers.
///
/// A topic holds subscribers; a subscriber links one target to it, and a
/// message sent to the topic goes to every target subscribed. The API key
/// subscribes any target; an application subscribes those of its own
/// account, when the topic lets its role.
///
/// The generated `ProjectMessagingClient` gives this the topics of the spec
/// as an enum; here a topic is its id.
final class ProjectTopics {
  /// Creates a [ProjectTopics] over [messaging].
  // Private named parameters are Dart 3.12, newer than a server package.
  const ProjectTopics({required Messaging messaging}) : _messaging = messaging;

  final Messaging _messaging;

  /// Reads the topic [id].
  TaskEither<GetProjectTopicException, ProjectTopic> get(String id) =>
      TaskEither.tryCatch(
        () => _messaging.getTopic(topicId: id),
        getProjectTopicExceptionOf,
      ).chainEither(
        (topic) => _read(topic).mapLeft(GetProjectTopicMalformed.new),
      );

  /// Reads a page of topics.
  ///
  /// [search] looks for the text in the names and the ids. [limit] is the
  /// size of the page, 25 unless set; the next page starts after the
  /// [PartialList.nextRowId] of this one, given as [after].
  TaskEither<ListProjectTopicsException, PartialList<ProjectTopic>> list({
    Option<String> search = const Option.none(),
    int limit = 25,
    Option<String> after = const Option.none(),
    bool total = true,
  }) =>
      TaskEither.tryCatch(
        () => _messaging.listTopics(
          queries: [
            Query.limit(limit),
            if (after case Some(:final value)) Query.cursorAfter(value),
          ],
          search: search.toNullable(),
          total: total,
        ),
        listProjectTopicsExceptionOf,
      ).map(
        (page) => page.topics
            .map(_read)
            .toPartialList(
              total: total ? Option.of(page.total) : const Option.none(),
              ids: [for (final topic in page.topics) topic.$id],
              limit: limit,
            ),
      );

  /// Creates the topic [id] named [name].
  ///
  /// [subscribe] lists the roles that may subscribe their own targets, such
  /// as `users`; none unless set. [qos] and [expiry] are for Appwrite Push.
  TaskEither<CreateProjectTopicException, ProjectTopic> create(
    String id, {
    required String name,
    Option<String> description = const Option.none(),
    List<String> subscribe = const [],
    Option<TopicQos> qos = const Option.none(),
    Option<Duration> expiry = const Option.none(),
  }) =>
      TaskEither.tryCatch(
        () => _messaging.createTopic(
          topicId: id,
          name: name,
          description: description.toNullable(),
          subscribe: subscribe,
          qos: qos.map((qos) => qos.wire).toNullable(),
          expiry: expiry.map((expiry) => expiry.inSeconds).toNullable(),
        ),
        createProjectTopicExceptionOf,
      ).chainEither(
        (topic) => _read(topic).mapLeft(CreateProjectTopicMalformed.new),
      );

  /// Changes the topic [id]: what is given changes, the rest stays.
  ///
  /// [qos] and [expiry] cannot be taken away once set, only changed.
  TaskEither<UpdateProjectTopicException, ProjectTopic> update(
    String id, {
    Option<String> name = const Option.none(),
    Option<String> description = const Option.none(),
    Option<List<String>> subscribe = const Option.none(),
    Option<TopicQos> qos = const Option.none(),
    Option<Duration> expiry = const Option.none(),
  }) =>
      TaskEither.tryCatch(
        () => _messaging.updateTopic(
          topicId: id,
          name: name.toNullable(),
          description: description.toNullable(),
          subscribe: subscribe.toNullable(),
          qos: qos.map((qos) => qos.wire).toNullable(),
          expiry: expiry.map((expiry) => expiry.inSeconds).toNullable(),
        ),
        updateProjectTopicExceptionOf,
      ).chainEither(
        (topic) => _read(topic).mapLeft(UpdateProjectTopicMalformed.new),
      );

  /// Deletes the topic [id] and its subscribers.
  TaskEither<DeleteProjectTopicException, Unit> delete(String id) =>
      TaskEither.tryCatch(() async {
        await _messaging.deleteTopic(topicId: id);
        return unit;
      }, deleteProjectTopicExceptionOf);

  /// Subscribes the target [targetId] to the topic [topicId].
  ///
  /// The id of the subscriber is [SubscriberId.of] the two, the same one
  /// the client package makes: a target subscribed here or by the
  /// application is found and removed the same way. Subscribing again fails
  /// with [UpdateProjectTopicAlreadyExists].
  TaskEither<UpdateProjectTopicException, TopicSubscriber> subscribe(
    String topicId, {
    required TargetId targetId,
  }) =>
      TaskEither.tryCatch(
        () => _messaging.createSubscriber(
          topicId: topicId,
          subscriberId: SubscriberId.of(topicId, targetId).value,
          targetId: targetId.value,
        ),
        updateProjectTopicExceptionOf,
      ).chainEither(
        (subscriber) =>
            _subscriber(subscriber).mapLeft(UpdateProjectTopicMalformed.new),
      );

  /// Removes the subscription of [targetId] to [topicId] that [subscribe]
  /// made.
  TaskEither<DeleteProjectTopicException, Unit> unsubscribe(
    String topicId, {
    required TargetId targetId,
  }) => removeSubscriber(
    topicId,
    subscriberId: SubscriberId.of(topicId, targetId),
  );

  /// Removes the subscriber [subscriberId] from [topicId], whoever made it.
  TaskEither<DeleteProjectTopicException, Unit> removeSubscriber(
    String topicId, {
    required SubscriberId subscriberId,
  }) => TaskEither.tryCatch(() async {
    await _messaging.deleteSubscriber(
      topicId: topicId,
      subscriberId: subscriberId.value,
    );
    return unit;
  }, deleteProjectTopicExceptionOf);

  /// Reads the subscriber [subscriberId] of [topicId].
  TaskEither<GetProjectTopicException, TopicSubscriber> subscriber(
    String topicId, {
    required SubscriberId subscriberId,
  }) =>
      TaskEither.tryCatch(
        () => _messaging.getSubscriber(
          topicId: topicId,
          subscriberId: subscriberId.value,
        ),
        getProjectTopicExceptionOf,
      ).chainEither(
        (subscriber) =>
            _subscriber(subscriber).mapLeft(GetProjectTopicMalformed.new),
      );

  /// Reads a page of the subscribers of [topicId].
  ///
  /// [search] looks for the text in the subscribers.
  TaskEither<ListProjectTopicsException, PartialList<TopicSubscriber>>
  subscribers(
    String topicId, {
    Option<String> search = const Option.none(),
    int limit = 25,
    Option<SubscriberId> after = const Option.none(),
    bool total = true,
  }) =>
      TaskEither.tryCatch(
        () => _messaging.listSubscribers(
          topicId: topicId,
          queries: [
            Query.limit(limit),
            if (after case Some(:final value)) Query.cursorAfter(value.value),
          ],
          search: search.toNullable(),
          total: total,
        ),
        listProjectTopicsExceptionOf,
      ).map(
        (page) => page.subscribers
            .map(_subscriber)
            .toPartialList(
              total: total ? Option.of(page.total) : const Option.none(),
              ids: [for (final subscriber in page.subscribers) subscriber.$id],
              limit: limit,
            ),
      );

  static Either<MappingFailure, ProjectTopic> _read(models.Topic topic) =>
      ProjectTopic.fromMap(topic.toMap());

  static Either<MappingFailure, TopicSubscriber> _subscriber(
    models.Subscriber subscriber,
  ) => TopicSubscriber.fromMap(subscriber.toMap());
}
