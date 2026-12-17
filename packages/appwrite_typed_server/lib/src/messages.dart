import 'package:appwrite_typed_core/appwrite_typed_core.dart';
import 'package:appwrite_typed_server/src/messaging_exceptions.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart' as enums;
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';

/// The id of a message of the project.
extension type const MessageId(String value) implements Object {}

/// A file of a bucket a message carries: an attachment of an email or the
/// image of a push.
final class MessageFile {
  /// Creates a [MessageFile] for the file [fileId] of the bucket
  /// [bucketId].
  const MessageFile({required this.bucketId, required this.fileId});

  /// The file written as the server keeps it, `<bucket>:<file>`. A text
  /// without the colon is the file of an empty bucket id.
  factory MessageFile.parse(String text) {
    final colon = text.indexOf(':');
    return colon < 0
        ? MessageFile(bucketId: '', fileId: text)
        : MessageFile(
            bucketId: text.substring(0, colon),
            fileId: text.substring(colon + 1),
          );
  }

  /// The bucket of the file.
  final String bucketId;

  /// The id of the file in its bucket.
  final String fileId;

  /// The file as the server takes it.
  String get wire => '$bucketId:$fileId';

  @override
  bool operator ==(Object other) =>
      other is MessageFile &&
      other.bucketId == bucketId &&
      other.fileId == fileId;

  @override
  int get hashCode => Object.hash(bucketId, fileId);

  @override
  String toString() => 'MessageFile($wire)';
}

/// When a message goes out.
sealed class MessageDelivery {
  const MessageDelivery();

  /// Now: the server sends the message as soon as it can.
  const factory MessageDelivery.now() = SendMessageNow;

  /// At [at]: the server keeps the message until then.
  const factory MessageDelivery.at(DateTime at) = SendMessageAt;

  /// Not yet: the message is kept as a draft until it is changed to go.
  const factory MessageDelivery.draft() = KeepMessageDraft;
}

/// [MessageDelivery.now].
final class SendMessageNow extends MessageDelivery {
  /// Creates a [SendMessageNow].
  const SendMessageNow();
}

/// [MessageDelivery.at].
final class SendMessageAt extends MessageDelivery {
  /// Creates a [SendMessageAt].
  const SendMessageAt(this.at);

  /// When the message goes out.
  final DateTime at;
}

/// [MessageDelivery.draft].
final class KeepMessageDraft extends MessageDelivery {
  /// Creates a [KeepMessageDraft].
  const KeepMessageDraft();
}

/// Where a message is in its life.
enum MessageStatus {
  /// Kept as a draft: it goes nowhere until it is changed to go.
  draft,

  /// Waiting for the time it was given.
  scheduled,

  /// Being sent.
  processing,

  /// Sent. Some of its targets may still have failed: see
  /// [ProjectMessage.deliveryErrors].
  sent,

  /// Not sent, as when the project has no enabled provider of its kind.
  failed;

  static MessageStatus _of(enums.MessageStatus status) => switch (status) {
    enums.MessageStatus.draft => draft,
    enums.MessageStatus.scheduled => scheduled,
    enums.MessageStatus.processing => processing,
    enums.MessageStatus.sent => sent,
    enums.MessageStatus.failed => failed,
  };
}

/// What a message says, by its kind.
sealed class MessageContent {
  const MessageContent();
}

/// An email.
final class EmailContent extends MessageContent {
  /// Creates an [EmailContent].
  const EmailContent({
    required this.subject,
    required this.content,
    required this.html,
    required this.cc,
    required this.bcc,
    required this.attachments,
    required this.emails,
    required this.replyToEmail,
    required this.replyToName,
  });

  /// The subject.
  final String subject;

  /// The body: HTML when [html], plain text otherwise.
  final String content;

  /// Whether [content] is HTML.
  final bool html;

  /// The targets the email goes to as copies.
  final List<TargetId> cc;

  /// The targets the email goes to as hidden copies.
  final List<TargetId> bcc;

  /// The files attached.
  final List<MessageFile> attachments;

  /// The addresses the email goes to besides its targets.
  final List<String> emails;

