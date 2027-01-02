import 'package:appwrite_typed_gen/src/emit/failure_kinds.dart';
import 'package:appwrite_typed_gen/src/ir.dart';
import 'package:appwrite_typed_gen/src/names.dart';

/// What a variant carries.
enum _Payload {
  none,
  message,
  failure,
  error,
  statusCode,
  problem,
  value,
  rowValue,
  tooMany,
}

class _Variant {
  const _Variant(
    this.name,
    this.doc, {
    this.match,
    this.payload = _Payload.none,
    this.shared,
  });

  final String name;
  final String doc;

  /// The `AppwriteException` pattern, or null when the variant does not come
  /// from an SDK error.
  final String? match;
  final _Payload payload;

  /// The interface of the core that the variant implements, when it means
  /// the same in every operation and carries something.
  final String? shared;

  String get kind => kindOfVariant[name]!;
}

String _type(String name) =>
    "AppwriteException(type: 'row_$name' || 'document_$name')";

const _forbidden = 'AppwriteException(code: 401 || 403)';

const _rateLimited = _Variant(
  'RateLimited',
  'Too many requests: the rate limit of the endpoint is exceeded.',
  match: 'AppwriteException(code: 429)',
  shared: 'RateLimitedFailure',
);

// After every variant that matches a type: the server gives some of its
// refusals a code of 500 and above.
const _serverError = _Variant(
  'ServerError',
  'The server answered that it failed: a status code of 500 or above, '
      'other than 501. The fault is not in the request.',
  match: 'AppwriteException(serverErrorCode: final code?)',
  payload: _Payload.statusCode,
  shared: 'ServerErrorFailure',
);

const _unexpected = _Variant(
  'Unexpected',
  'Unexpected error catch-all.',
  payload: _Payload.error,
  shared: 'UnexpectedFailure',
);

const _noConnection = _Variant(
  'NoConnection',
  'The server could not be reached: no network, a refused or broken '
      'connection, or one that was not made in time. Nothing says whether '
      'the request got through.',
  match: '_ when isNoConnection(error)',
  shared: 'NoConnectionFailure',
);

/// [isHidden] is whether the client answers so for a row that does not match
/// the `where` of the table.
///
/// An id no row can have, too long or with a character an id may not hold,
/// is answered with `general_argument_invalid`: it is this variant as well.
_Variant _notFound(TableIR t, {bool isHidden = false}) => _Variant(
  'NotFound',
  'No ${t.noun} with the requested id exists, or it is not '
      'readable${isHidden ? ', or it does not match the `where` of the table '
                'in the spec' : ''}. An id no row can have, too long or with '
      'a character an id may not hold, is not found either.',
  match: 'AppwriteException(isNoSuchRow: true)',
);

_Variant _malformed(String row) => _Variant(
  'MalformedRow',
  '$row arrived but did not decode: the model is out of sync with the '
      'table schema.',
  payload: _Payload.failure,
  shared: 'MalformedFailure',
);

const _uniqueViolation = _Variant(
  'UniqueViolation',
  'A value repeats one that a unique index requires to be unique.',
  match:
      "AppwriteException(type: 'row_unique_constraint_violation' || "
      "'document_unique_constraint_violation')",
);

const _rejectedData = _Variant(
  'Rejected',
  'The server rejected the data: a value is out of range or malformed.',
  match: 'AppwriteException(code: 400, :final message)',
  payload: _Payload.message,
);

const _invalidOperator = _Variant(
  'InvalidOperator',
  'An operator of the call has an argument the server would refuse, or two '
      'changes meet in one column. Nothing was sent.',
  payload: _Payload.problem,
);

const _invalidValue = _Variant(
  'InvalidValue',
  'A value of the call is one the server would refuse: too long, out of '
      'range or malformed. Nothing was sent.',
  payload: _Payload.value,
);

