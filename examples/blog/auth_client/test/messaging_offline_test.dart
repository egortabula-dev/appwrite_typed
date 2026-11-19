// Checks what the client of messaging topics returns when the server cannot
// be reached. Needs no server and no key: the address does not exist.

import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:auth_client/auth_client.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _Calls extends ClientObserver {
  final seen = <String>[];

  @override
  void onCall(ClientCall call) => seen.add('$call');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );
  // `.invalid` never resolves: this is a device without a network.
  final client = Client()
      .setEndpoint('https://no-such-host.invalid/v1')
      .setProject('any');
  final calls = _Calls();
  final messaging = MessagingClient(
    messaging: Messaging(client),
    observer: Some(calls),
  );

  test('the topics of the spec are the values of the enum', () {
    expect(MessagingTopic.values.map((topic) => topic.id), ['news', 'promo']);
  });

  test('subscribing without a connection is NoConnection', () async {
    final result = await messaging
        .subscribe(
          topic: MessagingTopic.news,
          targetId: const PushTargetId('t1'),
        )
        .run();

    expect(
      result.getLeft().toNullable(),
      isA<SubscribeToTopicNoConnection>(),
    );
    expect(
      calls.seen.last,
      'MessagingClient.subscribe(messaging news, t1)',
    );
  });

  test('unsubscribing without a connection is NoConnection', () async {
    final result = await messaging
        .unsubscribe(
          topic: MessagingTopic.promo,
          targetId: const PushTargetId('t1'),
        )
        .run();

    expect(
      result.getLeft().toNullable(),
      isA<UnsubscribeFromTopicNoConnection>(),
    );
    expect(
      calls.seen.last,
      'MessagingClient.unsubscribe(messaging promo, t1)',
    );
  });

  test('removing a subscriber by its id names the id', () async {
    final result = await messaging
        .removeSubscriber(
          topic: MessagingTopic.promo,
          subscriberId: const SubscriberId('s1'),
        )
        .run();

    expect(
      result.getLeft().toNullable(),
      isA<UnsubscribeFromTopicNoConnection>(),
    );
    expect(
      calls.seen.last,
      'MessagingClient.removeSubscriber(messaging promo, s1)',
    );
  });
}
