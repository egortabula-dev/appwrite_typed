// The generated messaging client of the server against the test server,
// through dart_appwrite, as a function would use it.
//
// Skipped unless APPWRITE_API_KEY is set. The test creates the topics of the
// spec, `news` and `promo`, when the project has none of them; a user
// `frl391_<random>`, whose email is the target it subscribes; and messages
// `frl391_<random>_<n>`. It deletes all of them at the end. The project has
// no messaging provider: what is sent fails on delivery, which is checked.
@Timeout(Duration(minutes: 2))
library;

import 'dart:io';
import 'dart:math';

import 'package:accounts_server/accounts_server.dart';
import 'package:dart_appwrite/dart_appwrite.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

final String _endpoint =
    Platform.environment['APPWRITE_ENDPOINT'] ??
    'https://appwrite.egortabula.dev/v1';
final String _project =
    Platform.environment['APPWRITE_PROJECT'] ?? 'testproject';
final String? _key = Platform.environment['APPWRITE_API_KEY'];

final String _suffix = Random().nextInt(1 << 32).toRadixString(36);
final AuthUserId _user = AuthUserId('frl391_$_suffix');
MessageId _message(int n) => MessageId('frl391_${_suffix}_$n');

/// The value of [task], or a failed test with its failure.
Future<T> _value<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).getOrElse((failure) => fail('$failure'));

/// The failure of [task], or a failed test with its value.
Future<E> _failure<E, T>(TaskEither<E, T> task) async =>
    (await task.run()).fold((failure) => failure, (value) => fail('$value'));

