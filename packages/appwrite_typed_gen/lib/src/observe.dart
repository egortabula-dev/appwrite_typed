import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:appwrite_typed_gen/src/errors.dart';

/// What the calls of a client work on, and which of them get no time limit
/// or a limit of their own.
final class ObservedTarget {
  /// The calls of the client work on one thing, whose id is [id]: a table,
  /// a bucket, the account.
  const ObservedTarget({
    required this.kind,
    required String this.id,
    this.untimed = const {},
    this.transfers = const {},
    this.reads = const {},
    this.defaultTimeout = 'defaultCallTimeout',
  }) : expression = null;

  /// Each call of the client says what it works on: [expression] is the
  /// Dart that gives the id inside a method, such as `topic.id`.
  const ObservedTarget.ofCall({
    required this.kind,
    required String this.expression,
    this.untimed = const {},
    this.transfers = const {},
    this.reads = const {},
    this.defaultTimeout = 'defaultCallTimeout',
  }) : id = null;

  /// The kind, as `CallTargetKind` names it: `table`, `bucket`, `account`,
  /// `messaging`, `function`.
  final String kind;

  /// The id every call works on, when it is one for the whole client.
  final String? id;

  /// The Dart that gives the id inside a method, when each call has its
  /// own.
  final String? expression;

  /// The methods that get no time limit at all, because a person is in the
  /// middle of them.
  final Set<String> untimed;

  /// The methods that move the content of a file: they take a limit of
  /// their own, which is off unless the application sets it.
  final Set<String> transfers;

  /// The failure families of the methods that only read, without
  /// `Exception`: `GetPost`. These methods are repeated when the application
  /// asks for it; no other is, because a write may be done twice.
  final Set<String> reads;

  /// The constant of the runtime package that the time limit of the client
  /// is unless the application sets it.
  final String defaultTimeout;
}

/// Makes every call of the clients in [source] visible to a
/// `ClientObserver` and puts a time limit on it.
///
/// [clients] maps the name of a client class to what its calls work on. For
/// each such class this adds the `observer` and `timeout` parameters to its
/// constructor, wraps every public method that returns a `TaskEither`, a
/// `Stream` or a `LiveRows` in `.observed(...)`, and puts the time limit of
/// the client on every one that returns a `TaskEither`: on running out it
/// fails with the `TimedOut` variant of the failure type the method declares.
///
/// The methods of the families in [ObservedTarget.reads] are also repeated as
/// the `retry` parameter says, inside the time limit. A method that reads
/// page after page limits each page itself with `timedOut`; there each page
/// is repeated on its own.
///
/// A class named in [wired] declares the two fields itself and gets them
/// from the client that creates it, so only its methods are wrapped.
///
/// With [publicNamed] the parameters are public and set the fields in the
/// initializer list, as Dart before 3.12 needs; the packages of the server
/// resolve on Dart 3.8.
///
/// It works on the finished source and not in the emitters, so a method
/// cannot be forgotten: whatever an emitter writes is wrapped.
String observe(
  String source, {
  required Map<String, ObservedTarget> clients,
  Set<String> wired = const {},
  bool publicNamed = false,
}) {
  final parsed = parseString(content: source, throwIfDiagnostics: false);
  if (parsed.errors.isNotEmpty) {
    throw GenerationException(
      'The generator produced invalid Dart for a client. This is a bug in '
      'the generator.\n${parsed.errors.first.message}',
    );
  }
  final edits = _Edits(source, clients, wired, publicNamed: publicNamed);
  parsed.unit.accept(edits);
  return edits.apply();
}

const _observerField =
    '\n\n  /// Hears about every call of this client, when there is one.\n'
    '  final Option<ClientObserver> _observer;\n';

const _timeoutField =
    '\n  /// How long a call waits for the server before it fails with the\n'
    '  /// `TimedOut` variant of its failure. `None` waits for ever.\n'
    '  final Option<Duration> _timeout;\n';

const _retryField =
    '\n  /// How a read is repeated when the server is away for a while.\n'
    '  /// `None`, the default, does not repeat it.\n'
    '  final Option<RetryPolicy> _retry;\n';

const _transferTimeoutField =
    '\n  /// The same for the calls that send or fetch the content of a '
    'file.\n'
    '  /// `None`, the default, waits for ever: a large file over a slow\n'
    '  /// network takes minutes.\n'
    '  final Option<Duration> _transferTimeout;\n';

