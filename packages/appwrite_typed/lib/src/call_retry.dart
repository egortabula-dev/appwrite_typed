import 'dart:math';

import 'package:appwrite_typed/src/failures.dart';
import 'package:appwrite_typed/src/observer.dart';
import 'package:fpdart/fpdart.dart';

/// How a generated client repeats a read that failed for a passing reason:
/// the server could not be reached, or a gateway answered that it is away
/// for a while (502, 503, 504).
///
/// Only what applies nothing is repeated: reads, and the steps of a
/// transaction before its commit. A write whose answer was lost may have
/// gone through, and repeating it would do it twice.
final class RetryPolicy {
  /// Creates a [RetryPolicy].
  const RetryPolicy({
    this.attempts = 3,
    this.firstPause = const Duration(milliseconds: 500),
  }) : assert(attempts > 0, 'A call is made at least once');

  /// How many times a read is tried in all, the first time included.
  final int attempts;

  /// About how long to wait before the second try. Every next pause is
  /// twice as long, up to [longestPause].
  ///
  /// Each pause is longer or shorter than that by a random part of up to a
  /// half, so that many apps do not come back to a recovering server at the
  /// same moment.
  final Duration firstPause;

  /// What the pauses grow to, before the random part.
  static const longestPause = Duration(seconds: 10);

  /// The pause after the try number [attempt], counted from one. [random]
  /// is from 0 to 1.
  Duration pauseAfter(int attempt, {required double random}) {
    final grown = min(
      firstPause.inMicroseconds * pow(2.0, attempt - 1).toDouble(),
      longestPause.inMicroseconds.toDouble(),
    );
    return Duration(microseconds: (grown * (0.5 + random)).round());
  }

  /// Whether [failure] may be gone on the next try.
  static bool isPassing(Object failure) => switch (failure) {
    NoConnectionFailure() => true,
    ServerErrorFailure(statusCode: 502 || 503 || 504) => true,
    _ => false,
  };
}

final _random = Random();

/// Repeats a task that reads.
extension RetriedTask<L, R> on TaskEither<L, R> {
  /// The same task, run again as [policy] says while it fails for a passing
  /// reason. The last failure is the one it fails with. Without a policy it
  /// is the task itself.
  ///
  /// All the tries and the pauses fit in [within]: when the next pause would
  /// end after it, the failure is given at once.
  ///
  /// [observer] hears about every try of [call] but the first.
  TaskEither<L, R> retried(
    Option<RetryPolicy> policy,
    Option<ClientObserver> observer,
    ClientCall call, {
    Option<Duration> within = const Option.none(),
  }) => policy.match(
    () => this,
    (policy) => TaskEither(() async {
      final watch = Stopwatch()..start();
      for (var attempt = 1; ; attempt++) {
        final result = await run();
        if (attempt >= policy.attempts) return result;
        final Object failure;
        switch (result) {
          case Left(:final Object value) when RetryPolicy.isPassing(value):
            failure = value;
          case _:
            return result;
        }
        final pause = policy.pauseAfter(attempt, random: _random.nextDouble());
        final isLate = within.match(
          () => false,
          (limit) => watch.elapsed + pause >= limit,
        );
        if (isLate) return result;
        await Future<void>.delayed(pause);
        observer.match(
          () {},
          (observer) => safely(
            () => observer.onRetry(call, attempt + 1, failure),
          ),
        );
      }
    }),
  );
}
