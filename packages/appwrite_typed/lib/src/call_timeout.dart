import 'package:fpdart/fpdart.dart';

/// How long a call of a generated client waits for the server unless the
/// client is told otherwise.
const defaultCallTimeout = Duration(seconds: 30);

/// Puts a time limit on a task.
///
/// The SDK of Appwrite has none: a server that accepts the connection and
/// never answers keeps a request waiting for ever, and an address that does
/// not answer is given up on only by the operating system, after more than
/// a minute.
extension TimedTask<L, R> on TaskEither<L, R> {
  /// The same task, failing with what [onTimeout] makes when no result
  /// comes within [limit]. Without a limit it is the task itself.
  ///
  /// The limit ends the waiting, not the request: the SDK cannot cancel
  /// what it has sent. An answer that comes later is dropped.
  TaskEither<L, R> timedOut(Option<Duration> limit, L Function() onTimeout) =>
      limit.match(
        () => this,
        (limit) => TaskEither(
          // The future of a task may be typed narrower than its task, as
          // `Future<Right<L, R>>`; widened first, it takes a `Left`.
          () => run()
              .then<Either<L, R>>((result) => result)
              .timeout(limit, onTimeout: () => Left(onTimeout())),
        ),
      );
}
