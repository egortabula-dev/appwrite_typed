import 'package:appwrite_typed_gen/src/emit/aggregates.dart';
import 'package:appwrite_typed_gen/src/emit/exceptions.dart';
import 'package:appwrite_typed_gen/src/emit/live.dart';
import 'package:appwrite_typed_gen/src/emit/queries.dart';
import 'package:appwrite_typed_gen/src/ir.dart';
import 'package:appwrite_typed_gen/src/names.dart';
import 'package:appwrite_typed_gen/src/spec.dart';

/// `postPreview` for `PostPreviewDocument`: the stem of the names of what
/// the client keeps for a shape of its own.
String _stem(ViewIR view) =>
    camel(view.name.substring(0, view.name.length - 'Document'.length));

/// The `select` argument of a read of one row as [view], whose constant is
/// [select]: with the columns the client checks the `where` of the table on.
String _rowSelect(ViewIR view, String select, QueryIR? filter) {
  final missing = [
    if (view.hasChosenColumns)
      for (final key in filter?.columns ?? const <String>{})
        if (!key.startsWith(r'$') && !view.select.contains(key)) literal(key),
  ];
  return missing.isEmpty ? select : 'const [...$select, ${missing.join(', ')}]';
}

/// The step of a read of one row that refuses the one the client does not
/// show.
String _rowCheck(String failure, QueryIR? filter) => filter == null
    ? ''
    : '''
      .filterOrElse(
        (row) => _matchesWhere(row.toModelMap()),
        (_) => const ${failure}NotFound(),
      )''';

/// `[a]`, or `[a], [b] and [c]`.
String _names(Iterable<String> names) => switch (names.toList()) {
  [...final most, final last] when most.isNotEmpty =>
    '${most.map((name) => '[$name]').join(', ')} and [$last]',
  final one => '[${one.single}]',
};

String _namedQuery(
  QueryIR query,
  TableIR t,
  String list,
  String tableId,
  QueryIR? filter,
) => [
  for (final join in query.joins) join.declaration(t),
  _namedQueryMethod(query, t, list, tableId, filter),
].join('\n');

String _namedQueryMethod(
  QueryIR query,
  TableIR t,
  String list,
  String tableId,
  QueryIR? filter,
) {
  final view = t.viewOf(query.spec);
  if (query.spec.byId) return _rowQuery(query, t, view, tableId, filter);
  final where = query.where.isEmpty
      ? ''
      : 'where: [${query.where.map((e) => '$e,').join()}],';
  // The list method adds the `where` of the table by itself.
  final ownWhere = filter == null
      ? where
      : query.where.isEmpty
      ? 'where: _where,'
      : 'where: [..._where, ${query.where.map((e) => '$e,').join()}],';
  final orderBy = query.orderBy.isEmpty
      ? ''
      : 'orderBy: [${query.orderBy.map((e) => '$e,').join()}],';
  // A join goes into the queries of the read, which the list method does
  // not take: such a query asks the server itself, as a shape of its own.
  final isOwn = view != t.view || query.joins.isNotEmpty;
  final select = view != t.view ? '_${_stem(view)}Select' : '_select';
  final fields = query.joins.map((join) => '${join.field},').join();
  final joins = query.joins.isEmpty ? '' : '\njoins: [$fields],';
  final related = _related(query);
  // A shape of its own cannot go through the list method, which returns the
  // row model of the table: the query asks the server itself.
  String page({
    required String limit,
    String? cursorAfter,
    bool isPaged = false,
  }) => isOwn
      ? '''
      TaskEither.tryCatch(
        () => _tablesDB.listRows(
          databaseId: _databaseId,
          tableId: $tableId,
          queries: rowQueries<${t.rowType}, ${t.idType}>(
            select: $select,$joins
            $ownWhere
            $orderBy
            limit: ${int.tryParse(limit) == null ? '' : 'const '}Option.of($limit),
            ${isPaged ? 'offset: offset,' : ''}
            ${cursorAfter == null ? '' : 'cursorAfter: $cursorAfter,'}
            ${isPaged ? 'cursorBefore: cursorBefore,' : ''}
            $related
          ),
          total: ${isPaged ? 'countTotal' : 'false'},
          ${isPaged ? 'ttl: cacheFor.map((duration) => duration.inSeconds).toNullable(),' : ''}
        ),
        Get${t.plural}Exception.fromError,
      ).map(
        (rowList) => rowList.rows
            .map(_to${view.name})
            .toPartialList(
              total: ${isPaged ? 'countTotal ? Option.of(rowList.total) : const Option.none()' : 'const Option.none()'},
              ids: [for (final row in rowList.rows) row.\$id],
              limit: $limit,
            ),
      )'''
      : '''
      $list(
        ${[
          where,
          orderBy,
          'limit: $limit,',
          if (isPaged) 'offset: offset,',
          if (cursorAfter != null) 'cursorAfter: $cursorAfter,',
          if (isPaged) ...[
            'cursorBefore: cursorBefore,',
            'countTotal: countTotal,',
            'cacheFor: cacheFor,',
          ] else 'countTotal: false,',
        ].where((line) => line.isNotEmpty).join('\n')}
      )''';
  if (query.spec.isUnique) {
    final doc = query.spec.doc.isEmpty
        ? 'Reads the ${t.noun} with ${_names(query.parameters.keys)}.'
        : query.spec.doc;
    return '''
  ${docComment('$doc\n\nA unique index lets in one such row at most. `None` is no row, or one that is not readable${filter == null ? '' : ' or does not match the `where` of the table in the spec'}. A row that does not decode fails the call with [Get${t.plural}MalformedRow].', indent: 2)}
  TaskEither<Get${t.plural}Exception, Option<${view.name}>>
  ${query.spec.name}({${query.declarations.join('\n')}}) => onlyRow(
    ${page(limit: '1')},
    onMalformed: Get${t.plural}MalformedRow.new,
  );
''';
  }
  if (query.spec.pageSize case final pageSize?) {
    final doc = query.spec.doc.isEmpty
        ? 'Reads every one of the ${t.nouns} selected by '
              '`${query.spec.name}`.'
        : query.spec.doc;
    final parameters = query.declarations.isEmpty
        ? ''
        : '{${query.declarations.join('\n')}}';
    return '''
  ${docComment('$doc\n\nReads page after page, $pageSize rows at a time, until there are no more, and gives one list: it is whole or the call fails. A row that does not decode fails it with [Get${t.plural}MalformedRow]. The time limit of the client is that of each page.', indent: 2)}
  TaskEither<Get${t.plural}Exception, List<${view.name}>>
  ${query.spec.name}($parameters) => everyRow(
    (cursor) => ${page(limit: '$pageSize', cursorAfter: 'cursor.map(${t.idType}.new)')}
        .timedOut(_timeout, Get${t.plural}TimedOut.new),
    onMalformed: Get${t.plural}MalformedRow.new,
  );
''';
  }
  final doc = query.spec.doc.isEmpty
      ? 'Reads a page of ${t.nouns} selected by `${query.spec.name}`.'
      : query.spec.doc;
  return '''
  ${docComment(doc, indent: 2)}
  TaskEither<Get${t.plural}Exception, PartialList<${view.name}>>
  ${query.spec.name}({
    ${query.declarations.join('\n')}
    int limit = ${query.spec.limit ?? 25},
    Option<int> offset = const Option.none(),
    Option<${t.idType}> cursorAfter = const Option.none(),
    Option<${t.idType}> cursorBefore = const Option.none(),
    bool countTotal = true,
    Option<Duration> cacheFor = const Option.none(),
  }) => ${page(limit: 'limit', cursorAfter: 'cursorAfter', isPaged: true)};
''';
}

