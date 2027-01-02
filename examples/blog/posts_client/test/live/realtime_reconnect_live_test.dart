// Checks what the realtime streams say when the connection breaks, against a
// real Appwrite server.
//
// The sockets are opened by a factory of the test, as the SDK lets an app do:
// it keeps the network socket under each one, to break it the way a lost
// network does, or to stop passing on what the server sends, the way a
// connection that died without closing behaves.
//
// The streams are listened to as a guest; the rows are written with the key.
// Skipped unless APPWRITE_API_KEY is set. Creates posts of its own and
// deletes them afterwards.

// The socket classes come with the SDK; the generated package does not name
// them as its own dependencies.
// ignore_for_file: depend_on_referenced_packages

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/realtime_io.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:posts_client/posts_client.dart';
import 'package:stream_channel/stream_channel.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

const _endpoint = 'https://appwrite.egortabula.dev/v1';

void _useRealServer() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => Directory.systemTemp.createTempSync('appwrite').path,
      );
}

T _right<L, T>(Either<L, T> result) =>
    result.getOrElse((l) => fail('expected a success, got $l'));

typedef _Event = RowEventResult<PostId, PostEventDocument>;

/// A socket of the SDK whose network socket the test holds.
class _Wire with StreamChannelMixin<dynamic> implements WebSocketChannel {
  _Wire(this.raw, this._inner);

  final Socket raw;
  final WebSocketChannel _inner;

  /// While true, what the server sends is not passed on.
  bool isDeaf = false;

  @override
  late final Stream<dynamic> stream = _inner.stream.where((_) => !isDeaf);

  @override
  WebSocketSink get sink => _inner.sink;

  @override
  int? get closeCode => _inner.closeCode;

  @override
  String? get closeReason => _inner.closeReason;

  @override
  String? get protocol => _inner.protocol;

  @override
  Future<void> get ready => _inner.ready;
}

/// Opens the sockets of a [Realtime] the way the SDK does for a guest, and
/// keeps them.
class _Wires {
  final all = <_Wire>[];

  /// While true, there is no network: no socket opens.
  bool isDown = false;

  Future<WebSocketChannel> open(Uri uri) async {
    if (isDown) throw const SocketException('The network is down');
    final http = HttpClient();
    final random = Random();
    final request = await http.getUrl(uri.replace(scheme: 'https'));
    request.headers
      ..set(HttpHeaders.connectionHeader, 'Upgrade')
      ..set(HttpHeaders.upgradeHeader, 'websocket')
      ..set(
        'Sec-WebSocket-Key',
        base64.encode(List.generate(16, (_) => random.nextInt(255))),
      )
      ..set('Sec-WebSocket-Version', '13');
    final response = await request.close();
    final raw = await response.detachSocket();
    final wire = _Wire(
      raw,
      IOWebSocketChannel(WebSocket.fromUpgradedSocket(raw, serverSide: false)),
    );
    all.add(wire);
    return wire;
  }
}

/// Listens to a stream of events and keeps what arrives, as short names.
/// Rows that are not of this test are left out: other live tests may write
/// posts at the same time.
class _Listener {
  _Listener(Stream<_Event> stream) {
    _subscription = stream.listen(results.add);
  }

  final results = <_Event>[];
  late final StreamSubscription<_Event> _subscription;

  List<String> get names => [
    for (final result in results)
      if (_isOwn(result))
        result.match(
          (failure) => '${failure.runtimeType}',
          (event) => switch (event) {
            RowCreated(:final row) => 'created ${row.id.value}',
            RowUpdated(:final row) => 'updated ${row.id.value}',
            RowUpserted(:final row) => 'upserted ${row.id.value}',
            RowDeleted(:final id) => 'deleted ${id.value}',
            RowEventsMissed() => 'missed',
          },
        ),
  ];

  static bool _isOwn(_Event result) => result.match(
    (_) => true,
    (event) => switch (event) {
      RowCreated(:final row) ||
      RowUpdated(:final row) ||
      RowUpserted(:final row) => row.id.value.startsWith('rc-'),
      RowDeleted(:final id) => id.value.startsWith('rc-'),
      RowEventsMissed() => true,
    },
  );

  Future<void> cancel() => _subscription.cancel();
}

