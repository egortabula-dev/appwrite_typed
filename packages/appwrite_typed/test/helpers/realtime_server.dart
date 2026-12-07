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
              final confirmation = jsonEncode({
                'type': 'response',
                'data': {
                  'to': 'subscribe',
                  'success': true,
                  'subscriptions': rows,
                },
              });
              if (holdsConfirmations) {
                _held.add((socket: socket, frame: confirmation));
              } else {
                socket.add(confirmation);
              }
            case 'ping':
              socket.add(jsonEncode({'type': 'pong'}));
            case 'presence':
              final data = frame['data'] as Map<String, dynamic>;
              presences.add((socket: socket, data: data));
              if (!answersPresence) return;
              socket.add(
                jsonEncode(
                  switch (refusePresence) {
                    final refusal? => {'type': 'error', 'data': refusal},
                    null => {
                      'type': 'response',
                      'data': {
                        'to': 'presence',
                        'presence': {
                          r'$id': 'p1',
                          r'$createdAt': '2026-01-01T00:00:00.000+00:00',
                          r'$updatedAt': '2026-01-01T00:00:00.000+00:00',
                          r'$permissions': data['permissions'] ?? <String>[],
                          'userId': 'u1',
                          'status': data['status'],
                          'source': 'realtime',
                          'expiresAt': '2026-01-31T00:00:00.000+00:00',
                          'metadata': data['metadata'] ?? <Object>[],
                        },
                      },
                    },
                  },
                ),
              );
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

  /// Each presence sent, and the connection it came on.
  final presences = <({WebSocket socket, Map<String, dynamic> data})>[];

  /// Whether the server answers a presence at all.
  bool answersPresence = true;

  /// Whether the confirmations of subscriptions wait for
  /// [releaseConfirmation].
  bool holdsConfirmations = false;
  final _held = <({WebSocket socket, String frame})>[];

  /// Sends the oldest confirmation held.
  void releaseConfirmation() {
    final held = _held.removeAt(0);
    held.socket.add(held.frame);
  }

  /// What the server answers a presence with, as an error; null accepts it.
  Map<String, dynamic>? refusePresence;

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
