import 'package:appwrite_typed_core/src/executions.dart';

/// How a call of a function that was started without waiting has ended, as
/// far as the server keeps it: the status of the answer, never its body.
///
/// [F] are the refusals of the route: a generated client gives each `async`
/// route with `errors` a family of its own.
sealed class AsyncOutcome<F> {
  const AsyncOutcome();
}

/// The function has not finished: the execution waits for its turn or its
/// time, or runs.
final class AsyncPending<F> extends AsyncOutcome<F> {
  /// Creates an [AsyncPending].
  const AsyncPending(this.state);

  /// Where the execution is.
  final ExecutionState state;

  @override
  String toString() => 'AsyncPending(${state.name})';
}

/// The function answered with a status of success.
final class AsyncSucceeded<F> extends AsyncOutcome<F> {
  /// Creates an [AsyncSucceeded].
  const AsyncSucceeded();

  @override
  String toString() => 'AsyncSucceeded()';
}

/// The function refused, or did not finish.
final class AsyncFailed<F> extends AsyncOutcome<F> {
  /// Creates an [AsyncFailed].
  const AsyncFailed(this.failure);

  /// What the status of the answer stands for.
  final F failure;

  @override
  String toString() => 'AsyncFailed($failure)';
}

/// Whether [path], as an execution keeps it, is a path of the route
/// [pattern] of the spec: `/reports/a%2Fb?limit=1` of `/reports/$reportId`.
/// The last segment of the pattern may be one that can be left out, as
/// `$token?`.
bool isPathOfRoute(String path, String pattern) {
  List<String> segmentsOf(String path) => [
    for (final segment in path.split('/'))
      if (segment.isNotEmpty) segment,
  ];
  final given = segmentsOf(path.split('?').first);
  final expected = segmentsOf(pattern);
  final isShorter =
      given.length == expected.length - 1 && expected.last.endsWith('?');
  if (given.length != expected.length && !isShorter) return false;
  for (final (index, segment) in given.indexed) {
    if (expected[index].startsWith(r'$')) continue;
    if (expected[index] != segment) return false;
  }
  return true;
}
