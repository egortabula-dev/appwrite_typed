import 'package:appwrite_typed_server/appwrite_typed_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:dart_appwrite/enums.dart' as enums;
import 'package:dart_appwrite/models.dart' as models;
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

const _at = '2026-12-09T10:00:00.000+00:00';

Map<String, dynamic> _message({
  String kind = 'push',
  Map<String, dynamic> data = const {'title': 't', 'priority': 'high'},
  String status = 'draft',
  String? scheduledAt,
}) => {
  r'$id': 'm1',
  r'$createdAt': _at,
  r'$updatedAt': _at,
  'providerType': kind,
  'topics': ['news'],
  'users': <String>[],
  'targets': ['t1'],
  'scheduledAt': scheduledAt,
  'deliveredAt': null,
  'deliveryErrors': <String>[],
  'deliveredTotal': 0,
  'data': data,
  'status': status,
};

Map<String, dynamic> _target() => {
  r'$id': 't1',
  r'$createdAt': _at,
  r'$updatedAt': _at,
  'name': '',
  'userId': 'u1',
  'providerType': 'push',
  'identifier': 'device-token',
  'expired': false,
};

Map<String, dynamic> _topic({Object? qos = 1, Object? expiry = 3600}) => {
  r'$id': 'news',
  r'$createdAt': _at,
  r'$updatedAt': _at,
  'name': 'News',
  'description': '',
  'emailTotal': 0,
  'smsTotal': 0,
  'pushTotal': 2,
  'subscribe': ['users'],
  'qos': qos,
  'expiry': expiry,
};

/// Records each call with its named arguments and answers [answer], or
/// throws [error].
class _FakeMessaging implements Messaging {
  _FakeMessaging({this.answer = const {}, this.error});

  final Map<String, Object?> answer;
  final Object? error;
  final calls = <String, Map<Symbol, Object?>>{};

  @override
  Object? noSuchMethod(Invocation invocation) {
    final name = invocation.memberName.toString().split('"')[1];
    calls[name] = invocation.namedArguments;
    if (error case final error?) return Future<Never>.error(error);
    return switch (name) {
      'createEmail' ||
      'createSMS' ||
      'createPush' ||
      'updateEmail' ||
      'updateSMS' ||
      'updatePush' ||
      'getMessage' => Future.value(
        models.Message.fromMap(answer['message'] as Map<String, dynamic>),
      ),
      'listMessages' => Future.value(
        models.MessageList.fromMap({
          'total': 1,
          'messages': [answer['message']],
        }),
      ),
      'listTargets' => Future.value(
        models.TargetList.fromMap({
          'total': 1,
          'targets': [_target()],
        }),
      ),
      'createTopic' || 'updateTopic' || 'getTopic' => Future.value(
        models.Topic.fromMap(
          answer['topic'] as Map<String, dynamic>? ?? _topic(),
        ),
      ),
      'createSubscriber' || 'getSubscriber' => Future.value(
        models.Subscriber.fromMap({
          r'$id': 's1',
          r'$createdAt': _at,
          r'$updatedAt': _at,
          'targetId': 't1',
          'target': _target(),
          'userId': 'u1',
          'userName': 'Ann',
          'topicId': 'news',
          'providerType': 'push',
        }),
      ),
      'delete' || 'deleteTopic' || 'deleteSubscriber' => Future<void>.value(),
      _ => throw UnimplementedError(name),
    };
  }
}