/// The `related` argument of `rowQueries` for [query], or nothing.
String _related(QueryIR query) => query.related.isEmpty
    ? ''
    : 'related: [${query.related.map((e) => '$e,').join()}],';

/// A named stream: the stream of all the rows of the table, narrowed by the
/// filters of the spec.
String _stream(QueryIR stream, TableIR t, ViewIR events) {
  final doc = stream.spec.doc.isEmpty
      ? 'Watches the ${t.nouns} selected by `${stream.spec.name}`.'
      : stream.spec.doc;
  final parameters = stream.declarations.isEmpty
      ? ''
      : '{${stream.declarations.join('\n')}}';
  return '''
  ${docComment('$doc\n\nThe server checks the filters before it sends an event: a row that stops matching after a change sends none. Otherwise it is [watch${t.plural}].', indent: 2)}
  Stream<RowEventResult<${t.idType}, ${events.name}>> ${stream.spec.name}($parameters) =>
      _watch${t.plural}(where: [${stream.where.map((e) => '$e,').join()}]);
''';
}

/// A named query that reads one row by its id in a shape of its own.
String _rowQuery(
  QueryIR query,
  TableIR t,
  ViewIR view,
  String tableId,
  QueryIR? filter,
) {
  final id = '${camel(t.model)}Id';
  final get = Operation.get.prefix(t);
  final doc = query.spec.doc.isEmpty
      ? 'Reads the ${t.noun} with [$id] as ${article(view.name)} '
            '[${view.name}].'
      : query.spec.doc;
  if (query.related.isNotEmpty) {
    // The server narrows related rows in lists only: the row is looked for
    // in one.
    final where = [
      if (filter != null) '..._where,',
      '${t.fields}.id.equal($id),',
    ];
    return '''
  ${docComment('$doc\n\nThe row is read through a list: `getRow` does not narrow related rows as the spec says.', indent: 2)}
  TaskEither<${get}Exception, ${view.name}> ${query.spec.name}({
    required ${t.idType} $id,
    ${query.declarations.join('\n')}
  }) =>
      TaskEither.tryCatch(
        () => _tablesDB.listRows(
          databaseId: _databaseId,
          tableId: $tableId,
          queries: rowQueries<${t.rowType}, ${t.idType}>(
            select: _${_stem(view)}Select,
            where: [${where.join()}],
            limit: const Option.of(1),
            ${_related(query)}
          ),
          total: false,
        ),
        ${get}Exception.fromError,
      ).flatMap(
        (rowList) => switch (rowList.rows) {
          [final row, ...] => TaskEither<${get}Exception, ${view.name}>.fromEither(
            _to${view.name}(row).mapLeft(${get}MalformedRow.new),
          ),
          _ => TaskEither<${get}Exception, ${view.name}>.left(
            const ${get}NotFound(),
          ),
        },
      );
''';
  }
  return '''
  ${docComment(doc, indent: 2)}
  TaskEither<${get}Exception, ${view.name}> ${query.spec.name}({
    required ${t.idType} $id,
  }) =>
      TaskEither.tryCatch(
        () => _tablesDB.getRow(
          databaseId: _databaseId,
          tableId: $tableId,
          rowId: $id.value,
          queries: rowQueries<${t.rowType}, ${t.idType}>(
            select: ${_rowSelect(view, '_${_stem(view)}Select', filter)},
          ),
        ),
        ${get}Exception.fromError,
      )${_rowCheck(get, filter)}.chainEither(
        (row) => _to${view.name}(row).mapLeft(${get}MalformedRow.new),
      );
''';
}

String _mapper(ViewIR view) =>
    '''
Either<MappingFailure, ${view.name}> _to${view.name}(Row row) =>
    Either.tryCatch(
      () => ${view.name}.fromMap(row.toModelMap()),
      (error, stackTrace) => MappingFailure(
        itemId: row.\$id,
        error: error,
        stackTrace: stackTrace,
      ),
    );
''';

/// The cursors of a page of rows read as [view], with the id type of the
/// table.
String _cursors(ViewIR view, TableIR t) =>
    '''
/// The cursors of a page of [${view.name}] rows.
extension ${view.name}PageCursors on PartialList<${view.name}> {
  /// What to pass as `cursorAfter` for the page after this one, or `None`
  /// when this page came shorter than the limit: nothing follows it.
  ///
  /// It points at the last row the server sent, decoded or not.
  Option<${t.idType}> get nextCursor => nextRowId.map(${t.idType}.new);

  /// What to pass as `cursorBefore` for the page before this one, while
  /// paging backwards.
  Option<${t.idType}> get previousCursor => previousRowId.map(${t.idType}.new);
}
''';

