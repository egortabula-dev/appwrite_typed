// Checks PresenceClient against a real Appwrite server: who sees a
// presence, what a write keeps, the presence of a connection, expiry, and
// the live roster.
//
// Skipped unless APPWRITE_API_KEY is set. The key creates two accounts and
// deletes them afterwards, and their presences with them.

import 'dart:async';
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

const _endpoint = 'https://appwrite.egortabula.dev/v1';

T _right<L, T>(Either<L, T> result) =>
    result.getOrElse((l) => fail('expected a success, got $l'));

L _left<L, T>(Either<L, T> result) =>
    result.swap().getOrElse((r) => fail('expected a failure, got $r'));

Future<(int, Object?)> _asServer(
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
    final text = await response.transform(utf8.decoder).join();
    return (response.statusCode, text.isEmpty ? null : jsonDecode(text));
  } finally {
    client.close();
  }
}

/// One user on one device.
final class _Device {
  _Device() : this._(Client().setEndpoint(_endpoint).setProject('testproject'));

  _Device._(this.client)
    : presence = PresenceClient(
        presences: Presences(client),
        account: Account(client),
        realtime: Realtime(client),
      );

  final Client client;
  PresenceClient presence;

  /// A client of the same session that remembers nothing: as after a
  /// restart of the app.
  void restart() => presence = PresenceClient(
    presences: Presences(client),
    account: Account(client),
    realtime: Realtime(client),
  );
}

/// The rosters a stream gives, to wait on.
final class _Rosters {
  _Rosters(Stream<PresenceRosterResult> stream) {
    _listening = stream.listen((result) {
      results.add(result);
      _changed.add(null);
    });
  }

  final results = <PresenceRosterResult>[];
  final _changed = StreamController<void>.broadcast();
  late final StreamSubscription<PresenceRosterResult> _listening;

  PresenceRoster? get last => results.reversed
      .map((result) => result.toNullable())
      .whereType<PresenceRoster>()
      .firstOrNull;

  /// Waits until the last roster is one [test] takes.
  Future<PresenceRoster> until(
    bool Function(PresenceRoster roster) test, {
    Duration within = const Duration(seconds: 10),
  }) async {
    final deadline = DateTime.now().add(within);
    while (true) {
      if (last case final roster? when test(roster)) return roster;
      final left = deadline.difference(DateTime.now());
      if (left.isNegative) fail('no such roster came; all: $results');
      await _changed.stream.first.timeout(left, onTimeout: () {});
    }
  }

  Future<void> close() async {
    await _listening.cancel();
    await _changed.close();
  }
}