void main() {
  group('ProjectMessages', () {
    test('a push is sent with its data, targets and priority', () async {
      // Arrange
      final messaging = _FakeMessaging(answer: {'message': _message()});

      // Act
      final sent = await ProjectMessages(messaging: messaging)
          .sendPush(
            title: const Some('Hi'),
            data: const {'type': 'promo', 'code': 'X'},
            topics: ['news'],
            targets: [const TargetId('t1')],
            image: const Some(MessageFile(bucketId: 'images', fileId: 'f1')),
            highPriority: false,
            id: const Some(MessageId('m1')),
          )
          .run();

      // Assert
      expect(sent.isRight(), isTrue);
      final call = messaging.calls['createPush']!;
      expect(call[#messageId], 'm1');
      expect(call[#title], 'Hi');
      expect(call[#data], {'type': 'promo', 'code': 'X'});
      expect(call[#targets], ['t1']);
      expect(call[#image], 'images:f1');
      expect(call[#priority], enums.MessagePriority.normal);
      expect(call[#draft], isFalse);
      expect(call[#scheduledAt], isNull);
    });

    test(
      'a delivery at a time sends the time in UTC; a draft is a draft',
      () async {
        // Arrange
        final messaging = _FakeMessaging(
          answer: {
            'message': _message(kind: 'sms', data: {'content': 'c'}),
          },
        );
        final messages = ProjectMessages(messaging: messaging);

        // Act
        await messages
            .sendSms(
              content: 'c',
              users: ['u1'],
              delivery: MessageDelivery.at(DateTime.utc(2030, 1, 2, 3)),
            )
            .run();
        final scheduled = messaging.calls['createSMS']!;
        await messages
            .sendSms(content: 'c', delivery: const MessageDelivery.draft())
            .run();

        // Assert
        expect(scheduled[#scheduledAt], '2030-01-02T03:00:00.000Z');
        expect(scheduled[#draft], isFalse);
        expect(scheduled[#users], ['u1']);
        expect(messaging.calls['createSMS']![#draft], isTrue);
      },
    );

    test('an email is read with its copies, files and reply address', () async {
      // Arrange
      final messaging = _FakeMessaging(
        answer: {
          'message': _message(
            kind: 'email',
            data: {
              'subject': 'S',
              'content': '<b>c</b>',
              'html': true,
              'cc': ['t2'],
              'bcc': <String>[],
              'attachments': ['images:f1'],
              'emails': ['a@example.com'],
              'replyToEmail': '',
              'replyToName': 'Desk',
            },
            status: 'scheduled',
            scheduledAt: '2030-01-01T00:00:00.000+00:00',
          ),
        },
      );

      // Act
      final read = await ProjectMessages(
        messaging: messaging,
      ).get(const MessageId('m1')).run();

      // Assert
      final message = read.getOrElse((failure) => fail('$failure'));
      expect(message.status, MessageStatus.scheduled);
      expect(message.scheduledAt, Some(DateTime.utc(2030)));
      expect(message.targets, [const TargetId('t1')]);
      final email = message.content as EmailContent;
      expect(email.subject, 'S');
      expect(email.html, isTrue);
      expect(email.cc, [const TargetId('t2')]);
      expect(email.attachments, [
        const MessageFile(bucketId: 'images', fileId: 'f1'),
      ]);
      expect(email.emails, ['a@example.com']);
      expect(email.replyToEmail, const None());
      expect(email.replyToName, const Some('Desk'));
    });

    test('a push is read with its data; a new kind is other content', () async {
      // Arrange
      final push = _FakeMessaging(
        answer: {
          'message': _message(
            data: {
              'title': 'T',
              'data': {'type': 'promo', 'n': 1},
              'badge': 3,
              'image': 'images:f1',
              'priority': 'normal',
            },
          ),
        },
      );
      final other = _FakeMessaging(
        answer: {
          'message': _message(kind: 'fax', data: {'page': 1}),
        },
      );

      // Act
      final pushRead = await ProjectMessages(
        messaging: push,
      ).get(const MessageId('m1')).run();
      final otherRead = await ProjectMessages(
        messaging: other,
      ).get(const MessageId('m1')).run();

      // Assert
      final content =
          pushRead.getOrElse((failure) => fail('$failure')).content
              as PushContent;
      expect(content.title, const Some('T'));
      expect(content.body, const None());
      expect(content.data, {'type': 'promo', 'n': 1});
      expect(content.badge, const Some(3));
      expect(content.image.toNullable()?.fileId, 'f1');
      expect(content.highPriority, isFalse);
      final unknown =
          otherRead.getOrElse((failure) => fail('$failure')).content
              as OtherContent;
      expect(unknown.kind, 'fax');
    });

    test('an update sends only what is given', () async {
      // Arrange
      final messaging = _FakeMessaging(answer: {'message': _message()});

      // Act
      await ProjectMessages(messaging: messaging)
          .updatePush(
            const MessageId('m1'),
            title: const Some('T2'),
            delivery: const Some(MessageDelivery.now()),
          )
          .run();

      // Assert
      final call = messaging.calls['updatePush']!;
      expect(call[#title], 'T2');
      expect(call[#draft], isFalse);
      expect(call[#body], isNull);
      expect(call[#data], isNull);
      expect(call[#topics], isNull);
      expect(call[#priority], isNull);
    });

    test('a message that is not there is NotFound', () async {
      // Arrange
      final messaging = _FakeMessaging(
        error: AppwriteException('missing', 404, 'message_not_found'),
      );
      final messages = ProjectMessages(messaging: messaging);

      // Act
      final read = await messages.get(const MessageId('m9')).run();
      final updated = await messages
          .updateEmail(const MessageId('m9'), subject: const Some('S'))
          .run();
      final deleted = await messages.delete(const MessageId('m9')).run();
      final scheduled = await ProjectMessages(
        messaging: _FakeMessaging(
          error: AppwriteException('later', 400, 'message_already_scheduled'),
        ),
      ).delete(const MessageId('m9')).run();

      // Assert
      expect(read.getLeft().toNullable(), isA<GetProjectMessageNotFound>());
      expect(
        updated.getLeft().toNullable(),
        isA<UpdateProjectMessageNotFound>(),
      );
      expect(
        deleted.getLeft().toNullable(),
        isA<DeleteProjectMessageNotFound>(),
      );
      expect(
        scheduled.getLeft().toNullable(),
        isA<DeleteProjectMessageScheduled>(),
      );
    });

    test('a repeated id, a missing topic and a bad value on send', () async {
      // Arrange
      Future<SendProjectMessageException?> send(AppwriteException error) =>
          ProjectMessages(messaging: _FakeMessaging(error: error))
              .sendSms(content: 'c')
              .run()
              .then((sent) => sent.getLeft().toNullable());

      // Act
      final taken = await send(
        AppwriteException('taken', 409, 'message_already_exists'),
      );
      final missing = await send(
        AppwriteException('missing', 404, 'topic_not_found'),
      );
      final invalid = await send(
        AppwriteException('bad', 400, 'general_argument_invalid'),
      );

      // Assert
      expect(taken, isA<SendProjectMessageAlreadyExists>());
      expect(missing, isA<SendProjectMessageNotFound>());
      expect(
        (invalid! as SendProjectMessageRejected).message,
        const Some('bad'),
      );
    });

    test('a page of messages and of their targets', () async {
      // Arrange
      final messaging = _FakeMessaging(answer: {'message': _message()});
      final messages = ProjectMessages(messaging: messaging);

      // Act
      final page = await messages.list(limit: 1).run();
      final targets = await messages.targets(const MessageId('m1')).run();

      // Assert
      final list = page.getOrElse((failure) => fail('$failure'));
      expect(list.items.single.id, const MessageId('m1'));
      expect(list.nextRowId, const Some('m1'));
      expect(messaging.calls['listMessages']![#queries], hasLength(2));
      final target = targets
          .getOrElse((failure) => fail('$failure'))
          .items
          .single;
      expect(target.userId, 'u1');
      expect(target.kind, 'push');
      expect(target.toString(), isNot(contains('device-token')));
    });
  });

  group('ProjectTopics', () {
    test('a topic is created with its roles and push settings', () async {
      // Arrange
      final messaging = _FakeMessaging();

      // Act
      final created = await ProjectTopics(messaging: messaging)
          .create(
            'news',
            name: 'News',
            subscribe: ['users'],
            qos: const Some(TopicQos.atLeastOnce),
            expiry: const Some(Duration(hours: 1)),
          )
          .run();

      // Assert
      final topic = created.getOrElse((failure) => fail('$failure'));
      expect(topic.qos, const Some(TopicQos.atLeastOnce));
      expect(topic.expiry, const Some(Duration(hours: 1)));
      expect(topic.pushTotal, 2);
      final call = messaging.calls['createTopic']!;
      expect(call[#subscribe], ['users']);
      expect(call[#qos], 1);
      expect(call[#expiry], 3600);
    });

    test('a topic without push settings reads them as none', () async {
      // Arrange
      final messaging = _FakeMessaging(
        answer: {'topic': _topic(qos: null, expiry: null)},
      );

      // Act
      final read = await ProjectTopics(messaging: messaging).get('news').run();

      // Assert
      final topic = read.getOrElse((failure) => fail('$failure'));
      expect(topic.qos, const None());
      expect(topic.expiry, const None());
    });

    test('an update sends only what is given', () async {
      // Arrange
      final messaging = _FakeMessaging();

      // Act
      await ProjectTopics(
        messaging: messaging,
      ).update('news', name: const Some('N')).run();

      // Assert
      final call = messaging.calls['updateTopic']!;
      expect(call[#name], 'N');
      expect(call[#subscribe], isNull);
      expect(call[#qos], isNull);
    });

    test(
      'a target is subscribed and removed by the id the client makes',
      () async {
        // Arrange
        final messaging = _FakeMessaging();
        final topics = ProjectTopics(messaging: messaging);
        final id = SubscriberId.of('news', const TargetId('t1'));

        // Act
        final subscribed = await topics
            .subscribe('news', targetId: const TargetId('t1'))
            .run();
        await topics.unsubscribe('news', targetId: const TargetId('t1')).run();

        // Assert
        expect(messaging.calls['createSubscriber']![#subscriberId], id.value);
        expect(messaging.calls['deleteSubscriber']![#subscriberId], id.value);
        final subscriber = subscribed.getOrElse((failure) => fail('$failure'));
        expect(subscriber.target.userId, 'u1');
        expect(subscriber.userName, 'Ann');
      },
    );

    test('a repeated subscription, a missing target and topic', () async {
      // Arrange
      Future<UpdateProjectTopicException?> subscribe(AppwriteException e) =>
          ProjectTopics(messaging: _FakeMessaging(error: e))
              .subscribe('news', targetId: const TargetId('t1'))
              .run()
              .then((done) => done.getLeft().toNullable());

      // Act
      final again = await subscribe(
        AppwriteException('taken', 409, 'subscriber_already_exists'),
      );
      final target = await subscribe(
        AppwriteException('missing', 404, 'user_target_not_found'),
      );
      final topic = await subscribe(
        AppwriteException('missing', 404, 'topic_not_found'),
      );

      // Assert
      expect(again, isA<UpdateProjectTopicAlreadyExists>());
      expect(target, isA<UpdateProjectTopicNotFound>());
      expect(topic, isA<UpdateProjectTopicNotFound>());
    });

    test('a taken topic id and a missing topic', () async {
      // Arrange
      final taken = _FakeMessaging(
        error: AppwriteException('taken', 409, 'topic_already_exists'),
      );
      final missing = _FakeMessaging(
        error: AppwriteException('missing', 404, 'topic_not_found'),
      );

      // Act
      final created = await ProjectTopics(
        messaging: taken,
      ).create('news', name: 'News').run();
      final read = await ProjectTopics(messaging: missing).get('news').run();
      final deleted = await ProjectTopics(
        messaging: missing,
      ).delete('news').run();
      final listed = await ProjectTopics(
        messaging: missing,
      ).subscribers('news').run();

      // Assert
      expect(
        created.getLeft().toNullable(),
        isA<CreateProjectTopicAlreadyExists>(),
      );
      expect(read.getLeft().toNullable(), isA<GetProjectTopicNotFound>());
      expect(deleted.getLeft().toNullable(), isA<DeleteProjectTopicNotFound>());
      expect(listed.getLeft().toNullable(), isA<ListProjectTopicsNotFound>());
    });
  });
}
