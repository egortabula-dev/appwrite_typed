import 'dart:convert';
import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// A server that speaks as much of the realtime protocol as the SDK needs.
class RealtimeServer {
  RealtimeServer(this._http) {
    _http.transform(WebSocketTransformer()).listen((socket) {
      sockets.add(socket);
      socket
        ..listen((message) {
          final frame = jsonDecode(message as String) as Map<String, dynamic>;
          switch (frame['type']) {
            case 'subscribe':
              final rows = (frame['data'] as List).cast<Map<String, dynamic>>();
              subscribed.add(rows);
              socket.add(
                jsonEncode({
                  'type': 'response',
                  'data': {
                    'to': 'subscribe',
                    'success': true,
                    'subscriptions': rows,
                  },
                }),
              );
            case 'ping':
              socket.add(jsonEncode({'type': 'pong'}));
          }
        })
        ..add(
          jsonEncode({
            'type': 'connected',
            'data': {
              'channels': <String>[],
              'user': {r'$id': 'u1'},
            },
          }),
        );
    });
  }

  /// Starts a server on a free port.
  static Future<RealtimeServer> start() async =>
      RealtimeServer(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  final HttpServer _http;

  /// The connections there have been.
  final sockets = <WebSocket>[];

  /// What each `subscribe` asked for.
  final subscribed = <List<Map<String, dynamic>>>[];

  /// A client of this server.
  Client get client => Client()
      .setEndpoint('http://127.0.0.1:${_http.port}/v1')
      .setEndPointRealtime('ws://127.0.0.1:${_http.port}/v1')
      .setProject('p');

  /// Sends an event named [events] to the subscriptions of the last
  /// connection.
  void send(List<String> events, Map<String, dynamic> payload) =>
      sockets.last.add(
        jsonEncode({
          'type': 'event',
          'data': {
            'events': events,
            'channels': ['account'],
            'timestamp': '2026-01-01T00:00:00.000Z',
            'payload': payload,
            'subscriptions': [
              for (final row in subscribed.last) row['subscriptionId'],
            ],
          },
        }),
      );

  /// Ends the last connection, as a server going away does.
  Future<void> drop() => sockets.last.close(WebSocketStatus.goingAway);

  /// Stops the server.
  Future<void> stop() => _http.close(force: true);
}

/// Waits for [done].
Future<void> until(bool Function() done) async {
  for (var i = 0; i < 100 && !done(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  expect(done(), isTrue, reason: 'it did not happen in ten seconds');
}

/// Lets the SDK open connections in a test.
void useRealConnections() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );
}
