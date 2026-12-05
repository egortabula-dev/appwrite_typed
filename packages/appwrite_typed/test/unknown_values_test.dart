import 'dart:async';
import 'dart:typed_data';

import 'package:appwrite_typed/appwrite_typed.dart';
import 'package:fpdart/fpdart.dart';
import 'package:test/test.dart';

/// A row whose enum columns hold [values], of which those starting with
/// `?` are unknown.
final class _Row implements ReportsUnknownValues {
  const _Row([this.values = const []]);

  final List<String> values;

  @override
  Iterable<UnknownEnumValue> get unknownValues => [
    for (final value in values)
      if (value.startsWith('?'))
        UnknownEnumValue(
          source: 'posts.type',
          raw: value.substring(1),
          origin: EnumOrigin.column,
        ),
  ];
}

final class _Recorder extends ClientObserver {
  final events = <String>[];

  @override
  void onSuccess(ClientCall call, Duration took) => events.add('success');

  @override
  void onPartial(ClientCall call, List<MappingFailure> failures) =>
      events.add('partial');

  @override
  void onStreamFailure(ClientCall call, Object failure) =>
      events.add('stream failure $failure');

  @override
  void onUnknownValue(ClientCall call, UnknownEnumValue unknown) =>
      events.add('unknown $unknown');
}

final class _Throwing extends _Recorder {
  @override
  void onUnknownValue(ClientCall call, UnknownEnumValue unknown) {
    super.onUnknownValue(call, unknown);
    throw StateError('observer');
  }
}

const _call = ClientCall(
  client: 'PostsClient',
  method: 'getPosts',
  targetKind: CallTargetKind.table,
  target: 'posts',
);

PartialList<_Row> _page(List<_Row> rows, {bool partly = false}) => PartialList(
  items: rows,
  failures: [
    if (partly)
      const MappingFailure(
        itemId: 'x',
        error: 'bad',
        stackTrace: StackTrace.empty,
      ),
  ],
  total: const Option.none(),
);

Future<List<String>> _told(Object? result) async {
  final recorder = _Recorder();
  await TaskEither<String, Object?>.right(
    result,
  ).observed(Some(recorder), _call).run();
  return recorder.events.where((event) => event != 'success').toList();
}

