import 'dart:async';
import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

/// A push of the SDK with no broker behind it.
class _FakePush extends Fake implements Push {
  void Function()? open;
  void Function()? lost;
  void Function(Object error)? fail;
  bool isClosed = false;

  /// What `subscribe` was asked for, in order.
  final asked = <Map<String, Object?>>[];
  final callbacks = <PushCallback>[];
  final subscription = _FakeSubscription();

  /// What `subscribe` answers.
  Future<PushSubscription> Function()? answer;

  @override
  Push onOpen(void Function() callback) {
    open = callback;
    return this;
  }

  @override
  Push onClose(void Function() callback) {
    lost = callback;
    return this;
  }

  @override
  Push onError(void Function(Object error) callback) {
    fail = callback;
    return this;
  }

  @override
  Future<PushSubscription> subscribe(
    Object? topics,
    PushCallback callback, {
    bool? background,
    String? title,
    bool retry = true,
    bool notifyInForeground = false,
  }) {
    asked.add({
      'topics': topics,
      'background': background,
      'title': title,
      'retry': retry,
      'notifyInForeground': notifyInForeground,
    });
    callbacks.add(callback);
    return answer?.call() ?? Future.value(subscription);
  }

  @override
  void close() => isClosed = true;
}

class _FakeSubscription implements PushSubscription {
  int unsubscribed = 0;
  final updates = <Map<String, Object?>>[];

  @override
  void unsubscribe() => unsubscribed++;

  @override
  void update({
    bool? background,
    String? title,
    bool? retry,
    bool? notifyInForeground,
  }) => updates.add({
    'background': background,
    'title': title,
    'retry': retry,
    'notifyInForeground': notifyInForeground,
  });
}

class _Observer extends ClientObserver {
  final heard = <String>[];

  @override
  void onCall(ClientCall call) => heard.add(call.name);

  @override
  void onFailure(ClientCall call, Object failure, Duration elapsed) =>
      heard.add('$failure');
}

PushMessage _message(String payload, {String topic = 'users/u1'}) =>
    PushMessage(topic: topic, payload: utf8.encode(payload), qos: 1);

/// As Appwrite 2.8.0 sent it.
const _sent =
    '{"messageId":"m1","notification":{"title":"Hi","body":"there"},'
    '"data":{"type":"promo","code":"A1"},"priority":"high"}';

R _right<L, R>(Either<L, R> result) =>
    result.getOrElse((l) => fail('expected a success, got $l'));

L _left<L, R>(Either<L, R> result) =>
    result.swap().getOrElse((r) => fail('expected a failure, got $r'));

