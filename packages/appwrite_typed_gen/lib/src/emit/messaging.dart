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
      // A call works on the topic it is given.
      'MessagingClient': ObservedTarget.ofCall(
        kind: 'messaging',
        expression: 'topic.id',
      ),
    },
  ),
};

String _emitTopics(MessagingSpec spec) {
  final constants = [
    for (final MapEntry(key: id, value: constant) in enumConstants([
      for (final topic in spec.topics) topic.value,
    ], members: MessagingSpec.enumMembers).entries)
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
/// A message sent to a topic goes to every target subscribed to it. A
/// target is the push target of a device, which `registerPushTarget` of
/// the auth client gives, or the email or the phone number of the account,
/// which the account lists in `emailTargets` and `smsTargets`. Sending and
/// the topics themselves belong to the server.
class MessagingClient {
  /// Creates a [MessagingClient].
  MessagingClient({required Messaging messaging})
    : _topics = TopicSubscriptions(messaging);

  final TopicSubscriptions _topics;

  /// Subscribes the target [targetId] to [topic].
  ///
  /// The id of the subscriber it returns is made of the two, so nothing
  /// has to be kept to [unsubscribe] later, and a repeated call is safe: it
  /// fails with [SubscribeToTopicAlreadySubscribed] and changes nothing.
  TaskEither<SubscribeToTopicException, SubscriberId> subscribe({
    required MessagingTopic topic,
    required TargetId targetId,
  }) => _topics.subscribe(topicId: topic.id, targetId: targetId);

  /// Removes from [topic] the subscriber [subscribe] made for [targetId]:
  /// the target gets no more of the messages sent to the topic.
  ///
  /// A target subscribed some other way, in the console or by a server,
  /// has a subscriber with an id of its own: [removeSubscriber] takes it.
  TaskEither<UnsubscribeFromTopicException, Unit> unsubscribe({
    required MessagingTopic topic,
    required TargetId targetId,
  }) => _topics.unsubscribe(topicId: topic.id, targetId: targetId);

  /// Removes the subscriber [subscriberId] from [topic], whoever made it.
  TaskEither<UnsubscribeFromTopicException, Unit> removeSubscriber({
    required MessagingTopic topic,
    required SubscriberId subscriberId,
  }) => _topics.removeSubscriber(
    topicId: topic.id,
    subscriberId: subscriberId,
  );
}
''';
