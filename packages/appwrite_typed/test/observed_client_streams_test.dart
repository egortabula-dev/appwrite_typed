// What a ClientObserver hears from the types of the client: row events,
// the problems of a watch and the account. The rest of the observer is
// tested in appwrite_typed_core.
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
  void onListen(ClientCall call) => events.add('listen ${call.name}');

  @override
  void onStreamFailure(ClientCall call, Object failure) =>
      events.add('stream failure ${call.name} $failure');

  @override
  void onUnknownValue(ClientCall call, UnknownEnumValue unknown) =>
      events.add('unknown $unknown');

  @override
  void onClose(ClientCall call, Duration lasted) =>
      events.add('close ${call.name}');
}

const _call = ClientCall(
  client: 'PostsClient',
  method: 'getPost',
  targetKind: CallTargetKind.table,
  target: 'posts',
);

void main() {
  test('a stream of nothing but problems reports each of them', () async {
    // Arrange
    final recorder = _Recorder();
    const problem = WatchRejected(Option.none());

    // Act
    final events = await Stream<WatchException>.value(
      problem,
    ).observed(Some(recorder), _call).toList();

    // Assert
    expect(events, [problem]);
    expect(recorder.events, [
      'listen PostsClient.getPost',
      'stream failure PostsClient.getPost $problem',
      'close PostsClient.getPost',
    ]);
  });

  test('a stream of row events reports the rows they carry', () async {
    // Arrange
    final recorder = _Recorder();

    // Act
    await Stream<RowEventResult<String, _Row>>.fromIterable([
      const Right(RowCreated(_Row(['?a']))),
      const Right(RowUpdated(_Row(['?b']))),
      const Right(RowUpserted(_Row(['?c']))),
      const Right(RowDeleted('p1')),
    ]).observed(Some(recorder), _call).drain<void>();

    // Assert
    expect(recorder.events.where((event) => event.startsWith('unknown')), [
      'unknown posts.type = a',
      'unknown posts.type = b',
      'unknown posts.type = c',
    ]);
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
      // Arrange
      final recorder = _Recorder();

      // Act
      await TaskEither<String, Object?>.right(
        Some(account(const _Row(['?sepia']))),
      ).observed(Some(recorder), _call).run();

      // Assert
      expect(account(const _Row(['?sepia'])).unknownValues, const [
        UnknownEnumValue(
          source: 'posts.type',
          raw: 'sepia',
          origin: EnumOrigin.column,
        ),
      ]);
      expect(recorder.events, ['unknown posts.type = sepia']);
    });

    test('gives nothing for preferences without enums, nor for the labels '
        'the spec does not list', () {
      expect(account(unit).unknownValues, isEmpty);
    });
  });
}
