import 'dart:async';

import 'package:appwrite_typed_core/src/mapping_failure.dart';
import 'package:appwrite_typed_core/src/partial_list.dart';
import 'package:fpdart/fpdart.dart';

/// How many rows a walk over every page asks for at a time, unless told
/// otherwise.
const defaultPageSize = 100;

/// Reads a page that starts after the row with the id [cursorAfter], or the
/// first page when it is `None`.
typedef PageFetch<E, T> =
    TaskEither<E, PartialList<T>> Function(Option<String> cursorAfter);

/// Every page [fetch] gives, one after another, by the cursor of the page
/// before.
///
/// The stream ends after a page that came shorter than its limit, after the
/// first failure, or after [maxPages] pages. A page is asked for only when
/// the listener is ready for it: pausing or cancelling the subscription
/// stops the requests.
///
/// Rows that fail to decode do not stop the walk: they stay in
/// [PartialList.failures] of their page.
///
/// It is not a snapshot: rows created or deleted while the walk goes on may
/// or may not be in it.
Stream<Either<E, PartialList<T>>> pages<E, T>(
  PageFetch<E, T> fetch, {
  Option<int> maxPages = const Option.none(),
}) async* {
  var cursor = const Option<String>.none();
  for (var read = 0; maxPages.match(() => true, (max) => read < max); read++) {
    final page = await fetch(cursor).run();
    yield page;
    final next = page.toOption().flatMap((value) => value.nextRowId);
    if (next.isNone()) return;
    cursor = next;
  }
}

/// Every row [fetch] gives over all its pages, or a failure: the list is
/// whole or there is none.
///
/// The first row that fails to decode ends the walk with what [onMalformed]
/// makes of it, and so does the first failure of [fetch].
///
/// There is no ceiling: the walk goes on until a page comes shorter than
/// its limit. It suits tables known to be small; read a large one by pages.
TaskEither<E, List<T>> everyRow<E, T>(
  PageFetch<E, T> fetch, {
  required E Function(MappingFailure failure) onMalformed,
}) => TaskEither(() async {
  final rows = <T>[];
  await for (final page in pages(fetch)) {
    switch (page) {
      case Left(:final value):
        return Left(value);
      case Right(value: PartialList(failures: [final first, ...])):
        return Left(onMalformed(first));
      case Right(:final value):
        rows.addAll(value.items);
    }
  }
  return Right(rows);
});
