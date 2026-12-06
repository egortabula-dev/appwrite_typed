// Checks subscribing the targets of an account to a messaging topic against
// a real Appwrite server.
//
// Skipped unless APPWRITE_API_KEY is set. The key creates the test account
// and deletes it afterwards. It also makes the topic `news` when there is
// none and removes it again; a key without the scope for topics leaves the
// scenarios that need a topic skipped.

import 'dart:convert';
import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:auth_client/auth_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void _useRealServer() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );
}

/// Thrown out of a scenario the server refused for its rate limit.
class _Limited implements Exception {
  const _Limited();
}

bool _isLimit(Object? failure) =>
    '${failure.runtimeType}'.endsWith('RateLimited');

T _right<L, T>(Either<L, T> result) => result.getOrElse(
  (l) =>
      _isLimit(l) ? throw const _Limited() : fail('expected a success, got $l'),
);

L _left<L, T>(Either<L, T> result) => switch (result.swap().getOrElse(
  (r) => fail('expected a failure, got $r'),
)) {
  final failure when _isLimit(failure) => throw const _Limited(),
  final failure => failure,
};

/// A scenario against the server. The server limits how often an address may
/// sign up, ask for a recovery or change a password: about ten times an
/// hour. A scenario that runs into the limit is skipped, not failed.
void _scenario(String description, Future<void> Function() body) =>
    test(description, () async {
      try {
        await body();
      } on _Limited {
        markTestSkipped('the server limits how often this can be asked');
      }
    });

const _endpoint = 'https://appwrite.egortabula.dev/v1';

