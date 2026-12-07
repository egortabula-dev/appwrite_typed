import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/realtime_io.dart';
import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:fake_async/fake_async.dart';
import 'package:stream_channel/stream_channel.dart';
import 'package:test/test.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'helpers/realtime_server.dart';

typedef _Note = ({String id});

/// A socket to a server that answers the way Appwrite does. It never gets a
/// close frame: like a connection that broke, its close code stays null.
class _FakeSocket with StreamChannelMixin<dynamic> implements WebSocketChannel {
  _FakeSocket({
    this.answersPing = true,
    this.confirms = true,
    this.greets = true,
  }) {
    _incoming = StreamController<dynamic>(
      onListen: () {
        if (greets) {
          push({
            'type': 'connected',
            'data': {'channels': <String>[], 'user': null},
          });
        }
      },
    );
  }

  final bool answersPing;

  /// Whether a `subscribe` is confirmed at once.
  final bool confirms;

  /// Whether the server says `connected` when the socket opens.
  final bool greets;

  /// The close code, once the server has closed with one.
  int? code;
  late final StreamController<dynamic> _incoming;

  /// What the SDK sent.
  final sent = <Map<String, dynamic>>[];

  void push(Map<String, dynamic> frame) {
    if (!_incoming.isClosed) _incoming.add(jsonEncode(frame));
  }

  /// The connection breaks.
  void drop() => unawaited(_incoming.close());

  /// The server confirms the subscriptions.
  void confirm() => push({
    'type': 'response',
    'data': {'to': 'subscribe', 'success': true},
  });

  /// The server refuses the client and closes, as Appwrite does.
  void refuse() {
    push({
      'type': 'error',
      'data': {'code': 1008, 'message': 'refused'},
    });
    code = 1008;
    drop();
  }

  void _received(Map<String, dynamic> frame) {
    sent.add(frame);
    switch (frame['type']) {
      case 'subscribe' when confirms:
        confirm();
      case 'ping' when answersPing:
        push({'type': 'pong'});
    }
  }

  @override
  Stream<dynamic> get stream => _incoming.stream;

  @override
  late final WebSocketSink sink = _FakeSink(this);

  @override
  int? get closeCode => code;

  @override
  String? get closeReason => null;

  @override
  String? get protocol => null;

  @override
  Future<void> get ready => Future.value();
}

class _FakeSink implements WebSocketSink {
  _FakeSink(this._socket);

  final _FakeSocket _socket;

  @override
  void add(dynamic data) =>
      _socket._received(jsonDecode(data as String) as Map<String, dynamic>);

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future<void> addStream(Stream<dynamic> stream) => stream.drain<void>();

  @override
  Future<void> close([int? closeCode, String? closeReason]) async =>
      _socket.drop();

  @override
  Future<void> get done => Future.value();
}

