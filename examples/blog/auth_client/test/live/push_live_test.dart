// Checks receiving pushes of Appwrite itself, over its MQTT broker, against
// a real Appwrite 2.8 server.
//
// Skipped unless APPWRITE_API_KEY is set, and when the port of the broker,
// 8883, cannot be reached, as from the cloud CI. The key makes the account,
// a topic, the pushes, and a provider of the type Appwrite when the project
// has none enabled, and deletes them all afterwards.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:auth_client/auth_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

const _host = 'appwrite.egortabula.dev';
const _endpoint = 'https://$_host/v1';
const _broker = 'mqtts://$_host:8883';

void _useRealServer() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );
}

R _right<L, R>(Either<L, R> result) =>
    result.getOrElse((l) => fail('expected a success, got $l'));

L _left<L, R>(Either<L, R> result) =>
    result.swap().getOrElse((r) => fail('expected a failure, got $r'));

/// Whether the broker answers: a whole TLS handshake, because a VPN may
/// accept a connection to a port that is closed.
Future<bool> _canReachBroker() async {
  try {
    final socket = await SecureSocket.connect(
      _host,
      8883,
      timeout: const Duration(seconds: 10),
    );
    socket.destroy();
    return true;
  } on IOException {
    return false;
  }
}

Future<(int, Map<String, dynamic>)> _asServer(
  String method,
  String path,
  String apiKey, [
  Map<String, dynamic>? body,
]) async {
  final client = HttpClient();
  try {
    final request = await client.openUrl(method, Uri.parse('$_endpoint$path'));
    request.headers
      ..set('X-Appwrite-Project', 'testproject')
      ..set('X-Appwrite-Key', apiKey)
      ..contentType = ContentType.json;
    if (body != null) request.write(jsonEncode(body));
    final response = await request.close();
    final text = await utf8.decodeStream(response);
    return (
      response.statusCode,
      text.isEmpty
          ? const <String, dynamic>{}
          : jsonDecode(text) as Map<String, dynamic>,
    );
  } finally {
    client.close();
  }
}

Future<void> main() async {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }

  _useRealServer();
  if (!await _canReachBroker()) {
    test('live tests', () {}, skip: '$_broker cannot be reached from here');
    return;
  }

  final run = DateTime.now().millisecondsSinceEpoch;
  final userId = 'push-$run';
  final topicId = 'push-$run';
  final email = 'test-push-$run@example.com';
  const password = 'first-Passw0rd';
  // What the key made, to be deleted, the last first.
  final made = <String>[];
  late String providerId;

  final client = Client()
      .setEndpoint(_endpoint)
      .setProject('testproject')
      .setPushEndpoint(_broker);
  final auth = AuthClient(
    realtime: Realtime(client),
    teams: Teams(client),
    account: Account(client),
  );
  final push = PushClient(push: Push(client));
  final topics = TopicSubscriptions(Messaging(client));

  Future<void> make(String path, Map<String, dynamic> body, String id) async {
    final (status, answer) = await _asServer('POST', path, apiKey, body);
    expect(status, 201, reason: '$path: ${answer['message']}');
    made.add(id);
  }

  Future<void> send(String id, Map<String, dynamic> to) => make(
    '/messaging/messages/push',
    {
      'messageId': id,
      'title': 'Title $id',
      'body': 'Body',
      'data': {'type': 'promo', 'code': id},
      ...to,
    },
    '/messaging/messages/$id',
  );

  setUpAll(() async {
    final (status, found) = await _asServer(
      'GET',
      '/messaging/providers',
      apiKey,
    );
    expect(status, 200);
    final enabled = [
      for (final provider in found['providers'] as List<dynamic>)
        if (provider case {
          'provider': 'appwrite',
          'enabled': true,
          r'$id': final String id,
        })
          id,
    ];
    providerId = enabled.firstOrNull ?? 'push-$run';
    if (enabled.isEmpty) {
      await make('/messaging/providers/appwrite', {
        'providerId': providerId,
        'name': 'Push live test',
        'enabled': true,
      }, '/messaging/providers/$providerId');
    }
    await make('/users', {
      'userId': userId,
      'email': email,
      'password': password,
    }, '/users/$userId');
    await make('/messaging/topics', {
      'topicId': topicId,
      'name': 'Push live test',
      'subscribe': ['users'],
    }, '/messaging/topics/$topicId');
  });

  tearDownAll(() async {
    push.close();
    await auth.close();
    // The first push to a user makes the topic of the user, whose id is the
    // md5 of its name: it is found by the name.
    final (_, found) = await _asServer(
      'GET',
      '/messaging/topics?search=${Uri.encodeQueryComponent(userId)}',
      apiKey,
    );
    for (final topic in found['topics'] as List<dynamic>? ?? const []) {
      if (topic case {
        r'$id': final String id,
        'name': final String name,
      } when name == 'users/$userId') {
        made.add('/messaging/topics/$id');
      }
    }
    for (final path in made.reversed) {
      final (status, _) = await _asServer('DELETE', path, apiKey);
      expect(status, 204, reason: path);
    }
  });

  test('a guest is NotSignedIn', () async {
    expect(
      _left(await push.forMe((_) {}).run()),
      isA<ReceivePushNotSignedIn>(),
    );
  });

  test('a push to the user comes, with the session of the sign-in', () async {
    _right(
      await auth
          .signInWithEmailPassword(email: email, password: password)
          .run(),
    );
    final got = Completer<ReceivedPush>();
    final feed = _right(await push.forMe(got.complete).run());

    await send('$userId-me', {
      'users': [userId],
    });

    final received = await got.future.timeout(const Duration(seconds: 20));
    expect(received.topic, 'users/$userId');
    expect(received.messageId, Some('$userId-me'));
    expect(received.title, Some('Title $userId-me'));
    expect(received.body, const Some('Body'));
    expect(received.data, {'type': 'promo', 'code': '$userId-me'});
    expect(received.isHighPriority, isTrue);
    feed.unsubscribe();
  });

  test('a topic is refused until a target of the user is on it, then its '
      'pushes come', () async {
    expect(
      _left(await push.topics([topicId], (_) {}).run()),
      isA<ReceivePushTopicRefused>().having((it) => it.topic, 'topic', topicId),
    );

    final target = _right(
      await auth
          .registerPushTarget(
            token: 'push-token-$run',
            providerId: Some(providerId),
          )
          .run(),
    );
    _right(
      await topics.subscribe(topicId: topicId, targetId: target.id).run(),
    );
    final got = Completer<ReceivedPush>();
    _right(await push.topics([topicId], got.complete).run());

    await send('$userId-topic', {
      'topics': [topicId],
    });

    final received = await got.future.timeout(const Duration(seconds: 20));
    expect(received.topic, topicId);
    expect(received.messageId, Some('$userId-topic'));
  });

  test('the topic of another user, and a wildcard, are refused', () async {
    for (final topic in ['users/someone-else', 'users/#']) {
      expect(
        _left(await push.topics([topic], (_) {}).run()),
        isA<ReceivePushTopicRefused>().having((it) => it.topic, 'topic', topic),
      );
    }
  });

  test('a session that is not one is NotSignedIn', () async {
    final stranger = PushClient(
      push: Push(
        Client()
            .setEndpoint(_endpoint)
            .setProject('testproject')
            .setPushEndpoint(_broker)
            .setSession(
              base64.encode(utf8.encode('{"id":"$userId","secret":"no"}')),
            ),
      ),
    );
    addTearDown(stranger.close);
    expect(
      _left(await stranger.forMe((_) {}).run()),
      isA<ReceivePushNotSignedIn>(),
    );
  });
}
