import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/observe.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

/// The files of the client of messaging topics, path to source.
///
/// Topics have no schema to read: the spec lists their ids, and the logic is
/// the one of the runtime package. What is generated is the enum of the
/// topics and a client that takes it.
Map<String, String> emitMessaging(MessagingSpec spec, String package) => {
  'lib/src/models/messaging_topic.dart': _emitTopics(spec),
  'lib/src/messaging_client.dart': observe(
    _emitClient(package),
    clients: const {
      'MessagingClient': (
        kind: 'messaging',
        id: 'topics',
        untimed: {},
        transfers: {},
      ),
    },
  ),
};

String _emitTopics(MessagingSpec spec) {
  final constants = [
    for (final MapEntry(key: id, value: constant) in enumConstants([
      for (final topic in spec.topics) topic.value,
    ]).entries)
      '/// `$id`\n$constant(${literal(id)})',
  ].join(',\n\n');
  return '''
/// The topics of the project the application subscribes to, as the spec
/// lists them.
enum MessagingTopic {
$constants;

  const MessagingTopic(this.id);

  /// The id of the topic on the server.
  final String id;
}
''';
}

String _emitClient(String package) =>
    '''
${imports([
      'package:appwrite/appwrite.dart',
      'package:appwrite_typed/appwrite_typed.dart',
      'package:fpdart/fpdart.dart',
      'package:$package/src/models/models.dart',
    ])}

/// Client for the topics of messaging: subscribes the targets of the
/// signed-in account to them and removes the subscriptions.
///
/// A message sent to a topic goes to every target subscribed to it. The
/// target of a device comes from `registerPushTarget` of the auth client.
/// Sending and the topics themselves belong to the server.
class MessagingClient {
  /// Creates a [MessagingClient].
  MessagingClient({required Messaging messaging})
    : _topics = TopicSubscriptions(messaging);

  final TopicSubscriptions _topics;

  /// Subscribes the target [targetId] to [topic] and returns the id of the
  /// subscriber, which [unsubscribe] takes: keep it.
  ///
  /// Pass [subscriberId] to choose the id, which makes a retry safe: a
  /// repeated call then fails with [SubscribeToTopicAlreadySubscribed]
  /// instead of leaving the outcome unknown.
  TaskEither<SubscribeToTopicException, SubscriberId> subscribe({
    required MessagingTopic topic,
    required PushTargetId targetId,
    Option<SubscriberId> subscriberId = const Option.none(),
  }) => _topics.subscribe(
    topicId: topic.id,
    targetId: targetId,
    subscriberId: subscriberId,
  );

  /// Removes the subscriber [subscriberId] from [topic]: its target gets no
  /// more of the messages sent to the topic.
  TaskEither<UnsubscribeFromTopicException, Unit> unsubscribe({
    required MessagingTopic topic,
    required SubscriberId subscriberId,
  }) => _topics.unsubscribe(topicId: topic.id, subscriberId: subscriberId);
}
''';