void main() {
  group('a task', () {
    test('reports the unknown values of the model it read', () async {
      expect(await _told(const _Row(['?audio', 'text'])), [
        'unknown posts.type = audio',
      ]);
    });

    test('reports them in Some, and nothing in None', () async {
      expect(await _told(const Some(_Row(['?audio']))), [
        'unknown posts.type = audio',
      ]);
      expect(await _told(const Option<_Row>.none()), isEmpty);
    });

    test('reports a value once, however many rows hold it', () async {
      final rows = [
        for (var i = 0; i < 100; i++) const _Row(['?audio']),
      ];

      expect(await _told(rows), ['unknown posts.type = audio']);
      expect(await _told(_page(rows)), ['unknown posts.type = audio']);
    });

    test('reports each different value, and the same value of two '
        'sources', () async {
      final result = await _told([
        const _Row(['?audio', '?video']),
        const _Row(['?audio']),
      ]);
      final recorder = _Recorder();
      final task = TaskEither<String, List<ReportsUnknownValues>>.right([
        const _Row(['?audio']),
        _Other(),
      ]).observed(Some(recorder), _call);
      await task.run();

      expect(result, [
        'unknown posts.type = audio',
        'unknown posts.type = video',
      ]);
      expect(recorder.events, [
        'success',
        'unknown posts.type = audio',
        'unknown users.type = audio',
      ]);
    });

    test('comes after the success and the rows not decoded', () async {
      final recorder = _Recorder();

      await TaskEither<String, PartialList<_Row>>.right(
        _page([
          const _Row(['?audio']),
        ], partly: true),
      ).observed(Some(recorder), _call).run();

      expect(recorder.events, [
        'success',
        'partial',
        'unknown posts.type = audio',
      ]);
    });

    test('reports again when it is run again', () async {
      final recorder = _Recorder();
      final task = TaskEither<String, _Row>.right(
        const _Row(['?audio']),
      ).observed(Some(recorder), _call);

      await task.run();
      await task.run();

      expect(
        recorder.events.where((event) => event.startsWith('unknown')),
        hasLength(2),
      );
    });

    test('reports nothing for a failure or for what holds no enum', () async {
      final recorder = _Recorder();
      await TaskEither<String, _Row>.left(
        'no',
      ).observed(Some(recorder), _call).run();

      expect(recorder.events, isEmpty);
      expect(await _told(Uint8List(3)), isEmpty);
      expect(await _told(['?audio']), isEmpty);
      expect(await _told(unit), isEmpty);
      expect(await _told(null), isEmpty);
    });

    test('reports a hundred different values nobody checked at most, and '
        'every value of a column', () async {
      final garbage = [for (var i = 0; i < 150; i++) _Unchecked('v$i')];
      final columns = [
        for (var i = 0; i < 150; i++) _Row(['?v$i']),
      ];

      final told = await _told([...garbage, ...columns]);

      expect(told.where((e) => e.contains('not shown')), hasLength(100));
      expect(told.where((e) => e.contains('posts.type =')), hasLength(150));
    });

    test('does not let a model that throws break the call', () async {
      final recorder = _Recorder();

      final result = await TaskEither<String, _Broken>.right(
        _Broken(),
      ).observed(Some(recorder), _call).run();

      expect(result.isRight(), isTrue);
      expect(recorder.events, ['success']);
    });

    test('is not broken by an observer that throws, which still hears of '
        'every value', () async {
      final recorder = _Throwing();

      final result = await TaskEither<String, _Row>.right(
        const _Row(['?audio', '?video']),
      ).observed(Some(recorder), _call).run();

      expect(result.isRight(), isTrue);
      expect(recorder.events, [
        'success',
        'unknown posts.type = audio',
        'unknown posts.type = video',
      ]);
    });
  });

  group('a stream', () {
    test('of pages reports a value once in a subscription, and again in '
        'the next one', () async {
      final recorder = _Recorder();
      final stream = Stream<Either<String, PartialList<_Row>>>.fromIterable([
        Right(
          _page([
            const _Row(['?audio']),
          ]),
        ),
        Right(
          _page([
            const _Row(['?audio', '?video']),
          ]),
        ),
        const Left('broken'),
      ]).observed(Some(recorder), _call);

      await stream.drain<void>();
      final first = [...recorder.events];
      recorder.events.clear();
      await stream.drain<void>();

      expect(first, [
        'unknown posts.type = audio',
        'unknown posts.type = video',
        'stream failure broken',
      ]);
      expect(recorder.events, first);
    });

    test('of row events reports the rows they carry', () async {
      final recorder = _Recorder();

      await Stream<RowEventResult<String, _Row>>.fromIterable([
        const Right(RowCreated(_Row(['?a']))),
        const Right(RowUpdated(_Row(['?b']))),
        const Right(RowUpserted(_Row(['?c']))),
        const Right(RowDeleted('p1')),
      ]).observed(Some(recorder), _call).drain<void>();

      expect(recorder.events, [
        'unknown posts.type = a',
        'unknown posts.type = b',
        'unknown posts.type = c',
      ]);
    });

    test('of plain values reports them too', () async {
      final recorder = _Recorder();

      await Stream.value(
        const _Row(['?audio']),
      ).observed(Some(recorder), _call).drain<void>();

      expect(recorder.events, ['unknown posts.type = audio']);
    });
  });

  group('an account', () {
    AuthAccount<String, P, String> account<P>(P prefs) => AuthAccount(
      id: 'u1',
      name: const Option.none(),
      email: const Option.none(),
      phone: const Option.none(),
      isEmailVerified: false,
      isPhoneVerified: false,
      hasMfa: false,
      isActive: true,
      labels: const {},
      unknownLabels: const {'betaTester'},
      prefs: prefs,
      targets: const [],
      registeredAt: DateTime(2026),
    );

    test('gives the unknown values of its preferences', () async {
      expect(account(const _Row(['?sepia'])).unknownValues, const [
        UnknownEnumValue(
          source: 'posts.type',
          raw: 'sepia',
          origin: EnumOrigin.column,
        ),
      ]);
      expect(await _told(Some(account(const _Row(['?sepia'])))), [
        'unknown posts.type = sepia',
      ]);
    });

    test('gives nothing for preferences without enums, nor for the labels '
        'the spec does not list', () {
      expect(account(unit).unknownValues, isEmpty);
    });
  });

  group('UnknownEnumValue', () {
    test('is equal by source, value and origin', () {
      const value = UnknownEnumValue(
        source: 'posts.type',
        raw: 'audio',
        origin: EnumOrigin.column,
      );

      expect(
        value,
        const UnknownEnumValue(
          source: 'posts.type',
          raw: 'audio',
          origin: EnumOrigin.column,
        ),
      );
      expect(
        value,
        isNot(
          const UnknownEnumValue(
            source: 'posts.type',
            raw: 'audio',
            origin: EnumOrigin.struct,
          ),
        ),
      );
    });

    test('shows only a value the server checked', () {
      const column = UnknownEnumValue(
        source: 'posts.type',
        raw: 'audio',
        origin: EnumOrigin.column,
      );
      const pref = UnknownEnumValue(
        source: 'account.prefs.theme',
        raw: 'ann@example.com',
        origin: EnumOrigin.preference,
      );
      final lines = <String>[];
      const hidden =
          '? PostsClient.getPosts(table posts) unknown value: '
          'account.prefs.theme (value not shown)';

      LineObserver(lines.add)
        ..onUnknownValue(_call, column)
        ..onUnknownValue(_call, pref);

      expect(column.isSchemaValue, isTrue);
      expect(pref.isSchemaValue, isFalse);
      expect(lines, [
        '? PostsClient.getPosts(table posts) unknown value: posts.type = audio',
        hidden,
      ]);
    });
  });
}

final class _Other implements ReportsUnknownValues {
  @override
  Iterable<UnknownEnumValue> get unknownValues => const [
    UnknownEnumValue(
      source: 'users.type',
      raw: 'audio',
      origin: EnumOrigin.column,
    ),
  ];
}

final class _Unchecked implements ReportsUnknownValues {
  _Unchecked(this.raw);

  final String raw;

  @override
  Iterable<UnknownEnumValue> get unknownValues => [
    UnknownEnumValue(
      source: 'Contact.kind',
      raw: raw,
      origin: EnumOrigin.struct,
    ),
  ];
}

final class _Broken implements ReportsUnknownValues {
  @override
  Iterable<UnknownEnumValue> get unknownValues => throw StateError('broken');
}