  /// The address replies go to, when it is not the sender's.
  final Option<String> replyToEmail;

  /// The name of [replyToEmail].
  final Option<String> replyToName;

  @override
  String toString() => 'EmailContent(subject: $subject)';
}

/// A text message.
final class SmsContent extends MessageContent {
  /// Creates an [SmsContent].
  const SmsContent({required this.content});

  /// The text.
  final String content;

  @override
  String toString() => 'SmsContent()';
}

/// A push notification.
final class PushContent extends MessageContent {
  /// Creates a [PushContent].
  const PushContent({
    required this.title,
    required this.body,
    required this.data,
    required this.action,
    required this.image,
    required this.icon,
    required this.sound,
    required this.color,
    required this.tag,
    required this.badge,
    required this.contentAvailable,
    required this.critical,
    required this.highPriority,
  });

  /// The title.
  final Option<String> title;

  /// The text.
  final Option<String> body;

  /// What the application gets with the push, for its own use. A generated
  /// `PushData` reads it.
  final Map<String, Object?> data;

  /// What the device does when the push is tapped.
  final Option<String> action;

  /// The image shown with the push.
  final Option<MessageFile> image;

  /// The icon on Android.
  final Option<String> icon;

  /// The sound.
  final Option<String> sound;

  /// The color of the icon on Android.
  final Option<String> color;

  /// The tag on Android: a push with the same tag replaces the last one.
  final Option<String> tag;

  /// The number on the icon of the application on iOS.
  final Option<int> badge;

  /// Whether the push wakes the application on iOS without being shown.
  final bool contentAvailable;

  /// Whether the push is critical on iOS: it sounds even in silent mode.
  final bool critical;

  /// Whether the push is sent at high priority. True unless it was sent at
  /// normal priority.
  final bool highPriority;

  @override
  String toString() => 'PushContent(title: $title)';
}

/// A message of a kind this package does not know, as a newer server may
/// send.
final class OtherContent extends MessageContent {
  /// Creates an [OtherContent].
  const OtherContent({required this.kind, required this.data});

  /// The kind of the message as the server names it.
  final String kind;

  /// What the message holds, as the server sends it.
  final Map<String, Object?> data;

  @override
  String toString() => 'OtherContent($kind)';
}

