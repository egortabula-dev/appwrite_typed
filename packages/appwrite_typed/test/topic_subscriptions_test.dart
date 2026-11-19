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

  group('SubscriberId.of', () {
    test('is the same for the same topic and target, and fits an id of the '
        'server', () {
      final id = SubscriberId.of('news', const PushTargetId('t1'));

      expect(id, SubscriberId.of('news', const PushTargetId('t1')));
      expect(id.value, matches(RegExp(r'^[a-z0-9]{36}$')));
    });

    test('differs for another topic, another target, and for ids that only '
        'join to the same text', () {
      final ids = {
        SubscriberId.of('news', const PushTargetId('t1')),
        SubscriberId.of('promo', const PushTargetId('t1')),
        SubscriberId.of('news', const PushTargetId('t2')),
        SubscriberId.of('ab', const PushTargetId('c')),
        SubscriberId.of('a', const PushTargetId('bc')),
      };

      expect(ids, hasLength(5));
    });
  });

  group('subscribe', () {
    void answer(Future<models.Subscriber> Function(Invocation) reply) => when(
      () => messaging.createSubscriber(
        topicId: any(named: 'topicId'),
        subscriberId: any(named: 'subscriberId'),
        targetId: any(named: 'targetId'),
      ),
    ).thenAnswer(reply);

    Future<Either<SubscribeToTopicException, SubscriberId>> subscribe() =>
        topics
            .subscribe(topicId: 'news', targetId: const PushTargetId('t1'))
            .run();

    test('takes a target that is not a device, such as the email of the '
        'account', () async {
      // Arrange
      const email = TargetId('t-mail');
      answer(
        (invocation) async =>
            _subscriber(invocation.namedArguments[#subscriberId] as String),
      );

      // Act
      final result = await topics
          .subscribe(topicId: 'news', targetId: email)
          .run();

      // Assert
      expect(result.toNullable(), SubscriberId.of('news', email));
      verify(
        () => messaging.createSubscriber(
          topicId: 'news',
          subscriberId: SubscriberId.of('news', email).value,
          targetId: 't-mail',
        ),
      ).called(1);
    });

    test('creates the subscriber under the id made of the topic and the '
        'target', () async {
      // Arrange
      final expected = SubscriberId.of('news', const PushTargetId('t1'));
      answer((_) async => _subscriber(expected.value));

      // Act
      final result = await subscribe();

      // Assert
      expect(
        result,
        Right<SubscribeToTopicException, SubscriberId>(expected),
      );
      verify(
        () => messaging.createSubscriber(
          topicId: 'news',
          subscriberId: expected.value,
          targetId: 't1',
        ),
      ).called(1);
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
      'a guest': (
        AppwriteException('no scope', 401, 'general_unauthorized_scope'),
        isA<SubscribeToTopicNotSignedIn>(),
      ),
      'a user the topic does not let subscribe': (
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
      'a 404 that is about something else': (
        AppwriteException('no route', 404, 'general_route_not_found'),
        isA<SubscribeToTopicUnexpected>(),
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
        .unsubscribe(topicId: 'news', targetId: const PushTargetId('t1'))
        .run();

    test('removes the subscriber the same topic and target were subscribed '
        'under', () async {
      // Arrange
      answer((_) async {});

      // Act
      final result = await unsubscribe();

      // Assert
      expect(result, const Right<UnsubscribeFromTopicException, Unit>(unit));
      verify(
        () => messaging.deleteSubscriber(
          topicId: 'news',
          subscriberId: SubscriberId.of(
            'news',
            const PushTargetId('t1'),
          ).value,
        ),
      ).called(1);
    });

    test('a subscriber with an id of its own is removed by that id', () async {
      // Arrange
      answer((_) async {});

      // Act
      final result = await topics
          .removeSubscriber(
            topicId: 'news',
            subscriberId: const SubscriberId('made-in-console'),
          )
          .run();

      // Assert
      expect(result.isRight(), isTrue);
      verify(
        () => messaging.deleteSubscriber(
          topicId: 'news',
          subscriberId: 'made-in-console',
        ),
      ).called(1);
    });

    final failures = <String, (AppwriteException, Matcher)>{
      'a subscriber that is not there': (
        AppwriteException('gone', 404, 'subscriber_not_found'),
        isA<UnsubscribeFromTopicNotSubscribed>(),
      ),
      'a topic the server does not have': (
        AppwriteException('no topic', 404, 'topic_not_found'),
        isA<UnsubscribeFromTopicTopicNotFound>(),
      ),
      'a guest': (
        AppwriteException('no scope', 401, 'general_unauthorized_scope'),
        isA<UnsubscribeFromTopicNotSignedIn>(),
      ),
      'a refusal for the rights of the user': (
        AppwriteException('no', 401, 'user_unauthorized'),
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