const _invalidRowValue = _Variant(
  'InvalidValue',
  'A value of one of the rows is one the server would refuse: too long, out '
      'of range or malformed. Nothing was sent.',
  payload: _Payload.rowValue,
);

const _timedOut = _Variant(
  'TimedOut',
  'No answer came within the time limit of the client. The connection was '
      'there, so the request has most likely reached the server: a write '
      'may have gone through.',
  shared: 'TimedOutFailure',
);

/// Refused before the request: the server takes a limited number of rows in
/// one call.
const _tooManyRows = _Variant(
  'TooManyRows',
  'The call has more rows than the server takes in one request, the '
      '`bulkBatchSize` of the client. Nothing was sent: split the rows into '
      'calls of at most [limit].',
  payload: _Payload.tooMany,
);

const _bulkForbidden = _Variant(
  'Forbidden',
  'The call was not made with an API key, or the key lacks the scope: the '
      'operations on many rows are for the server.',
  match: _forbidden,
  shared: 'ForbiddenFailure',
);

const _bulkRejected = _Variant(
  'Rejected',
  'The server rejected the request: a value, an id, the permissions or a '
      'filter is malformed, or the table has relationship columns.',
  match: 'AppwriteException(code: 400, :final message)',
  payload: _Payload.message,
);

const _permissionsForbidden = _Variant(
  'Forbidden',
  'The call was not made with an API key, or the key lacks the scope: the '
      'permissions of a row are read and replaced by the server.',
  match: _forbidden,
  shared: 'ForbiddenFailure',
);

/// The operations a client offers.
enum Operation {
  /// Read one row.
  get,

  /// Read a page of rows.
  list,

  /// Create a row.
  create,

  /// Update a row.
  update,

  /// Create a row or replace its columns.
  upsert,

  /// Add to a numeric column.
  increment,

  /// Subtract from a numeric column.
  decrement,

  /// Delete a row.
  delete,

  /// Create many rows in one request. Only in a package for the server.
  createRows,

  /// Create or replace many rows in one request. Only in a package for the
  /// server.
  upsertRows,

  /// Change every row that matches the filters in one request. Only in a
  /// package for the server.
  updateRows,

  /// Delete every row that matches the filters in one request. Only in a
  /// package for the server.
  deleteRows,

  /// Read the permissions of a row. Listed as `permissions`, with
  /// [setPermissions]. Only in a package for the server.
  getPermissions,

  /// Replace the permissions of a row. Listed as `permissions`, with
  /// [getPermissions]. Only in a package for the server.
  setPermissions,

  /// Compute over rows: the aggregate queries of the spec. Not listed under
  /// `operations`; a client has it when the spec declares aggregates.
  aggregate,

  /// Read one row by the columns of a unique index, or create it. Not listed
  /// under `operations`; a client has it when a query of the spec says
  /// `orCreate`.
  getOrCreate;

  /// The key of the operation under `operations` in the spec. [aggregate]
  /// and [getOrCreate] are not listed there; theirs is their name.
  String get key => switch (this) {
    getPermissions || setPermissions => 'permissions',
    _ => name,
  };

  /// Whether the operation changes rows.
  bool get writes => switch (this) {
    get || list || aggregate || getPermissions => false,
    _ => true,
  };

  /// `GetOrder`, `GetOrders`, `CreateOrder` and so on.
  String prefix(TableIR table) => switch (this) {
    Operation.getPermissions => 'Get${table.model}Permissions',
    Operation.setPermissions => 'Set${table.model}Permissions',
    Operation.list => 'Get${table.plural}',
    Operation.aggregate => 'Aggregate${table.plural}',
    Operation.createRows => 'Create${table.plural}',
    Operation.upsertRows => 'Upsert${table.plural}',
    Operation.updateRows => 'Update${table.plural}',
    Operation.deleteRows => 'Delete${table.plural}',
    _ => '${pascal(name)}${table.model}',
  };

