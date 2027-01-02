import 'dart:async';

import 'package:appwrite_typed_core/src/mapping_failure.dart';
import 'package:appwrite_typed_core/src/partial_list.dart';
import 'package:appwrite_typed_core/src/query.dart';
import 'package:fpdart/fpdart.dart';

/// How many rows a walk over every page asks for at a time, unless told
/// otherwise.
const defaultPageSize = 100;

/// How many values one filter takes: Appwrite refuses a longer list.
const maxFilterValues = 500;

/// How many characters one filter takes when it is sent: Appwrite refuses a
/// longer one. Ids of 20 characters reach it at about 170 of them, before
/// [maxFilterValues].
const maxQueryLength = 4096;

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

/// Every row that has any of [values], read by as many requests as the
/// length of the list needs.
///
/// [filter] makes the filter of a part of the values, such as
/// `OrderFields.customerId.isIn`. The parts are as long as the server takes
/// in one filter, and the pages of each are read to the end: [fetch] gives
/// the pages of one filter. The requests go one after another.
///
/// The filter must match a row that matches any of its values: the answers
/// are put together. One that leaves values out, such as `isNotIn`, would
/// give every row.
///
/// A value given twice is asked for once, and a row found by two parts,
/// which [idOf] tells, is in the answer once. Rows come in the order of the
/// parts. Those that fail to decode are in [PartialList.failures]. The first
/// failure of [fetch] is the answer: what was read before it is dropped. An
/// empty list sends nothing and finds nothing.
TaskEither<E, PartialList<T>> rowsByValues<E, T, R, V>(
  Iterable<V> values, {
  required Filter<R> Function(List<V> values) filter,
  required PageFetch<E, T> Function(Filter<R> filter) fetch,
  required Object? Function(T row) idOf,
}) => TaskEither(() async {
  final rows = <Object?, T>{};
  final failures = <String, MappingFailure>{};
  for (final part in _filters(values.toSet().toList(), filter)) {
    await for (final page in pages(fetch(part))) {
      switch (page) {
        case Left(:final value):
          return Left(value);
        case Right(:final value):
          for (final row in value.items) {
            rows[idOf(row)] ??= row;
          }
          for (final failure in value.failures) {
            failures[failure.itemId] ??= failure;
          }
      }
    }
  }
  return Right(
    PartialList(
      items: [...rows.values],
      failures: [...failures.values],
      total: const Option.none(),
    ),
  );
});

/// The filters [filter] makes of [values], each of as many of them as the
/// server takes. A single value too long for it stays a filter: the server
/// says what is wrong.
Iterable<Filter<R>> _filters<R, V>(
  List<V> values,
  Filter<R> Function(List<V> values) filter,
) sync* {
  var start = 0;
  var size = maxFilterValues;
  while (start < values.length) {
    final end = start + size < values.length ? start + size : values.length;
    final made = filter(values.sublist(start, end));
    final length = made.toQuery().match(() => 0, (query) => query.length);
    if (length > maxQueryLength && end - start > 1) {
      size = (end - start + 1) ~/ 2;
      continue;
    }
    yield made;
    start = end;
  }
}
