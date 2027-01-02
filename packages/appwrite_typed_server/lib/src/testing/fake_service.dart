import 'dart:convert';

import 'package:dart_appwrite/dart_appwrite.dart';

/// A call a [FakeService] got.
final class FakeCall {
  /// A call of [method] with [arguments].
  const FakeCall(this.method, this.arguments);

  /// The name of the method of the SDK: `getRow`.
  final String method;

  /// The named arguments that were given, by name, without the ones that are
  /// null.
  final Map<String, Object?> arguments;

  @override
  String toString() => '$method($arguments)';
}

/// What an SDK service in memory needs besides its methods: it keeps what it
/// was asked, fails when a test wants it to, and says plainly what it does
/// not imitate.
///
/// Mix it into a fake of any service, and write only the methods the test
/// needs:
///
/// ```dart
/// final class FakeUsers with FakeService implements Users {
///   @override
///   Future<User> get({required String userId}) async {
///     received('get', {'userId': userId});
///     throw appwriteError(404, 'user_not_found');
///   }
/// }
/// ```
base mixin FakeService {
  /// Every call, in order, the failed ones too.
  final List<FakeCall> calls = [];

  final List<_Failure> _failures = [];
  final Map<String, Future<Object?> Function(FakeCall call)> _stubs = {};

  /// Makes the next [times] calls throw [error] instead of answering: any
  /// call, or only the calls of [method].
  ///
  /// [appwriteError] makes an answer of the server, [noConnectionError] what
  /// the SDK throws without a network.
  void failWith(Object error, {String? method, int times = 1}) =>
      _failures.add(_Failure(error, method, times));

  /// Forgets the failures that have not happened yet.
  void clearFailures() => _failures.clear();

  /// Answers the calls of [method], one the fake does not imitate, with
  /// [answer]. Its future has to have the type the method of the SDK
  /// returns:
  ///
  /// ```dart
  /// tables.stub(
  ///   'createQuery',
  ///   (call) async => RowList(total: 1, rows: [...]),
  /// );
  /// ```
  void stub(String method, Future<Object?> Function(FakeCall call) answer) =>
      _stubs[method] = answer;

  /// Keeps the call and throws the failure a test asked for. Each method of
  /// a fake begins with it.
  void received(String method, Map<String, Object?> arguments) {
    calls.add(
      FakeCall(method, {
        for (final MapEntry(:key, :value) in arguments.entries) key: ?value,
      }),
    );
    for (final failure in _failures) {
      if (failure.method != null && failure.method != method) continue;
      if (--failure.times <= 0) _failures.remove(failure);
      throw failure.error;
    }
  }

  @override
  Object? noSuchMethod(Invocation invocation) {
    final method = RegExp(
      r'Symbol\("([^"]*)"\)',
    ).firstMatch('${invocation.memberName}')![1]!;
    final arguments = {
      for (final MapEntry(:key, :value) in invocation.namedArguments.entries)
        RegExp(r'Symbol\("([^"]*)"\)').firstMatch('$key')![1]!: value,
    };
    final answer = _stubs[method];
    if (answer == null) {
      throw UnsupportedError(
        '$runtimeType does not imitate `$method`. Answer it in the test: '
        "stub('$method', (call) async => ...).",
      );
    }
    received(method, arguments);
    return answer(calls.last);
  }
}

final class _Failure {
  _Failure(this.error, this.method, this.times);

  final Object error;
  final String? method;
  int times;
}

/// An error answer of the server: what the SDK throws for the status [code]
/// and the [type], such as `row_not_found`.
AppwriteException appwriteError(int code, String type, {String? message}) {
  final text = message ?? type;
  return AppwriteException(
    text,
    code,
    type,
    jsonEncode({'message': text, 'code': code, 'type': type}),
  );
}

/// What the SDK throws when the server cannot be reached.
AppwriteException noConnectionError() => AppwriteException(
  'ClientException with SocketException: Connection refused',
);