/// A message of the project, read from the server.
final class ProjectMessage {
  /// Creates a [ProjectMessage].
  const ProjectMessage({
    required this.id,
    required this.content,
    required this.topics,
    required this.users,
    required this.targets,
    required this.status,
    required this.scheduledAt,
    required this.deliveredAt,
    required this.deliveredTotal,
    required this.deliveryErrors,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Reads [message], the `toMap()` of a `Message`.
  static Either<MappingFailure, ProjectMessage> fromMap(
    Map<String, dynamic> message,
  ) => Either.tryCatch(
    () => _read(message),
    (error, stackTrace) => MappingFailure(
      itemId: '${message[r'$id']}',
      error: error,
      stackTrace: stackTrace,
    ),
  );

  static ProjectMessage _read(Map<String, dynamic> message) {
    final data = Map<String, Object?>.from(message['data'] as Map);
    final kind = message['providerType'] as String;
    return ProjectMessage(
      id: MessageId(message[r'$id'] as String),
      content: switch (kind) {
        'email' => EmailContent(
          subject: data['subject'] as String,
          content: data['content'] as String,
          html: data['html'] as bool? ?? false,
          cc: [for (final id in _strings(data['cc'])) TargetId(id)],
          bcc: [for (final id in _strings(data['bcc'])) TargetId(id)],
          attachments: [
            for (final file in _strings(data['attachments']))
              MessageFile.parse(file),
          ],
          emails: _strings(data['emails']),
          replyToEmail: _text(data['replyToEmail']),
          replyToName: _text(data['replyToName']),
        ),
        'sms' => SmsContent(content: data['content'] as String),
        'push' => PushContent(
          title: _text(data['title']),
          body: _text(data['body']),
          data: data['data'] is Map
              ? Map<String, Object?>.from(data['data'] as Map)
              : const {},
          action: _text(data['action']),
          image: _text(data['image']).map(MessageFile.parse),
          icon: _text(data['icon']),
          sound: _text(data['sound']),
          color: _text(data['color']),
          tag: _text(data['tag']),
          badge: Option.fromNullable((data['badge'] as num?)?.toInt()),
          contentAvailable: data['contentAvailable'] as bool? ?? false,
          critical: data['critical'] as bool? ?? false,
          highPriority: data['priority'] != 'normal',
        ),
        _ => OtherContent(kind: kind, data: data),
      },
      topics: _strings(message['topics']),
      users: _strings(message['users']),
      targets: [for (final id in _strings(message['targets'])) TargetId(id)],
      status: MessageStatus._of(
        enums.MessageStatus.values.firstWhere(
          (status) => status.value == message['status'],
        ),
      ),
      scheduledAt: _text(message['scheduledAt']).map(DateTime.parse),
      deliveredAt: _text(message['deliveredAt']).map(DateTime.parse),
      deliveredTotal: (message['deliveredTotal'] as num?)?.toInt() ?? 0,
      deliveryErrors: _strings(message['deliveryErrors']),
      createdAt: DateTime.parse(message[r'$createdAt'] as String),
      updatedAt: DateTime.parse(message[r'$updatedAt'] as String),
    );
  }

  /// The id of the message.
  final MessageId id;

  /// What the message says; its type is the kind of the message.
  final MessageContent content;

  /// The ids of the topics the message goes to.
  final List<String> topics;

  /// The ids of the users the message goes to: to every target of theirs of
  /// its kind.
  final List<String> users;

  /// The targets the message goes to.
  final List<TargetId> targets;

  /// Where the message is in its life.
  final MessageStatus status;

  /// When the message goes or went out, when the server says. Appwrite
  /// 2.7 does not: the time is kept, but read back empty; 2.8 reads it.
  final Option<DateTime> scheduledAt;

  /// When the message was delivered.
  final Option<DateTime> deliveredAt;

  /// How many targets the message reached.
  final int deliveredTotal;

  /// What went wrong on the way, as the server words it.
  final List<String> deliveryErrors;

  /// When the message was made.
  final DateTime createdAt;

  /// When the message was last changed.
  final DateTime updatedAt;

  @override
  String toString() => 'ProjectMessage(${id.value}, $content, ${status.name})';
}

List<String> _strings(Object? value) =>
    value is List ? [for (final item in value) item as String] : const [];

Option<String> _text(Object? value) => switch (value) {
  final String text when text.isNotEmpty => Option.of(text),
  _ => const Option.none(),
};

/// The values of [delivery] the server takes: whether the message is a
/// draft, and when it goes out.
({bool draft, String? scheduledAt}) _delivery(MessageDelivery delivery) =>
    switch (delivery) {
      SendMessageNow() => (draft: false, scheduledAt: null),
      SendMessageAt(:final at) => (
        draft: false,
        scheduledAt: at.toUtc().toIso8601String(),
      ),
      KeepMessageDraft() => (draft: true, scheduledAt: null),
    };

/// The messages of the project: sends emails, text messages and pushes,
/// reads, changes and deletes them.
///
/// A message goes to [topics], to [users] (each of their targets of its
/// kind) and to targets, all at once. The project needs an enabled provider
/// of the kind of the message, or the message fails.
///
/// The generated `ProjectMessagingClient` gives this the topics of the spec
/// and its pushes as types; here a topic is its id.
final class ProjectMessages {
  /// Creates a [ProjectMessages] over [messaging].
  // Private named parameters are Dart 3.12, newer than a server package.
  const ProjectMessages({required Messaging messaging})
    : _messaging = messaging;

  final Messaging _messaging;

  /// Sends an email with [subject] and [content] to [topics], [users],
  /// [targets] and [emails].
  ///
  /// [cc] and [bcc] are targets that get copies. Without [id] the server
  /// picks one; [delivery] is now unless set.
  TaskEither<SendProjectMessageException, ProjectMessage> sendEmail({
    required String subject,
    required String content,
    bool html = false,
    List<String> topics = const [],
    List<String> users = const [],
    List<TargetId> targets = const [],
    List<String> emails = const [],
    List<TargetId> cc = const [],
    List<TargetId> bcc = const [],
    List<MessageFile> attachments = const [],
    Option<String> replyToEmail = const Option.none(),
    Option<String> replyToName = const Option.none(),
    Option<MessageId> id = const Option.none(),
    MessageDelivery delivery = const MessageDelivery.now(),
  }) {
    final (:draft, :scheduledAt) = _delivery(delivery);
    return _sent(
      () => _messaging.createEmail(
        messageId: id.map((id) => id.value).getOrElse(ID.unique),
        subject: subject,
        content: content,
        html: html,
        topics: topics,
        users: users,
        targets: [for (final target in targets) target.value],
        emails: emails,
        cc: [for (final target in cc) target.value],
        bcc: [for (final target in bcc) target.value],
        attachments: [for (final file in attachments) file.wire],
        replyToEmail: replyToEmail.toNullable(),
        replyToName: replyToName.toNullable(),
        draft: draft,
        scheduledAt: scheduledAt,
      ),
    );
  }

  /// Sends a text message with [content] to [topics], [users] and
  /// [targets].
  TaskEither<SendProjectMessageException, ProjectMessage> sendSms({
    required String content,
    List<String> topics = const [],
    List<String> users = const [],
    List<TargetId> targets = const [],
    Option<MessageId> id = const Option.none(),
    MessageDelivery delivery = const MessageDelivery.now(),
  }) {
    final (:draft, :scheduledAt) = _delivery(delivery);
    return _sent(
      () => _messaging.createSMS(
        messageId: id.map((id) => id.value).getOrElse(ID.unique),
        content: content,
        topics: topics,
        users: users,
        targets: [for (final target in targets) target.value],
        draft: draft,
        scheduledAt: scheduledAt,
      ),
    );
  }

  /// Sends a push to [topics], [users] and [targets].
  ///
  /// [data] is what the application gets with the push. A push with
  /// neither [title] nor [body] is silent: only [data] arrives.
  TaskEither<SendProjectMessageException, ProjectMessage> sendPush({
    Option<String> title = const Option.none(),
    Option<String> body = const Option.none(),
    Map<String, Object?> data = const {},
    List<String> topics = const [],
    List<String> users = const [],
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
  }) {
    final (:draft, :scheduledAt) = _delivery(delivery);
    return _sent(
      () => _messaging.createPush(
        messageId: id.map((id) => id.value).getOrElse(ID.unique),
        title: title.toNullable(),
        body: body.toNullable(),
        data: data.isEmpty ? null : data,
        topics: topics,
        users: users,
        targets: [for (final target in targets) target.value],
        action: action.toNullable(),
        image: image.map((file) => file.wire).toNullable(),
        icon: icon.toNullable(),
        sound: sound.toNullable(),
        color: color.toNullable(),
        tag: tag.toNullable(),
        badge: badge.toNullable(),
        contentAvailable: contentAvailable,
        critical: critical,
        priority: highPriority
            ? enums.MessagePriority.high
            : enums.MessagePriority.normal,
        draft: draft,
        scheduledAt: scheduledAt,
      ),
    );
  }

  TaskEither<SendProjectMessageException, ProjectMessage> _sent(
    Future<models.Message> Function() send,
  ) => TaskEither.tryCatch(send, sendProjectMessageExceptionOf).chainEither(
    (message) => _read(message).mapLeft(SendProjectMessageMalformed.new),
  );

  /// Changes the email [id]: what is given changes, the rest stays.
  ///
  /// A value cannot be taken away, only replaced. [delivery] sends a
  /// draft, gives it a time or makes the message a draft again; it only
  /// works before the message goes out.
  TaskEither<UpdateProjectMessageException, ProjectMessage> updateEmail(
    MessageId id, {
    Option<String> subject = const Option.none(),
    Option<String> content = const Option.none(),
    Option<bool> html = const Option.none(),
    Option<List<String>> topics = const Option.none(),
    Option<List<String>> users = const Option.none(),
    Option<List<TargetId>> targets = const Option.none(),
    Option<List<String>> emails = const Option.none(),
    Option<List<TargetId>> cc = const Option.none(),
    Option<List<TargetId>> bcc = const Option.none(),
    Option<List<MessageFile>> attachments = const Option.none(),
    Option<String> replyToEmail = const Option.none(),
    Option<String> replyToName = const Option.none(),
    Option<MessageDelivery> delivery = const Option.none(),
  }) {
    final when = delivery.map(_delivery).toNullable();
    return _updated(
      () => _messaging.updateEmail(
        messageId: id.value,
        subject: subject.toNullable(),
        content: content.toNullable(),
        html: html.toNullable(),
        topics: topics.toNullable(),
        users: users.toNullable(),
        targets: _targetIds(targets),
        emails: emails.toNullable(),
        cc: _targetIds(cc),
        bcc: _targetIds(bcc),
        attachments: attachments
            .map((files) => [for (final file in files) file.wire])
            .toNullable(),
        replyToEmail: replyToEmail.toNullable(),
        replyToName: replyToName.toNullable(),
        draft: when?.draft,
        scheduledAt: when?.scheduledAt,
      ),
    );
  }

  /// Changes the text message [id]: what is given changes, the rest stays.
  /// See [updateEmail].
  TaskEither<UpdateProjectMessageException, ProjectMessage> updateSms(
    MessageId id, {
    Option<String> content = const Option.none(),
    Option<List<String>> topics = const Option.none(),
    Option<List<String>> users = const Option.none(),
    Option<List<TargetId>> targets = const Option.none(),
    Option<MessageDelivery> delivery = const Option.none(),
  }) {
    final when = delivery.map(_delivery).toNullable();
    return _updated(
      () => _messaging.updateSMS(
        messageId: id.value,
        content: content.toNullable(),
        topics: topics.toNullable(),
        users: users.toNullable(),
        targets: _targetIds(targets),
        draft: when?.draft,
        scheduledAt: when?.scheduledAt,
      ),
    );
  }

  /// Changes the push [id]: what is given changes, the rest stays. See
  /// [updateEmail].
  TaskEither<UpdateProjectMessageException, ProjectMessage> updatePush(
    MessageId id, {
    Option<String> title = const Option.none(),
    Option<String> body = const Option.none(),
    Option<Map<String, Object?>> data = const Option.none(),
    Option<List<String>> topics = const Option.none(),
    Option<List<String>> users = const Option.none(),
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
  }) {
    final when = delivery.map(_delivery).toNullable();
    return _updated(
      () => _messaging.updatePush(
        messageId: id.value,
        title: title.toNullable(),
        body: body.toNullable(),
        data: data.toNullable(),
        topics: topics.toNullable(),
        users: users.toNullable(),
        targets: _targetIds(targets),
        action: action.toNullable(),
        image: image.map((file) => file.wire).toNullable(),
        icon: icon.toNullable(),
        sound: sound.toNullable(),
        color: color.toNullable(),
        tag: tag.toNullable(),
        badge: badge.toNullable(),
        contentAvailable: contentAvailable.toNullable(),
        critical: critical.toNullable(),
        priority: highPriority
            .map(
              (high) => high
                  ? enums.MessagePriority.high
                  : enums.MessagePriority.normal,
            )
            .toNullable(),
        draft: when?.draft,
        scheduledAt: when?.scheduledAt,
      ),
    );
  }

  static List<String>? _targetIds(Option<List<TargetId>> targets) => targets
      .map((targets) => [for (final target in targets) target.value])
      .toNullable();

  TaskEither<UpdateProjectMessageException, ProjectMessage> _updated(
    Future<models.Message> Function() update,
  ) => TaskEither.tryCatch(update, updateProjectMessageExceptionOf).chainEither(
    (message) => _read(message).mapLeft(UpdateProjectMessageMalformed.new),
  );

  /// Reads the message [id].
  TaskEither<GetProjectMessageException, ProjectMessage> get(MessageId id) =>
      TaskEither.tryCatch(
        () => _messaging.getMessage(messageId: id.value),
        getProjectMessageExceptionOf,
      ).chainEither(
        (message) => _read(message).mapLeft(GetProjectMessageMalformed.new),
      );

  /// Reads a page of messages, the newest first.
  ///
  /// [search] looks for the text in the messages. [limit] is the size of
  /// the page, 25 unless set; the next page starts after the
  /// [PartialList.nextRowId] of this one, given as [after].
  TaskEither<ListProjectMessagesException, PartialList<ProjectMessage>> list({
    Option<String> search = const Option.none(),
    int limit = 25,
    Option<MessageId> after = const Option.none(),
    bool total = true,
  }) =>
      TaskEither.tryCatch(
        () => _messaging.listMessages(
          queries: [
            Query.orderDesc(r'$createdAt'),
            Query.limit(limit),
            if (after case Some(:final value)) Query.cursorAfter(value.value),
          ],
          search: search.toNullable(),
          total: total,
        ),
        listProjectMessagesExceptionOf,
      ).map(
        (page) => page.messages
            .map(_read)
            .toPartialList(
              total: total ? Option.of(page.total) : const Option.none(),
              ids: [for (final message in page.messages) message.$id],
              limit: limit,
            ),
      );

  /// Reads a page of the targets the message [id] went to.
  ///
  /// A target is read as its id, the user it belongs to and its kind; see
  /// [MessageTarget].
  TaskEither<GetProjectMessageException, PartialList<MessageTarget>> targets(
    MessageId id, {
    int limit = 25,
    Option<TargetId> after = const Option.none(),
    bool total = true,
  }) =>
      TaskEither.tryCatch(
        () => _messaging.listTargets(
          messageId: id.value,
          queries: [
            Query.limit(limit),
            if (after case Some(:final value)) Query.cursorAfter(value.value),
          ],
          total: total,
        ),
        getProjectMessageExceptionOf,
      ).map(
        (page) => page.targets
            .map((target) => MessageTarget.fromMap(target.toMap()))
            .toPartialList(
              total: total ? Option.of(page.total) : const Option.none(),
              ids: [for (final target in page.targets) target.$id],
              limit: limit,
            ),
      );

  /// Deletes the message [id]. One being sent is not stopped.
  ///
  /// One waiting for its time is deleted and does not go out. One whose
  /// time has come fails with [DeleteProjectMessageScheduled].
  TaskEither<DeleteProjectMessageException, Unit> delete(MessageId id) =>
      TaskEither.tryCatch(() async {
        await _messaging.delete(messageId: id.value);
        return unit;
      }, deleteProjectMessageExceptionOf);

  static Either<MappingFailure, ProjectMessage> _read(models.Message message) =>
      ProjectMessage.fromMap(message.toMap());
}

/// A target a message goes to, or a subscriber of a topic links: an
/// address of a user.
final class MessageTarget {
  /// Creates a [MessageTarget].
  const MessageTarget({
    required this.id,
    required this.userId,
    required this.kind,
    required this.address,
    required this.providerId,
    required this.isExpired,
  });

  /// Reads [target], the `toMap()` of a `Target`.
  static Either<MappingFailure, MessageTarget> fromMap(
    Map<String, dynamic> target,
  ) => Either.tryCatch(
    () => MessageTarget(
      id: TargetId(target[r'$id'] as String),
      userId: target['userId'] as String,
      kind: target['providerType'] as String,
      address: target['identifier'] as String,
      providerId: _text(target['providerId']),
      isExpired: target['expired'] as bool? ?? false,
    ),
    (error, stackTrace) => MappingFailure(
      itemId: '${target[r'$id']}',
      error: error,
      stackTrace: stackTrace,
    ),
  );

  /// The id of the target.
  final TargetId id;

  /// The user the target belongs to.
  final String userId;

  /// What the target is an address of: `email`, `sms` or `push`.
  final String kind;

  /// The address: an email, a phone number or the token of a device.
  final String address;

  /// The provider the target is bound to, when it is bound to one.
  final Option<String> providerId;

  /// Whether messages no longer reach the address.
  final bool isExpired;

  @override
  String toString() => 'MessageTarget(${id.value}, $kind)';
}