void main() {
  late Realtime realtime;
  late List<_FakeSocket> sockets;
  late List<FutureOr<_FakeSocket> Function()> next;

  setUpAll(useRealConnections);

  setUp(() {
    realtime = Realtime(
      Client().setEndPointRealtime('ws://fake/v1').setProject('p'),
    );
    sockets = [];
    next = [];
    (realtime as RealtimeIO).getWebSocket = (_) async {
      final socket = await (next.isEmpty
          ? _FakeSocket.new
          : next.removeAt(0))();
      sockets.add(socket);
      return socket;
    };
  });

  Stream<RowEventResult<String, _Note>> watch() => watchRows(
    realtime: realtime,
    channels: ['tablesdb.main.tables.notes.rows'],
    toId: (id) => id,
    fromMap: (map) => (id: map[r'$id'] as String),
  );

  /// Values given so far, as short names.
  List<String> named(List<RowEventResult<String, _Note>> values) => [
    for (final value in values)
      value.match((failure) => '${failure.runtimeType}', (event) {
        final name = '${event.runtimeType}';
        return name.substring(0, name.indexOf('<'));
      }),
  ];

  test('says nothing while the first connection is made', () {
    fakeAsync((async) {
      // Act
      final values = <RowEventResult<String, _Note>>[];
      final listening = watch().listen(values.add);
      async.elapse(const Duration(seconds: 1));

      // Assert
      expect(values, isEmpty);
      expect(sockets, hasLength(1));
      expect(sockets.single.sent.first['type'], 'subscribe');
      unawaited(listening.cancel());
      async.flushMicrotasks();
    });
  });

  test('says the connection is lost, and that events were missed once the '
      'subscription is back', () {
    fakeAsync((async) {
      // Arrange
      final values = <RowEventResult<String, _Note>>[];
      final listening = watch().listen(values.add);
      async.elapse(const Duration(seconds: 1));

      // Act
      sockets.single.drop();
      async.flushMicrotasks();
      final whileLost = named(values);
      async.elapse(const Duration(seconds: 2));

      // Assert
      expect(whileLost, ['WatchNoConnection']);
      expect(named(values), ['WatchNoConnection', 'RowEventsMissed']);
      expect(sockets, hasLength(2));
      expect(sockets.last.sent.first['type'], 'subscribe');
      unawaited(listening.cancel());
      async.flushMicrotasks();
    });
  });

  test('takes the error a socket ends with for a lost connection, once', () {
    fakeAsync((async) {
      // Arrange
      final values = <RowEventResult<String, _Note>>[];
      final listening = watch().listen(values.add);
      async.elapse(const Duration(seconds: 1));

      // Act
      sockets.single._incoming.addError(
        const SocketException('Connection reset by peer'),
      );
      sockets.single.drop();
      async.elapse(const Duration(seconds: 2));

      // Assert
      expect(named(values), ['WatchNoConnection', 'RowEventsMissed']);
      unawaited(listening.cancel());
      async.flushMicrotasks();
    });
  });

  test('counts a first connection that fails as lost', () {
    fakeAsync((async) {
      // Arrange
      next.add(() => throw const SocketException('Connection refused'));

      // Act
      final values = <RowEventResult<String, _Note>>[];
      final listening = watch().listen(values.add);
      async.elapse(Duration.zero);
      final first = named(values);
      async.elapse(const Duration(seconds: 2));

      // Assert
      expect(first, ['WatchNoConnection']);
      expect(named(values), ['WatchNoConnection', 'RowEventsMissed']);
      unawaited(listening.cancel());
      async.flushMicrotasks();
    });
  });

  test('tells every listener, and one that comes while the connection is '
      'lost at once', () {
    fakeAsync((async) {
      // Arrange
      final first = <RowEventResult<String, _Note>>[];
      final second = <RowEventResult<String, _Note>>[];
      final late = <RowEventResult<String, _Note>>[];
      final listening = [
        watch().listen(first.add),
        watch().listen(second.add),
      ];
      async.elapse(const Duration(seconds: 1));

      // Act
      sockets.single.drop();
      async.flushMicrotasks();
      listening.add(watch().listen(late.add));
      async.flushMicrotasks();
      final lateWhileLost = named(late);
      async.elapse(const Duration(seconds: 2));

      // Assert
      for (final values in [first, second, late]) {
        expect(named(values), ['WatchNoConnection', 'RowEventsMissed']);
      }
      expect(lateWhileLost, ['WatchNoConnection']);
      for (final one in listening) {
        unawaited(one.cancel());
      }
      async.flushMicrotasks();
    });
  });

  test('says nothing to one that comes after the connection is back', () {
    fakeAsync((async) {
      // Arrange
      final listening = watch().listen((_) {});
      async.elapse(const Duration(seconds: 1));
      sockets.single.drop();
      async.elapse(const Duration(seconds: 2));

      // Act
      final values = <RowEventResult<String, _Note>>[];
      final later = watch().listen(values.add);
      async.elapse(const Duration(seconds: 1));

      // Assert
      expect(values, isEmpty);
      unawaited(listening.cancel());
      unawaited(later.cancel());
      async.flushMicrotasks();
    });
  });

  test('says nothing after the listener cancels', () {
    fakeAsync((async) {
      // Arrange
      final values = <RowEventResult<String, _Note>>[];
      final listening = watch().listen(values.add);
      async.elapse(const Duration(seconds: 1));
      sockets.single.drop();
      async.flushMicrotasks();

      // Act
      unawaited(listening.cancel());
      async.elapse(const Duration(seconds: 30));

      // Assert
      expect(named(values), ['WatchNoConnection']);
    });
  });

  test('takes a connection whose server stopped answering for lost', () {
    fakeAsync((async) {
      // Arrange
      next.add(() => _FakeSocket(answersPing: false));
      final values = <RowEventResult<String, _Note>>[];
      final listening = watch().listen(values.add);

      // Act: the SDK pings after 20 seconds, the answer is due 15 later.
      async.elapse(const Duration(seconds: 34));
      final beforeDeadline = named(values);
      async.elapse(const Duration(seconds: 3));

      // Assert
      expect(beforeDeadline, isEmpty);
      expect(named(values), ['WatchNoConnection', 'RowEventsMissed']);
      expect(sockets, hasLength(2));
      unawaited(listening.cancel());
      async.flushMicrotasks();
    });
  });

  test('keeps a connection whose server answers the pings', () {
    fakeAsync((async) {
      // Arrange
      final values = <RowEventResult<String, _Note>>[];
      final listening = watch().listen(values.add);

      // Act
      async.elapse(const Duration(minutes: 2));

      // Assert
      expect(values, isEmpty);
      expect(sockets, hasLength(1));
      unawaited(listening.cancel());
      async.flushMicrotasks();
    });
  });

  test('watches through a factory given after the first stream', () {
    fakeAsync((async) {
      // Arrange
      final first = watch().listen((_) {});
      async.elapse(const Duration(seconds: 1));
      unawaited(first.cancel());
      async.elapse(const Duration(seconds: 1));
      final given = <_FakeSocket>[];
      (realtime as RealtimeIO).getWebSocket = (_) async {
        final socket = _FakeSocket();
        given.add(socket);
        return socket;
      };

      // Act
      final values = <RowEventResult<String, _Note>>[];
      final listening = watch().listen(values.add);
      async.elapse(const Duration(seconds: 1));
      given.last.drop();
      async.elapse(const Duration(seconds: 2));

      // Assert
      expect(given.length, greaterThan(1));
      expect(named(values), ['WatchNoConnection', 'RowEventsMissed']);
      unawaited(listening.cancel());
      async.flushMicrotasks();
    });
  });

  test('says events were missed only once the server confirms the '
      'subscriptions', () {
    fakeAsync((async) {
      // Arrange
      final values = <RowEventResult<String, _Note>>[];
      final listening = watch().listen(values.add);
      async.elapse(const Duration(seconds: 1));
      next.add(() => _FakeSocket(confirms: false));

      // Act
      sockets.single.drop();
      async.elapse(const Duration(seconds: 3));
      final unconfirmed = named(values);
      sockets.last.confirm();
      async.flushMicrotasks();

      // Assert
      expect(unconfirmed, ['WatchNoConnection']);
      expect(named(values), ['WatchNoConnection', 'RowEventsMissed']);
      unawaited(listening.cancel());
      async.flushMicrotasks();
    });
  });

  test('counts the subscriptions back when the server never confirms '
      'them', () {
    fakeAsync((async) {
      // Arrange
      final values = <RowEventResult<String, _Note>>[];
      final listening = watch().listen(values.add);
      async.elapse(const Duration(seconds: 1));
      next.add(() => _FakeSocket(confirms: false));

      // Act: the SDK connects again after a second; the confirmation is due
      // five seconds after the server says it is connected.
      sockets.single.drop();
      async.elapse(const Duration(milliseconds: 5900));
      final beforeDeadline = named(values);
      async.elapse(const Duration(milliseconds: 200));

      // Assert
      expect(beforeDeadline, ['WatchNoConnection']);
      expect(named(values), ['WatchNoConnection', 'RowEventsMissed']);
      unawaited(listening.cancel());
      async.flushMicrotasks();
    });
  });

  test('takes a server that refused the client at its word', () {
    fakeAsync((async) {
      // Arrange
      final values = <RowEventResult<String, _Note>>[];
      final listening = watch().listen(values.add);
      async.elapse(const Duration(seconds: 1));

      // Act
      sockets.single.refuse();
      async.elapse(const Duration(minutes: 1));

      // Assert
      expect(named(values), ['WatchRejected']);
      expect(sockets, hasLength(1));
      unawaited(listening.cancel());
      async.flushMicrotasks();
    });
  });

  test('forgets a break that nobody watched to the end', () {
    fakeAsync((async) {
      // Arrange
      next.add(_FakeSocket.new);
      final first = watch().listen((_) {});
      async.elapse(const Duration(seconds: 1));
      sockets.single.drop();
      async.flushMicrotasks();
      unawaited(first.cancel());
      async.elapse(const Duration(seconds: 30));

      // Act
      final values = <RowEventResult<String, _Note>>[];
      final listening = watch().listen(values.add);
      async.elapse(const Duration(seconds: 2));

      // Assert
      expect(values, isEmpty);
      unawaited(listening.cancel());
      async.flushMicrotasks();
    });
  });

  test('takes a new connection on which the server says nothing for '
      'lost', () {
    fakeAsync((async) {
      // Arrange
      next.add(() => _FakeSocket(greets: false));
      final values = <RowEventResult<String, _Note>>[];
      final listening = watch().listen(values.add);

      // Act
      async.elapse(const Duration(seconds: 14));
      final beforeDeadline = named(values);
      async.elapse(const Duration(seconds: 3));

      // Assert
      expect(beforeDeadline, isEmpty);
      expect(named(values), ['WatchNoConnection', 'RowEventsMissed']);
      expect(sockets, hasLength(2));
      unawaited(listening.cancel());
      async.flushMicrotasks();
    });
  });

  test('makes the SDK connect again after a break that follows the close '
      'of its last subscription', () async {
    // Arrange: after closing its last subscription, the SDK does not
    // reconnect after the next break by itself.
    final server = await RealtimeServer.start();
    addTearDown(server.stop);
    final realtime = Realtime(server.client);
    addTearDown(realtime.disconnect);
    Stream<RowEventResult<String, _Note>> watchThere() => watchRows(
      realtime: realtime,
      channels: ['tablesdb.main.tables.notes.rows'],
      toId: (id) => id,
      fromMap: (map) => (id: map[r'$id'] as String),
    );
    final first = watchThere().listen((_) {});
    await until(() => server.subscribed.length == 1);
    await first.cancel();
    final values = <RowEventResult<String, _Note>>[];
    final listening = watchThere().listen(values.add);
    await until(() => server.subscribed.length == 2);

    // Act
    await server.drop();
    await until(() => values.length == 2);

    // Assert
    expect(named(values), ['WatchNoConnection', 'RowEventsMissed']);
    expect(server.sockets, hasLength(3));
    await listening.cancel();
  });

  test('a stream of a mock realtime takes a socket error for a lost '
      'connection', () {
    // Act
    final lost = [
      const SocketException('Connection reset by peer'),
      WebSocketChannelException('closed'),
      AppwriteException('SocketException: Connection refused'),
    ].map((error) => WatchException.fromError(error, StackTrace.empty));

    // Assert
    expect(lost, everyElement(isA<WatchNoConnection>()));
    expect(
      WatchException.fromError(
        AppwriteException('bad', 1008),
        StackTrace.empty,
      ),
      isA<WatchRejected>(),
    );
    expect(
      WatchException.fromError(StateError('bug'), StackTrace.empty),
      isA<WatchUnexpected>(),
    );
  });

  test('the SDK still has what the watching relies on', () {
    // Arrange
    final sdk = _sdkFile('src/realtime_mixin.dart');
    if (sdk == null) return markTestSkipped('the SDK is not resolved here');

    // Act
    final source = sdk.readAsStringSync();

    // Assert
    for (final part in [
      'late WebSocketFactory getWebSocket;',
      "case 'connected':",
      'jsonEncode({"type": "ping"})',
      '_websok?.closeCode != null',
      // The SDK stops reconnecting after a refusal, and once after the last
      // subscription is closed: the link nudges it only in the second case.
      '_reconnect = false;',
      '_websok?.closeCode == status.policyViolation',
    ]) {
      expect(source, contains(part));
    }
  });
}

/// A file of the `appwrite` package this test runs with, found through the
/// package configuration of the workspace.
File? _sdkFile(String path) {
  for (var dir = Directory.current; ; dir = dir.parent) {
    final config = File('${dir.path}/.dart_tool/package_config.json');
    if (config.existsSync()) {
      final packages =
          (jsonDecode(config.readAsStringSync()) as Map)['packages'] as List;
      for (final package in packages.cast<Map<String, dynamic>>()) {
        if (package['name'] != 'appwrite') continue;
        final root = config.uri.resolve(package['rootUri'] as String);
        final lib = Uri.directory(root.path).resolve(
          package['packageUri'] as String,
        );
        return File.fromUri(lib.resolve(path));
      }
      return null;
    }
    if (dir.parent.path == dir.path) return null;
  }
}