/// Waits for [done], up to [seconds].
Future<void> _until(bool Function() done, {int seconds = 15}) async {
  for (var i = 0; i < seconds * 10 && !done(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }
  expect(done(), isTrue, reason: 'it did not happen in $seconds seconds');
}

Future<void> _settle() => Future<void>.delayed(const Duration(seconds: 2));

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }

  _useRealServer();
  Client client() => Client().setEndpoint(_endpoint).setProject('testproject');
  final tablesDB = TablesDB(client().addHeader('X-Appwrite-Key', apiKey));
  final writer = PostsClient(
    tablesDB: tablesDB,
    realtime: Realtime(client()),
  );

  final run = DateTime.now().millisecondsSinceEpoch;
  var counter = 0;
  final created = <PostId>[];
  Future<PostId> create() async {
    final id = PostId('rc-$run-${counter++}');
    created.add(id);
    _right(
      await writer
          .createPost(
            payload: const PostCreatePayload(
              title: 'Reconnect',
              views: 1,
              likes: 0,
              type: PostType.text,
            ),
            postId: Option.of(id),
          )
          .run(),
    );
    return id;
  }

  late Realtime realtime;
  late _Wires wires;
  late PostsClient posts;

  setUp(() {
    realtime = Realtime(client());
    wires = _Wires();
    (realtime as RealtimeIO).getWebSocket = wires.open;
    posts = PostsClient(
      tablesDB: tablesDB,
      realtime: realtime,
    );
  });

  tearDown(() => realtime.disconnect());

  tearDownAll(() async {
    for (final id in created) {
      await writer.deletePost(postId: id).run();
    }
  });

  test(
    'a broken network gives a lost connection, then missed events once '
    'the subscription is back; what happened between is read again',
    () async {
      // Arrange
      final listener = _Listener(posts.watchPosts());
      await _settle();
      final before = await create();
      await _until(() => listener.names.contains('created ${before.value}'));

      // Act
      wires.all.last.raw.destroy();
      await _until(() => listener.names.contains('WatchNoConnection'));
      final between = await create();
      await _until(() => listener.names.contains('missed'));
      final after = await create();
      await _until(() => listener.names.contains('created ${after.value}'));

      // Assert
      expect(listener.names, [
        'created ${before.value}',
        'WatchNoConnection',
        'missed',
        'created ${after.value}',
      ]);
      expect(wires.all, hasLength(2));
      // The row of the gap was not sent, but reading after the signal has it.
      _right(await posts.getPost(postId: between).run());
      await listener.cancel();
    },
  );

  test('every listener on one connection is told, the one of a single row '
      'too', () async {
    // Arrange
    final id = await create();
    final listeners = [
      _Listener(posts.watchPosts()),
      _Listener(posts.watchPosts()),
      _Listener(posts.watchPost(postId: id)),
    ];
    await _settle();

    // Act
    wires.all.last.raw.destroy();
    for (final listener in listeners) {
      await _until(() => listener.names.contains('missed'));
    }

    // Assert
    for (final listener in listeners) {
      expect(listener.names, ['WatchNoConnection', 'missed']);
      await listener.cancel();
    }
  });

  test('a connection that died without closing is noticed and made '
      'again', () async {
    // Arrange
    final listener = _Listener(posts.watchPosts());
    await _settle();

    // Act: the SDK pings every 20 seconds; the answer is due in 15.
    wires.all.last.isDeaf = true;
    await _until(() => listener.names.contains('missed'), seconds: 45);
    final after = await create();
    await _until(() => listener.names.contains('created ${after.value}'));

    // Assert
    expect(listener.names, [
      'WatchNoConnection',
      'missed',
      'created ${after.value}',
    ]);
    expect(wires.all, hasLength(2));
    await listener.cancel();
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('a stream opened after the last one was closed still comes back '
      'after a break', () async {
    // Arrange
    final first = _Listener(posts.watchPosts());
    await _settle();
    await first.cancel();
    await _settle();
    final listener = _Listener(posts.watchPosts());
    await _settle();

    // Act
    wires.all.last.raw.destroy();
    await _until(() => listener.names.contains('missed'), seconds: 30);
    final after = await create();
    await _until(() => listener.names.contains('created ${after.value}'));

    // Assert
    expect(listener.names, [
      'WatchNoConnection',
      'missed',
      'created ${after.value}',
    ]);
    await listener.cancel();
  });

  for (final (how, isDeaf) in [('broken', false), ('silent', true)]) {
    test('a live list keeps its rows over a $how connection, and then shows '
        'what was created, changed and deleted without it', () async {
      // Arrange
      final changed = await create();
      final deleted = await create();
      final states = <LiveRowsState<PostDocument>>[];
      final listening = posts
          .livePosts(orderBy: [PostFields.createdAt.desc], limit: 5)
          .states
          .listen(states.add);
      List<PostId> ids() => [for (final row in states.last.rows) row.id];
      await _until(() => states.isNotEmpty && states.last.isLoaded);
      await _settle();
      expect(ids().take(2), [deleted, changed]);
      final before = ids();

      // Act
      wires.isDown = true;
      isDeaf ? wires.all.last.isDeaf = true : wires.all.last.raw.destroy();
      final missed = await create();
      _right(
        await writer
            .updatePost(
              postId: changed,
              payload: const PostUpdatePayload(title: Some('Changed')),
            )
            .run(),
      );
      _right(await writer.deletePost(postId: deleted).run());
      await _until(() => states.last.isOffline, seconds: 45);

      // Assert
      expect(ids(), before);
      expect(states.last.isLoaded, isTrue);

      wires.isDown = false;
      await _until(() => !states.last.isOffline, seconds: 90);
      expect(states.last.problem, const Option<WatchException>.none());
      expect(ids().take(2), [missed, changed]);
      expect(ids(), isNot(contains(deleted)));
      expect(states.last.rows[1].title, 'Changed');
      // And it follows the events of the new connection.
      final after = await create();
      await _until(() => ids().first == after);
      await listening.cancel();
    }, timeout: const Timeout(Duration(minutes: 3)));
  }
}