void main() {
  late _FakePush push;
  late PushClient client;

  setUp(() {
    push = _FakePush();
    client = PushClient(push: push);
  });

  group('forMe', () {
    test('asks for the own topic of the user, out of the background unless '
        'told', () async {
      _right(await client.forMe((_) {}).run());
      expect(push.asked.single, {
        'topics': null,
        'background': false,
        'title': null,
        'retry': true,
        'notifyInForeground': false,
      });
    });

    test('passes the settings on', () async {
      _right(
        await client
            .forMe(
              (_) {},
              background: true,
              title: const Some('News'),
              retry: false,
              notifyInForeground: true,
            )
            .run(),
      );
      expect(push.asked.single, {
        'topics': null,
        'background': true,
        'title': 'News',
        'retry': false,
        'notifyInForeground': true,
      });
    });

    test('gives a push with what it shows and carries', () async {
      final got = <ReceivedPush>[];
      _right(await client.forMe(got.add).run());

      push.callbacks.single(_message(_sent));

      final received = got.single;
      expect(received.topic, 'users/u1');
      expect(received.messageId, const Some('m1'));
      expect(received.title, const Some('Hi'));
      expect(received.body, const Some('there'));
      expect(received.data, {'type': 'promo', 'code': 'A1'});
      expect(received.isHighPriority, isTrue);
      expect(received.payload, _sent);
    });
  });

  test('topics asks for the topics named', () async {
    _right(await client.topics(['news', 'promo'], (_) {}).run());
    expect(push.asked.single['topics'], ['news', 'promo']);
  });

  group('a push', () {
    test('without data has an empty map, which the server writes as a '
        'list', () {
      final received = ReceivedPush.of(
        topic: 't',
        payload: '{"messageId":"m","data":[],"priority":"normal"}',
      );
      expect(received.data, isEmpty);
      expect(received.title, const Option<String>.none());
      expect(received.isHighPriority, isFalse);
    });

    test('of another sender is all in the payload', () {
      for (final payload in ['plain text', '', '[1]', '3']) {
        final received = ReceivedPush.of(topic: 't', payload: payload);
        expect(received.payload, payload);
        expect(received.messageId, const Option<String>.none());
        expect(received.data, isEmpty);
      }
    });

    test('that is not text does not break the subscription', () async {
      final got = <ReceivedPush>[];
      _right(await client.forMe(got.add).run());
      push.callbacks.single(
        PushMessage(
          topic: 't',
          payload: utf8.encode('é').sublist(0, 1),
          qos: 0,
        ),
      );
      expect(got, hasLength(1));
    });
  });

  group('a subscription', () {
    test('changes the settings given alone, and ends', () async {
      final feed = _right(await client.forMe((_) {}).run())
        ..update(retry: const Some(false), title: const Some('T'));
      expect(push.subscription.updates.single, {
        'background': null,
        'title': 'T',
        'retry': false,
        'notifyInForeground': null,
      });
      feed.unsubscribe();
      expect(push.subscription.unsubscribed, 1);
    });

    test('made after the time limit is dropped, and gives nothing', () {
      fakeAsync((async) {
        final late = Completer<PushSubscription>();
        push.answer = () => late.future;
        final got = <ReceivedPush>[];
        Either<ReceivePushException, PushFeed>? result;
        unawaited(client.forMe(got.add).run().then((it) => result = it));

        async.elapse(defaultCallTimeout);
        expect(_left(result!), isA<ReceivePushTimedOut>());

        late.complete(push.subscription);
        async.flushMicrotasks();
        push.callbacks.single(_message(_sent));

        expect(push.subscription.unsubscribed, 1);
        expect(got, isEmpty);
      });
    });
  });

  test('a refusal is told apart by its text, as the broker of 2.8.0 and the '
      'SDK write it', () async {
    for (final (text, matcher) in [
      (
        'Failed to subscribe to users/someone-else',
        isA<ReceivePushTopicRefused>().having(
          (it) => it.topic,
          'topic',
          'users/someone-else',
        ),
      ),
      (
        'The current user is not authorized to perform the requested action.',
        isA<ReceivePushNotSignedIn>(),
      ),
      (
        'subscribe() without a topic needs a signed-in user: sign in with '
            'this client, or set a JWT or session on it',
        isA<ReceivePushNotSignedIn>(),
      ),
      (
        'No credential: sign in with this client, or call Client.setJWT() or '
            'Client.setSession() first.',
        isA<ReceivePushNotSignedIn>(),
      ),
      (
        'Too many open connections. Close an existing connection and try '
            'again.',
        isA<ReceivePushRateLimited>(),
      ),
      (
        'Rate limit for the current endpoint has been exceeded. Please try '
            'again after some time.',
        isA<ReceivePushRateLimited>(),
      ),
      (
        'Push was closed before the subscription was established',
        isA<ReceivePushClosed>(),
      ),
      ('Push reconnect attempt failed', isA<ReceivePushNoConnection>()),
      (
        'HandshakeException: Connection terminated during handshake',
        isA<ReceivePushNoConnection>(),
      ),
      ('something new', isA<ReceivePushUnexpected>()),
    ]) {
      push.answer = () => Future.error(AppwriteException(text));
      expect(
        _left(await client.forMe((_) {}).run()),
        matcher,
        reason: text,
      );
    }
  });

  test('the connection is told as it opens, fails and closes', () async {
    final events = <PushConnectionEvent>[];
    final listening = client.connection.listen(events.add);
    push.open!();
    push.fail!(AppwriteException('Push reconnect attempt failed'));
    push.lost!();
    await pumpEventQueue();
    await listening.cancel();

    expect(events, [
      isA<PushConnected>(),
      isA<PushConnectionFailed>().having(
        (it) => it.failure,
        'failure',
        isA<ReceivePushNoConnection>(),
      ),
      isA<PushDisconnected>(),
    ]);
  });

  test('close closes the push of the SDK', () {
    client.close();
    expect(push.isClosed, isTrue);
  });

  test('the observer hears of a subscription, without its topics', () async {
    final observer = _Observer();
    push.answer = () =>
        Future.error(AppwriteException('Failed to subscribe to news'));
    await PushClient(
      push: push,
      observer: Some(observer),
    ).topics(['news'], (_) {}).run();
    expect(observer.heard, [
      'PushClient.topics',
      'ReceivePushTopicRefused(topic: news)',
    ]);
  });
}