  /// `getOrder`, `getOrders`, `createOrder` and so on.
  String method(TableIR table) => camel(prefix(table));

  /// `get_order_exception`.
  String file(TableIR table) => '${snake(prefix(table))}_exception';

  /// The operations the client of [table] offers, in declaration order.
  static List<Operation> of(TableIR table) => [
    for (final operation in values)
      if (table.spec.operations.contains(operation.key)) operation,
  ];

  /// The operations whose failure types the package of [table] needs.
  ///
  /// A named query fails the way the operation it performs does, so it needs
  /// the failure type of `list`, or of `get` when it reads one row by its
  /// id, even when the client does not offer that operation itself.
  static List<Operation> withFailureTypes(TableIR table) => [
    for (final operation in values)
      if (table.spec.operations.contains(operation.key) ||
          (operation == list &&
              table.spec.queries.any((q) => !q.byId && !q.orCreate)) ||
          (operation == getOrCreate &&
              table.spec.queries.any((q) => q.orCreate)) ||
          (operation == get &&
              table.spec.queries.any((q) => q.byId && !q.orCreate)) ||
          (operation == aggregate && table.spec.aggregates.isNotEmpty))
        operation,
  ];
}

List<_Variant> _variants(Operation operation, TableIR t) => switch (operation) {
  Operation.get => [
    _notFound(t, isHidden: t.spec.where.isNotEmpty),
    _Variant(
      'Forbidden',
      'The current user is not allowed to read ${t.nouns}.',
      match: _forbidden,
      shared: 'ForbiddenFailure',
    ),
    _malformed('The row'),
    _rateLimited,
    _serverError,
    _unexpected,
  ],
  Operation.list => [
    _Variant(
      'Forbidden',
      'The current user is not allowed to read ${t.nouns}.',
      match: _forbidden,
      shared: 'ForbiddenFailure',
    ),
    const _Variant(
      'CursorNotFound',
      'The row the cursor points at no longer exists: restart the paging.',
      match: "AppwriteException(type: 'general_cursor_not_found')",
    ),
    const _Variant(
      'Rejected',
      'The server rejected the query, for example because a filtered or '
          'searched column has no index.',
      match: 'AppwriteException(code: 400, :final message)',
      payload: _Payload.message,
    ),
    // Only a query that reads every row, or one, fails on a row: a page
    // keeps it next to the decoded ones.
    if (t.spec.queries.any((q) => q.isAll || q.isUnique))
      _Variant(
        'MalformedRow',
        'A row arrived but did not decode: the model is out of sync with '
            'the table schema. Only a method that reads '
            '${!t.spec.queries.any((q) => q.isUnique)
                ? 'every row fails with it: the list is whole or there is '
                      'none'
                : t.spec.queries.any((q) => q.isAll)
                ? 'every row, or one, fails with it'
                : 'one row fails with it'}.',
        payload: _Payload.failure,
        shared: 'MalformedFailure',
      ),
    _rateLimited,
    _serverError,
    _unexpected,
  ],
  Operation.create => [
    if (t.checksCreate) _invalidValue,
    _uniqueViolation,
    const _Variant(
      'AlreadyExists',
      'A row with the requested id already exists.',
      match: 'AppwriteException(code: 409)',
    ),
    _Variant(
      'Forbidden',
      'The current user is not allowed to create ${t.nouns}.',
      match: _forbidden,
      shared: 'ForbiddenFailure',
    ),
    _rejectedData,
    _malformed('The created row'),
    _rateLimited,
    _serverError,
    _unexpected,
  ],
  Operation.update => [
    _Variant(
      'NothingToUpdate',
      switch ((t.hasOperators, t.spec.permissions == null)) {
        (true, true) =>
          'The call sets no column, has no operator and sets no '
              'permissions, so there is nothing to send.',
        (true, false) =>
          'The call sets no column and has no operator, so there is '
              'nothing to send.',
        (false, _) =>
          'The call sets no column and no permissions, so there is '
              'nothing to send.',
      },
    ),
    if (t.hasOperators) _invalidOperator,
    if (t.checksUpdate) _invalidValue,
    _notFound(t),
    _uniqueViolation,
    _Variant(
      'Conflict',
      'The row on the server is newer than the one being written.',
      match: _type('update_conflict'),
    ),
    _Variant(
      'Forbidden',
      'The current user is not allowed to update this ${t.noun}.',
      match: _forbidden,
      shared: 'ForbiddenFailure',
    ),
    _rejectedData,
    _malformed('The updated row'),
    _rateLimited,
    _serverError,
    _unexpected,
  ],
  Operation.upsert => [
    if (t.hasOperators) _invalidOperator,
    if (t.checksCreate) _invalidValue,
    _uniqueViolation,
    _Variant(
      'Forbidden',
      'The current user is not allowed to create or update this '
          '${t.noun}.',
      match: _forbidden,
      shared: 'ForbiddenFailure',
    ),
    _rejectedData,
    _malformed('The written row'),
    _rateLimited,
    _serverError,
    _unexpected,
  ],
  Operation.increment || Operation.decrement => [
    _notFound(t),
    _Variant(
      'LimitReached',
      operation == Operation.increment
          ? 'The column is at its maximum: the bound of the column, or '
                'the one passed to the call.'
          : 'The column is at its minimum: the bound of the column, or '
                'the one passed to the call.',
      match:
          "AppwriteException(type: 'column_limit_exceeded' || "
          "'attribute_limit_exceeded')",
    ),
    _Variant(
      'Forbidden',
      'The current user is not allowed to update this ${t.noun}.',
      match: _forbidden,
      shared: 'ForbiddenFailure',
    ),
    const _Variant(
      'Rejected',
      'The server rejected the change, for example because the column '
          'does not hold a number.',
      match: 'AppwriteException(code: 400, :final message)',
      payload: _Payload.message,
    ),
    _malformed('The updated row'),
    _rateLimited,
    _serverError,
    _unexpected,
  ],
  Operation.aggregate => [
    _Variant(
      'Forbidden',
      'The current user is not allowed to read ${t.nouns}.',
      match: _forbidden,
      shared: 'ForbiddenFailure',
    ),
    const _Variant(
      'Rejected',
      'The server rejected the query.',
      match: 'AppwriteException(code: 400, :final message)',
      payload: _Payload.message,
    ),
    _malformed('The result'),
    _rateLimited,
    _serverError,
    _unexpected,
  ],
  Operation.getOrCreate => [
    if (t.checksCreate)
      const _Variant(
        'InvalidValue',
        'There is no row to read, and one cannot be created: a value of the '
            'call is one the server would refuse, too long, out of range or '
            'malformed. No row was sent.',
        payload: _Payload.value,
      ),
    _Variant(
      'UniqueViolation',
      'The row could not be created, because a value repeats one that a '
          'unique index requires to be unique, and there is no row to read '
          'instead: the value is of another unique index, or the row with it '
          'is not readable'
          '${t.spec.where.isEmpty ? '' : ' or does not match the `where` of '
                    'the table in the spec'}.',
      match: _uniqueViolation.match,
    ),
    _Variant(
      'AlreadyExists',
      'A row with the requested id already exists, and it is not one to '
          'return: it has other values in the columns the row is looked for '
          'by, or is not readable'
          '${t.spec.where.isEmpty ? '' : ', or does not match the `where` of '
                    'the table in the spec'}.',
      match: 'AppwriteException(code: 409)',
    ),
    _Variant(
      'Forbidden',
      'The current user is not allowed to read ${t.nouns}, or to create one.',
      match: _forbidden,
      shared: 'ForbiddenFailure',
    ),
    _rejectedData,
    _malformed('The row'),
    _rateLimited,
    _serverError,
    _unexpected,
  ],
  Operation.createRows => [
    _tooManyRows,
    if (t.checksCreate) _invalidRowValue,
    _uniqueViolation,
    const _Variant(
      'AlreadyExists',
      'A row with one of the requested ids already exists, or two rows of '
          'the call have the same id.',
      match: 'AppwriteException(code: 409)',
    ),
    _bulkForbidden,
    _bulkRejected,
    _rateLimited,
    _serverError,
    _unexpected,
  ],
  Operation.upsertRows => [
    _tooManyRows,
    if (t.checksCreate) _invalidRowValue,
    _uniqueViolation,
    const _Variant(
      'AlreadyExists',
      'Two rows of the call have the same id.',
      match: 'AppwriteException(code: 409)',
    ),
    _bulkForbidden,
    _bulkRejected,
    _rateLimited,
    _serverError,
    _unexpected,
  ],
  Operation.updateRows => [
    _Variant(
      'NothingToUpdate',
      t.hasOperators
          ? 'The call sets no column, has no operator and sets no '
                'permissions, so there is nothing to send.'
          : 'The call sets no column and no permissions, so there is '
                'nothing to send.',
    ),
    if (t.hasOperators) _invalidOperator,
    if (t.checksUpdate) _invalidValue,
    _uniqueViolation,
    _Variant(
      'Conflict',
      'A row on the server is newer than the change being written.',
      match: _type('update_conflict'),
    ),
    _bulkForbidden,
    _bulkRejected,
    _rateLimited,
    _serverError,
    _unexpected,
  ],
  Operation.deleteRows => [
    _Variant(
      'Restricted',
      'One of the ${t.nouns} is referenced by another row through a '
          'relationship that restricts deletion.',
      match: _type('delete_restricted'),
    ),
    _bulkForbidden,
    _bulkRejected,
    _rateLimited,
    _serverError,
    _unexpected,
  ],
  Operation.getPermissions => [
    _notFound(t, isHidden: t.spec.where.isNotEmpty),
    _permissionsForbidden,
    _rateLimited,
    _serverError,
    _unexpected,
  ],
  Operation.setPermissions => [
    _notFound(t),
    _permissionsForbidden,
    const _Variant(
      'Rejected',
      'The server rejected the permissions: a string is malformed, or one '
          'grants `create`, which a row cannot have.',
      match: 'AppwriteException(code: 400, :final message)',
      payload: _Payload.message,
    ),
    _Variant(
      'Conflict',
      'The row on the server is newer than the one being written.',
      match: _type('update_conflict'),
    ),
    _rateLimited,
    _serverError,
    _unexpected,
  ],
  Operation.delete => [
    _notFound(t),
    _Variant(
      'Restricted',
      'The ${t.noun} is referenced by another row through a relationship '
          'that restricts deletion.',
      match: _type('delete_restricted'),
    ),
    _Variant(
      'Forbidden',
      'The current user is not allowed to delete this ${t.noun}.',
      match: _forbidden,
      shared: 'ForbiddenFailure',
    ),
    _rateLimited,
    _serverError,
    _unexpected,
  ],
};

