import 'package:appwrite_typed_gen/src/emit/exceptions.dart';
import 'package:appwrite_typed_gen/src/emit/queries.dart';
import 'package:appwrite_typed_gen/src/ir.dart';
import 'package:appwrite_typed_gen/src/names.dart';

/// The methods of the client of [t] that give live lists: the one of any
/// rows, when the spec has `live`, and one for each of [queries].
///
/// [tableId] is the constant with the id of the table. With [hasFilter] the
/// table has a `where` of its own, which every list keeps to.
List<String> emitLive(
  TableIR t,
  String tableId,
  List<QueryIR> queries, {
  required bool hasFilter,
}) {
  final list = Operation.list.prefix(t);
  // The request is in each method and not in one they share: the repeats of
  // a read are reported under the name of the method.
  String rows({required String where, required String orderBy}) =>
      '''
liveRows<${t.rowType}, ${t.document}>(
        realtime: _realtime,
        channel: Channel.tablesdb(_databaseId).table($tableId).row(),
        select: _select,
        read: (queries) => TaskEither.tryCatch(
          () => _tablesDB.listRows(
            databaseId: _databaseId,
            tableId: $tableId,
            queries: queries,
            total: false,
          ),
          ${list}Exception.fromError,
        ).timedOut(_timeout, ${list}TimedOut.new),
        fromMap: ${t.document}.fromMap,
        decodesEvents: ${t.eventView == t.view},
        where: $where,
        orderBy: $orderBy,
        limit: limit,
        refreshEvery: refreshEvery,
      )''';

  const about =
      'The list subscribes to the table and reads it while its `states` have '
      'a listener, and every change of a row by anyone shows in them. What '
      'goes wrong is in the state, which keeps the rows known so far.\n\n'
      'It shows [limit] rows at first, and more with `showMore`. With '
      '[refreshEvery] it also reads the rows again that often: a row that '
      'the user may no longer read leaves the list only with a read.';
  return [
    if (t.isLive)
      '''
  ${docComment('The first ${t.nouns} matching every filter in [where], in the order [orderBy], as a list that follows the table by itself.\n\n$about', indent: 2)}
  LiveRows<${t.document}> live${t.plural}({
    List<ColumnFilter<${t.rowType}>> where = const [],
    List<Sort<${t.rowType}>> orderBy = const [],
    int limit = 25,
    Option<Duration> refreshEvery = const Option.none(),
  }) => ${rows(where: hasFilter ? '[..._where, ...where]' : 'where', orderBy: 'orderBy')};
''',
    for (final query in queries)
      '''
  ${docComment('${query.spec.doc.isEmpty ? 'The ${t.nouns} selected by `${query.spec.name}`, as a list that follows the table by itself.' : query.spec.doc}\n\n$about', indent: 2)}
  LiveRows<${t.document}> ${query.spec.name}({
    ${query.declarations.join('\n')}
    int limit = ${query.spec.limit ?? 25},
    Option<Duration> refreshEvery = const Option.none(),
  }) => ${rows(where: '[${hasFilter ? '..._where, ' : ''}${query.where.map((e) => '$e,').join()}]', orderBy: '[${query.orderBy.map((e) => '$e,').join()}]')};
''',
  ];
}