void main() {
  final apiKey = Platform.environment['APPWRITE_API_KEY'];
  if (apiKey == null || apiKey.isEmpty) {
    test('live tests', () {}, skip: 'APPWRITE_API_KEY is not set');
    return;
  }

  _useRealServer();
  final run = DateTime.now().millisecondsSinceEpoch;
  const password = 'first-Passw0rd';
  final anna = 'anna-$run';
  final boris = 'boris-$run';
  final a = _Device();
  final b = _Device();

  setUpAll(() async {
    for (final (device, id) in [(a, anna), (b, boris)]) {
      final (status, _) = await _asServer(
        'POST',
        '/users',
        apiKey,
        body: {
          'userId': id,
          'email': 'test-$id@example.com',
          'password': password,
        },
      );
      expect(status, 201);
      await Account(device.client).createEmailPasswordSession(
        email: 'test-$id@example.com',
        password: password,
      );
    }
  });

  tearDownAll(() async {
    await a.presence.goOffline();
    await b.presence.goOffline();
    for (final id in [anna, boris]) {
      await _asServer('DELETE', '/users/$id', apiKey);
    }
  });

  bool shows(PresenceRoster roster, String status) =>
      roster.of(anna).map((presence) => presence.status) == Some(status);

  test('a guest sees no presence, and cannot show one', () async {
    final guest = _Device();

    expect(
      _left(await guest.presence.list().run()),
      isA<GetPresencesNotSignedIn>(),
    );
    expect(
      _left(
        await guest.presence
            .goOnline(
              status: 'online',
              visibleTo: PresenceAudience.signedInUsers,
            )
            .run(),
      ),
      isA<SetPresenceNotSignedIn>(),
    );
  });

  test('a presence for signed-in users is seen by them, and keeps who sees '
      'it and its metadata through a change', () async {
    final written = _right(
      await a.presence
          .set(
            status: 'online',
            visibleTo: PresenceAudience.signedInUsers,
            metadata: {'page': '/home', 'tabs': 2},
          )
          .run(),
    );
    _right(await a.presence.update(status: const Some('away')).run());

    final seen = _right(await b.presence.getOf(userId: anna).run());
    final listed = _right(
      await b.presence.list(where: [PresenceFields.userId.equal(anna)]).run(),
    );

    expect(written.userId, anna);
    expect(written.source, PresenceSource.rest);
    expect(
      written.expiresAt.difference(written.updatedAt).inMinutes,
      inInclusiveRange(14, 15),
    );
    expect(seen.map((presence) => presence.status), const Some('away'));
    expect(seen.toNullable()?.metadata, {'page': '/home', 'tabs': 2});
    expect(listed.items.map((presence) => presence.userId), [anna]);
  });

  test('the roster follows a presence, and drops it at once when only the '
      'user may see it', () async {
    final rosters = _Rosters(b.presence.watch());
    addTearDown(rosters.close);

    _right(
      await a.presence
          .set(status: 'reading', visibleTo: PresenceAudience.signedInUsers)
          .run(),
    );
    await rosters.until((roster) => shows(roster, 'reading'));
    _right(await a.presence.update(status: const Some('writing')).run());
    await rosters.until((roster) => shows(roster, 'writing'));
    _right(
      await a.presence
          .set(status: 'hidden', visibleTo: PresenceAudience.onlyMe)
          .run(),
    );
    await rosters.until((roster) => !roster.isOnline(anna));

    expect(rosters.results.whereType<Left<WatchException, Object>>(), isEmpty);
    expect(
      _right(await b.presence.getOf(userId: anna).run()),
      const Option<UserPresence>.none(),
    );
    expect(
      _right(await a.presence.getOf(userId: anna).run()).map(
        (presence) => presence.status,
      ),
      const Some('hidden'),
    );
  });

  test(
    'a presence leaves the roster when it expires, though the server says '
    'nothing',
    () async {
      final rosters = _Rosters(b.presence.watch());
      addTearDown(rosters.close);

      _right(
        await a.presence
            .set(
              status: 'brief',
              visibleTo: PresenceAudience.signedInUsers,
              lifetime: const Some(Duration(seconds: 5)),
            )
            .run(),
      );
      await rosters.until((roster) => shows(roster, 'brief'));
      final shown = DateTime.now();
      await rosters.until(
        (roster) => !roster.isOnline(anna),
        within: const Duration(seconds: 15),
      );

      expect(DateTime.now().difference(shown).inSeconds, lessThan(9));
      expect(
        _right(await b.presence.getOf(userId: anna).run()),
        const Option<UserPresence>.none(),
      );
    },
    timeout: const Timeout(Duration(minutes: 1)),
  );

  test('a presence of a connection lasts while it is open, and changes on '
      'it', () async {
    final rosters = _Rosters(b.presence.watch());
    addTearDown(rosters.close);

    _right(
      await a.presence
          .goOnline(status: 'live', visibleTo: PresenceAudience.signedInUsers)
          .run(),
    );
    final live = await rosters.until((roster) => shows(roster, 'live'));
    _right(await a.presence.update(status: const Some('busy')).run());
    final busy = await rosters.until((roster) => shows(roster, 'busy'));
    await a.presence.goOffline();
    final left = DateTime.now();
    await rosters.until((roster) => !roster.isOnline(anna));

    expect(
      live.of(anna).map((presence) => presence.source),
      const Some(PresenceSource.realtime),
    );
    // Over the connection nothing but the status changed.
    expect(busy.of(anna).toNullable()?.metadata, isEmpty);
    expect(DateTime.now().difference(left).inSeconds, lessThan(3));
  });

  test('a presence of a connection with no metadata reads in a list', () async {
    _right(
      await a.presence
          .goOnline(status: 'bare', visibleTo: PresenceAudience.signedInUsers)
          .run(),
    );
    addTearDown(a.presence.goOffline);

    final seen = _right(await b.presence.getOf(userId: anna).run());

    expect(seen.toNullable()?.status, 'bare');
    expect(seen.toNullable()?.metadata, isEmpty);
  });

  test('a status the server would refuse is not sent', () async {
    expect(
      _left(
        await a.presence
            .goOnline(status: '', visibleTo: PresenceAudience.signedInUsers)
            .run(),
      ),
      isA<SetPresenceRejected>(),
    );
    expect(
      _left(
        await a.presence
            .set(status: 'x' * 256, visibleTo: PresenceAudience.onlyMe)
            .run(),
      ),
      isA<SetPresenceRejected>(),
    );
    expect(
      _left(
        await a.presence
            .set(
              status: 'far',
              visibleTo: PresenceAudience.onlyMe,
              lifetime: const Some(Duration(days: 31)),
            )
            .run(),
      ),
      isA<SetPresenceRejected>(),
    );
  });

  test('a client that remembers nothing finds the presence of the user, and '
      'removes it', () async {
    _right(
      await a.presence
          .set(status: 'kept', visibleTo: PresenceAudience.signedInUsers)
          .run(),
    );
    a.restart();

    _right(await a.presence.update(status: const Some('found')).run());
    final found = _right(await b.presence.getOf(userId: anna).run());
    a.restart();
    _right(await a.presence.clear().run());
    _right(await a.presence.clear().run());
    final after = _right(await a.presence.getOf(userId: anna).run());
    final update = await a.presence.update(status: const Some('none')).run();

    expect(found.map((presence) => presence.status), const Some('found'));
    expect(after, const Option<UserPresence>.none());
    expect(_left(update), isA<UpdatePresenceNotSet>());
  });

  test('a presence written past the client is dropped by the next read of '
      'the roster', () async {
    final rosters = _Rosters(
      b.presence.watch(refreshEvery: const Some(Duration(seconds: 3))),
    );
    addTearDown(rosters.close);
    _right(
      await a.presence
          .set(status: 'ghost', visibleTo: PresenceAudience.signedInUsers)
          .run(),
    );
    await rosters.until((roster) => shows(roster, 'ghost'));

    // The trap: a write without permissions hides the presence from B, and
    // the server tells B nothing.
    await Presences(a.client).upsert(presenceId: ID.unique(), status: 'ghost');

    await rosters.until((roster) => !roster.isOnline(anna));
  });

  test('set right after goOnline keeps what it wrote: the server removes '
      'the presence of the connection first', () async {
    for (var i = 0; i < 5; i++) {
      _right(
        await a.presence
            .goOnline(status: 'live', visibleTo: PresenceAudience.signedInUsers)
            .run(),
      );
      _right(
        await a.presence
            .set(status: 'rest$i', visibleTo: PresenceAudience.signedInUsers)
            .run(),
      );
      // Long after the server would have removed it with the connection.
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      final seen = _right(await b.presence.getOf(userId: anna).run());

      expect(
        seen.map((presence) => '${presence.status} ${presence.source.name}'),
        Some('rest$i rest'),
      );
    }
    _right(await a.presence.clear().run());
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('goOffline made at once after goOnline leaves nothing', () async {
    final online = a.presence
        .goOnline(status: 'live', visibleTo: PresenceAudience.signedInUsers)
        .run();
    await a.presence.goOffline();
    _right(await online);
    await Future<void>.delayed(const Duration(seconds: 1));

    expect(_right(await b.presence.getOf(userId: anna).run()), isA<None>());
  });
}
