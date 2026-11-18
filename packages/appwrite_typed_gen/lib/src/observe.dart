import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:appwrite_typed_gen/src/errors.dart';

/// What the calls of a client work on: the kind as `CallTargetKind` names
/// it (`table`, `bucket`, `account`) and the id.
typedef ObservedTarget = ({String kind, String id});

/// Makes every call of the clients in [source] visible to a
/// `ClientObserver`.
///
/// [clients] maps the name of a client class to what its calls work on. For
/// each such class this adds an `observer` parameter to its constructor and
/// wraps every public method that returns a `TaskEither` or a `Stream` in
/// `.observed(...)`.
///
/// It works on the finished source and not in the emitters, so a method
/// cannot be forgotten: whatever an emitter writes is wrapped.
String observe(
  String source, {
  required Map<String, ObservedTarget> clients,
}) {
  final parsed = parseString(content: source, throwIfDiagnostics: false);
  if (parsed.errors.isNotEmpty) {
    throw GenerationException(
      'The generator produced invalid Dart for a client. This is a bug in '
      'the generator.\n${parsed.errors.first.message}',
    );
  }
  final edits = _Edits(source, clients);
  parsed.unit.accept(edits);
  return edits.apply();
}

class _Edits extends RecursiveAstVisitor<void> {
  _Edits(this._source, this._clients);

  final String _source;
  final Map<String, ObservedTarget> _clients;

  /// What to insert at an offset, and how many characters it replaces.
  final _edits = <({int offset, int length, String text})>[];

  String? _client;
  var _hasField = false;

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
    _hasField = false;
    super.visitClassDeclaration(node);
    _client = null;
  }

  @override
  void visitConstructorDeclaration(ConstructorDeclaration node) {
    if (_client == null) return;
    final close = node.parameters.rightDelimiter;
    if (close == null) {
      throw GenerationException(
        'The constructor of $_client has no named parameters to add the '
        'observer to. This is a bug in the generator.',
      );
    }
    _edits.add((
      offset: close.offset,
      length: 0,
      text:
          '${close.previous!.lexeme == ',' ? '' : ','} '
          'this._observer = const Option.none(),',
    ));
    if (!_hasField) {
      _hasField = true;
      _edits.add((
        offset: node.end,
        length: 0,
        text:
            '\n\n  /// Hears about every call of this client, when there is '
            'one.\n  final Option<ClientObserver> _observer;\n',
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
        !(returns.startsWith('TaskEither<') || returns.startsWith('Stream<'))) {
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
    final itemId = _itemId(node);
    final call =
        "${itemId == null ? 'const ' : ''}ClientCall("
        "client: '$client', method: '$method', "
        'targetKind: CallTargetKind.${target.kind}, '
        "target: '${target.id}'"
        "${itemId == null ? '' : ', itemId: Some($itemId.value)'},)";
    // A chain of calls takes `.observed` as it is; anything else, such as
    // a switch, needs parentheses around it first.
    final isChain =
        expression is MethodInvocation ||
        expression is InstanceCreationExpression;
    _edits
      ..add((
        offset: expression.end,
        length: 0,
        text:
            '${isChain ? '' : ')'}'
            '.observed(_observer, $call)',
      ))
      ..add((offset: expression.offset, length: 0, text: isChain ? '' : '('));
  }

  /// The name of the first parameter of [node] that is an id: one whose
  /// type ends with `Id` and is not optional.
  String? _itemId(MethodDeclaration node) {
    for (final parameter
        in node.parameters?.parameters ?? const <FormalParameter>[]) {
      final type = parameter.type?.toSource() ?? '';
      if (RegExp(r'^[A-Z]\w*Id$').hasMatch(type)) {
        return parameter.name?.lexeme;
      }
    }
    return null;
  }
}
