import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

/// [source] with the methods of the class [client] that may change
/// something taken out, with their documentation: those whose failure is
/// not one of [reads].
///
/// A client of a section with `readOnly: true` is generated whole and then
/// cut, so that it cannot drift from the full one.
String withoutWrites(
  String source, {
  required String client,
  required Set<String> reads,
}) => withoutMethods(
  source,
  client: client,
  where: (method) {
    final family = RegExp(
      r'^\s*TaskEither<\s*(\w+)Exception\b',
    ).firstMatch(method)?.group(1);
    return family != null && !reads.contains(family);
  },
);

/// [source] with the methods of the class [client] for which [where] is
/// true taken out, with their documentation. [where] gets the source of a
/// method from its return type on.
String withoutMethods(
  String source, {
  required String client,
  required bool Function(String method) where,
}) {
  final methods = _Methods(client);
  parseString(content: source).unit.accept(methods);
  var result = source;
  for (final method in methods.found.reversed) {
    final from = method.returnType?.offset ?? method.name.offset;
    if (!where(source.substring(from, method.end))) continue;
    result = result.replaceRange(method.offset, method.end, '');
  }
  return result;
}

class _Methods extends RecursiveAstVisitor<void> {
  _Methods(this._client);

  final String _client;

  /// The methods of the class, in the order of the source.
  final found = <MethodDeclaration>[];

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    final owner = node.thisOrAncestorOfType<ClassDeclaration>();
    if (owner?.classKeyword.next?.lexeme == _client) found.add(node);
  }
}