/// `orders_client.dart`.
String emitClient(
  TableIR t,
  String package, {
  required List<QueryIR> queries,
  required List<AggregateIR> aggregates,
  List<QueryIR> streams = const [],
  List<QueryIR> liveQueries = const [],
  QueryIR? filter,
  Target target = Target.flutter,
  String? database,
}) {
  final id = '${camel(t.model)}Id';
  final tableId = '_${camel(t.plural)}TableId';
  // Watches every row of the table, through the filters `where`.
  final watchAll = switch (t.eventView) {
    _ when !t.watches => '',
    null => '',
    final events =>
      '''
watchRows(
    realtime: _realtime,
    channels: [Channel.tablesdb(_databaseId).table($tableId).row()],
    queries: filterQueries(where),
    toId: ${t.idType}.new,
    fromMap: ${events.name}.fromMap,
    ${filter == null ? '' : 'matches: _matchesWhere,'}
  )''',
  };
  final toDocument = '_to${t.document}';
  final select = t.view.select.map(literal).join(', ');
  final get = Operation.get.prefix(t);
  final list = Operation.list.prefix(t);
  final create = Operation.create.prefix(t);
  final update = Operation.update.prefix(t);
  final delete = Operation.delete.prefix(t);
  final upsert = Operation.upsert.prefix(t);
  final offered = Operation.of(t).toSet();
  // The list method and the named queries that return the row model read
  // through one request. A private method does it, and each public method
  // is observed and limited in time once, by itself: a query that called
  // the public list method would be reported as two calls.
  final offersList = offered.contains(Operation.list);
  final hasList =
      offersList ||
      queries.any(
        (query) => !query.spec.orCreate && t.viewOf(query.spec) == t.view,
      );
  final listMethod = '_${camel(list)}';
  final reads =
      offered.contains(Operation.get) ||
      hasList ||
      queries.any((query) => query.spec.orCreate);
  // The mapper of the row model is needed by whatever returns it.
  final decodesRow =
      reads ||
      t.writesDrafts ||
      offered.contains(Operation.create) ||
      offered.contains(Operation.update) ||
      offered.contains(Operation.upsert) ||
      offered.contains(Operation.increment) ||
      offered.contains(Operation.decrement);
  final decodes = decodesRow || t.slices.isNotEmpty || aggregates.isNotEmpty;

  // With a permission policy in the spec the client sets the permissions of
  // a new row itself and asks for whom; without one the caller passes them.
  final policy = t.spec.permissions;
  final requiredWriteParameters = [
    for (final MapEntry(key: parameter, value: type)
        in policy?.types.entries ?? const <MapEntry<String, String>>[])
      'required $type $parameter,',
  ].join('\n');
  final optionalWriteParameters = policy == null
      ? 'Option<List<String>> permissions = const Option.none(),'
      : '';
  final writeParameters = '$requiredWriteParameters\n$optionalWriteParameters';
  final writeArgument = policy == null
      ? 'permissions: permissions.toNullable(),'
      : 'permissions: ${policy.expression},';
  final policyNames = switch (policy?.parameters ?? const <String>[]) {
    [] => '',
    [final one] => ' from [$one]',
    [...final most, final last] =>
      ' from ${most.map((p) => '[$p]').join(', ')} and [$last]',
  };
  final writeDoc = policy == null
      ? ''
      : '///\n${docComment(policy.label == 'custom' ? 'The row gets the permissions the spec describes for this table, built$policyNames.' : 'The row gets the `${policy.label}` permissions the spec sets for this table, built$policyNames.', indent: 2)}';
  final updateParameters = policy == null
      ? '${t.updatePayload} payload = const ${t.updatePayload}(),\n'
            'Option<List<String>> permissions = const Option.none(),'
      // With operators a call can change columns without the payload.
      : t.hasOperators
      ? '${t.updatePayload} payload = const ${t.updatePayload}(),'
      : 'required ${t.updatePayload} payload,';
  final updateCheck = policy == null
      ? 'value.isNotEmpty || permissions.isSome()'
      : 'value.isNotEmpty';
  // With `operators` in the spec, update and upsert take operators that the
  // server applies itself. They join the data of the payload before the
  // request, and a wrong one fails the call without sending it.
  final operatorsParameter = t.hasOperators
      ? '\n    List<ColumnOperator<${t.rowType}>> operators = const [],'
      : '';
  final updateStart = t.hasOperators
      ? '''
TaskEither<${update}Exception, Map<String, dynamic>>.fromEither(
          ColumnOperator.merged(payload.toData(), operators, replacesData: false)
              .mapLeft<${update}Exception>(${update}InvalidOperator.new)
              .filterOrElse(
                (data) => ${updateCheck.replaceAll('value.', 'data.')},
                (_) => const ${update}NothingToUpdate(),
              ),
        )'''
      : '''
TaskEither<${update}Exception, ${t.updatePayload}>.fromPredicate(
          payload,
          (value) => $updateCheck,
          (_) => const ${update}NothingToUpdate(),
        )''';
  final updateValue = t.hasOperators ? 'data' : 'value';
  final updateData = t.hasOperators ? 'data' : 'value.toData()';
  String upserted(String call) => t.hasOperators
      ? '''
TaskEither<${upsert}Exception, Map<String, dynamic>>.fromEither(
          ColumnOperator.merged(payload.toData(), operators, replacesData: true)
              .mapLeft<${upsert}Exception>(${upsert}InvalidOperator.new),
        ).flatMap((data) => $call)'''
      : call;
  // With `checkValues` in the spec, a write whose values the server would
  // refuse fails before it is sent.
  String checked(Operation operation, String call, {String values = ''}) {
    final isUpdate =
        operation == Operation.update || operation == Operation.updateRows;
    if (!(isUpdate ? t.checksUpdate : t.checksCreate)) return call;
    final prefix = operation.prefix(t);
    return 'payload.invalidValues$values'
        '.refuse<${prefix}Exception>(${prefix}InvalidValue.new)'
        '.flatMap((_) => $call)';
  }

  // An operator takes the place of the value of its column.
  final upsertValues = t.hasOperators ? '.notReplacedBy(operators)' : '';
  final operationCreateValues = t.checksCreate
      ? 'invalidValues: payload.invalidValues,'
      : '';
  final operationUpdateValues = t.checksUpdate
      ? 'invalidValues: payload.invalidValues,'
      : '';
  final upsertData = t.hasOperators ? 'data' : 'payload.toData()';
  final operatorsDoc = t.hasOperators
      ? '\n  ///\n/// [operators] change more columns on the server, from the values '
            'the row\n/// has at that moment. A column the payload sets cannot '
            'have an operator too.'
      : '';
  final upsertOperatorsDoc = t.hasOperators
      ? '\n  ///\n/// An operator of [operators] takes the place of the value '
            '[payload] has\n/// for its column. On a new row it starts from an '
            'empty cell: an\n/// increment by 5 gives 5.'
      : '';
  final updateArgument = policy == null
      ? 'permissions: permissions.toNullable(),'
      : '';
  final updateDoc = policy == null
      ? '///\n/// Pass [permissions] to replace the permissions of the row. '
            'They can be\n/// changed on their own, with an empty [payload].'
      : '///\n/// The permissions of the row are set by the spec and are not '
            'changed here.';

  final listDoc =
      '''
  /// Reads a page of ${t.nouns} matching every filter in [where].
  ///
  /// Rows that fail to decode do not fail the page: they are reported in
  /// [PartialList.failures].
  ///
  /// Pass `countTotal: false` to spare the server counting every matching
  /// row: [PartialList.total] is then `None`. Pass [cacheFor] to let the
  /// server answer repeated identical requests from its cache for that long.''';

  final hiddenDoc = filter == null
      ? ''
      : '''

  /// A row that does not match the `where` of the table in the spec gives
  /// [RowDeleted] when it is changed or upserted, shown before or not, and
  /// nothing when it is created. One that comes to match after a change gives
  /// [RowUpdated], though it was not shown before.
  ///''';
  // Lists and aggregates are filtered by the server.
  final checksRows =
      filter != null &&
      (t.watches ||
          offered.contains(Operation.get) ||
          offered.contains(Operation.getPermissions) ||
          queries.any((query) => query.spec.byId));

  // Looks for the row first: mostly it is there, and reading it takes no
  // right to create one.
  String readOrCreate(QueryIR query) {
    final failure = Operation.getOrCreate.prefix(t);
    final byId = query.spec.byId;
    final columns = [for (final key in query.spec.by) '`$key`'].join(' and ');
    final doc = query.spec.doc.isNotEmpty
        ? query.spec.doc
        : byId
        ? 'Reads the ${t.noun} with [$id], or creates it with this id from '
              '[payload] when there is none.'
        : 'Reads the ${t.noun} that has the $columns of [payload], or creates '
              'it from [payload] when there is none.';
    final one = byId
        ? 'the id is taken once'
        : 'a unique index on $columns lets in one';
    final read = byId
        ? '''
        TaskEither.tryCatch(
          () => rowOrNone(
            () => _tablesDB.getRow(
              databaseId: _databaseId,
              tableId: $tableId,
              rowId: $id.value,
              queries: rowQueries<${t.rowType}, ${t.idType}>(
                select: ${_rowSelect(t.view, '_select', filter)},
              ),
            ),
          ),
          ${failure}Exception.fromError,
        )${filter == null ? '' : '''
.map(
          (found) => found.filter((row) => _matchesWhere(row.toModelMap())),
        )'''}'''
        : '''
        TaskEither.tryCatch(
          () => _tablesDB.listRows(
            databaseId: _databaseId,
            tableId: $tableId,
            queries: rowQueries<${t.rowType}, ${t.idType}>(
              select: _select,
              where: [${filter == null ? '' : '..._where, '}${query.where.map((e) => '$e,').join()}],
              limit: const Some(1),
            ),
            total: false,
          ),
          ${failure}Exception.fromError,
        ).map((rowList) => rowList.rows.firstOption)''';
    return '''
  ${docComment('$doc\n\n${pascal(article(t.noun))} ${t.noun} that is there is returned as it is: the other columns of [payload] are not written to it. Two calls at once give the same ${t.noun}, because $one. The call can be repeated after any failure.', indent: 2)}${writeDoc.isEmpty ? '' : '\n  $writeDoc'}
  TaskEither<${failure}Exception, ${t.document}> ${query.spec.name}({
    ${byId ? 'required ${t.idType} $id,' : ''}
    required ${t.createPayload} payload,
    $requiredWriteParameters
    ${byId ? '' : 'Option<${t.idType}> $id = const Option.none(),'}
    $optionalWriteParameters
  }) =>
      readOrCreate(
        read: $read,
        create: ${checked(Operation.getOrCreate, '''
TaskEither.tryCatch(
          () => _tablesDB.createRow(
            databaseId: _databaseId,
            tableId: $tableId,
            rowId: ${byId ? '$id.value' : '$id.map((id) => id.value).getOrElse(ID.unique)'},
            data: payload.toData(),
            $writeArgument
          ),
          ${failure}Exception.fromError,
        )''')},
        isTaken: (failure) =>
            failure is ${failure}UniqueViolation ||
            failure is ${failure}AlreadyExists,
      ).chainEither(
        (row) => $toDocument(row).mapLeft(${failure}MalformedRow.new),
      );
''';
  }

  final getPermissions = Operation.getPermissions.prefix(t);
  // With the columns the `where` of the table is checked on.
  final permissionsSelect =
      'const [${[
        literal(r'$id'),
        for (final key in filter?.columns ?? const <String>{})
          if (!key.startsWith(r'$')) literal(key),
      ].join(', ')}]';
  final setPermissions = Operation.setPermissions.prefix(t);
  final setPermissionsDoc =
      'Replaces the permissions of the ${t.noun} with [$id] with '
      '[permissions], and returns those the server keeps. The columns of '
      'the row stay as they are.\n\n'
      '[permissions] is the whole new list${policy == null ? '' : ', and '
                'the policy of the table in the spec does not add to it'}: an '
      'empty one leaves the row with none. '
      'Build it from what the row is rather than from '
      '[${camel(getPermissions)}]: two calls that read, change and write '
      'the permissions of one row at once lose one of the changes.';
  final methods = [
    if (offered.contains(Operation.get))
      '''
  /// Reads the ${t.noun} with [$id].
  TaskEither<${get}Exception, ${t.document}> ${camel(get)}({
    required ${t.idType} $id,
  }) =>
      TaskEither.tryCatch(
        () => _tablesDB.getRow(
          databaseId: _databaseId,
          tableId: $tableId,
          rowId: $id.value,
          queries: rowQueries<${t.document}, ${t.idType}>(select: ${_rowSelect(t.view, '_select', filter)}),
        ),
        ${get}Exception.fromError,
      )${_rowCheck(get, filter)}.chainEither(
        (row) => $toDocument(row).mapLeft(${get}MalformedRow.new),
      );
''',
    if (offersList)
      '''
$listDoc
  TaskEither<${list}Exception, PartialList<${t.document}>> ${camel(list)}({
    List<Filter<${t.document}>> where = const [],
    List<Sort<${t.document}>> orderBy = const [],
    int limit = 25,
    Option<int> offset = const Option.none(),
    Option<${t.idType}> cursorAfter = const Option.none(),
    Option<${t.idType}> cursorBefore = const Option.none(),
    bool countTotal = true,
    Option<Duration> cacheFor = const Option.none(),
  }) =>
      $listMethod(
        where: where,
        orderBy: orderBy,
        limit: limit,
        offset: offset,
        cursorAfter: cursorAfter,
        cursorBefore: cursorBefore,
        countTotal: countTotal,
        cacheFor: cacheFor,
      );

  /// Reads every page of ${t.nouns} matching every filter in [where], one
  /// after another, [pageSize] rows at a time.
  ///
  /// The stream ends after the last page, after the first failure, or
  /// after [maxPages] pages. A page is asked for only when the listener is
  /// ready for it. Rows that fail to decode do not stop it: they are in
  /// [PartialList.failures] of their page. The server is not asked to count
  /// the rows, and the time limit of the client is that of each page.
  Stream<Either<${list}Exception, PartialList<${t.document}>>>
  getAll${t.plural}({
    List<Filter<${t.document}>> where = const [],
    List<Sort<${t.document}>> orderBy = const [],
    int pageSize = defaultPageSize,
    Option<int> maxPages = const Option.none(),
  }) => pages(
    (cursor) => $listMethod(
      where: where,
      orderBy: orderBy,
      limit: pageSize,
      cursorAfter: cursor.map(${t.idType}.new),
      countTotal: false,
    ).timedOut(_timeout, ${list}TimedOut.new),
    maxPages: maxPages,
  );
''',
    if (offersList && t.hasByValues)
      '''
  /// Reads the ${t.nouns} that have any of [values], however many there are:
  /// a list longer than one filter takes is sent in parts.
  ///
  /// [filter] makes the filter of a part, such as `${t.fields}.id.isIn`. It
  /// must match a row with any of the values it is given: with `isNotIn` the
  /// parts together would give every row. The filters in [where] hold for
  /// each part.
  ///
  /// The requests go one after another, [pageSize] rows at a time, and the
  /// time limit of the client is that of each. A row is in the answer once.
  /// Rows that fail to decode are in [PartialList.failures]. The first
  /// failure ends the reading. With no values nothing is sent.
  TaskEither<${list}Exception, PartialList<${t.document}>>
  ${t.byValuesMethod}<V>(
    Iterable<V> values, {
    required Filter<${t.document}> Function(List<V> values) filter,
    List<Filter<${t.document}>> where = const [],
    int pageSize = defaultPageSize,
  }) => rowsByValues(
    values,
    filter: filter,
    fetch: (part) => (cursor) => $listMethod(
      where: [part, ...where],
      limit: pageSize,
      cursorAfter: cursor.map(${t.idType}.new),
      countTotal: false,
    ).timedOut(_timeout, ${list}TimedOut.new),
    idOf: (row) => row.id,
  );
''',
    if (hasList)
      '''
  /// Reads a page of ${t.nouns}: the request the list method and the named
  /// queries share.
  TaskEither<${list}Exception, PartialList<${t.document}>> $listMethod({
    List<Filter<${t.document}>> where = const [],
    List<Sort<${t.document}>> orderBy = const [],
    int limit = 25,
    Option<int> offset = const Option.none(),
    Option<${t.idType}> cursorAfter = const Option.none(),
    Option<${t.idType}> cursorBefore = const Option.none(),
    bool countTotal = true,
    Option<Duration> cacheFor = const Option.none(),
  }) =>
      TaskEither.tryCatch(
        () => _tablesDB.listRows(
          databaseId: _databaseId,
          tableId: $tableId,
          queries: rowQueries(
            select: _select,
            where: ${filter == null ? 'where' : '[..._where, ...where]'},
            orderBy: orderBy,
            limit: Option.of(limit),
            offset: offset,
            cursorAfter: cursorAfter,
            cursorBefore: cursorBefore,
          ),
          total: countTotal,
          ttl: cacheFor.map((duration) => duration.inSeconds).toNullable(),
        ),
        ${list}Exception.fromError,
      ).map(
        (rowList) => rowList.rows
            .map($toDocument)
            .toPartialList(
              total: countTotal ? Option.of(rowList.total) : const Option.none(),
              ids: [for (final row in rowList.rows) row.\$id],
              limit: limit,
            ),
      );
''',
    for (final query in queries)
      if (query.spec.orCreate)
        readOrCreate(query)
      else
        _namedQuery(query, t, listMethod, tableId, filter),
    for (final aggregate in aggregates) aggregate.emitMethod(tableId),
    if (t.eventView case final events? when t.watches) ...[
      // A table of one row is watched through its row alone.
      if (t.spec.row == null)
        '''
  /// Watches the ${t.nouns}: emits an event every time one is created,
  /// changed, upserted or deleted.
  ///
  /// [where] narrows the events on the server to the rows matching every
  /// filter. A row that stops matching after a change sends no event. Only
  /// the filters realtime understands are accepted: see [EventFilter].
  ///$hiddenDoc
  /// The subscription opens when the stream is listened to and closes when
  /// the listener cancels. Failures arrive as values: the stream itself
  /// never emits an error. When the connection is lost the stream gives
  /// [WatchNoConnection] and goes on; once it is back it gives
  /// [RowEventsMissed]: read again what the screen shows.
  Stream<RowEventResult<${t.idType}, ${events.name}>> watch${t.plural}({
    List<EventFilter<${t.rowType}>> where = const [],
  }) => ${streams.isEmpty ? watchAll : '_watch${t.plural}(where: where)'};
''',
      if (streams.isNotEmpty)
        '''
  // The named streams watch through this one: each public method is
  // reported to the observer once.
  Stream<RowEventResult<${t.idType}, ${events.name}>> _watch${t.plural}({
    required List<EventFilter<${t.rowType}>> where,
  }) => $watchAll;
''',
      for (final stream in streams) _stream(stream, t, events),
      '''
  /// Watches the ${t.noun} with [$id]: emits an event every time it is
  /// changed, upserted or deleted.
  ///$hiddenDoc
  /// The subscription opens when the stream is listened to and closes when
  /// the listener cancels. Failures arrive as values: the stream itself
  /// never emits an error. When the connection is lost the stream gives
  /// [WatchNoConnection] and goes on; once it is back it gives
  /// [RowEventsMissed]: read again what the screen shows.
  Stream<RowEventResult<${t.idType}, ${events.name}>> watch${t.model}({
    required ${t.idType} $id,
  }) => watchRows(
    realtime: _realtime,
    channels: [
      Channel.tablesdb(_databaseId).table($tableId).row($id.value),
    ],
    toId: ${t.idType}.new,
    fromMap: ${events.name}.fromMap,
    ${filter == null ? '' : 'matches: _matchesWhere,'}
  );
''',
      ...emitLive(t, tableId, liveQueries, hasFilter: filter != null),
    ],
    if (offered.contains(Operation.create))
      '''
  /// Creates ${article(t.noun)} ${t.noun} from [payload].
  ///
  /// Pass [$id] to make a retry safe: a repeated call then fails with
  /// [${create}AlreadyExists] instead of creating a duplicate.${writeDoc.isEmpty ? '' : '\n  $writeDoc'}
  TaskEither<${create}Exception, ${t.document}> ${camel(create)}({
    required ${t.createPayload} payload,
    $requiredWriteParameters
    Option<${t.idType}> $id = const Option.none(),
    $optionalWriteParameters
  }) =>
      ${checked(Operation.create, '''
TaskEither.tryCatch(
        () => _tablesDB.createRow(
          databaseId: _databaseId,
          tableId: $tableId,
          rowId: $id.map((id) => id.value).getOrElse(ID.unique),
          data: payload.toData(),
          $writeArgument
        ),
        ${create}Exception.fromError,
      )''')}.chainEither(
        (row) => $toDocument(row).mapLeft(${create}MalformedRow.new),
      );
''',
    if (offered.contains(Operation.update))
      '''
  /// Changes the columns set in [payload] on the ${t.noun} with [$id].
  $updateDoc$operatorsDoc
  TaskEither<${update}Exception, ${t.document}> ${camel(update)}({
    required ${t.idType} $id,
    $updateParameters$operatorsParameter
  }) =>
      $updateStart
          .flatMap(
            ($updateValue) => ${checked(Operation.update, '''
TaskEither.tryCatch(
              () => _tablesDB.updateRow(
                databaseId: _databaseId,
                tableId: $tableId,
                rowId: $id.value,
                data: $updateData,
                $updateArgument
              ),
              ${update}Exception.fromError,
            )''')},
          )
          .chainEither(
            (row) => $toDocument(row).mapLeft(${update}MalformedRow.new),
          );
''',
    if (offered.contains(Operation.upsert))
      '''
  /// Creates the ${t.noun} with [$id] from [payload], or replaces its columns
  /// when it already exists.
  ///
  /// [payload] must hold every required column either way. An optional
  /// column it leaves out keeps the value an existing row has; to clear it,
  /// update the row.$upsertOperatorsDoc
  TaskEither<${upsert}Exception, ${t.document}> ${camel(upsert)}({
    required ${t.idType} $id,
    required ${t.createPayload} payload,
    $writeParameters$operatorsParameter
  }) =>
      ${upserted(checked(Operation.upsert, '''
TaskEither.tryCatch(
        () => _tablesDB.upsertRow(
          databaseId: _databaseId,
          tableId: $tableId,
          rowId: $id.value,
          data: $upsertData,
          $writeArgument
        ),
        ${upsert}Exception.fromError,
      )''', values: upsertValues))}.chainEither(
        (row) => $toDocument(row).mapLeft(${upsert}MalformedRow.new),
      );
''',
    for (final (operation, word, bound, sdk) in [
      (Operation.increment, 'Adds [by] to', 'max', 'incrementRowColumn'),
      (Operation.decrement, 'Subtracts [by] from', 'min', 'decrementRowColumn'),
    ])
      if (offered.contains(operation))
        '''
  ${docComment('$word [column] of the ${t.noun} with [$id] in one step on the server, so that concurrent changes are not lost.\n\nThe value never goes past the bound of the column. Pass [$bound] to stop earlier. Either way the call then fails with [${operation.prefix(t)}LimitReached] and changes nothing.', indent: 2)}
  TaskEither<${operation.prefix(t)}Exception, ${t.document}>
  ${operation.method(t)}({
    required ${t.idType} $id,
    required NumColumn<${t.rowType}, num> column,
    num by = 1,
    Option<num> $bound = const Option.none(),
  }) =>
      TaskEither.tryCatch(
        () => _tablesDB.$sdk(
          databaseId: _databaseId,
          tableId: $tableId,
          rowId: $id.value,
          column: column.key,
          value: by.toDouble(),
          $bound: $bound.map((value) => value.toDouble()).toNullable(),
        ),
        ${operation.prefix(t)}Exception.fromError,
      ).chainEither(
        (row) => $toDocument(row)
            .mapLeft(${operation.prefix(t)}MalformedRow.new),
      );
''',
    if (offered.contains(Operation.delete))
      '''
  /// Deletes the ${t.noun} with [$id].
  TaskEither<${delete}Exception, Unit> ${camel(delete)}({
    required ${t.idType} $id,
  }) => TaskEither.tryCatch(
    () async {
      await _tablesDB.deleteRow(
        databaseId: _databaseId,
        tableId: $tableId,
        rowId: $id.value,
      );
      return unit;
    },
    ${delete}Exception.fromError,
  );
''',
    if (offered.contains(Operation.getPermissions))
      '''
  /// Reads the permissions of the ${t.noun} with [$id]: the strings the
  /// server keeps, such as `read("user:…")`, with `write` kept as `update`
  /// and `delete`.${filter == null ? '' : '\n  ///\n  /// A row that does not match the `where` of the table in the spec is\n  /// not found, as with the other reads.'}
  TaskEither<${getPermissions}Exception, List<String>> ${camel(getPermissions)}({
    required ${t.idType} $id,
  }) =>
      TaskEither.tryCatch(
        () => _tablesDB.getRow(
          databaseId: _databaseId,
          tableId: $tableId,
          rowId: $id.value,
          // The permissions come with the system columns alone.
          queries: [Query.select($permissionsSelect)],
        ),
        ${getPermissions}Exception.fromError,
      )${_rowCheck(getPermissions, filter)}.map((row) => row.\$permissions);
''',
    if (offered.contains(Operation.setPermissions))
      '''
  ${docComment(setPermissionsDoc, indent: 2)}
  TaskEither<${setPermissions}Exception, List<String>> ${camel(setPermissions)}({
    required ${t.idType} $id,
    required List<String> permissions,
  }) =>
      TaskEither.tryCatch(
        () => _tablesDB.updateRow(
          databaseId: _databaseId,
          tableId: $tableId,
          rowId: $id.value,
          permissions: permissions,
        ),
        ${setPermissions}Exception.fromError,
      ).map((row) => row.\$permissions);
''',
  ];

  final bulkWhereDoc = filter == null
      ? ''
      : '\n  ///\n  /// The `where` of the table in the spec does not apply: '
            '[where] alone\n  /// picks the rows.';
  final bulkPermissionsParameter = policy == null
      ? '\n    Option<List<String>> permissions = const Option.none(),'
      : '';
  final bulkPermissionsDoc = policy == null
      ? '\n  ///\n  /// Pass [permissions] to replace the permissions of the '
            'rows.'
      : '';
  final bulkUpdateCheck = policy == null
      ? 'data.isNotEmpty || permissions.isSome()'
      : 'data.isNotEmpty';
  // With a policy the permissions of the rows stay as they are.
  final bulkData = policy == null
      ? '{...data, if (permissions case Some(:final value)) '
            r"r'$permissions': value,}"
      : 'data';
  String writeMany(Operation operation, String sdk, String doc) {
    final prefix = operation.prefix(t);
    final rowsCheck = t.checksCreate
        ? 'InvalidValue.refuseRows<${prefix}Exception>('
              '[for (final row in rows) row.payload.invalidValues], '
              '${prefix}InvalidValue.new).flatMap((_) => '
        : '';
    return '''
  ${docComment(doc, indent: 2)}
  TaskEither<${prefix}Exception, PartialList<${t.document}>> ${operation.method(t)}({
    required List<${t.draft}> rows,
  }) =>
      rows.length > _bulkBatchSize
          ? TaskEither<${prefix}Exception, PartialList<${t.document}>>.left(
              ${prefix}TooManyRows(rows.length, _bulkBatchSize),
            )
          : ${rowsCheck}TaskEither<${prefix}Exception, PartialList<${t.document}>>.tryCatch(() async {
              if (rows.isEmpty) {
                return PartialList(
                  items: const [],
                  failures: const [],
                  total: const Some(0),
                );
              }
              final list = await _tablesDB.$sdk(
                databaseId: _databaseId,
                tableId: $tableId,
                rows: [for (final row in rows) row.toRow()],
              );
              return list.rows
                  .map($toDocument)
                  .toPartialList(total: Option.of(list.total));
            }, ${prefix}Exception.fromError)${t.checksCreate ? ')' : ''};
''';
  }

  final updateMany = Operation.updateRows.prefix(t);
  final updateManyStart = t.hasOperators
      ? '''
TaskEither<${updateMany}Exception, Map<String, dynamic>>.fromEither(
          ColumnOperator.merged(payload.toData(), operators, replacesData: false)
              .mapLeft<${updateMany}Exception>(${updateMany}InvalidOperator.new)
              .filterOrElse(
                (data) => $bulkUpdateCheck,
                (_) => const ${updateMany}NothingToUpdate(),
              ),
        )'''
      : '''
TaskEither<${updateMany}Exception, Map<String, dynamic>>.fromPredicate(
          payload.toData(),
          (data) => $bulkUpdateCheck,
          (_) => const ${updateMany}NothingToUpdate(),
        )''';
  final deleteMany = Operation.deleteRows.prefix(t);
  final createMany = Operation.createRows.prefix(t);
  final upsertMany = Operation.upsertRows.prefix(t);
  const batchDoc =
      'A call takes at most `bulkBatchSize` rows, 100 unless the client was '
      'given another: with more it fails with [';
  methods.addAll([
    if (offered.contains(Operation.createRows))
      writeMany(
        Operation.createRows,
        'createRows',
        'Creates the ${t.nouns} of [rows] in one request.\n\n$batchDoc'
            '${createMany}TooManyRows] and sends nothing, and an empty '
            '[rows] sends nothing either. An id that is taken, or that two '
            'rows share, fails the whole call with '
            '[${createMany}AlreadyExists]. Rows of the answer that do not '
            'decode are in [PartialList.failures].',
      ),
    if (offered.contains(Operation.upsertRows))
      writeMany(
        Operation.upsertRows,
        'upsertRows',
        'Creates the ${t.nouns} of [rows], or replaces the columns of those '
            'that exist, in one request.\n\n$batchDoc'
            '${upsertMany}TooManyRows] and sends nothing, and an empty '
            '[rows] sends nothing either. Rows of the answer that do not '
            'decode are in [PartialList.failures].',
      ),
    if (offered.contains(Operation.updateRows))
      '''
  /// Changes the columns set in [payload] on every ${t.noun} matching every
  /// filter in [where], in one request, and returns how many changed.
  ///
  /// Without filters every row of the table changes. The server answers
  /// once it has changed every row, so a large table may need a longer
  /// `timeout` of the client; [${updateMany}TimedOut] does not mean nothing
  /// changed.$bulkPermissionsDoc$operatorsDoc$bulkWhereDoc
  TaskEither<${updateMany}Exception, int> ${Operation.updateRows.method(t)}({
    ${t.updatePayload} payload = const ${t.updatePayload}(),$bulkPermissionsParameter$operatorsParameter
    List<Filter<${t.rowType}>> where = const [],
  }) =>
      $updateManyStart
          .flatMap(
            (data) => ${checked(Operation.updateRows, '''
TaskEither.tryCatch(
              () => _tablesDB.updateRows(
                databaseId: _databaseId,
                tableId: $tableId,
                data: $bulkData,
                queries: filterQueries(where),
              ),
              ${updateMany}Exception.fromError,
            )''')},
          )
          .map((list) => list.total);
''',
    if (offered.contains(Operation.deleteRows))
      '''
  /// Deletes every ${t.noun} matching every filter in [where], in one
  /// request, and returns how many were deleted.
  ///
  /// Without filters every row of the table is deleted. The server answers
  /// once it has deleted every row, so a large table may need a longer
  /// `timeout` of the client; [${deleteMany}TimedOut] does not mean nothing
  /// was deleted.$bulkWhereDoc
  TaskEither<${deleteMany}Exception, int> ${Operation.deleteRows.method(t)}({
    List<Filter<${t.rowType}>> where = const [],
  }) =>
      TaskEither.tryCatch(
        () => _tablesDB.deleteRows(
          databaseId: _databaseId,
          tableId: $tableId,
          queries: filterQueries(where),
        ),
        ${deleteMany}Exception.fromError,
      ).map((list) => list.total);
''',
  ]);

  final writes = [
    Operation.create,
    Operation.update,
    Operation.upsert,
    Operation.increment,
    Operation.decrement,
    Operation.delete,
  ].where(offered.contains).toList();
  final staged = 'Staged${t.client}';
  final transacts = writes.isNotEmpty;
  if (transacts) {
    methods.add('''
  /// The write operations of this client, staged in the transaction
  /// [transactionId] instead of applied at once.
  ///
  /// The transaction is opened and committed by `TransactionsClient.run`.
  $staged staged(TransactionId transactionId) =>
      $staged._(
        _tablesDB,
        _databaseId,
        transactionId,
        _observer,
        _timeout,
      );
''');
  }
  final operations = '${t.client}Operations';
  if (transacts) {
    methods.add('''
  /// The write operations of this client as values, sent by
  /// `TransactionsClient.commit` together and in one request.
  $operations get operations => $operations._(_databaseId);
''');
  }
  // A row created through `commit` gets no permissions from the server, not
  // even those of its creator, so they are always given.
  final operationPermissions = policy == null
      ? 'required List<String> permissions,'
      : requiredWriteParameters;
  final operationPermissionsArgument = policy == null
      ? 'permissions'
      : policy.expression;
  final permissionsDoc = policy == null
      ? '///\n/// The row gets [permissions] and no others: unlike a row created '
            'by\n/// itself, it does not get those of its creator. Pass '
            '`const []` for a\n/// table without row security.'
      : writeDoc;
  final operationMethods = [
    if (offered.contains(Operation.create))
      '''
  /// The creation of the ${t.noun} [$id] from [payload].
  ///
  /// The id is made by the caller: `commit` answers with no rows, and the
  /// id is what the row is read by afterwards, and what tells a repeated
  /// write from a new one.
  $permissionsDoc
  RowOperation ${camel(create)}({
    required ${t.idType} $id,
    required ${t.createPayload} payload,
    $operationPermissions
  }) => RowOperation.create(
    databaseId: _databaseId,
    tableId: ${t.client}.$tableId,
    rowId: $id.value,
    data: payload.toData(),
    permissions: $operationPermissionsArgument,
    $operationCreateValues
  );
''',
    if (offered.contains(Operation.update))
      '''
  /// The change of the columns set in [payload] on the ${t.noun} with [$id].
  ///
  /// A change of nothing is refused by `commit` before it sends anything.
  $updateDoc$operatorsDoc
  RowOperation ${camel(update)}({
    required ${t.idType} $id,
    $updateParameters$operatorsParameter
  }) => RowOperation.update(
    databaseId: _databaseId,
    tableId: ${t.client}.$tableId,
    rowId: $id.value,
    data: payload.toData(),
    ${policy == null ? 'permissions: permissions,' : ''}
    $operationUpdateValues
${t.hasOperators ? '    operators: operators,\n' : ''}  );
''',
    if (offered.contains(Operation.upsert))
      '''
  /// The creation of the ${t.noun} with [$id] from [payload], or the
  /// replacement of its columns when it already exists.
  $permissionsDoc$upsertOperatorsDoc
  RowOperation ${camel(upsert)}({
    required ${t.idType} $id,
    required ${t.createPayload} payload,
    $operationPermissions$operatorsParameter
  }) => RowOperation.upsert(
    databaseId: _databaseId,
    tableId: ${t.client}.$tableId,
    rowId: $id.value,
    data: payload.toData(),
    permissions: $operationPermissionsArgument,
    $operationCreateValues
${t.hasOperators ? '    operators: operators,\n' : ''}  );
''',
    for (final (operation, word, bound) in [
      (Operation.increment, 'The addition of [by] to', 'max'),
      (Operation.decrement, 'The subtraction of [by] from', 'min'),
    ])
      if (offered.contains(operation))
        '''
  ${docComment('$word [column] of the ${t.noun} with [$id], in one step on the server.\n\nThe commit fails when the value would go past [$bound] or the bound of the column, and nothing is applied.', indent: 2)}
  RowOperation ${operation.method(t)}({
    required ${t.idType} $id,
    required NumColumn<${t.rowType}, num> column,
    num by = 1,
    Option<num> $bound = const Option.none(),
  }) => RowOperation.${operation.name}(
    databaseId: _databaseId,
    tableId: ${t.client}.$tableId,
    rowId: $id.value,
    column: column.key,
    by: by,
    $bound: $bound,
  );
''',
    if (offered.contains(Operation.delete))
      '''
  /// The deletion of the ${t.noun} with [$id].
  RowOperation ${camel(delete)}({required ${t.idType} $id}) =>
      RowOperation.delete(
        databaseId: _databaseId,
        tableId: ${t.client}.$tableId,
        rowId: $id.value,
      );
''',
  ];
  final operationsClass = !transacts
      ? ''
      : '''
/// The write operations of [${t.client}] as values: nothing is sent when
/// one is made.
///
/// Obtained from [${t.client}.operations]. `TransactionsClient.commit`
/// sends them, with those of other clients, in one request, and applies
/// all of them or none.
class $operations {
  const $operations._(this._databaseId);

  final String _databaseId;

${operationMethods.join('\n')}
}
''';

  final stagedMethods = [
    if (offered.contains(Operation.create))
      '''
  /// Stages the creation of ${article(t.noun)} ${t.noun} from [payload] and
  /// returns the id the row will have.
  ///
  /// The row does not exist until the transaction is committed. The server
  /// checks the values at that moment too: a wrong value fails the commit,
  /// not this call.
  TaskEither<${create}Exception, ${t.idType}> ${camel(create)}({
    required ${t.createPayload} payload,
    $requiredWriteParameters
    Option<${t.idType}> $id = const Option.none(),
    $optionalWriteParameters
  }) =>
      ${checked(Operation.create, '''
TaskEither.tryCatch(
        () => _tablesDB.createRow(
          databaseId: _databaseId,
          tableId: ${t.client}.$tableId,
          rowId: $id.map((id) => id.value).getOrElse(ID.unique),
          data: payload.toData(),
          $writeArgument
          transactionId: _transactionId.value,
        ),
        ${create}Exception.fromError,
      )''')}.map((row) => ${t.idType}(row.\$id));
''',
    if (offered.contains(Operation.update))
      '''
  /// Stages the change of the columns set in [payload] on the ${t.noun} with
  /// [$id].
  ///
  /// The change is applied when the transaction is committed, and the values
  /// are checked at that moment.$operatorsDoc
  TaskEither<${update}Exception, Unit> ${camel(update)}({
    required ${t.idType} $id,
    $updateParameters$operatorsParameter
  }) =>
      $updateStart.flatMap(
        ($updateValue) => ${checked(Operation.update, '''
TaskEither.tryCatch(
          () async {${t.hasOperators ? '\n            // The answer is not read: until the commit, the row it holds\n            // carries operators in place of their results.' : ''}
            await _tablesDB.updateRow(
              databaseId: _databaseId,
              tableId: ${t.client}.$tableId,
              rowId: $id.value,
              data: $updateData,
              $updateArgument
              transactionId: _transactionId.value,
            );
            return unit;
          },
          ${update}Exception.fromError,
        )''')},
      );
''',
    if (offered.contains(Operation.upsert))
      '''
  /// Stages the creation of the ${t.noun} with [$id] from [payload], or the
  /// replacement of its columns when it already exists.$upsertOperatorsDoc
  TaskEither<${upsert}Exception, Unit> ${camel(upsert)}({
    required ${t.idType} $id,
    required ${t.createPayload} payload,
    $writeParameters$operatorsParameter
  }) => ${upserted(checked(Operation.upsert, '''
TaskEither.tryCatch(
    () async {
      await _tablesDB.upsertRow(
        databaseId: _databaseId,
        tableId: ${t.client}.$tableId,
        rowId: $id.value,
        data: $upsertData,
        $writeArgument
        transactionId: _transactionId.value,
      );
      return unit;
    },
    ${upsert}Exception.fromError,
  )''', values: upsertValues))};
''',
    for (final (operation, word, bound, sdk) in [
      (Operation.increment, 'adding [by] to', 'max', 'incrementRowColumn'),
      (
        Operation.decrement,
        'subtracting [by] from',
        'min',
        'decrementRowColumn',
      ),
    ])
      if (offered.contains(operation))
        '''
  ${docComment('Stages $word [column] of the ${t.noun} with [$id].\n\nThe change is applied when the transaction is committed.', indent: 2)}
  TaskEither<${operation.prefix(t)}Exception, Unit> ${operation.method(t)}({
    required ${t.idType} $id,
    required NumColumn<${t.rowType}, num> column,
    num by = 1,
    Option<num> $bound = const Option.none(),
  }) => TaskEither.tryCatch(
    () async {
      await _tablesDB.$sdk(
        databaseId: _databaseId,
        tableId: ${t.client}.$tableId,
        rowId: $id.value,
        column: column.key,
        value: by.toDouble(),
        $bound: $bound.map((value) => value.toDouble()).toNullable(),
        transactionId: _transactionId.value,
      );
      return unit;
    },
    ${operation.prefix(t)}Exception.fromError,
  );
''',
    if (offered.contains(Operation.delete))
      '''
  /// Stages the deletion of the ${t.noun} with [$id].
  ///
  /// The row is deleted when the transaction is committed.
  TaskEither<${delete}Exception, Unit> ${camel(delete)}({
    required ${t.idType} $id,
  }) => TaskEither.tryCatch(
    () async {
      await _tablesDB.deleteRow(
        databaseId: _databaseId,
        tableId: ${t.client}.$tableId,
        rowId: $id.value,
        transactionId: _transactionId.value,
      );
      return unit;
    },
    ${delete}Exception.fromError,
  );
''',
  ];
  final stagedClass = !transacts
      ? ''
      : '''
/// The write operations of [${t.client}] staged in a transaction.
///
/// Obtained from [${t.client}.staged]. Nothing staged here is applied, or
/// visible to other reads, until the transaction is committed; if it is
/// rolled back or its commit fails, none of it happens.
///
/// A staged call returns no row: the row the server answers with is not
/// complete before the commit. Read it afterwards if it is needed.
class $staged {
  const $staged._(
    this._tablesDB,
    this._databaseId,
    this._transactionId,
    this._observer,
    this._timeout,
  );

  /// The observer of the client these operations come from.
  final Option<ClientObserver> _observer;

  /// The time limit of the client these operations come from.
  final Option<Duration> _timeout;


  final TablesDB _tablesDB;
  final String _databaseId;
  final TransactionId _transactionId;

${stagedMethods.join('\n')}
}
''';

  // Private named parameters are Dart 3.12, newer than a server package.
  final constructor = target.isServer
      ? '''
const ${t.client}({
    required TablesDB tablesDB,
    ${database == null ? 'required String databaseId' : 'String databaseId = ${literal(database)}'},${t.writesDrafts ? '\nint bulkBatchSize = defaultBulkBatchSize,' : ''}
  }) : _tablesDB = tablesDB,
       _databaseId = databaseId${t.writesDrafts ? ',\n_bulkBatchSize = bulkBatchSize' : ''};'''
      : '''
const ${t.client}({
    required this._tablesDB,
    ${database == null ? 'required this._databaseId,' : ''}
    ${t.watches ? 'required this._realtime,' : ''}
    ${database == null ? '' : 'this._databaseId = ${literal(database)},'}
  });''';
  final uris = {
    'package:appwrite/appwrite.dart',
    if (decodes) 'package:appwrite/models.dart',
    // Every method is observed and retried through the core, whatever it
    // does, so a client of `permissions` alone needs it too.
    'package:appwrite_typed/appwrite_typed.dart',
    'package:fpdart/fpdart.dart',
    'package:$package/src/exceptions/exceptions.dart',
    'package:$package/src/models/models.dart',
  };
  return '''
${imports(uris)}

/// Client for the `${t.id}` table.${filter == null ? '' : '\n///\n${docComment('Reads only the rows that match the `where` of the table in the spec: ${t.spec.where.map((c) => c.label).join(' and ')}. Writes are not limited by it. It is a convenience, not a protection: what a user may read is decided by the permissions on the server.')}'}
class ${t.client} {
  /// Creates ${article(t.client)} [${t.client}].${database == null ? '' : '\n///\n/// `databaseId` is the database of the spec unless another is given.'}
  $constructor

  static const $tableId = '${t.id}';

  ${reads ? '/// ${t.view.hasChosenColumns ? 'The columns chosen in the spec' : 'Every column of the row'}, and what the spec loads through\n/// its relationships.\nstatic const _select = [$select];\n' : ''}
  ${filter == null ? '' : '/// The `where` of the table in the spec: every read keeps to it.\nstatic final _where = <EventFilter<${t.rowType}>>[${filter.where.map((e) => '$e,').join()}];\n'}
  ${checksRows ? '/// Whether the client shows [row]. The server takes no filters in a read by\n/// id, and sends no event for a row that stops matching, so the client\n/// checks those rows itself.\nstatic bool _matchesWhere(Map<String, dynamic> row) =>\n_where.every((filter) => filter.matches(row));\n' : ''}
  ${t.slices.values.map((view) => '/// What the queries returning [${view.name}] ask the server for.\nstatic const _${_stem(view)}Select = [${view.select.map(literal).join(', ')}];\n').join('\n')}
  final TablesDB _tablesDB;
  final String _databaseId;
  ${t.watches ? 'final Realtime _realtime;' : ''}
  ${t.writesDrafts ? '/// How many rows a call that creates or upserts many rows takes.\nfinal int _bulkBatchSize;' : ''}

${methods.join('\n')}
}

$stagedClass

$operationsClass
${Operation.withFailureTypes(t).contains(Operation.list) ? [t.view, ...t.slices.values].map((view) => _cursors(view, t)).join('\n') : ''}
${decodesRow ? _mapper(t.view) : ''}
${t.slices.values.map(_mapper).join('\n')}
${aggregates.map((aggregate) => aggregate.emitMapper()).join('\n')}
''';
}