Future<int> _asServer(
  String method,
  String path,
  String apiKey, {
  Map<String, dynamic>? body,
}) async {
  final client = HttpClient();
  try {
    final request = await client.openUrl(method, Uri.parse('$_endpoint$path'));
    request.headers
      ..set('X-Appwrite-Project', 'testproject')
      ..set('X-Appwrite-Key', apiKey)
      ..contentType = ContentType.json;
    if (body != null) request.write(jsonEncode(body));
    final response = await request.close();
    await response.drain<void>();
    return response.statusCode;
  } finally {
    client.close();
  }
}

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }

  _useRealServer();
  // One client for the account and for messaging: the session is its
  // cookie.
  final client = Client().setEndpoint(_endpoint).setProject('testproject');
  final auth = AuthClient(
    realtime: Realtime(client),
    teams: Teams(client),
    account: Account(client),
  );
  final messaging = MessagingClient(messaging: Messaging(client));
  final guest = MessagingClient(
    messaging: Messaging(
      Client().setEndpoint(_endpoint).setProject('testproject'),
    ),
  );

  final run = DateTime.now().millisecondsSinceEpoch;
  final userId = AuthUserId('topics-$run');
  final email = 'test-topics-$run@example.com';
  const password = 'first-Passw0rd';
  // Whether the server has the topic `news`, and whether this run made it.
  var hasTopic = false;
  var madeTopic = false;
  late PushTargetId targetId;

  setUpAll(() async {
    expect(
      await _asServer(
        'POST',
        '/users',
        apiKey,
        body: {'userId': userId.value, 'email': email, 'password': password},
      ),
      201,
    );
    final made = await _asServer(
      'POST',
      '/messaging/topics',
      apiKey,
      body: {
        'topicId': MessagingTopic.news.id,
        'name': 'News',
        'subscribe': ['users'],
      },
    );
    madeTopic = made == 201;
    hasTopic = madeTopic || made == 409;
    _right(
      await auth
          .signInWithEmailPassword(email: email, password: password)
          .run(),
    );
    targetId = _right(
      await auth.registerPushTarget(token: 'topics-token-$run').run(),
    ).id;
  });

  tearDownAll(() async {
    await auth.close();
    if (madeTopic) {
      await _asServer(
        'DELETE',
        '/messaging/topics/${MessagingTopic.news.id}',
        apiKey,
      );
    }
    await _asServer('DELETE', '/users/${userId.value}', apiKey);
  });

  _scenario('a topic the server does not have is told apart', () async {
    // `promo` is in the spec and is never made on the test server.
    expect(
      _left(
        await messaging
            .subscribe(topic: MessagingTopic.promo, targetId: targetId)
            .run(),
      ),
      isA<SubscribeToTopicTopicNotFound>(),
    );
    expect(
      _left(
        await messaging
            .unsubscribe(topic: MessagingTopic.promo, targetId: targetId)
            .run(),
      ),
      isA<UnsubscribeFromTopicTopicNotFound>(),
    );
  });

  _scenario('the account lists its email and its device as targets, also '
      'after a change of the account', () async {
    // Registering the device in `setUpAll` put it on the state already.
    final onState = switch (auth.state.value) {
      SignedIn(:final user) => user,
      final other => fail('expected a signed-in account, got $other'),
    };
    expect(onState.pushTargets.map((target) => target.id), [targetId]);

    // The server made the target of the email itself, and sends the targets
    // with the answer to a change too.
    final renamed = _right(await auth.updateName(name: 'Topics $run').run());
    expect(renamed.emailTargets.single.email, email);
    expect(renamed.pushTargets.single.token, 'topics-token-$run');
  });

  _scenario('the email of the account is a target a topic takes', () async {
    final user = _right(await auth.restore().run()).toNullable()!;
    final emailTarget = user.emailTargets.single.id;

    // The server looks for the topic with the target of the email as it
    // does with the one of a device.
    expect(
      _left(
        await messaging
            .subscribe(topic: MessagingTopic.promo, targetId: emailTarget)
            .run(),
      ),
      isA<SubscribeToTopicTopicNotFound>(),
    );
    if (!hasTopic) {
      markTestSkipped('the key cannot make a topic and the server has none');
      return;
    }
    expect(
      _right(
        await messaging
            .subscribe(topic: MessagingTopic.news, targetId: emailTarget)
            .run(),
      ),
      SubscriberId.of(MessagingTopic.news.id, emailTarget),
    );
    expect(
      _right(
        await messaging
            .unsubscribe(topic: MessagingTopic.news, targetId: emailTarget)
            .run(),
      ),
      unit,
    );
  });

  _scenario('a target is subscribed, found subscribed again, and '
      'unsubscribed by the topic and the target alone', () async {
    if (!hasTopic) {
      markTestSkipped('the key cannot make a topic and the server has none');
      return;
    }
    final subscriberId = _right(
      await messaging
          .subscribe(topic: MessagingTopic.news, targetId: targetId)
          .run(),
    );

    // The server took the id made of the topic and the target.
    expect(subscriberId, SubscriberId.of(MessagingTopic.news.id, targetId));
    // The same target once more is told to be there already.
    expect(
      _left(
        await messaging
            .subscribe(topic: MessagingTopic.news, targetId: targetId)
            .run(),
      ),
      isA<SubscribeToTopicAlreadySubscribed>(),
    );
    expect(
      _right(
        await messaging
            .unsubscribe(topic: MessagingTopic.news, targetId: targetId)
            .run(),
      ),
      unit,
    );
    // It is gone, and removing it again says so.
    expect(
      _left(
        await messaging
            .unsubscribe(topic: MessagingTopic.news, targetId: targetId)
            .run(),
      ),
      isA<UnsubscribeFromTopicNotSubscribed>(),
    );
  });

  _scenario('a subscriber is removed by its id', () async {
    if (!hasTopic) {
      markTestSkipped('the key cannot make a topic and the server has none');
      return;
    }
    final subscriberId = _right(
      await messaging
          .subscribe(topic: MessagingTopic.news, targetId: targetId)
          .run(),
    );

    expect(
      _right(
        await messaging
            .removeSubscriber(
              topic: MessagingTopic.news,
              subscriberId: subscriberId,
            )
            .run(),
      ),
      unit,
    );
  });

  _scenario('a target the account does not have is told apart', () async {
    if (!hasTopic) {
      markTestSkipped('the key cannot make a topic and the server has none');
      return;
    }
    expect(
      _left(
        await messaging
            .subscribe(
              topic: MessagingTopic.news,
              targetId: const PushTargetId('no-such-target'),
            )
            .run(),
      ),
      isA<SubscribeToTopicTargetNotFound>(),
    );
  });

  _scenario('a guest may not subscribe', () async {
    if (!hasTopic) {
      markTestSkipped('the key cannot make a topic and the server has none');
      return;
    }
    expect(
      _left(
        await guest
            .subscribe(topic: MessagingTopic.news, targetId: targetId)
            .run(),
      ),
      isA<SubscribeToTopicNotSignedIn>(),
    );
  });
}