const _columnDoc =
    '/// The key of the column on the server. For a row created with another it\n'
    '/// starts with the relationship.';

/// `get_order_exception.dart` and its siblings.
String emitException(Operation operation, TableIR table) {
  final prefix = operation.prefix(table);
  final sealed = '${prefix}Exception';
  // Before the rest: an unreachable server has no status code to match.
  final variants = [
    _noConnection,
    _timedOut,
    ..._variants(operation, table),
  ];
  final payloads = variants.map((v) => v.payload).toSet();
  final uris = {
    'package:appwrite/appwrite.dart',
    'package:dart_mappable/dart_mappable.dart',
    'package:appwrite_typed/appwrite_typed.dart',
    if (payloads.contains(_Payload.message)) 'package:fpdart/fpdart.dart',
  };
  final intro = operation == Operation.getOrCreate
      ? 'The ways a method that reads ${article(table.noun)} ${table.noun}, '
            'or creates it when there is none, can fail.'
      : operation == Operation.aggregate
      ? 'The ways the aggregate methods of the ${table.nouns} client can '
            'fail.'
      : operation == Operation.list
      ? 'The ways the list methods of the ${table.nouns} client can fail.\n\n'
            'Rows that fail to decode are not an error of the methods that '
            'read a page: they are returned next to the decoded ones.'
      : 'The ways `${operation.method(table)}` can fail.';

  String construct(_Variant v) => switch (v.payload) {
    _Payload.message => '$prefix${v.name}(Option.fromNullable(message))',
    _Payload.statusCode => '$prefix${v.name}(code)',
    _ => 'const $prefix${v.name}()',
  };

  String declare(_Variant v) {
    final name = '$prefix${v.name}';
    // A shared variant takes the documentation of its fields from the
    // interface it implements.
    String field(String doc) => v.shared == null ? '/// $doc' : '@override';
    final body = switch (v.payload) {
      _Payload.none => 'const $name();',
      _Payload.message =>
        'const $name(this.message);\n\n'
            '/// The reason reported by the server.\n'
            'final Option<String> message;',
      _Payload.failure =>
        'const $name(this.failure);\n\n'
            '${field('Which row failed to decode and why.')}\n'
            'final MappingFailure failure;',
      _Payload.error =>
        'const $name(this.error, this.stackTrace);\n\n'
            '${field('The original error object.')}\n'
            'final Object error;\n\n'
            '${field('The stack trace of the error.')}\n'
            'final StackTrace stackTrace;',
      _Payload.statusCode =>
        'const $name(this.statusCode);\n\n'
            '${field('The status code of the answer.')}\n'
            'final int statusCode;',
      _Payload.problem =>
        'const $name(this.problem);\n\n'
            '/// What is wrong, and in which column.\n'
            'final OperatorProblem problem;',
      _Payload.value =>
        'const $name(this.column, this.problem);\n\n'
            '$_columnDoc\n'
            'final String column;\n\n'
            '/// What is wrong with the value.\n'
            'final ValueProblem problem;',
      _Payload.rowValue =>
        'const $name(this.index, this.column, this.problem);\n\n'
            '/// Which of the rows of the call it is, from 0.\n'
            'final int index;\n\n'
            '$_columnDoc\n'
            'final String column;\n\n'
            '/// What is wrong with the value.\n'
            'final ValueProblem problem;',
      _Payload.tooMany =>
        'const $name(this.count, this.limit);\n\n'
            '/// How many rows the call has.\n'
            'final int count;\n\n'
            '/// How many rows one request takes.\n'
            'final int limit;',
    };
    final interface = v.shared ?? interfaceOfKind(v.kind);
    final shared = interface == null ? '' : ' implements $interface';
    return '''
${docComment(v.doc)}
@MappableClass(generateMethods: GenerateMethods.stringify)
class $name extends $sealed with ${name}Mappable$shared {
  /// Creates ${article(name)} [$name].
  $body
}
''';
  }

  return '''
${imports(uris)}

part '${operation.file(table)}.mapper.dart';

${docComment(intro)}
@MappableClass(generateMethods: GenerateMethods.stringify)
sealed class $sealed with ${sealed}Mappable implements ClientFailure {
  const $sealed();

  /// Classifies an error thrown by the SDK call.
  static $sealed fromError(Object error, StackTrace stackTrace) =>
      switch (error) {
        ${variants.where((v) => v.match != null).map((v) => '${v.match} => ${construct(v)},').join('\n')}
        _ => ${prefix}Unexpected(error, stackTrace),
      };

${failureMembers({for (final v in variants) '$prefix${v.name}': v.kind}, writes: operation.writes)}
}

${variants.map(declare).join('\n')}
''';
}
