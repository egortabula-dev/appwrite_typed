import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

class _MockMessaging extends Mock implements Messaging {}

models.Subscriber _subscriber(String id) => models.Subscriber(
  $id: id,
  $createdAt: '2026-01-02T03:04:05.000+00:00',
  $updatedAt: '2026-01-02T03:04:05.000+00:00',
  targetId: 't1',
  target: models.Target(
    $id: 't1',
    $createdAt: '2026-01-02T03:04:05.000+00:00',
    $updatedAt: '2026-01-02T03:04:05.000+00:00',
    name: 'phone',
    userId: 'u1',
    providerType: 'push',
    identifier: 'token',
    expired: false,
  ),
  userId: 'u1',
  userName: 'Ann',
  topicId: 'news',
  providerType: 'push',
);

void main() {
  late _MockMessaging messaging;
  late TopicSubscriptions topics;

  setUp(() {
    messaging = _MockMessaging();
    topics = TopicSubscriptions(messaging);
  });

  group('subscribe', () {
    void answer(Future<models.Subscriber> Function(Invocation) reply) => when(
      () => messaging.createSubscriber(
        topicId: any(named: 'topicId'),
        subscriberId: any(named: 'subscriberId'),
        targetId: any(named: 'targetId'),
      ),
    ).thenAnswer(reply);

    Future<Either<SubscribeToTopicException, SubscriberId>> subscribe({
      Option<SubscriberId> subscriberId = const Option.none(),
    }) => topics
        .subscribe(
          topicId: 'news',
          targetId: const PushTargetId('t1'),
          subscriberId: subscriberId,
        )
        .run();

    test('returns the id of the subscriber the server made', () async {
      // Arrange
      answer((_) async => _subscriber('s1'));

      // Act
      final result = await subscribe();

      // Assert
      expect(
        result,
        const Right<SubscribeToTopicException, SubscriberId>(
          SubscriberId('s1'),
        ),
      );
      verify(
        () => messaging.createSubscriber(
          topicId: 'news',
          subscriberId: any(named: 'subscriberId'),
          targetId: 't1',
        ),
      ).called(1);
    });

    test('sends the id of the subscriber it was given', () async {
      // Arrange
      answer((_) async => _subscriber('mine'));

      // Act
      await subscribe(subscriberId: const Option.of(SubscriberId('mine')));

      // Assert
      verify(
        () => messaging.createSubscriber(
          topicId: 'news',
          subscriberId: 'mine',
          targetId: 't1',
        ),
      ).called(1);
    });

    test('makes a new id every time the task is run', () async {
      // Arrange
      final ids = <String>[];
      answer((invocation) async {
        ids.add(invocation.namedArguments[#subscriberId] as String);
        return _subscriber('s1');
      });
      final task = topics.subscribe(
        topicId: 'news',
        targetId: const PushTargetId('t1'),
      );

      // Act
      await task.run();
      await task.run();

      // Assert
      expect(ids.toSet(), hasLength(2));
    });

    final failures = <String, (AppwriteException, Matcher)>{
      'a target that is on the topic already': (
        AppwriteException('exists', 409, 'subscriber_already_exists'),
        isA<SubscribeToTopicAlreadySubscribed>(),
      ),
      'a topic the server does not have': (
        AppwriteException('no topic', 404, 'topic_not_found'),
        isA<SubscribeToTopicTopicNotFound>(),
      ),
      'a target the account does not have': (
        AppwriteException('no target', 404, 'user_target_not_found'),
        isA<SubscribeToTopicTargetNotFound>(),
      ),
      'a user who may not subscribe': (
        AppwriteException('no', 401, 'user_unauthorized'),
        isA<SubscribeToTopicForbidden>(),
      ),
      'too many requests': (
        AppwriteException('slow down', 429, 'general_rate_limit_exceeded'),
        isA<SubscribeToTopicRateLimited>(),
      ),
      'a malformed request': (
        AppwriteException('bad id', 400, 'general_argument_invalid'),
        isA<SubscribeToTopicRejected>().having(
          (failure) => failure.message,
          'message',
          const Option.of('bad id'),
        ),
      ),
      'no connection': (
        AppwriteException('Failed host lookup: no-such-host.invalid'),
        isA<SubscribeToTopicNoConnection>(),
      ),
      'anything else': (
        AppwriteException('boom', 500, 'general_unknown'),
        isA<SubscribeToTopicUnexpected>(),
      ),
    };
    for (final MapEntry(key: name, value: (error, matcher))
        in failures.entries) {
      test('names $name', () async {
        // Arrange
        answer((_) => Future.error(error));

        // Act
        final result = await subscribe();

        // Assert
        expect(result.getLeft().toNullable(), matcher);
      });
    }
  });

  group('unsubscribe', () {
    void answer(Future<void> Function(Invocation) reply) => when(
      () => messaging.deleteSubscriber(
        topicId: any(named: 'topicId'),
        subscriberId: any(named: 'subscriberId'),
      ),
    ).thenAnswer(reply);

    Future<Either<UnsubscribeFromTopicException, Unit>> unsubscribe() => topics
        .unsubscribe(topicId: 'news', subscriberId: const SubscriberId('s1'))
        .run();

    test('removes the subscriber from the topic', () async {
      // Arrange
      answer((_) async {});

      // Act
      final result = await unsubscribe();

      // Assert
      expect(result, const Right<UnsubscribeFromTopicException, Unit>(unit));
      verify(
        () => messaging.deleteSubscriber(topicId: 'news', subscriberId: 's1'),
      ).called(1);
    });

    final failures = <String, (AppwriteException, Matcher)>{
      'a subscriber that is gone already': (
        AppwriteException('gone', 404, 'subscriber_not_found'),
        isA<UnsubscribeFromTopicNotSubscribed>(),
      ),
      'a topic the server does not have': (
        AppwriteException('no topic', 404, 'topic_not_found'),
        isA<UnsubscribeFromTopicTopicNotFound>(),
      ),
      'a user who may not remove it': (
        AppwriteException('no', 403, 'user_unauthorized'),
        isA<UnsubscribeFromTopicForbidden>(),
      ),
      'too many requests': (
        AppwriteException('slow down', 429, 'general_rate_limit_exceeded'),
        isA<UnsubscribeFromTopicRateLimited>(),
      ),
      'no connection': (
        AppwriteException('Failed host lookup: no-such-host.invalid'),
        isA<UnsubscribeFromTopicNoConnection>(),
      ),
      'anything else': (
        AppwriteException('boom', 500, 'general_unknown'),
        isA<UnsubscribeFromTopicUnexpected>(),
      ),
    };
    for (final MapEntry(key: name, value: (error, matcher))
        in failures.entries) {
      test('names $name', () async {
        // Arrange
        answer((_) => Future.error(error));

        // Act
        final result = await unsubscribe();

        // Assert
        expect(result.getLeft().toNullable(), matcher);
      });
    }
  });
}