class _Edits extends RecursiveAstVisitor<void> {
  _Edits(
    this._source,
    this._clients,
    this._wired, {
    required this._publicNamed,
  });

  /// Whether the constructor takes public parameters and sets the fields in
  /// its initializer list.
  final bool _publicNamed;

  /// The classes of [_clients] that declare the observer and the limit
  /// themselves, because another client hands them over.
  final Set<String> _wired;

  final String _source;
  final Map<String, ObservedTarget> _clients;

  /// What to insert at an offset, and how many characters it replaces.
  final _edits = <({int offset, int length, String text})>[];

  String? _client;
  var _hasFields = false;

  /// Whether the client being visited reads anything.
  var _hasReads = false;

  /// Whether a call of the client being visited takes the time limit of the
  /// client. Files that are only sent take a limit of their own, and streams
  /// take none.
  var _usesTimeout = false;

  /// The constructors of the client being visited. They are written after
  /// its methods, because what these use decides on the fields.
  final _constructors = <ConstructorDeclaration>[];

  /// The Dart of the `ClientCall` of the method being visited.
  String? _call;

  String apply() {
    final ordered = [..._edits]..sort((a, b) => b.offset.compareTo(a.offset));
    var result = _source;
    for (final (:offset, :length, :text) in ordered) {
      result = result.replaceRange(offset, offset + length, text);
    }
    return result;
  }

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final name = node.classKeyword.next!.lexeme;
    if (!_clients.containsKey(name)) return;
    _client = name;
    _hasFields = false;
    final code = node.toSource();
    _hasReads = _clients[name]!.reads.any(
      (family) => RegExp('Either<\\s*${family}Exception\\b').hasMatch(code),
    );
    _usesTimeout = RegExp(r'\b_timeout\b').hasMatch(code);
    _constructors.clear();
    super.visitClassDeclaration(node);
    if (!_wired.contains(name)) {
      for (final constructor in _constructors) {
        _writeConstructor(constructor, name);
      }
    }
    _client = null;
  }

  @override
  void visitConstructorDeclaration(ConstructorDeclaration node) {
    if (_client != null) _constructors.add(node);
  }

  void _writeConstructor(ConstructorDeclaration node, String client) {
    final close = node.parameters.rightDelimiter;
    if (close == null) {
      throw GenerationException(
        'The constructor of $client has no named parameters to add the '
        'observer to. This is a bug in the generator.',
      );
    }
    final hasTransfers = _clients[client]!.transfers.isNotEmpty;
    final parameters = [
      ('ClientObserver', 'observer', 'const Option.none()'),
      (
        'Duration',
        'timeout',
        'const Some(${_clients[client]!.defaultTimeout})',
      ),
      if (hasTransfers) ('Duration', 'transferTimeout', 'const Option.none()'),
      if (_hasReads) ('RetryPolicy', 'retry', 'const Option.none()'),
    ];
    _edits.add((
      offset: close.offset,
      length: 0,
      text: [
        if (close.previous!.lexeme != ',') ',',
        for (final (type, name, value) in parameters)
          // The parameter stays when no call takes the limit: the client is
          // built like any other, and an operation added later uses it.
          if (name == 'timeout' && !_usesTimeout)
            '\n// No call of this client takes it.\n'
                '// ignore: avoid_unused_constructor_parameters\n'
                'Option<$type> $name = $value,\n'
          else if (_publicNamed)
            ' Option<$type> $name = $value,'
          else
            ' this._$name = $value,',
      ].join(),
    ));
    if (_publicNamed) {
      final initializers = node.initializers;
      _edits.add((
        offset: initializers.isEmpty
            ? node.parameters.end
            : initializers.last.end,
        length: 0,
        text: [
          if (initializers.isEmpty) ' : ' else ', ',
          [
            for (final (_, name, _) in parameters)
              if (name != 'timeout' || _usesTimeout) '_$name = $name',
          ].join(', '),
        ].join(),
      ));
    }
    if (!_hasFields) {
      _hasFields = true;
      _edits.add((
        offset: node.end,
        length: 0,
        text: [
          _observerField,
          if (_usesTimeout) _timeoutField,
          if (hasTransfers)
            if (_usesTimeout)
              _transferTimeoutField
            else
              _transferTimeoutField.replaceFirst(
                'The same for the calls that send or fetch the content '
                    'of a file.',
                'How long a call that sends or fetches the content of a '
                    'file waits.',
              ),
          if (_hasReads) _retryField,
        ].join(),
      ));
    }
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    final client = _client;
    if (client == null) return;
    final method = node.name.lexeme;
    final returns = node.returnType?.toSource() ?? '';
    if (node.isGetter ||
        node.isSetter ||
        node.isStatic ||
        method.startsWith('_') ||
        !const [
          'TaskEither<',
          'Stream<',
          'LiveRows<',
        ].any(returns.startsWith)) {
      return;
    }
    final body = node.body;
    if (body is! ExpressionFunctionBody) {
      throw GenerationException(
        '$client.$method is not a single expression, so it cannot be '
        'observed. This is a bug in the generator.',
      );
    }
    final expression = body.expression;
    final target = _clients[client]!;
    final itemId = _itemId(node, target);
    final call = [
      // A call is a constant unless something in it is known only when the
      // method runs.
      if (itemId == null && target.expression == null) 'const ',
      "ClientCall(client: '$client', method: '$method', ",
      'targetKind: CallTargetKind.${target.kind}, ',
      "target: ${target.expression ?? "'${target.id}'"}",
      if (itemId != null) ', itemId: Some($itemId.value)',
      ',)',
    ].join();
    // A chain of calls takes a method call as it is; anything else, such as
    // a switch, needs parentheses around it first.
    final isChain =
        expression is MethodInvocation ||
        expression is InstanceCreationExpression;
    _edits
      ..add((
        offset: expression.end,
        length: 0,
        text: [
          if (!isChain) ')',
          _limit(method, returns, target, call),
          '.observed(_observer, $call)',
        ].join(),
      ))
      ..add((offset: expression.offset, length: 0, text: isChain ? '' : '('));
    _call = call;
    super.visitMethodDeclaration(node);
    _call = null;
  }

  /// A limit that the emitter wrote itself: that of one page of many.
  @override
  void visitMethodInvocation(MethodInvocation node) {
    final call = _call;
    if (call != null && node.methodName.name == 'timedOut') {
      final [limit, onTimeout] = [
        for (final argument in node.argumentList.arguments) argument.toSource(),
      ];
      final family = onTimeout.replaceFirst(RegExp(r'TimedOut\.new$'), '');
      if (_clients[_client]!.reads.contains(family)) {
        _edits.add((
          offset: node.operator!.offset,
          length: 0,
          text: _repeat(limit, call),
        ));
      }
    }
    super.visitMethodInvocation(node);
  }

  String _repeat(String limit, String call) =>
      '.retried(_retry, _observer, $call, within: $limit,)';

  /// The call that puts the time limit on [method], after the one that
  /// repeats it when it reads. Nothing when it gets no limit: a stream, or a
  /// method a person is in the middle of.
  String _limit(
    String method,
    String returns,
    ObservedTarget target,
    String call,
  ) {
    final family = RegExp(
      r'^TaskEither<\s*(\w+)Exception\b',
    ).firstMatch(returns)?.group(1);
    if (family == null || target.untimed.contains(method)) return '';
    final limit = target.transfers.contains(method)
        ? '_transferTimeout'
        : '_timeout';
    if (limit == '_timeout') _usesTimeout = true;
    return [
      if (target.reads.contains(family)) _repeat(limit, call),
      '.timedOut($limit, ${family}TimedOut.new,)',
    ].join();
  }

  /// The name of the first parameter of [node] that is an id: one whose
  /// type ends with `Id` and is not optional.
  ///
  /// The id of a team or of a membership is the item only of a call about
  /// teams: elsewhere, such as in a create whose permissions name a team, it
  /// is one more argument, and the row is the item.
  String? _itemId(MethodDeclaration node, ObservedTarget target) {
    for (final parameter
        in node.parameters?.parameters ?? const <FormalParameter>[]) {
      final type = parameter.type?.toSource() ?? '';
      if (target.kind != 'team' &&
          (type == 'TeamId' || type == 'MembershipId')) {
        continue;
      }
      if (RegExp(r'^[A-Z]\w*Id$').hasMatch(type)) {
        return parameter.name?.lexeme;
      }
    }
    return null;
  }
}