void main() {
  late Users users;
  late Messaging sdk;
  late ProjectMessagingClient messaging;
  late TargetId target;
  var userMade = false;
  final topicsMade = <MessagingTopic>[];
  final messagesMade = <MessageId>[];

  setUpAll(() async {
    if (_key == null) return;
    final server = AppwriteServer.connect(
      endpoint: _endpoint,
      project: _project,
      apiKey: _key!,
    );
    users = Users(server.client);
    sdk = Messaging(server.client);
    messaging = ProjectMessagingClient(messaging: sdk);
    await users.create(
      userId: _user.value,
      email: 'frl391-$_suffix@example.com',
      name: 'FRL-391',
    );
    userMade = true;
    final targets = await users.listTargets(userId: _user.value);
    target = TargetId(
      targets.targets.firstWhere((t) => t.providerType == 'email').$id,
    );
  });

  tearDownAll(() async {
    for (final id in messagesMade) {
      // A scheduled message is deleted only as a draft.
      await messaging
          .updateSms(id, delivery: const Some(MessageDelivery.draft()))
          .run();
      await sdk.delete(messageId: id.value);
    }
    for (final topic in topicsMade) {
      await sdk.deleteTopic(topicId: topic.id);
    }
    if (userMade) await users.delete(userId: _user.value);
  });

  group('live', skip: _key == null ? 'APPWRITE_API_KEY is not set' : null, () {
    test('creates the topics of the spec and reads them back', () async {
      // Act
      for (final topic in MessagingTopic.values) {
        final made = await messaging
            .createTopic(
              topic,
              name: 'FRL-391 ${topic.id}',
              subscribe: ['users'],
              qos: const Some(TopicQos.atLeastOnce),
            )
            .run();
        made.match((failure) {
          if (failure is! CreateProjectTopicAlreadyExists) fail('$failure');
        }, (_) => topicsMade.add(topic));
      }
      final news = await _value(messaging.getTopic(MessagingTopic.news));
      final page = await _value(messaging.getTopics());

      // Assert
      expect(topicsMade, isNotEmpty, reason: 'the project had the topics');
      expect(news.id, 'news');
      expect(news.subscribe, ['users']);
      expect(news.qos, const Some(TopicQos.atLeastOnce));
      expect(news.expiry, const None());
      expect(
        page.items.map((topic) => MessagingTopic.of(topic.id)),
        containsAll([
          const Some(MessagingTopic.news),
          const Some(MessagingTopic.promo),
        ]),
      );
    });

    test('a topic taken already exists; one changed keeps the rest', () async {
      // Act
      final again = await _failure(
        messaging.createTopic(MessagingTopic.news, name: 'again'),
      );
      final changed = await _value(
        messaging.updateTopic(
          MessagingTopic.news,
          description: const Some('FRL-391'),
          expiry: const Some(Duration(hours: 1)),
        ),
      );

      // Assert
      expect(again, isA<CreateProjectTopicAlreadyExists>());
      expect(changed.description, 'FRL-391');
      expect(changed.expiry, const Some(Duration(hours: 1)));
      expect(changed.qos, const Some(TopicQos.atLeastOnce));
      expect(changed.subscribe, ['users']);
    });

    test('subscribes the email of the user with the id the client makes, '
        'and once only', () async {
      // Act
      final subscriber = await _value(
        messaging.subscribe(topic: MessagingTopic.news, targetId: target),
      );
      final read = await _value(
        messaging.getSubscriber(
          topic: MessagingTopic.news,
          subscriberId: SubscriberId.of('news', target),
        ),
      );
      final page = await _value(messaging.getSubscribers(MessagingTopic.news));
      final again = await _failure(
        messaging.subscribe(topic: MessagingTopic.news, targetId: target),
      );
      final missing = await _failure(
        messaging.subscribe(
          topic: MessagingTopic.news,
          targetId: const TargetId('frl391_missing'),
        ),
      );

      // Assert
      expect(subscriber.id, SubscriberId.of('news', target));
      expect(subscriber.target.id, target);
      expect(subscriber.target.userId, _user.value);
      expect(subscriber.target.kind, 'email');
      expect(read.userName, 'FRL-391');
      expect(page.items.map((s) => s.id), contains(subscriber.id));
      expect(again, isA<UpdateProjectTopicAlreadyExists>());
      expect(missing, isA<UpdateProjectTopicNotFound>());
    });

    test('a push of the spec is kept as a draft, read back and changed; its '
        'data stays', () async {
      // Act
      final sent = await _value(
        messaging.sendPush(
          title: const Some('FRL-391'),
          data: const Some(
            PromoPush(
              code: 'SALE',
              channel: PromoPushChannel.banner,
              percent: Some(20),
            ),
          ),
          topics: [MessagingTopic.news],
          id: Some(_message(1)),
          delivery: const MessageDelivery.draft(),
        ),
      );
      messagesMade.add(sent.id);
      final changed = await _value(
        messaging.updatePush(sent.id, body: const Some('changed')),
      );
      final read = await _value(messaging.getMessage(sent.id));
      final page = await _value(messaging.getMessages());

      // Assert
      expect(sent.status, MessageStatus.draft);
      expect(sent.topics, ['news']);
      final content = read.content as PushContent;
      expect(content.title, const Some('FRL-391'));
      expect(content.body, const Some('changed'));
      expect((changed.content as PushContent).title, const Some('FRL-391'));
      final data = PushData.fromData(content.data).toNullable();
      expect(data, isA<PromoPush>());
      final promo = data! as PromoPush;
      expect(promo.code, 'SALE');
      expect(promo.percent, const Some(20));
      expect(promo.channel, PromoPushChannel.banner);
      expect(page.items.map((message) => message.id), contains(sent.id));
    });

    test(
      'an email to the user goes out and fails without a provider',
      () async {
        // Act
        final sent = await _value(
          messaging.sendEmail(
            subject: 'FRL-391',
            content: 'Hello',
            users: [_user],
            targets: [target],
            id: Some(_message(2)),
            delivery: const MessageDelivery.draft(),
          ),
        );
        messagesMade.add(sent.id);
        final targets = await _value(messaging.getMessageTargets(sent.id));
        await _value(
          messaging.updateEmail(
            sent.id,
            subject: const Some('FRL-391 changed'),
            delivery: const Some(MessageDelivery.now()),
          ),
        );
        var read = await _value(messaging.getMessage(sent.id));
        for (
          var i = 0;
          i < 20 && read.status == MessageStatus.processing;
          i++
        ) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
          read = await _value(messaging.getMessage(sent.id));
        }

        // Assert
        expect(sent.users, [_user.value]);
        expect(targets.items.map((t) => t.id), contains(target));
        expect((read.content as EmailContent).subject, 'FRL-391 changed');
        expect(read.status, MessageStatus.failed);
        expect(read.deliveryErrors, isNotEmpty);
      },
    );

    test(
      'a text message at a time is scheduled; its id taken already '
      'exists; one to nobody is rejected; one missing is not found',
      () async {
        // Act
        final at = DateTime.now().add(const Duration(days: 30));
        final sent = await _value(
          messaging.sendSms(
            content: 'FRL-391',
            topics: [MessagingTopic.promo],
            id: Some(_message(3)),
            delivery: MessageDelivery.at(at),
          ),
        );
        messagesMade.add(sent.id);
        final again = await _failure(
          messaging.sendSms(
            content: 'again',
            topics: [MessagingTopic.promo],
            id: Some(_message(3)),
          ),
        );
        final nobody = await _failure(messaging.sendSms(content: 'nobody'));
        final missing = await _failure(
          messaging.getMessage(const MessageId('frl391_missing')),
        );

        // Assert
        expect(sent.status, MessageStatus.scheduled);
        // Appwrite 2.7.3 keeps the time but reads it back empty.
        expect(sent.scheduledAt, const None());
        expect(again, isA<SendProjectMessageAlreadyExists>());
        expect(nobody, isA<SendProjectMessageRejected>());
        expect(missing, isA<GetProjectMessageNotFound>());
      },
    );

    test('a scheduled message is deleted once it is a draft again, and '
        'then it is gone', () async {
      // Act
      final scheduled = await _failure(messaging.deleteMessage(_message(3)));
      final draft = await _value(
        messaging.updateSms(
          _message(3),
          delivery: const Some(MessageDelivery.draft()),
        ),
      );
      await _value(messaging.deleteMessage(_message(3)));
      messagesMade.remove(_message(3));
      final read = await _failure(messaging.getMessage(_message(3)));
      final again = await _failure(messaging.deleteMessage(_message(3)));

      // Assert
      expect(scheduled, isA<DeleteProjectMessageScheduled>());
      expect(draft.status, MessageStatus.draft);
      expect(read, isA<GetProjectMessageNotFound>());
      expect(again, isA<DeleteProjectMessageNotFound>());
    });

    test('unsubscribes the target; then it is not found', () async {
      // Act
      await _value(
        messaging.unsubscribe(topic: MessagingTopic.news, targetId: target),
      );
      final read = await _failure(
        messaging.getSubscriber(
          topic: MessagingTopic.news,
          subscriberId: SubscriberId.of('news', target),
        ),
      );
      final again = await _failure(
        messaging.unsubscribe(topic: MessagingTopic.news, targetId: target),
      );

      // Assert
      expect(read, isA<GetProjectTopicNotFound>());
      expect(again, isA<DeleteProjectTopicNotFound>());
    });
  });
}
