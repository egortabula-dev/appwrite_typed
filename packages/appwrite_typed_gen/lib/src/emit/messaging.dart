import 'package:appwrite_typed_gen/src/emit/read_only.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/observe.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

/// The files of the `messaging` section, path to source.
///
/// Topics have no schema to read: the spec lists their ids, and the logic is
/// the one of the runtime package. What is generated is the enum of the
/// topics, the classes of the kinds of push when the spec lists them, and a
/// client: the one of a Flutter package subscribes the targets of the
/// account, the one of a server package sends messages and manages topics.
///
/// [userId] is the type of the id of a user: `AuthUserId` when the server
/// package has `users`, `String` otherwise.
Map<String, String> emitMessaging(
  MessagingSpec spec,
  String package, {
  bool server = false,
  String userId = 'String',
}) => {
  if (spec.topics.isNotEmpty)
    'lib/src/models/messaging_topic.dart': _emitTopics(spec),
  if (spec.push.isNotEmpty) 'lib/src/models/push_data.dart': _emitPush(spec),
  if (server)
    'lib/src/project_messaging_client.dart': observe(
      spec.topics.isEmpty
          ? _withoutTopics(_emitServerClient(spec, package, userId))
          : _emitServerClient(spec, package, userId),
      clients: const {
        'ProjectMessagingClient': ObservedTarget(
          kind: 'messaging',
          id: 'messaging',
          reads: {
            'GetProjectMessage',
            'ListProjectMessages',
            'GetProjectTopic',
            'ListProjectTopics',
          },
        ),
      },
      publicNamed: true,
    )
  else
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
import 'package:fpdart/fpdart.dart';

/// The topics of the project, as the spec lists them.
enum MessagingTopic {
$constants;

  const MessagingTopic(this.id);

  /// The id of the topic on the server.
  final String id;

  /// The topic with [id], when the spec lists it.
  static Option<MessagingTopic> of(String id) => Option.fromNullable(
    values.where((topic) => topic.id == id).firstOrNull,
  );
}
''';
}

String _kindClass(PushKindSpec kind) => '${pascal(kind.name)}Push';

String _enumOf(PushKindSpec kind, PushFieldSpec field) =>
    '${_kindClass(kind)}${pascal(field.name)}';

String _emitPush(MessagingSpec spec) {
  String dartType(PushKindSpec kind, PushFieldSpec field) =>
      switch (field.type) {
        'string' => 'String',
        'int' => 'int',
        'double' => 'double',
        'bool' => 'bool',
        _ => _enumOf(kind, field),
      };
  String fieldType(PushKindSpec kind, PushFieldSpec field) => field.optional
      ? 'Option<${dartType(kind, field)}>'
      : dartType(kind, field);
  String reader(PushKindSpec kind, PushFieldSpec field) => switch (field.type) {
    'string' => '_string',
    'int' => '_int',
    'double' => '_double',
    'bool' => '_bool',
    _ => '(value) => _enum(value, ${_enumOf(kind, field)}.values)',
  };
  String read(PushKindSpec kind, PushFieldSpec field, String value) =>
      field.type == 'enum'
      ? '_enum($value, ${_enumOf(kind, field)}.values)'
      : '${reader(kind, field)}($value)';
  String text(PushKindSpec kind, PushFieldSpec field, String value) =>
      switch (field.type) {
        'string' => value,
        'enum' => '$value.value',
        _ => "'\$$value'",
      };

  final enums = [
    for (final kind in spec.push)
      for (final field in kind.fields)
        if (field.type == 'enum')
          '''
/// The values of `${field.name}` of a `${kind.name}` push.
enum ${_enumOf(kind, field)} implements _PushValue {
${[
            for (final MapEntry(key: value, value: constant) in enumConstants(field.values, members: const {'value'}).entries) '/// `$value`\n$constant(${literal(value)})',
          ].join(',\n\n')};

  const ${_enumOf(kind, field)}(this.value);

  /// The value as the push carries it.
  @override
  final String value;
}
''',
  ];

  final classes = [
    for (final kind in spec.push)
      () {
        final name = _kindClass(kind);
        final fields = kind.fields;
        final params = [
          for (final field in [
            ...fields.where((field) => !field.optional),
            ...fields.where((field) => field.optional),
          ])
            if (field.optional)
              'this.${field.name} = const Option.none(),'
            else
              'required this.${field.name},',
        ];
        final declarations = [
          for (final field in fields)
            '''
  /// `${field.name}`${field.optional ? ', when the push carries it' : ''}.
  final ${fieldType(kind, field)} ${field.name};
''',
        ];
        final reads = [
          for (final field in fields)
            () {
              final key = 'data[${literal(field.name)}]';
              final value = field.optional
                  ? '_optional($key, ${reader(kind, field)})'
                  : read(kind, field, key);
              return '${field.name}: \$($value),';
            }(),
        ];
        final writes = [
          for (final field in fields)
            if (field.optional)
              'if (${field.name} case Some(:final value)) '
                  '${literal(field.name)}: ${text(kind, field, 'value')},'
            else
              '${literal(field.name)}: ${text(kind, field, field.name)},',
        ];
        final from = fields.isEmpty
            ? 'Option.of(const $name())'
            : 'Option.Do((\$) => $name(${reads.join('\n')}))';
        return '''
/// A `${kind.name}` push.
final class $name extends PushData {
  /// Creates a [$name].
  const $name(${params.isEmpty ? '' : '{${params.join('\n')}}'});

  static Option<PushData> _from(Map<String, Object?> data) => $from;

${declarations.join('\n')}
  @override
  Map<String, String> toData() => {
    'type': ${literal(kind.name)},
    ${writes.join('\n')}
  };

  @override
  String toString() => '$name(${[for (final field in fields) '${field.name}: \$${field.name}'].join(', ')})';
}
''';
      }(),
  ];

  final cases = [
    for (final kind in spec.push)
      '${literal(kind.name)} => ${_kindClass(kind)}._from(data),',
  ];
  final used = {
    for (final kind in spec.push)
      for (final field in kind.fields) ...[
        field.type,
        if (field.optional) 'optional',
      ],
  };
  final helpers = [
    for (final MapEntry(key: type, value: helper) in _helpers.entries)
      if (used.contains(type)) helper,
  ];
  return '''
import 'package:fpdart/fpdart.dart';

/// What a push of the application carries, by its kind, as the spec lists
/// them.
///
/// The server sends one with `sendPush(data: Some(...))`; the application
/// reads the data that arrives with [PushData.fromData]. The key `type` says
/// the kind, and every value travels as text, as push services carry it.
sealed class PushData {
  const PushData();

  /// Reads [data], the data of a push: none when its kind is not one of the
  /// spec, or a value is missing or does not fit its type.
  static Option<PushData> fromData(Map<String, Object?> data) =>
      switch (data['type']) {
        ${cases.join('\n')}
        _ => const Option.none(),
      };

  /// The data as the push carries it.
  Map<String, String> toData();
}

${classes.join('\n')}
${enums.join('\n')}
${helpers.join('\n')}''';
}

/// The functions that read a value of a push, by the type they read.
const _helpers = {
  'string': '''
Option<String> _string(Object? value) => switch (value) {
  final String text => Option.of(text),
  _ => const Option.none(),
};
''',
  'int': '''
Option<int> _int(Object? value) => switch (value) {
  final int number => Option.of(number),
  final String text => Option.fromNullable(int.tryParse(text)),
  _ => const Option.none(),
};
''',
  'double': '''
Option<double> _double(Object? value) => switch (value) {
  final num number => Option.of(number.toDouble()),
  final String text => Option.fromNullable(double.tryParse(text)),
  _ => const Option.none(),
};
''',
  'bool': '''
Option<bool> _bool(Object? value) => switch (value) {
  final bool flag => Option.of(flag),
  'true' => const Option.of(true),
  'false' => const Option.of(false),
  _ => const Option.none(),
};
''',
  'enum': '''
Option<T> _enum<T extends _PushValue>(Object? value, List<T> values) =>
    Option.fromNullable(
      values.where((known) => known.value == value).firstOrNull,
    );

/// What an enum of a push is: a constant and its value on the wire.
abstract interface class _PushValue {
  String get value;
}
''',
  'optional': '''
/// A value that may be missing: some none when it is, none when it is
/// there but does not fit.
Option<Option<T>> _optional<T>(
  Object? value,
  Option<T> Function(Object?) read,
) => value == null ? Option.of(Option<T>.none()) : read(value).map(Option.of);
''',
};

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

String _emitServerClient(MessagingSpec spec, String package, String userId) {
  final typed = spec.push.isNotEmpty;
  final users = userId == 'String'
      ? 'users'
      : '[for (final user in users) user.value]';
  final usersUpdate = userId == 'String'
      ? 'users'
      : 'users.map((users) => [for (final user in users) user.value])';
  final dataParam = typed
      ? 'Option<PushData> data = const Option.none(),'
      : 'Map<String, String> data = const {},';
  final dataArg = typed
      ? 'data: data.map((data) => data.toData()).getOrElse(() => const {}),'
      : 'data: data,';
  final dataUpdateParam = typed
      ? 'Option<PushData> data = const Option.none(),'
      : 'Option<Map<String, String>> data = const Option.none(),';
  final dataUpdateArg = typed
      ? 'data: data.map((data) => data.toData()),'
      : 'data: data,';
  // Without topics in the spec the messages go to users and targets alone.
  final hasTopics = spec.topics.isNotEmpty;
  final topicsParam = hasTopics
      ? 'List<MessagingTopic> topics = const [],'
      : '';
  final topicsUpdateParam = hasTopics
      ? 'Option<List<MessagingTopic>> topics = const Option.none(),'
      : '';
  final topicsArg = hasTopics
      ? '[for (final topic in topics) topic.id]'
      : 'const []';
  final topicsUpdate = hasTopics
      ? 'topics.map((topics) => [for (final topic in topics) topic.id])'
      : 'const Option.none()';
  final toTopics = hasTopics ? '[topics], ' : '';
  return '''
${imports([
    'package:appwrite/appwrite.dart',
    'package:appwrite_typed/appwrite_typed.dart',
    'package:fpdart/fpdart.dart',
    'package:$package/src/models/models.dart',
  ])}

/// Client for messaging on the server: sends emails, text messages and
/// pushes${hasTopics ? ', and manages the topics of the spec and their subscribers' : ''}.
///
/// A message goes to ${hasTopics ? 'topics, to ' : ''}users (to each of their targets of its
/// kind) and to targets at once. The project needs an enabled provider of
/// the kind, or the message ends `failed`. ${typed ? 'The data of a push is a [PushData] of the spec.' : ''}
///
/// The key needs the ${hasTopics ? '`messages`, `topics`, `subscribers` and `targets`' : '`messages` and `targets`'}
/// scopes it uses, `.read` to read and `.write` to change.
class ProjectMessagingClient {
  /// Creates a [ProjectMessagingClient].
  ProjectMessagingClient({required Messaging messaging})
    : _messages = ProjectMessages(messaging: messaging)${hasTopics ? ',\n_topics = ProjectTopics(messaging: messaging)' : ''};

  final ProjectMessages _messages;

  ${hasTopics ? 'final ProjectTopics _topics;' : ''}

  /// Sends an email with [subject] and [content] to $toTopics[users],
  /// [targets] and the addresses [emails].
  ///
  /// [cc] and [bcc] are targets that get copies. Without [id] the server
  /// picks one; [delivery] is now unless set.
  TaskEither<SendProjectMessageException, ProjectMessage> sendEmail({
    required String subject,
    required String content,
    bool html = false,
    $topicsParam
    List<$userId> users = const [],
    List<TargetId> targets = const [],
    List<String> emails = const [],
    List<TargetId> cc = const [],
    List<TargetId> bcc = const [],
    List<MessageFile> attachments = const [],
    Option<String> replyToEmail = const Option.none(),
    Option<String> replyToName = const Option.none(),
    Option<MessageId> id = const Option.none(),
    MessageDelivery delivery = const MessageDelivery.now(),
  }) => _messages.sendEmail(
    subject: subject,
    content: content,
    html: html,
    topics: $topicsArg,
    users: $users,
    targets: targets,
    emails: emails,
    cc: cc,
    bcc: bcc,
    attachments: attachments,
    replyToEmail: replyToEmail,
    replyToName: replyToName,
    id: id,
    delivery: delivery,
  );

  /// Sends a text message with [content] to $toTopics[users] and
  /// [targets].
  TaskEither<SendProjectMessageException, ProjectMessage> sendSms({
    required String content,
    $topicsParam
    List<$userId> users = const [],
    List<TargetId> targets = const [],
    Option<MessageId> id = const Option.none(),
    MessageDelivery delivery = const MessageDelivery.now(),
  }) => _messages.sendSms(
    content: content,
    topics: $topicsArg,
    users: $users,
    targets: targets,
    id: id,
    delivery: delivery,
  );

  /// Sends a push to $toTopics[users] and [targets].
  ///
  /// [data] is what the application gets with the push. A push with
  /// neither [title] nor [body] is silent: only [data] arrives.
  TaskEither<SendProjectMessageException, ProjectMessage> sendPush({
    Option<String> title = const Option.none(),
    Option<String> body = const Option.none(),
    $dataParam
    $topicsParam
    List<$userId> users = const [],
    List<TargetId> targets = const [],
    Option<String> action = const Option.none(),
    Option<MessageFile> image = const Option.none(),
    Option<String> icon = const Option.none(),
    Option<String> sound = const Option.none(),
    Option<String> color = const Option.none(),
    Option<String> tag = const Option.none(),
    Option<int> badge = const Option.none(),
    bool contentAvailable = false,
    bool critical = false,
    bool highPriority = true,
    Option<MessageId> id = const Option.none(),
    MessageDelivery delivery = const MessageDelivery.now(),
  }) => _messages.sendPush(
    title: title,
    body: body,
    $dataArg
    topics: $topicsArg,
    users: $users,
    targets: targets,
    action: action,
    image: image,
    icon: icon,
    sound: sound,
    color: color,
    tag: tag,
    badge: badge,
    contentAvailable: contentAvailable,
    critical: critical,
    highPriority: highPriority,
    id: id,
    delivery: delivery,
  );

  /// Changes the email [messageId]: what is given changes, the rest stays.
  ///
  /// A value cannot be taken away, only replaced. [delivery] sends a
  /// draft, gives it a time or makes it a draft again, before it goes out.
  TaskEither<UpdateProjectMessageException, ProjectMessage> updateEmail(
    MessageId messageId, {
    Option<String> subject = const Option.none(),
    Option<String> content = const Option.none(),
    Option<bool> html = const Option.none(),
    $topicsUpdateParam
    Option<List<$userId>> users = const Option.none(),
    Option<List<TargetId>> targets = const Option.none(),
    Option<List<String>> emails = const Option.none(),
    Option<List<TargetId>> cc = const Option.none(),
    Option<List<TargetId>> bcc = const Option.none(),
    Option<List<MessageFile>> attachments = const Option.none(),
    Option<String> replyToEmail = const Option.none(),
    Option<String> replyToName = const Option.none(),
    Option<MessageDelivery> delivery = const Option.none(),
  }) => _messages.updateEmail(
    messageId,
    subject: subject,
    content: content,
    html: html,
    topics: $topicsUpdate,
    users: $usersUpdate,
    targets: targets,
    emails: emails,
    cc: cc,
    bcc: bcc,
    attachments: attachments,
    replyToEmail: replyToEmail,
    replyToName: replyToName,
    delivery: delivery,
  );

  /// Changes the text message [messageId]: what is given changes, the
  /// rest stays. See [updateEmail].
  TaskEither<UpdateProjectMessageException, ProjectMessage> updateSms(
    MessageId messageId, {
    Option<String> content = const Option.none(),
    $topicsUpdateParam
    Option<List<$userId>> users = const Option.none(),
    Option<List<TargetId>> targets = const Option.none(),
    Option<MessageDelivery> delivery = const Option.none(),
  }) => _messages.updateSms(
    messageId,
    content: content,
    topics: $topicsUpdate,
    users: $usersUpdate,
    targets: targets,
    delivery: delivery,
  );

  /// Changes the push [messageId]: what is given changes, the rest stays.
  /// See [updateEmail].
  TaskEither<UpdateProjectMessageException, ProjectMessage> updatePush(
    MessageId messageId, {
    Option<String> title = const Option.none(),
    Option<String> body = const Option.none(),
    $dataUpdateParam
    $topicsUpdateParam
    Option<List<$userId>> users = const Option.none(),
    Option<List<TargetId>> targets = const Option.none(),
    Option<String> action = const Option.none(),
    Option<MessageFile> image = const Option.none(),
    Option<String> icon = const Option.none(),
    Option<String> sound = const Option.none(),
    Option<String> color = const Option.none(),
    Option<String> tag = const Option.none(),
    Option<int> badge = const Option.none(),
    Option<bool> contentAvailable = const Option.none(),
    Option<bool> critical = const Option.none(),
    Option<bool> highPriority = const Option.none(),
    Option<MessageDelivery> delivery = const Option.none(),
  }) => _messages.updatePush(
    messageId,
    title: title,
    body: body,
    $dataUpdateArg
    topics: $topicsUpdate,
    users: $usersUpdate,
    targets: targets,
    action: action,
    image: image,
    icon: icon,
    sound: sound,
    color: color,
    tag: tag,
    badge: badge,
    contentAvailable: contentAvailable,
    critical: critical,
    highPriority: highPriority,
    delivery: delivery,
  );

  /// Reads the message [messageId].${typed ? '\n  ///\n  /// The data of a push is read with [PushData.fromData].' : ''}
  TaskEither<GetProjectMessageException, ProjectMessage> getMessage(
    MessageId messageId,
  ) => _messages.get(messageId);

  /// Reads a page of messages, the newest first.
  ///
  /// [search] looks for the text in the messages. [limit] is the size of
  /// the page; the next page starts after the `nextRowId` of this one,
  /// given as [after].
  TaskEither<ListProjectMessagesException, PartialList<ProjectMessage>>
  getMessages({
    Option<String> search = const Option.none(),
    int limit = 25,
    Option<MessageId> after = const Option.none(),
    bool total = true,
  }) => _messages.list(
    search: search,
    limit: limit,
    after: after,
    total: total,
  );

  /// Reads a page of the targets the message [messageId] goes to.
  TaskEither<GetProjectMessageException, PartialList<MessageTarget>>
  getMessageTargets(
    MessageId messageId, {
    int limit = 25,
    Option<TargetId> after = const Option.none(),
    bool total = true,
  }) => _messages.targets(messageId, limit: limit, after: after, total: total);

  /// Deletes the message [messageId]. One being sent is not stopped.
  TaskEither<DeleteProjectMessageException, Unit> deleteMessage(
    MessageId messageId,
  ) => _messages.delete(messageId);

  /// Creates [topic] on the server, named [name].
  ///
  /// [subscribe] lists the roles that may subscribe their own targets, such
  /// as `users`; none unless set. [qos] and [expiry] are for Appwrite Push.
  TaskEither<CreateProjectTopicException, ProjectTopic> createTopic(
    MessagingTopic topic, {
    required String name,
    Option<String> description = const Option.none(),
    List<String> subscribe = const [],
    Option<TopicQos> qos = const Option.none(),
    Option<Duration> expiry = const Option.none(),
  }) => _topics.create(
    topic.id,
    name: name,
    description: description,
    subscribe: subscribe,
    qos: qos,
    expiry: expiry,
  );

  /// Reads [topic].
  TaskEither<GetProjectTopicException, ProjectTopic> getTopic(
    MessagingTopic topic,
  ) => _topics.get(topic.id);

  /// Reads a page of the topics of the project, those the spec does not
  /// list too: [MessagingTopic.of] tells them apart.
  TaskEither<ListProjectTopicsException, PartialList<ProjectTopic>> getTopics({
    Option<String> search = const Option.none(),
    int limit = 25,
    Option<String> after = const Option.none(),
    bool total = true,
  }) => _topics.list(search: search, limit: limit, after: after, total: total);

  /// Changes [topic]: what is given changes, the rest stays. [qos] and
  /// [expiry] cannot be taken away once set.
  TaskEither<UpdateProjectTopicException, ProjectTopic> updateTopic(
    MessagingTopic topic, {
    Option<String> name = const Option.none(),
    Option<String> description = const Option.none(),
    Option<List<String>> subscribe = const Option.none(),
    Option<TopicQos> qos = const Option.none(),
    Option<Duration> expiry = const Option.none(),
  }) => _topics.update(
    topic.id,
    name: name,
    description: description,
    subscribe: subscribe,
    qos: qos,
    expiry: expiry,
  );

  /// Deletes [topic] and its subscribers.
  TaskEither<DeleteProjectTopicException, Unit> deleteTopic(
    MessagingTopic topic,
  ) => _topics.delete(topic.id);

  /// Subscribes the target [targetId] to [topic], with the id of the
  /// subscriber the application makes too: the subscription is found and
  /// removed the same way on either side.
  TaskEither<UpdateProjectTopicException, TopicSubscriber> subscribe({
    required MessagingTopic topic,
    required TargetId targetId,
  }) => _topics.subscribe(topic.id, targetId: targetId);

  /// Removes from [topic] the subscriber [subscribe] made for [targetId].
  TaskEither<DeleteProjectTopicException, Unit> unsubscribe({
    required MessagingTopic topic,
    required TargetId targetId,
  }) => _topics.unsubscribe(topic.id, targetId: targetId);

  /// Removes the subscriber [subscriberId] from [topic], whoever made it.
  TaskEither<DeleteProjectTopicException, Unit> removeSubscriber({
    required MessagingTopic topic,
    required SubscriberId subscriberId,
  }) => _topics.removeSubscriber(topic.id, subscriberId: subscriberId);

  /// Reads the subscriber [subscriberId] of [topic].
  TaskEither<GetProjectTopicException, TopicSubscriber> getSubscriber({
    required MessagingTopic topic,
    required SubscriberId subscriberId,
  }) => _topics.subscriber(topic.id, subscriberId: subscriberId);

  /// Reads a page of the subscribers of [topic].
  TaskEither<ListProjectTopicsException, PartialList<TopicSubscriber>>
  getSubscribers(
    MessagingTopic topic, {
    Option<String> search = const Option.none(),
    int limit = 25,
    Option<SubscriberId> after = const Option.none(),
    bool total = true,
  }) => _topics.subscribers(
    topic.id,
    search: search,
    limit: limit,
    after: after,
    total: total,
  );
}
''';
}

/// [client], the client of messaging on the server, without the methods on
/// topics: for a spec that lists none.
String _withoutTopics(String client) => withoutMethods(
  client,
  client: 'ProjectMessagingClient',
  where: (method) =>
      method.contains('MessagingTopic') || method.contains('_topics'),
);
